import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Web PDF viewer using iframe embed
Widget buildWebPdfViewer(String pdfUrl) {
  if (!kIsWeb) {
    return const Center(child: Text('Web viewer only'));
  }

  // Use Google's PDF.js viewer
  // Alternative: use embed tag
  final iframeHtml =
      '''
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; }
      iframe { width: 100%; height: 100%; border: none; }
    </style>
    <iframe src="https://mozilla.github.io/pdf.js/web/viewer.html?file=${Uri.encodeComponent(pdfUrl)}" allowfullscreen></iframe>
  ''';

  return SingleChildScrollView(
    child: HtmlElementView(viewType: 'web-pdf-viewer-$pdfUrl'),
  );
}
