import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'blob_cache_service.dart';
import 'blob_storage_service.dart';
import 'encryption_service.dart';
import 'vault_identity_service.dart';

class LocalBlobMetadata {
  final int sizeBytes;
  final String? mimeType;
  final DateTime createdAt;
  final DateTime? lastAccessedAt;

  const LocalBlobMetadata({
    required this.sizeBytes,
    required this.mimeType,
    required this.createdAt,
    this.lastAccessedAt,
  });

  Map<String, dynamic> toJson() => {
    's': sizeBytes,
    'm': mimeType,
    'ca': createdAt.toUtc().microsecondsSinceEpoch,
    'la': lastAccessedAt?.toUtc().microsecondsSinceEpoch,
  };

  factory LocalBlobMetadata.fromJson(Map<String, dynamic> json) {
    final caMicros = json['ca'] as int? ?? 0;
    final laMicros = json['la'] as int?;
    return LocalBlobMetadata(
      sizeBytes: json['s'] as int? ?? 0,
      mimeType: json['m'] as String?,
      createdAt: DateTime.fromMicrosecondsSinceEpoch(caMicros, isUtc: true),
      lastAccessedAt: laMicros == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(laMicros, isUtc: true),
    );
  }
}

class MediaCacheService {
  static const int _padBucket = 128;

  final AppDatabase database;
  final BlobStorageService blobStorage;
  final EncryptionService encryptionService;
  final VaultKeyBundle keyBundle;
  final BlobCacheService blobCache;

  MediaCacheService({
    required this.database,
    required this.blobStorage,
    required this.encryptionService,
    required this.keyBundle,
    BlobCacheService? blobCache,
  }) : blobCache = blobCache ?? BlobCacheService();

  Future<Uint8List> sealMetadata(String blobId, LocalBlobMetadata metadata) {
    return encryptionService.sealRecord(
      data: metadata.toJson(),
      key: keyBundle.localKey,
      aad: keyBundle.localRecordAad('local_blobs', blobId),
      padBucket: _padBucket,
    );
  }

  Future<LocalBlobMetadata?> openMetadata(LocalBlob row) async {
    try {
      final map = await encryptionService.openRecord(
        payload: row.payload,
        key: keyBundle.localKey,
        aad: keyBundle.localRecordAad('local_blobs', row.id),
      );
      return LocalBlobMetadata.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBlobMetadata({
    required String blobId,
    required int sizeBytes,
    String? mimeType,
    required DateTime createdAt,
    DateTime? lastAccessedAt,
    required bool isUploaded,
    required bool isDownloaded,
    bool isPinned = false,
  }) async {
    final payload = await sealMetadata(
      blobId,
      LocalBlobMetadata(
        sizeBytes: sizeBytes,
        mimeType: mimeType,
        createdAt: createdAt.toUtc(),
        lastAccessedAt: lastAccessedAt?.toUtc(),
      ),
    );
    await database.saveLocalBlob(
      LocalBlobsCompanion.insert(
        id: blobId,
        payload: payload,
        isUploaded: Value(isUploaded),
        isDownloaded: Value(isDownloaded),
        isPinned: Value(isPinned),
      ),
    );
  }

  Future<int> getCacheUsageBytes() async {
    final downloaded = await database.getDownloadedBlobs();
    final metas = await Future.wait(downloaded.map(openMetadata));
    var total = 0;
    for (final meta in metas) {
      if (meta != null) {
        total += meta.sizeBytes;
      }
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
    final metas = await Future.wait(unpinned.map(openMetadata));

    final entries = <({LocalBlob blob, LocalBlobMetadata meta})>[];
    var currentTotal = 0;
    for (int i = 0; i < unpinned.length; i++) {
      final meta = metas[i];
      if (meta == null) continue;
      entries.add((blob: unpinned[i], meta: meta));
      currentTotal += meta.sizeBytes;
    }
    if (currentTotal <= maxBytes) return;

    entries.sort((a, b) {
      final la = a.meta.lastAccessedAt;
      final lb = b.meta.lastAccessedAt;
      if (la == null && lb == null) return 0;
      if (la == null) return -1;
      if (lb == null) return 1;
      return la.compareTo(lb);
    });

    for (final entry in entries) {
      if (currentTotal <= maxBytes) break;
      blobCache.remove(entry.blob.id);
      await blobStorage.deleteBlob(entry.blob.id);
      await database.setBlobDownloaded(entry.blob.id, false);
      currentTotal -= entry.meta.sizeBytes;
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
    final existing = await database.getLocalBlob(blobId);
    if (existing == null) return;
    final meta = await openMetadata(existing);
    if (meta == null) return;
    final updatedPayload = await sealMetadata(
      blobId,
      LocalBlobMetadata(
        sizeBytes: meta.sizeBytes,
        mimeType: meta.mimeType,
        createdAt: meta.createdAt,
        lastAccessedAt: DateTime.now().toUtc(),
      ),
    );
    await database.updateBlobPayload(blobId, updatedPayload);
  }
}
