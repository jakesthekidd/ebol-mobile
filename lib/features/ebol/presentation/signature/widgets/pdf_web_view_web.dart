// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';

/// Tracks which viewIds have already been registered so we never call
/// registerViewFactory twice for the same id (it throws on re-registration).
final _registeredIds = <String>{};

/// Renders a PDF/document URL as a browser-native <iframe>.
///
/// Used on Flutter Web because pdfrx (pdfium WASM) requires a build-time
/// asset setup step that is not done in this project. The iframe lets the
/// browser's built-in PDF renderer handle the file instead.
class PdfWebView extends StatelessWidget {
  const PdfWebView({super.key, required this.url, required this.viewId});

  final String url;
  final String viewId;

  @override
  Widget build(BuildContext context) {
    if (!_registeredIds.contains(viewId)) {
      _registeredIds.add(viewId);
      ui_web.platformViewRegistry.registerViewFactory(
        viewId,
        (_) => html.IFrameElement()
          ..src = '$url#toolbar=0&navpanes=0'
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.pointerEvents = 'none',
      );
    }
    return HtmlElementView(viewType: viewId);
  }
}
