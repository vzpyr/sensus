export 'blob_storage_platform_stub.dart'
    if (dart.library.io) 'blob_storage_platform_io.dart'
    if (dart.library.js_interop) 'blob_storage_platform_web.dart';
