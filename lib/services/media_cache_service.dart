import '../database/app_database.dart';
import 'blob_cache_service.dart';
import 'blob_storage_service.dart';

class MediaCacheService {
  final AppDatabase database;
  final BlobStorageService blobStorage;
  final BlobCacheService blobCache;

  MediaCacheService({
    required this.database,
    required this.blobStorage,
    BlobCacheService? blobCache,
  }) : blobCache = blobCache ?? BlobCacheService();

  Future<int> getCacheUsageBytes() async {
    final downloaded = await database.getDownloadedBlobs();
    var total = 0;
    for (final blob in downloaded) {
      total += blob.sizeBytes;
    }
    return total;
  }

  Future<void> clearMediaCache() async {
    final unpinned = await database.getUnpinnedDownloadedBlobs();
    for (final blob in unpinned) {
      blobCache.remove(blob.id);
      await blobStorage.deleteBlob(blob.id);
      await database.setBlobDownloaded(blob.id, false);
    }
  }

  Future<void> enforceCacheLimit(int maxBytes) async {
    if (maxBytes <= 0) return;
    final unpinned = await database.getUnpinnedDownloadedBlobs();
    var currentTotal = 0;
    for (final blob in unpinned) {
      currentTotal += blob.sizeBytes;
    }
    if (currentTotal <= maxBytes) return;

    for (final blob in unpinned) {
      if (currentTotal <= maxBytes) break;
      blobCache.remove(blob.id);
      await blobStorage.deleteBlob(blob.id);
      await database.setBlobDownloaded(blob.id, false);
      currentTotal -= blob.sizeBytes;
    }
  }

  Future<void> setBlobPinned(String blobId, bool pinned) async {
    await database.setBlobPinned(blobId, pinned);
  }

  Future<bool> isBlobPinned(String blobId) async {
    final blob = await database.getLocalBlob(blobId);
    return blob?.isPinned ?? false;
  }

  Future<bool> isBlobDownloaded(String blobId) async {
    final blob = await database.getLocalBlob(blobId);
    if (blob != null) {
      return blob.isDownloaded;
    }
    return await blobStorage.hasBlob(blobId);
  }

  Future<void> evictBlob(String blobId) async {
    blobCache.remove(blobId);
    await blobStorage.deleteBlob(blobId);
    await database.setBlobDownloaded(blobId, false);
    await database.setBlobPinned(blobId, false);
  }

  Future<void> recordAccess(String blobId) async {
    await database.updateBlobAccessTime(blobId, DateTime.now().toUtc());
  }
}
