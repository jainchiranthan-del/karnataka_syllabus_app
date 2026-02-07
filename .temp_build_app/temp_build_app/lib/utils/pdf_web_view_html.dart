// Web implementation: open the PDF bytes in a new browser tab and show a small
// placeholder widget telling the user the PDF opened. This avoids using
// platformViewRegistry/registerViewFactory which can be problematic across SDKs.
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

Widget pdfViewFromBytes(Uint8List bytes, String viewId) {
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.window.open(url, '_blank');
  return const Center(
    child: Padding(
      padding: EdgeInsets.all(16.0),
      child: Text(
        'PDF opened in a new tab. If it did not appear, check your pop-up blocker.',
      ),
    ),
  );
}
