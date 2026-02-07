// Mobile stub for web-only PDF view helper. On non-web platforms we return a
// placeholder widget informing the user to open the PDF via the native viewer.
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

Widget pdfViewFromBytes(Uint8List bytes, String viewId) {
  return const Center(
    child: Padding(
      padding: EdgeInsets.all(16.0),
      child: Text(
        'Open the textbook PDF using the app PDF viewer on this device.',
      ),
    ),
  );
}
