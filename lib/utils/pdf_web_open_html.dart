import 'dart:typed_data';
import 'package:flutter/foundation.dart';

String openPdfInNewTab(Uint8List bytes) {
  // On web, use base64 data URL which works universally
  if (kIsWeb) {
    try {
      final base64 = _bytesToBase64(bytes);
      return 'data:application/pdf;base64,$base64';
    } catch (e) {
      debugPrint('Error creating PDF data URL: $e');
      return '';
    }
  }
  // Mobile: not available
  return '';
}

// Helper: convert bytes to base64 string
String _bytesToBase64(Uint8List bytes) {
  if (bytes.isEmpty) return '';
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  final result = StringBuffer();

  for (int i = 0; i < bytes.length; i += 3) {
    final b1 = bytes[i];
    final b2 = i + 1 < bytes.length ? bytes[i + 1] : 0;
    final b3 = i + 2 < bytes.length ? bytes[i + 2] : 0;

    final n = (b1 << 16) | (b2 << 8) | b3;

    result.write(chars[(n >> 18) & 0x3F]);
    result.write(chars[(n >> 12) & 0x3F]);

    if (i + 1 < bytes.length) {
      result.write(chars[(n >> 6) & 0x3F]);
    } else {
      result.write('=');
    }

    if (i + 2 < bytes.length) {
      result.write(chars[n & 0x3F]);
    } else {
      result.write('=');
    }
  }

  return result.toString();
}
