// Mobile-safe placeholder for web-only PDF helper.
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
