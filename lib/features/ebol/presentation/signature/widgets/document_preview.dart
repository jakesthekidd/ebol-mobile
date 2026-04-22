import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../app/theme/app_colors.dart';
import 'pdf_web_view_stub.dart'
    if (dart.library.html) 'pdf_web_view_web.dart';

/// Renders a single page of a BOL document.
///
/// Downloads the file bytes via the Supabase storage client (same auth stack
/// used everywhere else in the app) then detects the actual content type from
/// magic bytes — because the web portal sometimes uploads PNGs with a .pdf
/// extension, making URL-extension checks unreliable.
///
/// All interactive signature/date/field overlays sit on top of this widget in
/// the parent [Stack] — this widget is always the bottom layer.
class DocumentPreview extends StatelessWidget {
  const DocumentPreview({
    super.key,
    required this.pageNumber,
    required this.totalPages,
    this.pdfUrl,
  });

  final int pageNumber;
  final int totalPages;

  /// Public URL for the BOL document (bols.pdf_url). Null → placeholder.
  final String? pdfUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: (pdfUrl != null && pdfUrl!.isNotEmpty)
            ? _BolDocumentLoader(url: pdfUrl!, pageNumber: pageNumber)
            : _BolDocumentPlaceholder(pageNumber: pageNumber),
      ),
    );
  }
}

// ─── Content-aware document loader ───────────────────────────────────────────
//
// Downloads bytes via the Supabase storage client, inspects magic bytes to
// determine the actual format (PDF vs image), then renders accordingly.
// This handles the common case where a PNG is uploaded with a .pdf extension.

enum _DocType { pdf, image, unknown }

class _BolDocumentLoader extends StatefulWidget {
  const _BolDocumentLoader({required this.url, required this.pageNumber});

  final String url;
  final int pageNumber;

  @override
  State<_BolDocumentLoader> createState() => _BolDocumentLoaderState();
}

class _BolDocumentLoaderState extends State<_BolDocumentLoader> {
  Uint8List? _bytes;
  _DocType? _type;
  PdfDocument? _pdfDocument;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_BolDocumentLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _pdfDocument?.dispose();
      setState(() {
        _bytes = null;
        _type = null;
        _pdfDocument = null;
        _failed = false;
      });
      _load();
    }
  }

  Future<void> _load() async {
    // On web, pdfrx (pdfium WASM) is not configured in this project.
    // build() handles web directly via kIsWeb → no byte loading needed.
    if (kIsWeb) return;

    try {
      final bytes = await _downloadBytes(widget.url);
      final type = _detectType(bytes);
      PdfDocument? doc;
      if (type == _DocType.pdf) {
        doc = await PdfDocument.openData(bytes);
      }
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _type = type;
          _pdfDocument = doc;
        });
      }
    } catch (e) {
      debugPrint('[eBOL] Document load failed (${widget.url}): $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Downloads the file using the Supabase storage client for Supabase URLs,
  /// which avoids all HTTP-client incompatibilities with the storage CDN.
  static Future<Uint8List> _downloadBytes(String url) async {
    final uri = Uri.parse(url);
    if (uri.host.endsWith('.supabase.co')) {
      // URL shape: /storage/v1/object/public/<bucket>/<path...>
      //         or /storage/v1/object/<bucket>/<path...>
      final segs = uri.pathSegments;
      final objIdx = segs.indexOf('object');
      if (objIdx != -1) {
        var start = objIdx + 1;
        if (start < segs.length && segs[start] == 'public') start++;
        if (start < segs.length - 1) {
          final bucket = segs[start];
          final filePath = segs.sublist(start + 1).join('/');
          return await Supabase.instance.client.storage
              .from(bucket)
              .download(filePath);
        }
      }
    }
    throw Exception('Unrecognised storage URL: $url');
  }

  /// Inspects the first 4 bytes to determine file format — never trusts the
  /// URL extension because the web portal can upload PNGs named *.pdf.
  static _DocType _detectType(Uint8List b) {
    if (b.length < 4) return _DocType.unknown;
    // PDF  → %PDF  (25 50 44 46)
    if (b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) {
      return _DocType.pdf;
    }
    // PNG  → \x89PNG (89 50 4E 47)
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return _DocType.image;
    }
    // JPEG → \xFF\xD8\xFF
    if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return _DocType.image;
    }
    // WebP → RIFF????WEBP
    if (b.length >= 12 &&
        b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46) {
      return _DocType.image;
    }
    return _DocType.unknown;
  }

  @override
  void dispose() {
    _pdfDocument?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Web: pdfrx WASM is not configured — render the document in a browser iframe.
    // The viewId is derived from the URL so the view factory is only registered once
    // per unique URL (PdfWebView guards against duplicate registrations).
    if (kIsWeb) {
      final viewId = 'bol_pdf_${widget.url.hashCode}';
      return PdfWebView(url: widget.url, viewId: viewId);
    }

    // Still loading (non-web)
    if (!_failed && _bytes == null) {
      return const ColoredBox(
        color: Color(0xFFFAFAFA),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    // Image file (PNG/JPG uploaded with any extension)
    if (_type == _DocType.image && _bytes != null) {
      return Image.memory(
        _bytes!,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            _BolDocumentPlaceholder(pageNumber: widget.pageNumber),
      );
    }

    // PDF file
    if (_type == _DocType.pdf && _pdfDocument != null) {
      return PdfPageView(
        document: _pdfDocument!,
        pageNumber: widget.pageNumber,
        alignment: Alignment.topCenter,
      );
    }

    // Unknown format or load error → placeholder
    return _BolDocumentPlaceholder(pageNumber: widget.pageNumber);
  }
}

// ─── Placeholder (mock / offline) ─────────────────────────────────────────────

class _BolDocumentPlaceholder extends StatelessWidget {
  const _BolDocumentPlaceholder({required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    // Avoid Expanded/Spacer which require a bounded parent height.
    // This placeholder may be rendered in small contexts (card thumbnail)
    // so we use a fixed intrinsic layout that never overflows.
    return ColoredBox(
      color: const Color(0xFFFAFAFA),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'BILL OF LADING',
              style: TextStyle(
                color: Color(0xFF333333),
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Page $pageNumber',
              style: const TextStyle(color: Color(0xFF666666), fontSize: 12),
            ),
            const SizedBox(height: 24),
            const _PlaceholderSection(title: 'SHIPPER'),
            const SizedBox(height: 12),
            const _PlaceholderSection(title: 'CONSIGNEE'),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            const _PlaceholderLine(width: 0.9),
            const SizedBox(height: 6),
            const _PlaceholderLine(width: 0.7),
            const SizedBox(height: 6),
            const _PlaceholderLine(width: 0.8),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Driver Signature',
                        style:
                            TextStyle(fontSize: 9, color: Color(0xFF999999)),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 32,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCCCCCC)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Date',
                        style:
                            TextStyle(fontSize: 9, color: Color(0xFF999999)),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 32,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCCCCCC)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderSection extends StatelessWidget {
  const _PlaceholderSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF666666),
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        const _PlaceholderLine(width: 0.8),
        const SizedBox(height: 4),
        const _PlaceholderLine(width: 0.6),
      ],
    );
  }
}

class _PlaceholderLine extends StatelessWidget {
  const _PlaceholderLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: const Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
