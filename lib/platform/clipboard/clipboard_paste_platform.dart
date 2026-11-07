export 'clipboard_paste_platform_stub.dart'
    if (dart.library.io) 'clipboard_paste_platform_io.dart'
    if (dart.library.js_interop) 'clipboard_paste_platform_web.dart';
