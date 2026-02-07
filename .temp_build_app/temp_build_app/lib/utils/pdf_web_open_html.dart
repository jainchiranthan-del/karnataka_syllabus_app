// Platform-selecting import: use the web implementation when building for web,
// otherwise use a stub that does nothing on mobile/desktop.
export 'pdf_web_open_html_stub.dart'
    if (dart.library.html) 'pdf_web_open_html_web.dart';

// The above conditional import exposes `openPdfInNewTab(Uint8List)` from the
// selected implementation. No additional Dart code is needed here.
