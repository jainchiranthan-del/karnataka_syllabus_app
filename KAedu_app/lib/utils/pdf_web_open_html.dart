// Non-web stub for opening a PDF in a new tab. The real web implementation
// imports `dart:html` which isn't available on Android/iOS. For mobile builds
// this function is a no-op and returns an empty URL.
import 'dart:typed_data';

String openPdfInNewTab(Uint8List bytes) {
  // Not available on this platform. Returning empty string.
  return '';
}
