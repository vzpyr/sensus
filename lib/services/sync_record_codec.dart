import 'dart:typed_data';

import 'encryption_service.dart';
import 'vault_identity_service.dart';

class DecryptedSyncSettings {
  static const int defaultAutoDownloadThresholdBytes = 10 * 1024 * 1024;
  static const int defaultMaxCacheBytes = 1024 * 1024 * 1024;

  final String serverUrl;
  final String serverToken;
  final String lastCursor;
  final bool isEnabled;
  final DateTime? lastSyncedAt;
  final int autoDownloadThresholdBytes;
  final int maxCacheBytes;

  const DecryptedSyncSettings({
    this.serverUrl = '',
    this.serverToken = '',
    this.lastCursor = '',
    this.isEnabled = false,
    this.lastSyncedAt,
    this.autoDownloadThresholdBytes = defaultAutoDownloadThresholdBytes,
    this.maxCacheBytes = defaultMaxCacheBytes,
  });

  DecryptedSyncSettings copyWith({
    String? serverUrl,
    String? serverToken,
    String? lastCursor,
    bool? isEnabled,
    DateTime? lastSyncedAt,
    int? autoDownloadThresholdBytes,
    int? maxCacheBytes,
  }) {
    return DecryptedSyncSettings(
      serverUrl: serverUrl ?? this.serverUrl,
      serverToken: serverToken ?? this.serverToken,
      lastCursor: lastCursor ?? this.lastCursor,
      isEnabled: isEnabled ?? this.isEnabled,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      autoDownloadThresholdBytes:
          autoDownloadThresholdBytes ?? this.autoDownloadThresholdBytes,
      maxCacheBytes: maxCacheBytes ?? this.maxCacheBytes,
    );
  }

  Map<String, dynamic> toJson() => {
    'u': serverUrl,
    't': serverToken,
    'c': lastCursor,
    'e': isEnabled,
    'ls': lastSyncedAt?.toUtc().microsecondsSinceEpoch,
    'ad': autoDownloadThresholdBytes,
    'mc': maxCacheBytes,
  };

  factory DecryptedSyncSettings.fromJson(Map<String, dynamic> json) {
    final lsMicros = json['ls'] as int?;
    return DecryptedSyncSettings(
      serverUrl: json['u'] as String? ?? '',
      serverToken: json['t'] as String? ?? '',
      lastCursor: json['c'] as String? ?? '',
      isEnabled: json['e'] as bool? ?? false,
      lastSyncedAt: lsMicros == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(lsMicros, isUtc: true),
      autoDownloadThresholdBytes:
          json['ad'] as int? ?? defaultAutoDownloadThresholdBytes,
      maxCacheBytes: json['mc'] as int? ?? defaultMaxCacheBytes,
    );
  }
}

sealed class SyncRecordPayload {
  const SyncRecordPayload();
}

class NoteRecordPayload extends SyncRecordPayload {
  final String id;
  final String folder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;
  final DateTime? trashedAt;
  final int version;
  final String title;
  final bool isPinned;
  final List<String> labels;
  final int? colorValue;
  final String? imageBlobId;

  const NoteRecordPayload({
    required this.id,
    required this.folder,
    required this.createdAt,
    required this.updatedAt,
    required this.deleted,
    required this.trashedAt,
    required this.version,
    required this.title,
    required this.isPinned,
    required this.labels,
    required this.colorValue,
    required this.imageBlobId,
  });

  Map<String, dynamic> toJson() => {
    'k': 'n',
    'id': id,
    'f': folder,
    'ca': createdAt.toUtc().microsecondsSinceEpoch,
    'ua': updatedAt.toUtc().microsecondsSinceEpoch,
    'd': deleted,
    'ta': trashedAt?.toUtc().microsecondsSinceEpoch,
    'v': version,
    't': title,
    'p': isPinned,
    'l': labels,
    'c': colorValue,
    'ib': imageBlobId,
  };

  factory NoteRecordPayload.fromJson(Map<String, dynamic> json) {
    final caMicros = json['ca'] as int? ?? 0;
    final uaMicros = json['ua'] as int? ?? 0;
    final taMicros = json['ta'] as int?;
    final labelsRaw = json['l'] as List<dynamic>?;
    return NoteRecordPayload(
      id: json['id'] as String? ?? '',
      folder: json['f'] as String? ?? 'notes',
      createdAt: DateTime.fromMicrosecondsSinceEpoch(caMicros, isUtc: true),
      updatedAt: DateTime.fromMicrosecondsSinceEpoch(uaMicros, isUtc: true),
      deleted: json['d'] as bool? ?? false,
      trashedAt: taMicros == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(taMicros, isUtc: true),
      version: json['v'] as int? ?? 1,
      title: json['t'] as String? ?? '',
      isPinned: json['p'] as bool? ?? false,
      labels: labelsRaw != null
          ? labelsRaw.map((e) => e.toString()).toList()
          : const <String>[],
      colorValue: json['c'] as int?,
      imageBlobId: json['ib'] as String?,
    );
  }
}

class OrderRecordPayload extends SyncRecordPayload {
  final String noteId;
  final List<String> blockOrder;
  final DateTime updatedAt;
  final bool deleted;

  const OrderRecordPayload({
    required this.noteId,
    required this.blockOrder,
    required this.updatedAt,
    required this.deleted,
  });

  Map<String, dynamic> toJson() => {
    'k': 'o',
    'nid': noteId,
    'bo': blockOrder,
    'ua': updatedAt.toUtc().microsecondsSinceEpoch,
    'd': deleted,
  };

  factory OrderRecordPayload.fromJson(Map<String, dynamic> json) {
    final uaMicros = json['ua'] as int? ?? 0;
    final boRaw = json['bo'] as List<dynamic>? ?? const [];
    return OrderRecordPayload(
      noteId: json['nid'] as String? ?? '',
      blockOrder: boRaw.map((e) => e.toString()).toList(),
      updatedAt: DateTime.fromMicrosecondsSinceEpoch(uaMicros, isUtc: true),
      deleted: json['d'] as bool? ?? false,
    );
  }
}

class BlockRecordPayload extends SyncRecordPayload {
  final String id;
  final String noteId;
  final DateTime updatedAt;
  final bool deleted;
  final Map<String, dynamic>? blockJson;

  const BlockRecordPayload({
    required this.id,
    required this.noteId,
    required this.updatedAt,
    required this.deleted,
    required this.blockJson,
  });

  Map<String, dynamic> toJson() => {
    'k': 'b',
    'id': id,
    'nid': noteId,
    'ua': updatedAt.toUtc().microsecondsSinceEpoch,
    'd': deleted,
    'blk': blockJson,
  };

  factory BlockRecordPayload.fromJson(Map<String, dynamic> json) {
    final uaMicros = json['ua'] as int? ?? 0;
    final blk = json['blk'];
    return BlockRecordPayload(
      id: json['id'] as String? ?? '',
      noteId: json['nid'] as String? ?? '',
      updatedAt: DateTime.fromMicrosecondsSinceEpoch(uaMicros, isUtc: true),
      deleted: json['d'] as bool? ?? false,
      blockJson: blk is Map<String, dynamic> ? blk : null,
    );
  }
}

class SyncRecordCodec {
  final EncryptionService encryptionService;
  final VaultKeyBundle keyBundle;

  const SyncRecordCodec({
    required this.encryptionService,
    required this.keyBundle,
  });

  Future<Uint8List> sealSyncSettings(DecryptedSyncSettings settings) {
    return encryptionService.sealRecord(
      data: settings.toJson(),
      key: keyBundle.localKey,
      aad: keyBundle.localRecordAad('sync_settings', 'default'),
    );
  }

  Future<DecryptedSyncSettings> openSyncSettings(Uint8List payload) async {
    final map = await encryptionService.openRecord(
      payload: payload,
      key: keyBundle.localKey,
      aad: keyBundle.localRecordAad('sync_settings', 'default'),
    );
    return DecryptedSyncSettings.fromJson(map);
  }

  Future<Uint8List> sealNoteRecord({
    required String recordId,
    required NoteRecordPayload note,
  }) {
    return encryptionService.sealRecord(
      data: note.toJson(),
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(recordId),
    );
  }

  Future<Uint8List> sealOrderRecord({
    required String orderRecordId,
    required OrderRecordPayload order,
  }) {
    return encryptionService.sealRecord(
      data: order.toJson(),
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(orderRecordId),
    );
  }

  Future<Uint8List> sealBlockRecord({
    required String recordId,
    required BlockRecordPayload block,
  }) {
    return encryptionService.sealRecord(
      data: block.toJson(),
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(recordId),
    );
  }

  Future<NoteRecordPayload> openNoteRecord({
    required String recordId,
    required Uint8List payload,
  }) async {
    final map = await encryptionService.openRecord(
      payload: payload,
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(recordId),
    );
    return NoteRecordPayload.fromJson(map);
  }

  Future<OrderRecordPayload> openOrderRecord({
    required String orderRecordId,
    required Uint8List payload,
  }) async {
    final map = await encryptionService.openRecord(
      payload: payload,
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(orderRecordId),
    );
    return OrderRecordPayload.fromJson(map);
  }

  Future<BlockRecordPayload> openBlockRecord({
    required String recordId,
    required Uint8List payload,
  }) async {
    final map = await encryptionService.openRecord(
      payload: payload,
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(recordId),
    );
    return BlockRecordPayload.fromJson(map);
  }

  Future<SyncRecordPayload> openAnySyncRecord({
    required String recordId,
    required Uint8List payload,
  }) async {
    final map = await encryptionService.openRecord(
      payload: payload,
      key: keyBundle.recordKey,
      aad: keyBundle.syncRecordAad(recordId),
    );
    final kind = map['k'] as String?;
    return switch (kind) {
      'n' => NoteRecordPayload.fromJson(map),
      'o' => OrderRecordPayload.fromJson(map),
      'b' => BlockRecordPayload.fromJson(map),
      _ => throw FormatException('Unknown sync record kind: $kind'),
    };
  }
}
