import 'dart:collection';
import 'dart:typed_data';

class BlobCacheService {
  static final BlobCacheService _instance = BlobCacheService._internal();
  factory BlobCacheService() => _instance;
  BlobCacheService._internal();

  final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();
  static const int maxEntries = 80;
  static const int maxCacheBytes = 64 * 1024 * 1024;
  int _currentSizeBytes = 0;

  int get currentSizeBytes => _currentSizeBytes;

  Uint8List? get(String blobId) {
    final bytes = _cache.remove(blobId);
    if (bytes != null) {
      _cache[blobId] = bytes;
      return bytes;
    }
    return null;
  }

  void put(String blobId, Uint8List bytes) {
    final existing = _cache.remove(blobId);
    if (existing != null) {
      _currentSizeBytes -= existing.length;
    }
    while (_cache.isNotEmpty &&
        (_cache.length >= maxEntries ||
            _currentSizeBytes + bytes.length > maxCacheBytes)) {
      final oldestKey = _cache.keys.first;
      final evicted = _cache.remove(oldestKey);
      if (evicted != null) {
        _currentSizeBytes -= evicted.length;
      }
    }
    if (bytes.length <= maxCacheBytes) {
      _cache[blobId] = bytes;
      _currentSizeBytes += bytes.length;
    }
  }

  void remove(String blobId) {
    final existing = _cache.remove(blobId);
    if (existing != null) {
      _currentSizeBytes -= existing.length;
    }
  }

  void clear() {
    _cache.clear();
    _currentSizeBytes = 0;
  }
}
