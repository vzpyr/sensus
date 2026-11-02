import 'dart:collection';
import 'dart:typed_data';

class BlobCacheService {
  static final BlobCacheService _instance = BlobCacheService._internal();
  factory BlobCacheService() => _instance;
  BlobCacheService._internal();

  final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();
  static const int maxEntries = 80;

  Uint8List? get(String blobId) {
    final bytes = _cache.remove(blobId);
    if (bytes != null) {
      _cache[blobId] = bytes;
      return bytes;
    }
    return null;
  }

  void put(String blobId, Uint8List bytes) {
    _cache.remove(blobId);
    if (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[blobId] = bytes;
  }

  void remove(String blobId) {
    _cache.remove(blobId);
  }

  void clear() {
    _cache.clear();
  }
}
