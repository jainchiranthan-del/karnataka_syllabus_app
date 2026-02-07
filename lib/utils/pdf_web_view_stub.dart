    
    // Non-web stub for the pdf web view helper. Returns null or a placeholder.
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

Widget pdfViewFromBytes(Uint8List bytes, String viewId) {
  // Not supported on non-web platforms; caller should fall back to native viewer.
  return const SizedBox.shrink();
}
