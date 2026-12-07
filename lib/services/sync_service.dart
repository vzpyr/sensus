import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../database/app_database.dart';
import 'blob_storage_service.dart';
import 'chunked_blob_cipher.dart';
import 'encryption_service.dart';
import 'media_cache_service.dart';
import 'sync_record_codec.dart';
import 'vault_identity_service.dart';

enum SyncState { idle, syncing, error, unconfigured }

typedef RemoteChangesCallback = FutureOr<void> Function();

class SyncService extends ChangeNotifier {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final VaultKeyBundle keyBundle;
  final BlobStorageService blobStorage;
  final RemoteChangesCallback? onRemoteChangesApplied;
  final http.Client _client;

  late final SyncRecordCodec _codec;
  late final MediaCacheService _mediaCache;

  SyncState _state = SyncState.unconfigured;
  String? _errorMessage;
  DateTime? _lastSyncedAt;
  Timer? _periodicTimer;
  Timer? _debounceTimer;
  Future<bool>? _inFlightSync;
  bool _isDisposed = false;

  SyncService({
    required this.database,
    required this.encryptionService,
    required this.keyBundle,
    required this.blobStorage,
    this.onRemoteChangesApplied,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client() {
    _codec = SyncRecordCodec(
      encryptionService: encryptionService,
      keyBundle: keyBundle,
    );
    _mediaCache = MediaCacheService(
      database: database,
      blobStorage: blobStorage,
      encryptionService: encryptionService,
      keyBundle: keyBundle,
    );
  }

  SyncState get state => _state;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isSyncing => _state == SyncState.syncing;

  Future<DecryptedSyncSettings> loadSettings() async {
    final payload = await database.getSyncSettingsPayload();
    if (payload == null || payload.isEmpty) {
      return const DecryptedSyncSettings();
    }
    try {
      return await _codec.openSyncSettings(payload);
    } catch (_) {
      return const DecryptedSyncSettings();
    }
  }

  Future<void> _saveSettings(DecryptedSyncSettings settings) async {
    final payload = await _codec.sealSyncSettings(settings);
    await database.saveSyncSettingsPayload(payload);
  }

  Future<void> initialize({
    bool startPeriodic = true,
    bool syncImmediately = true,
  }) async {
    await blobStorage.initialize(vaultId: keyBundle.vaultId);
    final settings = await loadSettings();
    if (settings.isEnabled &&
        settings.serverUrl.isNotEmpty &&
        settings.serverToken.isNotEmpty) {
      _state = SyncState.idle;
      _lastSyncedAt = settings.lastSyncedAt;
      notifyListeners();
      if (startPeriodic) {
        _startPeriodicSync();
      }
      if (syncImmediately) {
        unawaited(syncNow());
      }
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

    final prevSettings = await loadSettings();
    final serverChanged =
        prevSettings.serverUrl != cleanUrl ||
        prevSettings.serverToken != cleanToken;
    final justEnabled = isEnabled && !prevSettings.isEnabled;
    final needsFullSync =
        serverChanged ||
        justEnabled ||
        (isEnabled && prevSettings.lastCursor.isEmpty);

    await _saveSettings(
      prevSettings.copyWith(
        serverUrl: cleanUrl,
        serverToken: cleanToken,
        isEnabled: isEnabled,
        lastCursor: serverChanged ? '' : prevSettings.lastCursor,
      ),
    );

    if (needsFullSync) {
      await database.markAllDirty(clearEtags: serverChanged);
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
    final current = await loadSettings();
    await _saveSettings(
      current.copyWith(
        autoDownloadThresholdBytes: autoDownloadThresholdBytes,
        maxCacheBytes: maxCacheBytes,
      ),
    );
    if (maxCacheBytes != null && maxCacheBytes > 0) {
      await _mediaCache.enforceCacheLimit(maxCacheBytes);
    }
    notifyListeners();
  }

  Future<bool> syncNow({bool force = false}) async {
    final existing = _inFlightSync;
    if (existing != null) {
      final result = await existing;
      if (!force) return result;
    }

    final future = _runSync(force: force);
    _inFlightSync = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightSync, future)) {
        _inFlightSync = null;
      }
    }
  }

  Future<bool> _runSync({required bool force}) async {
    final settings = await loadSettings();
    if (!settings.isEnabled ||
        settings.serverUrl.isEmpty ||
        settings.serverToken.isEmpty) {
      _state = SyncState.unconfigured;
      notifyListeners();
      return false;
    }

    _state = SyncState.syncing;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _performSyncPass(force: force, pass: 0);
    } catch (e) {
      _state = SyncState.error;
      _errorMessage = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> _performSyncPass({
    required bool force,
    required int pass,
  }) async {
    final settings = await loadSettings();
    if (!settings.isEnabled ||
        settings.serverUrl.isEmpty ||
        settings.serverToken.isEmpty) {
      _state = SyncState.unconfigured;
      notifyListeners();
      return false;
    }

    if (force || settings.lastCursor.isEmpty) {
      await database.markAllDirty();
    }

    final dirtyNotes = await database.getDirtyNoteEntries();
    final dirtyBlocks = await database.getDirtyBlockEntries();

    final recordsPayload = <Map<String, dynamic>>[];
    final pushedNoteNonces = <String, Uint8List>{};
    final pushedOrderNonces = <String, Uint8List>{};
    final pushedBlockNonces = <String, Uint8List>{};
    final pushedIds = <String>{};

    for (final n in dirtyNotes) {
      if (n.isDirty && n.payload.isNotEmpty && pushedIds.add(n.id)) {
        pushedNoteNonces[n.id] = EncryptionService.extractRecordNonce(
          n.payload,
        );
        recordsPayload.add({
          'id': n.id,
          'base_etag': n.remoteEtag,
          'payload': base64Encode(n.payload),
        });
      }
      if (n.orderIsDirty &&
          n.orderPayload.isNotEmpty &&
          pushedIds.add(n.orderId)) {
        pushedOrderNonces[n.orderId] = EncryptionService.extractRecordNonce(
          n.orderPayload,
        );
        recordsPayload.add({
          'id': n.orderId,
          'base_etag': n.orderRemoteEtag,
          'payload': base64Encode(n.orderPayload),
        });
      }
    }

    for (final b in dirtyBlocks) {
      if (b.payload.isNotEmpty && pushedIds.add(b.id)) {
        pushedBlockNonces[b.id] = EncryptionService.extractRecordNonce(
          b.payload,
        );
        recordsPayload.add({
          'id': b.id,
          'base_etag': b.remoteEtag,
          'payload': base64Encode(b.payload),
        });
      }
    }

    final body = jsonEncode({
      'since': force ? '' : settings.lastCursor,
      'records': recordsPayload,
    });

    final url = Uri.parse(
      '${settings.serverUrl}/api/v1/vaults/${keyBundle.vaultId}/sync',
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
    final newCursor = resData['cursor'] as String? ?? settings.lastCursor;
    final serverReset = resData['reset'] as bool? ?? false;
    final ackedRaw = resData['acked'] as List<dynamic>? ?? const [];
    final remoteRecordsRaw = resData['records'] as List<dynamic>? ?? const [];

    final noteAcks = <String, ({Uint8List pushedNonce, String newEtag})>{};
    final orderAcks = <String, ({Uint8List pushedNonce, String newEtag})>{};
    final blockAcks = <String, ({Uint8List pushedNonce, String newEtag})>{};
    final ackedIds = <String>{};

    for (final rawAck in ackedRaw) {
      final ackMap = rawAck as Map<String, dynamic>;
      final id = ackMap['id'] as String;
      final etag = ackMap['etag'] as String;
      ackedIds.add(id);
      if (pushedNoteNonces.containsKey(id)) {
        noteAcks[id] = (pushedNonce: pushedNoteNonces[id]!, newEtag: etag);
      } else if (pushedOrderNonces.containsKey(id)) {
        orderAcks[id] = (pushedNonce: pushedOrderNonces[id]!, newEtag: etag);
      } else if (pushedBlockNonces.containsKey(id)) {
        blockAcks[id] = (pushedNonce: pushedBlockNonces[id]!, newEtag: etag);
      }
    }

    await database.applyAckedRecords(
      noteAcks: noteAcks,
      orderAcks: orderAcks,
      blockAcks: blockAcks,
    );

    final incomingNotes =
        <({String id, String etag, Uint8List raw, NoteRecordPayload data})>[];
    final incomingOrders =
        <({String id, String etag, Uint8List raw, OrderRecordPayload data})>[];
    final incomingBlocks =
        <({String id, String etag, Uint8List raw, BlockRecordPayload data})>[];

    for (final rawRecord in remoteRecordsRaw) {
      final rMap = rawRecord as Map<String, dynamic>;
      final id = rMap['id'] as String;
      final etag = rMap['etag'] as String? ?? '';
      final rawBytes = base64Decode(rMap['payload'] as String);
      try {
        final opened = await _codec.openAnySyncRecord(
          recordId: id,
          payload: rawBytes,
        );
        switch (opened) {
          case NoteRecordPayload():
            incomingNotes.add((
              id: id,
              etag: etag,
              raw: rawBytes,
              data: opened,
            ));
          case OrderRecordPayload():
            incomingOrders.add((
              id: id,
              etag: etag,
              raw: rawBytes,
              data: opened,
            ));
          case BlockRecordPayload():
            incomingBlocks.add((
              id: id,
              etag: etag,
              raw: rawBytes,
              data: opened,
            ));
        }
      } catch (error) {
        debugPrint('Skipping unreadable remote record $id: $error');
      }
    }

    var appliedRemoteChanges = false;
    var needsFollowupPush = false;

    for (final item in incomingBlocks) {
      final noteRefHash = await keyBundle.noteRefHash(item.data.noteId);
      final local = await database.getBlockByRecordId(item.id);
      if (local == null) {
        await database.saveBlockEntry(
          EncryptedBlocksCompanion(
            id: Value(item.id),
            noteIdHash: Value(noteRefHash),
            payload: Value(item.raw),
            isDirty: const Value(false),
            remoteEtag: Value(item.etag),
          ),
        );
        appliedRemoteChanges = true;
      } else {
        BlockRecordPayload? localOpened;
        try {
          localOpened = await _codec.openBlockRecord(
            recordId: local.id,
            payload: local.payload,
          );
        } catch (_) {}

        final decision = _resolveConflict(
          localUpdatedAt: localOpened?.updatedAt,
          remoteUpdatedAt: item.data.updatedAt,
          localDirty: local.isDirty,
          localCanonical: localOpened != null
              ? jsonEncode(localOpened.toJson())
              : '',
          remoteCanonical: jsonEncode(item.data.toJson()),
        );
        switch (decision) {
          case _MergeDecision.acceptRemote:
            await database.saveBlockEntry(
              EncryptedBlocksCompanion(
                id: Value(item.id),
                noteIdHash: Value(noteRefHash),
                payload: Value(item.raw),
                isDirty: const Value(false),
                remoteEtag: Value(item.etag),
              ),
            );
            appliedRemoteChanges = true;
          case _MergeDecision.keepLocalClean:
            await database.saveBlockEntry(
              EncryptedBlocksCompanion(
                id: Value(item.id),
                noteIdHash: Value(local.noteIdHash),
                payload: Value(local.payload),
                isDirty: const Value(false),
                remoteEtag: Value(item.etag),
              ),
            );
          case _MergeDecision.keepLocalAndPush:
            await database.saveBlockEntry(
              EncryptedBlocksCompanion(
                id: Value(item.id),
                noteIdHash: Value(local.noteIdHash),
                payload: Value(local.payload),
                remoteEtag: Value(item.etag),
                isDirty: const Value(true),
              ),
            );
            needsFollowupPush = true;
        }
      }
    }

    for (final item in incomingNotes) {
      final orderRecordId = await keyBundle.orderRecordId(item.data.id);
      final local = await database.getNoteByRecordId(item.id);
      if (local == null) {
        await database.saveNoteEntry(
          EncryptedNotesCompanion(
            id: Value(item.id),
            payload: Value(item.raw),
            isDirty: const Value(false),
            remoteEtag: Value(item.etag),
            orderId: Value(orderRecordId),
            orderPayload: Value(Uint8List(0)),
            orderIsDirty: const Value(false),
            orderRemoteEtag: const Value(''),
          ),
        );
        appliedRemoteChanges = true;
      } else {
        NoteRecordPayload? localOpened;
        if (local.payload.isNotEmpty) {
          try {
            localOpened = await _codec.openNoteRecord(
              recordId: local.id,
              payload: local.payload,
            );
          } catch (_) {}
        }

        final decision = _resolveConflict(
          localUpdatedAt: localOpened?.updatedAt,
          remoteUpdatedAt: item.data.updatedAt,
          localDirty: local.isDirty,
          localCanonical: localOpened != null
              ? jsonEncode(localOpened.toJson())
              : '',
          remoteCanonical: jsonEncode(item.data.toJson()),
        );
        switch (decision) {
          case _MergeDecision.acceptRemote:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(item.id),
                payload: Value(item.raw),
                isDirty: const Value(false),
                remoteEtag: Value(item.etag),
                orderId: Value(local.orderId),
                orderPayload: Value(local.orderPayload),
                orderIsDirty: Value(local.orderIsDirty),
                orderRemoteEtag: Value(local.orderRemoteEtag),
              ),
            );
            appliedRemoteChanges = true;
          case _MergeDecision.keepLocalClean:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(item.id),
                payload: Value(local.payload),
                isDirty: const Value(false),
                remoteEtag: Value(item.etag),
                orderId: Value(local.orderId),
                orderPayload: Value(local.orderPayload),
                orderIsDirty: Value(local.orderIsDirty),
                orderRemoteEtag: Value(local.orderRemoteEtag),
              ),
            );
          case _MergeDecision.keepLocalAndPush:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(item.id),
                payload: Value(local.payload),
                remoteEtag: Value(item.etag),
                isDirty: const Value(true),
                orderId: Value(local.orderId),
                orderPayload: Value(local.orderPayload),
                orderIsDirty: Value(local.orderIsDirty),
                orderRemoteEtag: Value(local.orderRemoteEtag),
              ),
            );
            needsFollowupPush = true;
        }
      }
    }

    for (final item in incomingOrders) {
      final noteRecordId = await keyBundle.noteRecordId(item.data.noteId);
      final local = await database.getNoteByOrderRecordId(item.id);
      if (local == null) {
        await database.saveNoteEntry(
          EncryptedNotesCompanion(
            id: Value(noteRecordId),
            payload: Value(Uint8List(0)),
            isDirty: const Value(false),
            remoteEtag: const Value(''),
            orderId: Value(item.id),
            orderPayload: Value(item.raw),
            orderIsDirty: const Value(false),
            orderRemoteEtag: Value(item.etag),
          ),
        );
        appliedRemoteChanges = true;
      } else {
        OrderRecordPayload? localOpened;
        if (local.orderPayload.isNotEmpty) {
          try {
            localOpened = await _codec.openOrderRecord(
              orderRecordId: local.orderId,
              payload: local.orderPayload,
            );
          } catch (_) {}
        }

        final decision = _resolveConflict(
          localUpdatedAt: localOpened?.updatedAt,
          remoteUpdatedAt: item.data.updatedAt,
          localDirty: local.orderIsDirty,
          localCanonical: localOpened != null
              ? jsonEncode(localOpened.toJson())
              : '',
          remoteCanonical: jsonEncode(item.data.toJson()),
        );
        switch (decision) {
          case _MergeDecision.acceptRemote:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(local.id),
                payload: Value(local.payload),
                isDirty: Value(local.isDirty),
                remoteEtag: Value(local.remoteEtag),
                orderId: Value(local.orderId),
                orderPayload: Value(item.raw),
                orderIsDirty: const Value(false),
                orderRemoteEtag: Value(item.etag),
              ),
            );
            appliedRemoteChanges = true;
          case _MergeDecision.keepLocalClean:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(local.id),
                payload: Value(local.payload),
                isDirty: Value(local.isDirty),
                remoteEtag: Value(local.remoteEtag),
                orderId: Value(local.orderId),
                orderPayload: Value(local.orderPayload),
                orderIsDirty: const Value(false),
                orderRemoteEtag: Value(item.etag),
              ),
            );
          case _MergeDecision.keepLocalAndPush:
            await database.saveNoteEntry(
              EncryptedNotesCompanion(
                id: Value(local.id),
                payload: Value(local.payload),
                isDirty: Value(local.isDirty),
                remoteEtag: Value(local.remoteEtag),
                orderId: Value(local.orderId),
                orderPayload: Value(local.orderPayload),
                orderRemoteEtag: Value(item.etag),
                orderIsDirty: const Value(true),
              ),
            );
            needsFollowupPush = true;
        }
      }
    }

    await _syncBlobs(settings);

    final now = DateTime.now().toUtc();
    await _saveSettings(
      settings.copyWith(lastCursor: newCursor, lastSyncedAt: now),
    );

    _lastSyncedAt = now;
    _state = SyncState.idle;
    _errorMessage = null;
    notifyListeners();

    if (appliedRemoteChanges && onRemoteChangesApplied != null) {
      await onRemoteChangesApplied!();
    }

    if (serverReset && pass < 2) {
      await database.markUnackedDirtyForReset(ackedIds);
      return await _performSyncPass(force: false, pass: pass + 1);
    }

    if (needsFollowupPush && pass < 2) {
      return await _performSyncPass(force: false, pass: pass + 1);
    }

    return true;
  }

  static _MergeDecision _resolveConflict({
    required DateTime? localUpdatedAt,
    required DateTime remoteUpdatedAt,
    required bool localDirty,
    required String localCanonical,
    required String remoteCanonical,
  }) {
    if (localUpdatedAt == null) {
      return _MergeDecision.acceptRemote;
    }
    if (remoteUpdatedAt.isAfter(localUpdatedAt)) {
      return _MergeDecision.acceptRemote;
    }
    if (localUpdatedAt.isAfter(remoteUpdatedAt)) {
      return localDirty
          ? _MergeDecision.keepLocalAndPush
          : _MergeDecision.keepLocalClean;
    }
    if (localCanonical == remoteCanonical) {
      return _MergeDecision.keepLocalClean;
    }
    if (!localDirty || remoteCanonical.compareTo(localCanonical) > 0) {
      return _MergeDecision.acceptRemote;
    }
    return _MergeDecision.keepLocalAndPush;
  }

  Future<void> _syncBlobs(DecryptedSyncSettings settings) async {
    final pending = await database.getPendingUploadBlobs();
    for (final b in pending) {
      final encryptedBytes = await blobStorage.readEncryptedBlobBytes(b.id);
      if (encryptedBytes == null) continue;

      final remoteBlobId = await keyBundle.remoteBlobId(b.id);
      final url = Uri.parse(
        '${settings.serverUrl}/api/v1/vaults/${keyBundle.vaultId}/blobs/$remoteBlobId',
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
      try {
        final opened = await _codec.openBlockRecord(
          recordId: b.id,
          payload: b.payload,
        );
        if (opened.deleted || opened.blockJson == null) continue;
        final map = opened.blockJson!;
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

    final localNotes = await database.getAllNoteEntries();
    for (final n in localNotes) {
      if (n.payload.isEmpty) continue;
      try {
        final opened = await _codec.openNoteRecord(
          recordId: n.id,
          payload: n.payload,
        );
        if (opened.deleted) continue;
        final imageBlobId = opened.imageBlobId;
        if (imageBlobId != null && imageBlobId.isNotEmpty) {
          await _processDiscoveredBlob(imageBlobId, null, null, settings);
        }
      } catch (_) {}
    }

    if (settings.maxCacheBytes > 0) {
      await _mediaCache.enforceCacheLimit(settings.maxCacheBytes);
    }
  }

  Future<void> _processDiscoveredBlob(
    String blobId,
    int? sizeBytes,
    String? mimeType,
    DecryptedSyncSettings settings,
  ) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) {
      final local = await database.getLocalBlob(blobId);
      if (local == null) {
        final size =
            await blobStorage.getBlobSize(blobId, key: keyBundle.blobKey) ??
            sizeBytes ??
            0;
        await _mediaCache.saveBlobMetadata(
          blobId: blobId,
          sizeBytes: size,
          mimeType: mimeType,
          createdAt: DateTime.now().toUtc(),
          isUploaded: true,
          isDownloaded: true,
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
        await _mediaCache.saveBlobMetadata(
          blobId: blobId,
          sizeBytes: sizeBytes ?? 0,
          mimeType: mimeType,
          createdAt: DateTime.now().toUtc(),
          isUploaded: true,
          isDownloaded: false,
        );
      }
    }
  }

  Future<void> _ensureBlobDownloaded(
    String blobId,
    DecryptedSyncSettings settings, {
    String? mimeType,
  }) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) return;

    final remoteBlobId = await keyBundle.remoteBlobId(blobId);
    final url = Uri.parse(
      '${settings.serverUrl}/api/v1/vaults/${keyBundle.vaultId}/blobs/$remoteBlobId',
    );
    final res = await _client
        .get(url, headers: {'Authorization': 'Bearer ${settings.serverToken}'})
        .timeout(const Duration(seconds: 60));

    if (res.statusCode == 200) {
      if (res.bodyBytes.length < ChunkedBlobHeader.headerSize) {
        return;
      }
      final header = await ChunkedBlobHeader.fromEncryptedBytes(
        res.bodyBytes.sublist(0, ChunkedBlobHeader.headerSize),
        key: keyBundle.blobKey,
      );
      await blobStorage.writeEncryptedBlobBytes(blobId, res.bodyBytes);
      final now = DateTime.now().toUtc();
      await _mediaCache.saveBlobMetadata(
        blobId: blobId,
        sizeBytes: header.plaintextLength,
        mimeType: mimeType,
        createdAt: now,
        lastAccessedAt: now,
        isUploaded: true,
        isDownloaded: true,
      );
    }
  }

  Future<Uint8List> downloadBlobOnDemand(String blobId) async {
    final hasLocal = await blobStorage.hasBlob(blobId);
    if (hasLocal) {
      final bytes = await blobStorage.readEncryptedBlobBytes(blobId);
      if (bytes != null) {
        await _mediaCache.recordAccess(blobId);
        return bytes;
      }
    }

    final settings = await loadSettings();
    if (!settings.isEnabled || settings.serverUrl.isEmpty) {
      throw Exception('Sync is not configured');
    }

    final remoteBlobId = await keyBundle.remoteBlobId(blobId);
    final url = Uri.parse(
      '${settings.serverUrl}/api/v1/vaults/${keyBundle.vaultId}/blobs/$remoteBlobId',
    );
    final res = await _client
        .get(url, headers: {'Authorization': 'Bearer ${settings.serverToken}'})
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }

    if (res.bodyBytes.length < ChunkedBlobHeader.headerSize) {
      throw const FormatException('Downloaded blob is too short');
    }
    final header = await ChunkedBlobHeader.fromEncryptedBytes(
      res.bodyBytes.sublist(0, ChunkedBlobHeader.headerSize),
      key: keyBundle.blobKey,
    );

    await blobStorage.writeEncryptedBlobBytes(blobId, res.bodyBytes);
    final now = DateTime.now().toUtc();
    await _mediaCache.saveBlobMetadata(
      blobId: blobId,
      sizeBytes: header.plaintextLength,
      createdAt: now,
      lastAccessedAt: now,
      isUploaded: true,
      isDownloaded: true,
    );

    if (settings.maxCacheBytes > 0) {
      await _mediaCache.enforceCacheLimit(settings.maxCacheBytes);
    }

    return res.bodyBytes;
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _periodicTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }
}

enum _MergeDecision { acceptRemote, keepLocalClean, keepLocalAndPush }
