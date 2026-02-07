// Stub implementation used for non-web platforms (mobile/desktop).
// Returns an empty string and performs no web-specific actions.
import 'dart:typed_data';

String openPdfInNewTab(Uint8List bytes) {
  // No-op on non-web platforms. The caller should fall back to an
  // in-app PDF viewer when this returns an empty string.
  return '';
}
