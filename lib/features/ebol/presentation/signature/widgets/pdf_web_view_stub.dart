import 'package:flutter/widgets.dart';

/// Non-web stub — never instantiated on mobile/desktop.
class PdfWebView extends StatelessWidget {
  const PdfWebView({super.key, required this.url, required this.viewId});

  final String url;
  final String viewId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
