import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../database/app_database.dart';
import 'blob_storage_service.dart';
import 'encryption_service.dart';
import 'media_cache_service.dart';
import 'vault_identity_service.dart';

enum SyncState { idle, syncing, error, unconfigured }

typedef RemoteChangesCallback = FutureOr<void> Function();

class SyncService extends ChangeNotifier {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final SecretKey secretKey;
  final BlobStorageService blobStorage;
  final VaultIdentityService _vaultIdentityService = VaultIdentityService();

  String? _vaultId;
  SyncState _state = SyncState.unconfigured;
  String? _errorMessage;
  DateTime? _lastSyncedAt;
  Timer? _periodicTimer;
  Timer? _debounceTimer;
  final RemoteChangesCallback? onRemoteChangesApplied;
  final http.Client _client;

  SyncService({
    required this.database,
    required this.encryptionService,
    required this.secretKey,
    required this.blobStorage,
    this.onRemoteChangesApplied,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  SyncState get state => _state;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isSyncing => _state == SyncState.syncing;

  Future<void> initialize() async {
    _vaultId = await _vaultIdentityService.deriveVaultId(secretKey);
    await blobStorage.initialize(vaultId: _vaultId!);
    final settings = await database.getSyncSettings();
    if (settings != null &&
        settings.isEnabled &&
        settings.serverUrl.isNotEmpty &&
        settings.serverToken.isNotEmpty) {
      _state = SyncState.idle;
      _lastSyncedAt = settings.lastSyncedAt;
      notifyListeners();
      _startPeriodicSync();
      unawaited(syncNow());
    } else {
      _state = SyncState.unconfigured;
      notifyListeners();
    }
  }

  void _startPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_state != SyncState.syncing) {
        unawaited(syncNow());
      }
    });
  }

  void stopPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  void scheduleSync() {
    if (_isDisposed) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1500), () {
      if (_state != SyncState.syncing) {
        unawaited(syncNow());
      }
    });
  }

  Future<void> configure({
    required String serverUrl,
    required String serverToken,
    required bool isEnabled,
    bool autoSync = true,
    bool periodic = true,
  }) async {
    var cleanUrl = serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanUrl.isNotEmpty &&
        !cleanUrl.startsWith('http://') &&
        !cleanUrl.startsWith('https://')) {
      cleanUrl = 'http://$cleanUrl';
    }
    final cleanToken = serverToken.trim().replaceFirst(
      RegExp(r'^Bearer\s+', caseSensitive: false),
      '',
    );

    final prevSettings = await database.getSyncSettings();
    final serverChanged =
        prevSettings == null ||
        prevSettings.serverUrl != cleanUrl ||
        prevSettings.serverToken != cleanToken;
    final justEnabled =
        isEnabled && (prevSettings == null || !prevSettings.isEnabled);
    final needsFullSync =
        serverChanged ||
        justEnabled ||
        (isEnabled && prevSettings.lastCursor == 0);

    await database.saveSyncSettings(
      SyncSettingsCompanion(
        id: const Value('default'),
        serverUrl: Value(cleanUrl),
        serverToken: Value(cleanToken),
        isEnabled: Value(isEnabled),
        lastCursor: serverChanged ? const Value(0) : const Value.absent(),
      ),
    );

    if (needsFullSync) {
      await database.markAllDirty();
    }

    if (isEnabled && cleanUrl.isNotEmpty && cleanToken.isNotEmpty) {
      _state = SyncState.idle;
      _errorMessage = null;
      notifyListeners();
      if (periodic) {
        _startPeriodicSync();
      }
      if (autoSync) {
        await syncNow();
      }
    } else {
      _periodicTimer?.cancel();
      _state = SyncState.unconfigured;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> updateStorageSettings({
    int? autoDownloadThresholdBytes,
    int? maxCacheBytes,
  }) async {
    final current = await database.getSyncSettings();
    if (current == null) {
      await database.saveSyncSettings(
        SyncSettingsCompanion(
          id: const Value('default'),
          autoDownloadThresholdBytes: autoDownloadThresholdBytes != null
              ? Value(autoDownloadThresholdBytes)
              : const Value.absent(),
          maxCacheBytes: maxCacheBytes != null
              ? Value(maxCacheBytes)
              : const Value.absent(),
        ),
      );
    } else {
      await database.saveSyncSettings(
        SyncSettingsCompanion(
          id: const Value('default'),
          autoDownloadThresholdBytes: autoDownloadThresholdBytes != null
              ? Value(autoDownloadThresholdBytes)
              : Value(current.autoDownloadThresholdBytes),
          maxCacheBytes: maxCacheBytes != null
              ? Value(maxCacheBytes)
              : Value(current.maxCacheBytes),
        ),
      );
    }
    if (maxCacheBytes != null && maxCacheBytes > 0) {
      await MediaCacheService(
        database: database,
        blobStorage: blobStorage,
      ).enforceCacheLimit(maxCacheBytes);
    }
    notifyListeners();
  }

  Future<bool> syncNow({bool force = false}) async {
    if (_vaultId == null) {
      _vaultId = await _vaultIdentityService.deriveVaultId(secretKey);
    }

    final settings = await database.getSyncSettings();
    if (settings == null ||
        !settings.isEnabled ||
        settings.serverUrl.isEmpty ||
        settings.serverToken.isEmpty) {
      _state = SyncState.unconfigured;
      notifyListeners();
      return false;
    }

    if (force || settings.lastCursor == 0) {
      await database.markAllDirty();
    }

    _state = SyncState.syncing;
    _errorMessage = null;
    notifyListeners();

    try {
      final clientNotes = await database.getDirtyNotes();
      var clientBlocks = await database.getDirtyBlocks();

      final dirtyBlockIds = {for (final b in clientBlocks) b.id};
      final missingBlocks = <EncryptedBlock>[];
      for (final n in clientNotes) {
        if (n.deleted) continue;
        final blocks = await database.getBlocksForNote(n.id);
        for (final b in blocks) {
          if (!dirtyBlockIds.contains(b.id)) {
            missingBlocks.add(b);
            dirtyBlockIds.add(b.id);
          }
        }
      }
      if (missingBlocks.isNotEmpty) {
        clientBlocks = [...clientBlocks, ...missingBlocks];
      }

      final notesToAck = {for (final n in clientNotes) n.id: n.updatedAt};
      final blocksToAck = {for (final b in clientBlocks) b.id: b.updatedAt};

      final notesPayload = clientNotes.map((n) {
        List<String> order = [];
        try {
          final decoded = jsonDecode(n.blockOrder) as List<dynamic>;
          order = decoded.map((e) => e.toString()).toList();
        } catch (_) {}

        return {
          'id': n.id,
          'vault_id': _vaultId,
          'folder': n.folder,
          'updated_at': n.updatedAt.microsecondsSinceEpoch,
          'created_at': n.createdAt.microsecondsSinceEpoch,
          'deleted': n.deleted,
          'nonce': base64Encode(n.nonce),
          'ciphertext': base64Encode(n.ciphertext),
          'mac': base64Encode(n.mac),
          'block_order': order,
          'block_order_updated_at':
              n.blockOrderUpdatedAt.microsecondsSinceEpoch,
          'trashed_at': n.trashedAt?.toUtc().microsecondsSinceEpoch,
        };
      }).toList();

      final blocksPayload = clientBlocks.map((b) {
        return {
          'id': b.id,
          'note_id': b.noteId,
          'vault_id': _vaultId,
          'updated_at': b.updatedAt.microsecondsSinceEpoch,
          'deleted': b.deleted,
          'nonce': base64Encode(b.nonce),
          'ciphertext': base64Encode(b.ciphertext),
          'mac': base64Encode(b.mac),
        };
      }).toList();

      final body = jsonEncode({
        'since': settings.lastCursor,
        'notes': notesPayload,
        'blocks': blocksPayload,
      });

      final url = Uri.parse(
        '${settings.serverUrl}/api/v1/vaults/$_vaultId/sync',
      );
      final response = await _client
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${settings.serverToken}',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }

      final resData = jsonDecode(response.body) as Map<String, dynamic>;
      final newCursor = resData['cursor'] as int? ?? settings.lastCursor;
      final remoteNotes = resData['notes'] as List<dynamic>? ?? [];
      final remoteBlocks = resData['blocks'] as List<dynamic>? ?? [];
      final serverReset = resData['reset'] as bool? ?? false;

      bool appliedRemoteChanges = false;

      for (final rBlock in remoteBlocks) {
        final bMap = rBlock as Map<String, dynamic>;
        final id = bMap['id'] as String;
        final noteId = bMap['note_id'] as String;
        final updatedAtMicros = bMap['updated_at'] as int;
        final remoteUpdatedAt = DateTime.fromMicrosecondsSinceEpoch(
          updatedAtMicros,
          isUtc: true,
        );
        final deleted = bMap['deleted'] as bool? ?? false;
        final nonce = base64Decode(bMap['nonce'] as String);
        final ciphertext = base64Decode(bMap['ciphertext'] as String);
        final mac = base64Decode(bMap['mac'] as String);

        final localBlock = await database.getBlockById(id);
        if (localBlock == null ||
            remoteUpdatedAt.isAfter(localBlock.updatedAt)) {
          await database.saveBlockEntry(
            EncryptedBlocksCompanion(
              id: Value(id),
              noteId: Value(noteId),
              updatedAt: Value(remoteUpdatedAt),
              deleted: Value(deleted),
              nonce: Value(Uint8List.fromList(nonce)),
              ciphertext: Value(Uint8List.fromList(ciphertext)),
              mac: Value(Uint8List.fromList(mac)),
              isDirty: const Value(false),
            ),
          );
          appliedRemoteChanges = true;
        }
      }

      for (final rNote in remoteNotes) {
        final nMap = rNote as Map<String, dynamic>;
        final id = nMap['id'] as String;
        final folder = nMap['folder'] as String;
        final updatedAtMicros = nMap['updated_at'] as int;
        final createdAtMicros = nMap['created_at'] as int;
        final remoteUpdatedAt = DateTime.fromMicrosecondsSinceEpoch(
          updatedAtMicros,
          isUtc: true,
        );
        final remoteCreatedAt = DateTime.fromMicrosecondsSinceEpoch(
          createdAtMicros,
          isUtc: true,
        );
        final deleted = nMap['deleted'] as bool? ?? false;
        final nonce = base64Decode(nMap['nonce'] as String);
        final ciphertext = base64Decode(nMap['ciphertext'] as String);
        final mac = base64Decode(nMap['mac'] as String);
        final blockOrderRaw = nMap['block_order'] as List<dynamic>? ?? [];
        final blockOrder = blockOrderRaw.map((e) => e.toString()).toList();
        final blockOrderUpdatedMicros =
            nMap['block_order_updated_at'] as int? ?? 0;
        final remoteBlockOrderUpdatedAt = DateTime.fromMicrosecondsSinceEpoch(
          blockOrderUpdatedMicros,
          isUtc: true,
        );
        final trashedAtMicros = nMap['trashed_at'] as int?;
        final remoteTrashedAt = trashedAtMicros == null
            ? null
            : DateTime.fromMicrosecondsSinceEpoch(trashedAtMicros, isUtc: true);

        final localNote = await database.getNoteById(id);
        if (localNote == null) {
          await database.saveNoteEntry(
            EncryptedNotesCompanion(
              id: Value(id),
              folder: Value(folder),
              createdAt: Value(remoteCreatedAt),
              updatedAt: Value(remoteUpdatedAt),
              version: const Value(1),
              deleted: Value(deleted),
              nonce: Value(Uint8List.fromList(nonce)),
              ciphertext: Value(Uint8List.fromList(ciphertext)),
              mac: Value(Uint8List.fromList(mac)),
              blockOrder: Value(jsonEncode(blockOrder)),
              blockOrderUpdatedAt: Value(remoteBlockOrderUpdatedAt),
              trashedAt: Value(remoteTrashedAt),
              isDirty: const Value(false),
            ),
          );
          appliedRemoteChanges = true;
        } else {
          final noteMetaNewer = remoteUpdatedAt.isAfter(localNote.updatedAt);
          final orderNewer = remoteBlockOrderUpdatedAt.isAfter(
            localNote.blockOrderUpdatedAt,
          );

          if (noteMetaNewer || orderNewer) {
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(id),
                folder: Value(noteMetaNewer ? folder : localNote.folder),
                createdAt: Value(localNote.createdAt),
                updatedAt: Value(
                  noteMetaNewer ? remoteUpdatedAt : localNote.updatedAt,
                ),
                version: const Value(1),
                deleted: Value(noteMetaNewer ? deleted : localNote.deleted),
                nonce: Value(
                  noteMetaNewer ? Uint8List.fromList(nonce) : localNote.nonce,
                ),
                ciphertext: Value(
                  noteMetaNewer
                      ? Uint8List.fromList(ciphertext)
                      : localNote.ciphertext,
                ),
                mac: Value(
                  noteMetaNewer ? Uint8List.fromList(mac) : localNote.mac,
                ),
                blockOrder: Value(
                  orderNewer ? jsonEncode(blockOrder) : localNote.blockOrder,
                ),
                blockOrderUpdatedAt: Value(
                  orderNewer
                      ? remoteBlockOrderUpdatedAt
                      : localNote.blockOrderUpdatedAt,
                ),
                trashedAt: Value(
                  noteMetaNewer ? remoteTrashedAt : localNote.trashedAt,
                ),
                isDirty: const Value(false),
              ),
            );
            appliedRemoteChanges = true;
          }
        }
      }

      await database.markNotesCleanIfMatching(notesToAck);
      await database.markBlocksCleanIfMatching(blocksToAck);

      await _syncBlobs(settings);

      final now = DateTime.now().toUtc();
      await database.saveSyncSettings(
        SyncSettingsCompanion(
          id: const Value('default'),
          lastCursor: Value(newCursor),
          lastSyncedAt: Value(now),
        ),
      );

      _lastSyncedAt = now;
      _state = SyncState.idle;
      _errorMessage = null;
      notifyListeners();

      if (appliedRemoteChanges && onRemoteChangesApplied != null) {
        await onRemoteChangesApplied!();
      }

      if (serverReset ||
          (settings.lastCursor > 0 && newCursor < settings.lastCursor)) {
        await database.markAllDirty();
        unawaited(syncNow());
      }

      return true;
    } catch (e) {
      _state = SyncState.error;
      _errorMessage = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      notifyListeners();
      return false;
    }
  }

  Future<void> _syncBlobs(SyncSetting settings) async {
    final pending = await database.getPendingUploadBlobs();
    for (final b in pending) {
      final encryptedBytes = await blobStorage.readEncryptedBlobBytes(b.id);
      if (encryptedBytes == null) continue;

      final url = Uri.parse(
        '${settings.serverUrl}/api/v1/vaults/$_vaultId/blobs/${b.id}',
      );
      final res = await _client
          .put(
            url,
            headers: {
              'Authorization': 'Bearer ${settings.serverToken}',
              'Content-Type': 'application/octet-stream',
            },
            body: encryptedBytes,
          )
          .timeout(const Duration(seconds: 60));

      if (res.statusCode == 200 || res.statusCode == 201) {
        await database.markBlobUploaded(b.id);
      }
    }

    final localBlocks = await database.getAllBlockEntries();
    for (final b in localBlocks) {
      if (b.deleted) continue;
      try {
        final box = SecretBox(b.ciphertext, nonce: b.nonce, mac: Mac(b.mac));
        final jsonStr = await encryptionService.decrypt(
          secretBox: box,
          key: secretKey,
        );
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        if (map['type'] == 'attachment' && map['attachment'] != null) {
          final att = map['attachment'] as Map<String, dynamic>;
          final blobId = att['blobId'] as String?;
          final sizeBytes = att['sizeBytes'] as int?;
          final mimeType = att['mimeType'] as String?;
          if (blobId != null && blobId.isNotEmpty) {
            await _processDiscoveredBlob(blobId, sizeBytes, mimeType, settings);
          }
        }
      } catch (_) {}
    }

    final localNotes = await database.getAllNotes();
    for (final n in localNotes) {
      if (n.deleted) continue;
      try {
        final box = SecretBox(n.ciphertext, nonce: n.nonce, mac: Mac(n.mac));
        final jsonStr = await encryptionService.decrypt(
          secretBox: box,
          key: secretKey,
        );
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        final imageBlobId = map['imageBlobId'] as String?;
        if (imageBlobId != null && imageBlobId.isNotEmpty) {
          await _processDiscoveredBlob(imageBlobId, null, null, settings);
        }
      } catch (_) {}
    }

    if (settings.maxCacheBytes > 0) {
      await MediaCacheService(
        database: database,
        blobStorage: blobStorage,
      ).enforceCacheLimit(settings.maxCacheBytes);
    }
  }

  Future<void> _processDiscoveredBlob(
    String blobId,
    int? sizeBytes,
    String? mimeType,
    SyncSetting settings,
  ) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) {
      final local = await database.getLocalBlob(blobId);
      if (local == null) {
        final size = await blobStorage.getBlobSize(blobId) ?? sizeBytes ?? 0;
        await database.saveLocalBlob(
          LocalBlobsCompanion(
            id: Value(blobId),
            sizeBytes: Value(size),
            mimeType: Value(mimeType),
            createdAt: Value(DateTime.now().toUtc()),
            isUploaded: const Value(true),
            isDownloaded: const Value(true),
          ),
        );
      }
      return;
    }

    final threshold = settings.autoDownloadThresholdBytes;
    final shouldAutoDownload =
        threshold == -1 || (sizeBytes != null && sizeBytes <= threshold);

    if (shouldAutoDownload) {
      await _ensureBlobDownloaded(blobId, settings, mimeType: mimeType);
    } else {
      final existing = await database.getLocalBlob(blobId);
      if (existing == null) {
        await database.saveLocalBlob(
          LocalBlobsCompanion(
            id: Value(blobId),
            sizeBytes: Value(sizeBytes ?? 0),
            mimeType: Value(mimeType),
            createdAt: Value(DateTime.now().toUtc()),
            isUploaded: const Value(true),
            isDownloaded: const Value(false),
          ),
        );
      }
    }
  }

  Future<void> _ensureBlobDownloaded(
    String blobId,
    SyncSetting settings, {
    String? mimeType,
  }) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) return;

    final url = Uri.parse(
      '${settings.serverUrl}/api/v1/vaults/$_vaultId/blobs/$blobId',
    );
    final res = await _client
        .get(url, headers: {'Authorization': 'Bearer ${settings.serverToken}'})
        .timeout(const Duration(seconds: 60));

    if (res.statusCode == 200) {
      await blobStorage.writeEncryptedBlobBytes(blobId, res.bodyBytes);
      final now = DateTime.now().toUtc();
      await database.saveLocalBlob(
        LocalBlobsCompanion(
          id: Value(blobId),
          sizeBytes: Value(res.bodyBytes.length),
          mimeType: Value(mimeType),
          createdAt: Value(now),
          lastAccessedAt: Value(now),
          isUploaded: const Value(true),
          isDownloaded: const Value(true),
        ),
      );
    }
  }

  Future<Uint8List> downloadBlobOnDemand(String blobId) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) {
      final bytes = await blobStorage.readEncryptedBlobBytes(blobId);
      if (bytes != null) {
        final now = DateTime.now().toUtc();
        await database.updateBlobAccessTime(blobId, now);
        return bytes;
      }
    }

    if (_vaultId == null) {
      _vaultId = await _vaultIdentityService.deriveVaultId(secretKey);
    }
    final settings = await database.getSyncSettings();
    if (settings == null || !settings.isEnabled || settings.serverUrl.isEmpty) {
      throw Exception('Sync is not configured');
    }

    final url = Uri.parse(
      '${settings.serverUrl}/api/v1/vaults/$_vaultId/blobs/$blobId',
    );
    final res = await _client
        .get(url, headers: {'Authorization': 'Bearer ${settings.serverToken}'})
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }

    await blobStorage.writeEncryptedBlobBytes(blobId, res.bodyBytes);
    final now = DateTime.now().toUtc();
    await database.saveLocalBlob(
      LocalBlobsCompanion(
        id: Value(blobId),
        sizeBytes: Value(res.bodyBytes.length),
        createdAt: Value(now),
        lastAccessedAt: Value(now),
        isUploaded: const Value(true),
        isDownloaded: const Value(true),
      ),
    );

    if (settings.maxCacheBytes > 0) {
      await MediaCacheService(
        database: database,
        blobStorage: blobStorage,
      ).enforceCacheLimit(settings.maxCacheBytes);
    }

    return res.bodyBytes;
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _periodicTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }
}
