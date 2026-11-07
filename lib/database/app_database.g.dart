// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $VaultConfigsTable extends VaultConfigs
    with TableInfo<$VaultConfigsTable, VaultConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<Uint8List> salt = GeneratedColumn<Uint8List>(
    'salt',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _canaryNonceMeta = const VerificationMeta(
    'canaryNonce',
  );
  @override
  late final GeneratedColumn<Uint8List> canaryNonce =
      GeneratedColumn<Uint8List>(
        'canary_nonce',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _canaryCiphertextMeta = const VerificationMeta(
    'canaryCiphertext',
  );
  @override
  late final GeneratedColumn<Uint8List> canaryCiphertext =
      GeneratedColumn<Uint8List>(
        'canary_ciphertext',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _canaryMacMeta = const VerificationMeta(
    'canaryMac',
  );
  @override
  late final GeneratedColumn<Uint8List> canaryMac = GeneratedColumn<Uint8List>(
    'canary_mac',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    salt,
    canaryNonce,
    canaryCiphertext,
    canaryMac,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('salt')) {
      context.handle(
        _saltMeta,
        salt.isAcceptableOrUnknown(data['salt']!, _saltMeta),
      );
    } else if (isInserting) {
      context.missing(_saltMeta);
    }
    if (data.containsKey('canary_nonce')) {
      context.handle(
        _canaryNonceMeta,
        canaryNonce.isAcceptableOrUnknown(
          data['canary_nonce']!,
          _canaryNonceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canaryNonceMeta);
    }
    if (data.containsKey('canary_ciphertext')) {
      context.handle(
        _canaryCiphertextMeta,
        canaryCiphertext.isAcceptableOrUnknown(
          data['canary_ciphertext']!,
          _canaryCiphertextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canaryCiphertextMeta);
    }
    if (data.containsKey('canary_mac')) {
      context.handle(
        _canaryMacMeta,
        canaryMac.isAcceptableOrUnknown(data['canary_mac']!, _canaryMacMeta),
      );
    } else if (isInserting) {
      context.missing(_canaryMacMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      salt: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}salt'],
      )!,
      canaryNonce: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}canary_nonce'],
      )!,
      canaryCiphertext: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}canary_ciphertext'],
      )!,
      canaryMac: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}canary_mac'],
      )!,
    );
  }

  @override
  $VaultConfigsTable createAlias(String alias) {
    return $VaultConfigsTable(attachedDatabase, alias);
  }
}

class VaultConfig extends DataClass implements Insertable<VaultConfig> {
  final String id;
  final Uint8List salt;
  final Uint8List canaryNonce;
  final Uint8List canaryCiphertext;
  final Uint8List canaryMac;
  const VaultConfig({
    required this.id,
    required this.salt,
    required this.canaryNonce,
    required this.canaryCiphertext,
    required this.canaryMac,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['salt'] = Variable<Uint8List>(salt);
    map['canary_nonce'] = Variable<Uint8List>(canaryNonce);
    map['canary_ciphertext'] = Variable<Uint8List>(canaryCiphertext);
    map['canary_mac'] = Variable<Uint8List>(canaryMac);
    return map;
  }

  VaultConfigsCompanion toCompanion(bool nullToAbsent) {
    return VaultConfigsCompanion(
      id: Value(id),
      salt: Value(salt),
      canaryNonce: Value(canaryNonce),
      canaryCiphertext: Value(canaryCiphertext),
      canaryMac: Value(canaryMac),
    );
  }

  factory VaultConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultConfig(
      id: serializer.fromJson<String>(json['id']),
      salt: serializer.fromJson<Uint8List>(json['salt']),
      canaryNonce: serializer.fromJson<Uint8List>(json['canaryNonce']),
      canaryCiphertext: serializer.fromJson<Uint8List>(
        json['canaryCiphertext'],
      ),
      canaryMac: serializer.fromJson<Uint8List>(json['canaryMac']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'salt': serializer.toJson<Uint8List>(salt),
      'canaryNonce': serializer.toJson<Uint8List>(canaryNonce),
      'canaryCiphertext': serializer.toJson<Uint8List>(canaryCiphertext),
      'canaryMac': serializer.toJson<Uint8List>(canaryMac),
    };
  }

  VaultConfig copyWith({
    String? id,
    Uint8List? salt,
    Uint8List? canaryNonce,
    Uint8List? canaryCiphertext,
    Uint8List? canaryMac,
  }) => VaultConfig(
    id: id ?? this.id,
    salt: salt ?? this.salt,
    canaryNonce: canaryNonce ?? this.canaryNonce,
    canaryCiphertext: canaryCiphertext ?? this.canaryCiphertext,
    canaryMac: canaryMac ?? this.canaryMac,
  );
  VaultConfig copyWithCompanion(VaultConfigsCompanion data) {
    return VaultConfig(
      id: data.id.present ? data.id.value : this.id,
      salt: data.salt.present ? data.salt.value : this.salt,
      canaryNonce: data.canaryNonce.present
          ? data.canaryNonce.value
          : this.canaryNonce,
      canaryCiphertext: data.canaryCiphertext.present
          ? data.canaryCiphertext.value
          : this.canaryCiphertext,
      canaryMac: data.canaryMac.present ? data.canaryMac.value : this.canaryMac,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultConfig(')
          ..write('id: $id, ')
          ..write('salt: $salt, ')
          ..write('canaryNonce: $canaryNonce, ')
          ..write('canaryCiphertext: $canaryCiphertext, ')
          ..write('canaryMac: $canaryMac')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    $driftBlobEquality.hash(salt),
    $driftBlobEquality.hash(canaryNonce),
    $driftBlobEquality.hash(canaryCiphertext),
    $driftBlobEquality.hash(canaryMac),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultConfig &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.salt, this.salt) &&
          $driftBlobEquality.equals(other.canaryNonce, this.canaryNonce) &&
          $driftBlobEquality.equals(
            other.canaryCiphertext,
            this.canaryCiphertext,
          ) &&
          $driftBlobEquality.equals(other.canaryMac, this.canaryMac));
}

class VaultConfigsCompanion extends UpdateCompanion<VaultConfig> {
  final Value<String> id;
  final Value<Uint8List> salt;
  final Value<Uint8List> canaryNonce;
  final Value<Uint8List> canaryCiphertext;
  final Value<Uint8List> canaryMac;
  final Value<int> rowid;
  const VaultConfigsCompanion({
    this.id = const Value.absent(),
    this.salt = const Value.absent(),
    this.canaryNonce = const Value.absent(),
    this.canaryCiphertext = const Value.absent(),
    this.canaryMac = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultConfigsCompanion.insert({
    required String id,
    required Uint8List salt,
    required Uint8List canaryNonce,
    required Uint8List canaryCiphertext,
    required Uint8List canaryMac,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       salt = Value(salt),
       canaryNonce = Value(canaryNonce),
       canaryCiphertext = Value(canaryCiphertext),
       canaryMac = Value(canaryMac);
  static Insertable<VaultConfig> custom({
    Expression<String>? id,
    Expression<Uint8List>? salt,
    Expression<Uint8List>? canaryNonce,
    Expression<Uint8List>? canaryCiphertext,
    Expression<Uint8List>? canaryMac,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (salt != null) 'salt': salt,
      if (canaryNonce != null) 'canary_nonce': canaryNonce,
      if (canaryCiphertext != null) 'canary_ciphertext': canaryCiphertext,
      if (canaryMac != null) 'canary_mac': canaryMac,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultConfigsCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? salt,
    Value<Uint8List>? canaryNonce,
    Value<Uint8List>? canaryCiphertext,
    Value<Uint8List>? canaryMac,
    Value<int>? rowid,
  }) {
    return VaultConfigsCompanion(
      id: id ?? this.id,
      salt: salt ?? this.salt,
      canaryNonce: canaryNonce ?? this.canaryNonce,
      canaryCiphertext: canaryCiphertext ?? this.canaryCiphertext,
      canaryMac: canaryMac ?? this.canaryMac,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (salt.present) {
      map['salt'] = Variable<Uint8List>(salt.value);
    }
    if (canaryNonce.present) {
      map['canary_nonce'] = Variable<Uint8List>(canaryNonce.value);
    }
    if (canaryCiphertext.present) {
      map['canary_ciphertext'] = Variable<Uint8List>(canaryCiphertext.value);
    }
    if (canaryMac.present) {
      map['canary_mac'] = Variable<Uint8List>(canaryMac.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultConfigsCompanion(')
          ..write('id: $id, ')
          ..write('salt: $salt, ')
          ..write('canaryNonce: $canaryNonce, ')
          ..write('canaryCiphertext: $canaryCiphertext, ')
          ..write('canaryMac: $canaryMac, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EncryptedNotesTable extends EncryptedNotes
    with TableInfo<$EncryptedNotesTable, EncryptedNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EncryptedNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderMeta = const VerificationMeta('folder');
  @override
  late final GeneratedColumn<String> folder = GeneratedColumn<String>(
    'folder',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nonceMeta = const VerificationMeta('nonce');
  @override
  late final GeneratedColumn<Uint8List> nonce = GeneratedColumn<Uint8List>(
    'nonce',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ciphertextMeta = const VerificationMeta(
    'ciphertext',
  );
  @override
  late final GeneratedColumn<Uint8List> ciphertext = GeneratedColumn<Uint8List>(
    'ciphertext',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _macMeta = const VerificationMeta('mac');
  @override
  late final GeneratedColumn<Uint8List> mac = GeneratedColumn<Uint8List>(
    'mac',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blockOrderMeta = const VerificationMeta(
    'blockOrder',
  );
  @override
  late final GeneratedColumn<String> blockOrder = GeneratedColumn<String>(
    'block_order',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _blockOrderUpdatedAtMeta =
      const VerificationMeta('blockOrderUpdatedAt');
  @override
  late final GeneratedColumn<DateTime> blockOrderUpdatedAt =
      GeneratedColumn<DateTime>(
        'block_order_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _isDirtyMeta = const VerificationMeta(
    'isDirty',
  );
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
    'is_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _trashedAtMeta = const VerificationMeta(
    'trashedAt',
  );
  @override
  late final GeneratedColumn<DateTime> trashedAt = GeneratedColumn<DateTime>(
    'trashed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    folder,
    createdAt,
    updatedAt,
    version,
    deleted,
    nonce,
    ciphertext,
    mac,
    blockOrder,
    blockOrderUpdatedAt,
    isDirty,
    trashedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'encrypted_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<EncryptedNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('folder')) {
      context.handle(
        _folderMeta,
        folder.isAcceptableOrUnknown(data['folder']!, _folderMeta),
      );
    } else if (isInserting) {
      context.missing(_folderMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('nonce')) {
      context.handle(
        _nonceMeta,
        nonce.isAcceptableOrUnknown(data['nonce']!, _nonceMeta),
      );
    } else if (isInserting) {
      context.missing(_nonceMeta);
    }
    if (data.containsKey('ciphertext')) {
      context.handle(
        _ciphertextMeta,
        ciphertext.isAcceptableOrUnknown(data['ciphertext']!, _ciphertextMeta),
      );
    } else if (isInserting) {
      context.missing(_ciphertextMeta);
    }
    if (data.containsKey('mac')) {
      context.handle(
        _macMeta,
        mac.isAcceptableOrUnknown(data['mac']!, _macMeta),
      );
    } else if (isInserting) {
      context.missing(_macMeta);
    }
    if (data.containsKey('block_order')) {
      context.handle(
        _blockOrderMeta,
        blockOrder.isAcceptableOrUnknown(data['block_order']!, _blockOrderMeta),
      );
    }
    if (data.containsKey('block_order_updated_at')) {
      context.handle(
        _blockOrderUpdatedAtMeta,
        blockOrderUpdatedAt.isAcceptableOrUnknown(
          data['block_order_updated_at']!,
          _blockOrderUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('trashed_at')) {
      context.handle(
        _trashedAtMeta,
        trashedAt.isAcceptableOrUnknown(data['trashed_at']!, _trashedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EncryptedNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EncryptedNote(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      folder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      nonce: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}nonce'],
      )!,
      ciphertext: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}ciphertext'],
      )!,
      mac: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}mac'],
      )!,
      blockOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}block_order'],
      )!,
      blockOrderUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}block_order_updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      trashedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trashed_at'],
      ),
    );
  }

  @override
  $EncryptedNotesTable createAlias(String alias) {
    return $EncryptedNotesTable(attachedDatabase, alias);
  }
}

class EncryptedNote extends DataClass implements Insertable<EncryptedNote> {
  final String id;
  final String folder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;
  final bool deleted;
  final Uint8List nonce;
  final Uint8List ciphertext;
  final Uint8List mac;
  final String blockOrder;
  final DateTime blockOrderUpdatedAt;
  final bool isDirty;
  final DateTime? trashedAt;
  const EncryptedNote({
    required this.id,
    required this.folder,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
    required this.deleted,
    required this.nonce,
    required this.ciphertext,
    required this.mac,
    required this.blockOrder,
    required this.blockOrderUpdatedAt,
    required this.isDirty,
    this.trashedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['folder'] = Variable<String>(folder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['version'] = Variable<int>(version);
    map['deleted'] = Variable<bool>(deleted);
    map['nonce'] = Variable<Uint8List>(nonce);
    map['ciphertext'] = Variable<Uint8List>(ciphertext);
    map['mac'] = Variable<Uint8List>(mac);
    map['block_order'] = Variable<String>(blockOrder);
    map['block_order_updated_at'] = Variable<DateTime>(blockOrderUpdatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    if (!nullToAbsent || trashedAt != null) {
      map['trashed_at'] = Variable<DateTime>(trashedAt);
    }
    return map;
  }

  EncryptedNotesCompanion toCompanion(bool nullToAbsent) {
    return EncryptedNotesCompanion(
      id: Value(id),
      folder: Value(folder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(version),
      deleted: Value(deleted),
      nonce: Value(nonce),
      ciphertext: Value(ciphertext),
      mac: Value(mac),
      blockOrder: Value(blockOrder),
      blockOrderUpdatedAt: Value(blockOrderUpdatedAt),
      isDirty: Value(isDirty),
      trashedAt: trashedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(trashedAt),
    );
  }

  factory EncryptedNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EncryptedNote(
      id: serializer.fromJson<String>(json['id']),
      folder: serializer.fromJson<String>(json['folder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      version: serializer.fromJson<int>(json['version']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      nonce: serializer.fromJson<Uint8List>(json['nonce']),
      ciphertext: serializer.fromJson<Uint8List>(json['ciphertext']),
      mac: serializer.fromJson<Uint8List>(json['mac']),
      blockOrder: serializer.fromJson<String>(json['blockOrder']),
      blockOrderUpdatedAt: serializer.fromJson<DateTime>(
        json['blockOrderUpdatedAt'],
      ),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      trashedAt: serializer.fromJson<DateTime?>(json['trashedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'folder': serializer.toJson<String>(folder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'version': serializer.toJson<int>(version),
      'deleted': serializer.toJson<bool>(deleted),
      'nonce': serializer.toJson<Uint8List>(nonce),
      'ciphertext': serializer.toJson<Uint8List>(ciphertext),
      'mac': serializer.toJson<Uint8List>(mac),
      'blockOrder': serializer.toJson<String>(blockOrder),
      'blockOrderUpdatedAt': serializer.toJson<DateTime>(blockOrderUpdatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'trashedAt': serializer.toJson<DateTime?>(trashedAt),
    };
  }

  EncryptedNote copyWith({
    String? id,
    String? folder,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? version,
    bool? deleted,
    Uint8List? nonce,
    Uint8List? ciphertext,
    Uint8List? mac,
    String? blockOrder,
    DateTime? blockOrderUpdatedAt,
    bool? isDirty,
    Value<DateTime?> trashedAt = const Value.absent(),
  }) => EncryptedNote(
    id: id ?? this.id,
    folder: folder ?? this.folder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
    deleted: deleted ?? this.deleted,
    nonce: nonce ?? this.nonce,
    ciphertext: ciphertext ?? this.ciphertext,
    mac: mac ?? this.mac,
    blockOrder: blockOrder ?? this.blockOrder,
    blockOrderUpdatedAt: blockOrderUpdatedAt ?? this.blockOrderUpdatedAt,
    isDirty: isDirty ?? this.isDirty,
    trashedAt: trashedAt.present ? trashedAt.value : this.trashedAt,
  );
  EncryptedNote copyWithCompanion(EncryptedNotesCompanion data) {
    return EncryptedNote(
      id: data.id.present ? data.id.value : this.id,
      folder: data.folder.present ? data.folder.value : this.folder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      version: data.version.present ? data.version.value : this.version,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      nonce: data.nonce.present ? data.nonce.value : this.nonce,
      ciphertext: data.ciphertext.present
          ? data.ciphertext.value
          : this.ciphertext,
      mac: data.mac.present ? data.mac.value : this.mac,
      blockOrder: data.blockOrder.present
          ? data.blockOrder.value
          : this.blockOrder,
      blockOrderUpdatedAt: data.blockOrderUpdatedAt.present
          ? data.blockOrderUpdatedAt.value
          : this.blockOrderUpdatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      trashedAt: data.trashedAt.present ? data.trashedAt.value : this.trashedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedNote(')
          ..write('id: $id, ')
          ..write('folder: $folder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('version: $version, ')
          ..write('deleted: $deleted, ')
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac, ')
          ..write('blockOrder: $blockOrder, ')
          ..write('blockOrderUpdatedAt: $blockOrderUpdatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('trashedAt: $trashedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    folder,
    createdAt,
    updatedAt,
    version,
    deleted,
    $driftBlobEquality.hash(nonce),
    $driftBlobEquality.hash(ciphertext),
    $driftBlobEquality.hash(mac),
    blockOrder,
    blockOrderUpdatedAt,
    isDirty,
    trashedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EncryptedNote &&
          other.id == this.id &&
          other.folder == this.folder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.version == this.version &&
          other.deleted == this.deleted &&
          $driftBlobEquality.equals(other.nonce, this.nonce) &&
          $driftBlobEquality.equals(other.ciphertext, this.ciphertext) &&
          $driftBlobEquality.equals(other.mac, this.mac) &&
          other.blockOrder == this.blockOrder &&
          other.blockOrderUpdatedAt == this.blockOrderUpdatedAt &&
          other.isDirty == this.isDirty &&
          other.trashedAt == this.trashedAt);
}

class EncryptedNotesCompanion extends UpdateCompanion<EncryptedNote> {
  final Value<String> id;
  final Value<String> folder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> version;
  final Value<bool> deleted;
  final Value<Uint8List> nonce;
  final Value<Uint8List> ciphertext;
  final Value<Uint8List> mac;
  final Value<String> blockOrder;
  final Value<DateTime> blockOrderUpdatedAt;
  final Value<bool> isDirty;
  final Value<DateTime?> trashedAt;
  final Value<int> rowid;
  const EncryptedNotesCompanion({
    this.id = const Value.absent(),
    this.folder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.deleted = const Value.absent(),
    this.nonce = const Value.absent(),
    this.ciphertext = const Value.absent(),
    this.mac = const Value.absent(),
    this.blockOrder = const Value.absent(),
    this.blockOrderUpdatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.trashedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EncryptedNotesCompanion.insert({
    required String id,
    required String folder,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.version = const Value.absent(),
    this.deleted = const Value.absent(),
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List mac,
    this.blockOrder = const Value.absent(),
    this.blockOrderUpdatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.trashedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       folder = Value(folder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       nonce = Value(nonce),
       ciphertext = Value(ciphertext),
       mac = Value(mac);
  static Insertable<EncryptedNote> custom({
    Expression<String>? id,
    Expression<String>? folder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? version,
    Expression<bool>? deleted,
    Expression<Uint8List>? nonce,
    Expression<Uint8List>? ciphertext,
    Expression<Uint8List>? mac,
    Expression<String>? blockOrder,
    Expression<DateTime>? blockOrderUpdatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? trashedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folder != null) 'folder': folder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (version != null) 'version': version,
      if (deleted != null) 'deleted': deleted,
      if (nonce != null) 'nonce': nonce,
      if (ciphertext != null) 'ciphertext': ciphertext,
      if (mac != null) 'mac': mac,
      if (blockOrder != null) 'block_order': blockOrder,
      if (blockOrderUpdatedAt != null)
        'block_order_updated_at': blockOrderUpdatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (trashedAt != null) 'trashed_at': trashedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EncryptedNotesCompanion copyWith({
    Value<String>? id,
    Value<String>? folder,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? version,
    Value<bool>? deleted,
    Value<Uint8List>? nonce,
    Value<Uint8List>? ciphertext,
    Value<Uint8List>? mac,
    Value<String>? blockOrder,
    Value<DateTime>? blockOrderUpdatedAt,
    Value<bool>? isDirty,
    Value<DateTime?>? trashedAt,
    Value<int>? rowid,
  }) {
    return EncryptedNotesCompanion(
      id: id ?? this.id,
      folder: folder ?? this.folder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      deleted: deleted ?? this.deleted,
      nonce: nonce ?? this.nonce,
      ciphertext: ciphertext ?? this.ciphertext,
      mac: mac ?? this.mac,
      blockOrder: blockOrder ?? this.blockOrder,
      blockOrderUpdatedAt: blockOrderUpdatedAt ?? this.blockOrderUpdatedAt,
      isDirty: isDirty ?? this.isDirty,
      trashedAt: trashedAt ?? this.trashedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (nonce.present) {
      map['nonce'] = Variable<Uint8List>(nonce.value);
    }
    if (ciphertext.present) {
      map['ciphertext'] = Variable<Uint8List>(ciphertext.value);
    }
    if (mac.present) {
      map['mac'] = Variable<Uint8List>(mac.value);
    }
    if (blockOrder.present) {
      map['block_order'] = Variable<String>(blockOrder.value);
    }
    if (blockOrderUpdatedAt.present) {
      map['block_order_updated_at'] = Variable<DateTime>(
        blockOrderUpdatedAt.value,
      );
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (trashedAt.present) {
      map['trashed_at'] = Variable<DateTime>(trashedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedNotesCompanion(')
          ..write('id: $id, ')
          ..write('folder: $folder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('version: $version, ')
          ..write('deleted: $deleted, ')
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac, ')
          ..write('blockOrder: $blockOrder, ')
          ..write('blockOrderUpdatedAt: $blockOrderUpdatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('trashedAt: $trashedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EncryptedBlocksTable extends EncryptedBlocks
    with TableInfo<$EncryptedBlocksTable, EncryptedBlock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EncryptedBlocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<String> noteId = GeneratedColumn<String>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nonceMeta = const VerificationMeta('nonce');
  @override
  late final GeneratedColumn<Uint8List> nonce = GeneratedColumn<Uint8List>(
    'nonce',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ciphertextMeta = const VerificationMeta(
    'ciphertext',
  );
  @override
  late final GeneratedColumn<Uint8List> ciphertext = GeneratedColumn<Uint8List>(
    'ciphertext',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _macMeta = const VerificationMeta('mac');
  @override
  late final GeneratedColumn<Uint8List> mac = GeneratedColumn<Uint8List>(
    'mac',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDirtyMeta = const VerificationMeta(
    'isDirty',
  );
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
    'is_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noteId,
    updatedAt,
    deleted,
    nonce,
    ciphertext,
    mac,
    isDirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'encrypted_blocks';
  @override
  VerificationContext validateIntegrity(
    Insertable<EncryptedBlock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('note_id')) {
      context.handle(
        _noteIdMeta,
        noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('nonce')) {
      context.handle(
        _nonceMeta,
        nonce.isAcceptableOrUnknown(data['nonce']!, _nonceMeta),
      );
    } else if (isInserting) {
      context.missing(_nonceMeta);
    }
    if (data.containsKey('ciphertext')) {
      context.handle(
        _ciphertextMeta,
        ciphertext.isAcceptableOrUnknown(data['ciphertext']!, _ciphertextMeta),
      );
    } else if (isInserting) {
      context.missing(_ciphertextMeta);
    }
    if (data.containsKey('mac')) {
      context.handle(
        _macMeta,
        mac.isAcceptableOrUnknown(data['mac']!, _macMeta),
      );
    } else if (isInserting) {
      context.missing(_macMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EncryptedBlock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EncryptedBlock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      noteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      nonce: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}nonce'],
      )!,
      ciphertext: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}ciphertext'],
      )!,
      mac: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}mac'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
    );
  }

  @override
  $EncryptedBlocksTable createAlias(String alias) {
    return $EncryptedBlocksTable(attachedDatabase, alias);
  }
}

class EncryptedBlock extends DataClass implements Insertable<EncryptedBlock> {
  final String id;
  final String noteId;
  final DateTime updatedAt;
  final bool deleted;
  final Uint8List nonce;
  final Uint8List ciphertext;
  final Uint8List mac;
  final bool isDirty;
  const EncryptedBlock({
    required this.id,
    required this.noteId,
    required this.updatedAt,
    required this.deleted,
    required this.nonce,
    required this.ciphertext,
    required this.mac,
    required this.isDirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['note_id'] = Variable<String>(noteId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    map['nonce'] = Variable<Uint8List>(nonce);
    map['ciphertext'] = Variable<Uint8List>(ciphertext);
    map['mac'] = Variable<Uint8List>(mac);
    map['is_dirty'] = Variable<bool>(isDirty);
    return map;
  }

  EncryptedBlocksCompanion toCompanion(bool nullToAbsent) {
    return EncryptedBlocksCompanion(
      id: Value(id),
      noteId: Value(noteId),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      nonce: Value(nonce),
      ciphertext: Value(ciphertext),
      mac: Value(mac),
      isDirty: Value(isDirty),
    );
  }

  factory EncryptedBlock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EncryptedBlock(
      id: serializer.fromJson<String>(json['id']),
      noteId: serializer.fromJson<String>(json['noteId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      nonce: serializer.fromJson<Uint8List>(json['nonce']),
      ciphertext: serializer.fromJson<Uint8List>(json['ciphertext']),
      mac: serializer.fromJson<Uint8List>(json['mac']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'noteId': serializer.toJson<String>(noteId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'nonce': serializer.toJson<Uint8List>(nonce),
      'ciphertext': serializer.toJson<Uint8List>(ciphertext),
      'mac': serializer.toJson<Uint8List>(mac),
      'isDirty': serializer.toJson<bool>(isDirty),
    };
  }

  EncryptedBlock copyWith({
    String? id,
    String? noteId,
    DateTime? updatedAt,
    bool? deleted,
    Uint8List? nonce,
    Uint8List? ciphertext,
    Uint8List? mac,
    bool? isDirty,
  }) => EncryptedBlock(
    id: id ?? this.id,
    noteId: noteId ?? this.noteId,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    nonce: nonce ?? this.nonce,
    ciphertext: ciphertext ?? this.ciphertext,
    mac: mac ?? this.mac,
    isDirty: isDirty ?? this.isDirty,
  );
  EncryptedBlock copyWithCompanion(EncryptedBlocksCompanion data) {
    return EncryptedBlock(
      id: data.id.present ? data.id.value : this.id,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      nonce: data.nonce.present ? data.nonce.value : this.nonce,
      ciphertext: data.ciphertext.present
          ? data.ciphertext.value
          : this.ciphertext,
      mac: data.mac.present ? data.mac.value : this.mac,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedBlock(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac, ')
          ..write('isDirty: $isDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteId,
    updatedAt,
    deleted,
    $driftBlobEquality.hash(nonce),
    $driftBlobEquality.hash(ciphertext),
    $driftBlobEquality.hash(mac),
    isDirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EncryptedBlock &&
          other.id == this.id &&
          other.noteId == this.noteId &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          $driftBlobEquality.equals(other.nonce, this.nonce) &&
          $driftBlobEquality.equals(other.ciphertext, this.ciphertext) &&
          $driftBlobEquality.equals(other.mac, this.mac) &&
          other.isDirty == this.isDirty);
}

class EncryptedBlocksCompanion extends UpdateCompanion<EncryptedBlock> {
  final Value<String> id;
  final Value<String> noteId;
  final Value<DateTime> updatedAt;
  final Value<bool> deleted;
  final Value<Uint8List> nonce;
  final Value<Uint8List> ciphertext;
  final Value<Uint8List> mac;
  final Value<bool> isDirty;
  final Value<int> rowid;
  const EncryptedBlocksCompanion({
    this.id = const Value.absent(),
    this.noteId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.nonce = const Value.absent(),
    this.ciphertext = const Value.absent(),
    this.mac = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EncryptedBlocksCompanion.insert({
    required String id,
    required String noteId,
    required DateTime updatedAt,
    this.deleted = const Value.absent(),
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List mac,
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       noteId = Value(noteId),
       updatedAt = Value(updatedAt),
       nonce = Value(nonce),
       ciphertext = Value(ciphertext),
       mac = Value(mac);
  static Insertable<EncryptedBlock> custom({
    Expression<String>? id,
    Expression<String>? noteId,
    Expression<DateTime>? updatedAt,
    Expression<bool>? deleted,
    Expression<Uint8List>? nonce,
    Expression<Uint8List>? ciphertext,
    Expression<Uint8List>? mac,
    Expression<bool>? isDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteId != null) 'note_id': noteId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (nonce != null) 'nonce': nonce,
      if (ciphertext != null) 'ciphertext': ciphertext,
      if (mac != null) 'mac': mac,
      if (isDirty != null) 'is_dirty': isDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EncryptedBlocksCompanion copyWith({
    Value<String>? id,
    Value<String>? noteId,
    Value<DateTime>? updatedAt,
    Value<bool>? deleted,
    Value<Uint8List>? nonce,
    Value<Uint8List>? ciphertext,
    Value<Uint8List>? mac,
    Value<bool>? isDirty,
    Value<int>? rowid,
  }) {
    return EncryptedBlocksCompanion(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      nonce: nonce ?? this.nonce,
      ciphertext: ciphertext ?? this.ciphertext,
      mac: mac ?? this.mac,
      isDirty: isDirty ?? this.isDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<String>(noteId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (nonce.present) {
      map['nonce'] = Variable<Uint8List>(nonce.value);
    }
    if (ciphertext.present) {
      map['ciphertext'] = Variable<Uint8List>(ciphertext.value);
    }
    if (mac.present) {
      map['mac'] = Variable<Uint8List>(mac.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedBlocksCompanion(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac, ')
          ..write('isDirty: $isDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncSettingsTable extends SyncSettings
    with TableInfo<$SyncSettingsTable, SyncSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverUrlMeta = const VerificationMeta(
    'serverUrl',
  );
  @override
  late final GeneratedColumn<String> serverUrl = GeneratedColumn<String>(
    'server_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _serverTokenMeta = const VerificationMeta(
    'serverToken',
  );
  @override
  late final GeneratedColumn<String> serverToken = GeneratedColumn<String>(
    'server_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastCursorMeta = const VerificationMeta(
    'lastCursor',
  );
  @override
  late final GeneratedColumn<int> lastCursor = GeneratedColumn<int>(
    'last_cursor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoDownloadThresholdBytesMeta =
      const VerificationMeta('autoDownloadThresholdBytes');
  @override
  late final GeneratedColumn<int> autoDownloadThresholdBytes =
      GeneratedColumn<int>(
        'auto_download_threshold_bytes',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(10 * 1024 * 1024),
      );
  static const VerificationMeta _maxCacheBytesMeta = const VerificationMeta(
    'maxCacheBytes',
  );
  @override
  late final GeneratedColumn<int> maxCacheBytes = GeneratedColumn<int>(
    'max_cache_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1024 * 1024 * 1024),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    serverUrl,
    serverToken,
    lastCursor,
    isEnabled,
    lastSyncedAt,
    autoDownloadThresholdBytes,
    maxCacheBytes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('server_url')) {
      context.handle(
        _serverUrlMeta,
        serverUrl.isAcceptableOrUnknown(data['server_url']!, _serverUrlMeta),
      );
    }
    if (data.containsKey('server_token')) {
      context.handle(
        _serverTokenMeta,
        serverToken.isAcceptableOrUnknown(
          data['server_token']!,
          _serverTokenMeta,
        ),
      );
    }
    if (data.containsKey('last_cursor')) {
      context.handle(
        _lastCursorMeta,
        lastCursor.isAcceptableOrUnknown(data['last_cursor']!, _lastCursorMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('auto_download_threshold_bytes')) {
      context.handle(
        _autoDownloadThresholdBytesMeta,
        autoDownloadThresholdBytes.isAcceptableOrUnknown(
          data['auto_download_threshold_bytes']!,
          _autoDownloadThresholdBytesMeta,
        ),
      );
    }
    if (data.containsKey('max_cache_bytes')) {
      context.handle(
        _maxCacheBytesMeta,
        maxCacheBytes.isAcceptableOrUnknown(
          data['max_cache_bytes']!,
          _maxCacheBytesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      serverUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_url'],
      )!,
      serverToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_token'],
      )!,
      lastCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_cursor'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      autoDownloadThresholdBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}auto_download_threshold_bytes'],
      )!,
      maxCacheBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_cache_bytes'],
      )!,
    );
  }

  @override
  $SyncSettingsTable createAlias(String alias) {
    return $SyncSettingsTable(attachedDatabase, alias);
  }
}

class SyncSetting extends DataClass implements Insertable<SyncSetting> {
  final String id;
  final String serverUrl;
  final String serverToken;
  final int lastCursor;
  final bool isEnabled;
  final DateTime? lastSyncedAt;
  final int autoDownloadThresholdBytes;
  final int maxCacheBytes;
  const SyncSetting({
    required this.id,
    required this.serverUrl,
    required this.serverToken,
    required this.lastCursor,
    required this.isEnabled,
    this.lastSyncedAt,
    required this.autoDownloadThresholdBytes,
    required this.maxCacheBytes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['server_url'] = Variable<String>(serverUrl);
    map['server_token'] = Variable<String>(serverToken);
    map['last_cursor'] = Variable<int>(lastCursor);
    map['is_enabled'] = Variable<bool>(isEnabled);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    map['auto_download_threshold_bytes'] = Variable<int>(
      autoDownloadThresholdBytes,
    );
    map['max_cache_bytes'] = Variable<int>(maxCacheBytes);
    return map;
  }

  SyncSettingsCompanion toCompanion(bool nullToAbsent) {
    return SyncSettingsCompanion(
      id: Value(id),
      serverUrl: Value(serverUrl),
      serverToken: Value(serverToken),
      lastCursor: Value(lastCursor),
      isEnabled: Value(isEnabled),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      autoDownloadThresholdBytes: Value(autoDownloadThresholdBytes),
      maxCacheBytes: Value(maxCacheBytes),
    );
  }

  factory SyncSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncSetting(
      id: serializer.fromJson<String>(json['id']),
      serverUrl: serializer.fromJson<String>(json['serverUrl']),
      serverToken: serializer.fromJson<String>(json['serverToken']),
      lastCursor: serializer.fromJson<int>(json['lastCursor']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      autoDownloadThresholdBytes: serializer.fromJson<int>(
        json['autoDownloadThresholdBytes'],
      ),
      maxCacheBytes: serializer.fromJson<int>(json['maxCacheBytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'serverUrl': serializer.toJson<String>(serverUrl),
      'serverToken': serializer.toJson<String>(serverToken),
      'lastCursor': serializer.toJson<int>(lastCursor),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'autoDownloadThresholdBytes': serializer.toJson<int>(
        autoDownloadThresholdBytes,
      ),
      'maxCacheBytes': serializer.toJson<int>(maxCacheBytes),
    };
  }

  SyncSetting copyWith({
    String? id,
    String? serverUrl,
    String? serverToken,
    int? lastCursor,
    bool? isEnabled,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    int? autoDownloadThresholdBytes,
    int? maxCacheBytes,
  }) => SyncSetting(
    id: id ?? this.id,
    serverUrl: serverUrl ?? this.serverUrl,
    serverToken: serverToken ?? this.serverToken,
    lastCursor: lastCursor ?? this.lastCursor,
    isEnabled: isEnabled ?? this.isEnabled,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    autoDownloadThresholdBytes:
        autoDownloadThresholdBytes ?? this.autoDownloadThresholdBytes,
    maxCacheBytes: maxCacheBytes ?? this.maxCacheBytes,
  );
  SyncSetting copyWithCompanion(SyncSettingsCompanion data) {
    return SyncSetting(
      id: data.id.present ? data.id.value : this.id,
      serverUrl: data.serverUrl.present ? data.serverUrl.value : this.serverUrl,
      serverToken: data.serverToken.present
          ? data.serverToken.value
          : this.serverToken,
      lastCursor: data.lastCursor.present
          ? data.lastCursor.value
          : this.lastCursor,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      autoDownloadThresholdBytes: data.autoDownloadThresholdBytes.present
          ? data.autoDownloadThresholdBytes.value
          : this.autoDownloadThresholdBytes,
      maxCacheBytes: data.maxCacheBytes.present
          ? data.maxCacheBytes.value
          : this.maxCacheBytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncSetting(')
          ..write('id: $id, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('serverToken: $serverToken, ')
          ..write('lastCursor: $lastCursor, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('autoDownloadThresholdBytes: $autoDownloadThresholdBytes, ')
          ..write('maxCacheBytes: $maxCacheBytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    serverUrl,
    serverToken,
    lastCursor,
    isEnabled,
    lastSyncedAt,
    autoDownloadThresholdBytes,
    maxCacheBytes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncSetting &&
          other.id == this.id &&
          other.serverUrl == this.serverUrl &&
          other.serverToken == this.serverToken &&
          other.lastCursor == this.lastCursor &&
          other.isEnabled == this.isEnabled &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.autoDownloadThresholdBytes == this.autoDownloadThresholdBytes &&
          other.maxCacheBytes == this.maxCacheBytes);
}

class SyncSettingsCompanion extends UpdateCompanion<SyncSetting> {
  final Value<String> id;
  final Value<String> serverUrl;
  final Value<String> serverToken;
  final Value<int> lastCursor;
  final Value<bool> isEnabled;
  final Value<DateTime?> lastSyncedAt;
  final Value<int> autoDownloadThresholdBytes;
  final Value<int> maxCacheBytes;
  final Value<int> rowid;
  const SyncSettingsCompanion({
    this.id = const Value.absent(),
    this.serverUrl = const Value.absent(),
    this.serverToken = const Value.absent(),
    this.lastCursor = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.autoDownloadThresholdBytes = const Value.absent(),
    this.maxCacheBytes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncSettingsCompanion.insert({
    required String id,
    this.serverUrl = const Value.absent(),
    this.serverToken = const Value.absent(),
    this.lastCursor = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.autoDownloadThresholdBytes = const Value.absent(),
    this.maxCacheBytes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<SyncSetting> custom({
    Expression<String>? id,
    Expression<String>? serverUrl,
    Expression<String>? serverToken,
    Expression<int>? lastCursor,
    Expression<bool>? isEnabled,
    Expression<DateTime>? lastSyncedAt,
    Expression<int>? autoDownloadThresholdBytes,
    Expression<int>? maxCacheBytes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serverUrl != null) 'server_url': serverUrl,
      if (serverToken != null) 'server_token': serverToken,
      if (lastCursor != null) 'last_cursor': lastCursor,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (autoDownloadThresholdBytes != null)
        'auto_download_threshold_bytes': autoDownloadThresholdBytes,
      if (maxCacheBytes != null) 'max_cache_bytes': maxCacheBytes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncSettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? serverUrl,
    Value<String>? serverToken,
    Value<int>? lastCursor,
    Value<bool>? isEnabled,
    Value<DateTime?>? lastSyncedAt,
    Value<int>? autoDownloadThresholdBytes,
    Value<int>? maxCacheBytes,
    Value<int>? rowid,
  }) {
    return SyncSettingsCompanion(
      id: id ?? this.id,
      serverUrl: serverUrl ?? this.serverUrl,
      serverToken: serverToken ?? this.serverToken,
      lastCursor: lastCursor ?? this.lastCursor,
      isEnabled: isEnabled ?? this.isEnabled,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      autoDownloadThresholdBytes:
          autoDownloadThresholdBytes ?? this.autoDownloadThresholdBytes,
      maxCacheBytes: maxCacheBytes ?? this.maxCacheBytes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (serverUrl.present) {
      map['server_url'] = Variable<String>(serverUrl.value);
    }
    if (serverToken.present) {
      map['server_token'] = Variable<String>(serverToken.value);
    }
    if (lastCursor.present) {
      map['last_cursor'] = Variable<int>(lastCursor.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (autoDownloadThresholdBytes.present) {
      map['auto_download_threshold_bytes'] = Variable<int>(
        autoDownloadThresholdBytes.value,
      );
    }
    if (maxCacheBytes.present) {
      map['max_cache_bytes'] = Variable<int>(maxCacheBytes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncSettingsCompanion(')
          ..write('id: $id, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('serverToken: $serverToken, ')
          ..write('lastCursor: $lastCursor, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('autoDownloadThresholdBytes: $autoDownloadThresholdBytes, ')
          ..write('maxCacheBytes: $maxCacheBytes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalBlobsTable extends LocalBlobs
    with TableInfo<$LocalBlobsTable, LocalBlob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalBlobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAccessedAtMeta = const VerificationMeta(
    'lastAccessedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAccessedAt =
      GeneratedColumn<DateTime>(
        'last_accessed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isUploadedMeta = const VerificationMeta(
    'isUploaded',
  );
  @override
  late final GeneratedColumn<bool> isUploaded = GeneratedColumn<bool>(
    'is_uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_uploaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDownloadedMeta = const VerificationMeta(
    'isDownloaded',
  );
  @override
  late final GeneratedColumn<bool> isDownloaded = GeneratedColumn<bool>(
    'is_downloaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_downloaded" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sizeBytes,
    mimeType,
    createdAt,
    lastAccessedAt,
    isUploaded,
    isDownloaded,
    isPinned,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_blobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalBlob> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_accessed_at')) {
      context.handle(
        _lastAccessedAtMeta,
        lastAccessedAt.isAcceptableOrUnknown(
          data['last_accessed_at']!,
          _lastAccessedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_uploaded')) {
      context.handle(
        _isUploadedMeta,
        isUploaded.isAcceptableOrUnknown(data['is_uploaded']!, _isUploadedMeta),
      );
    }
    if (data.containsKey('is_downloaded')) {
      context.handle(
        _isDownloadedMeta,
        isDownloaded.isAcceptableOrUnknown(
          data['is_downloaded']!,
          _isDownloadedMeta,
        ),
      );
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalBlob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalBlob(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastAccessedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_accessed_at'],
      ),
      isUploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_uploaded'],
      )!,
      isDownloaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_downloaded'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
    );
  }

  @override
  $LocalBlobsTable createAlias(String alias) {
    return $LocalBlobsTable(attachedDatabase, alias);
  }
}

class LocalBlob extends DataClass implements Insertable<LocalBlob> {
  final String id;
  final int sizeBytes;
  final String? mimeType;
  final DateTime createdAt;
  final DateTime? lastAccessedAt;
  final bool isUploaded;
  final bool isDownloaded;
  final bool isPinned;
  const LocalBlob({
    required this.id,
    required this.sizeBytes,
    this.mimeType,
    required this.createdAt,
    this.lastAccessedAt,
    required this.isUploaded,
    required this.isDownloaded,
    required this.isPinned,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['size_bytes'] = Variable<int>(sizeBytes);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || lastAccessedAt != null) {
      map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt);
    }
    map['is_uploaded'] = Variable<bool>(isUploaded);
    map['is_downloaded'] = Variable<bool>(isDownloaded);
    map['is_pinned'] = Variable<bool>(isPinned);
    return map;
  }

  LocalBlobsCompanion toCompanion(bool nullToAbsent) {
    return LocalBlobsCompanion(
      id: Value(id),
      sizeBytes: Value(sizeBytes),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      createdAt: Value(createdAt),
      lastAccessedAt: lastAccessedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAccessedAt),
      isUploaded: Value(isUploaded),
      isDownloaded: Value(isDownloaded),
      isPinned: Value(isPinned),
    );
  }

  factory LocalBlob.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalBlob(
      id: serializer.fromJson<String>(json['id']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastAccessedAt: serializer.fromJson<DateTime?>(json['lastAccessedAt']),
      isUploaded: serializer.fromJson<bool>(json['isUploaded']),
      isDownloaded: serializer.fromJson<bool>(json['isDownloaded']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'mimeType': serializer.toJson<String?>(mimeType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastAccessedAt': serializer.toJson<DateTime?>(lastAccessedAt),
      'isUploaded': serializer.toJson<bool>(isUploaded),
      'isDownloaded': serializer.toJson<bool>(isDownloaded),
      'isPinned': serializer.toJson<bool>(isPinned),
    };
  }

  LocalBlob copyWith({
    String? id,
    int? sizeBytes,
    Value<String?> mimeType = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> lastAccessedAt = const Value.absent(),
    bool? isUploaded,
    bool? isDownloaded,
    bool? isPinned,
  }) => LocalBlob(
    id: id ?? this.id,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    createdAt: createdAt ?? this.createdAt,
    lastAccessedAt: lastAccessedAt.present
        ? lastAccessedAt.value
        : this.lastAccessedAt,
    isUploaded: isUploaded ?? this.isUploaded,
    isDownloaded: isDownloaded ?? this.isDownloaded,
    isPinned: isPinned ?? this.isPinned,
  );
  LocalBlob copyWithCompanion(LocalBlobsCompanion data) {
    return LocalBlob(
      id: data.id.present ? data.id.value : this.id,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastAccessedAt: data.lastAccessedAt.present
          ? data.lastAccessedAt.value
          : this.lastAccessedAt,
      isUploaded: data.isUploaded.present
          ? data.isUploaded.value
          : this.isUploaded,
      isDownloaded: data.isDownloaded.present
          ? data.isDownloaded.value
          : this.isDownloaded,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalBlob(')
          ..write('id: $id, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastAccessedAt: $lastAccessedAt, ')
          ..write('isUploaded: $isUploaded, ')
          ..write('isDownloaded: $isDownloaded, ')
          ..write('isPinned: $isPinned')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sizeBytes,
    mimeType,
    createdAt,
    lastAccessedAt,
    isUploaded,
    isDownloaded,
    isPinned,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalBlob &&
          other.id == this.id &&
          other.sizeBytes == this.sizeBytes &&
          other.mimeType == this.mimeType &&
          other.createdAt == this.createdAt &&
          other.lastAccessedAt == this.lastAccessedAt &&
          other.isUploaded == this.isUploaded &&
          other.isDownloaded == this.isDownloaded &&
          other.isPinned == this.isPinned);
}

class LocalBlobsCompanion extends UpdateCompanion<LocalBlob> {
  final Value<String> id;
  final Value<int> sizeBytes;
  final Value<String?> mimeType;
  final Value<DateTime> createdAt;
  final Value<DateTime?> lastAccessedAt;
  final Value<bool> isUploaded;
  final Value<bool> isDownloaded;
  final Value<bool> isPinned;
  final Value<int> rowid;
  const LocalBlobsCompanion({
    this.id = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastAccessedAt = const Value.absent(),
    this.isUploaded = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalBlobsCompanion.insert({
    required String id,
    required int sizeBytes,
    this.mimeType = const Value.absent(),
    required DateTime createdAt,
    this.lastAccessedAt = const Value.absent(),
    this.isUploaded = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sizeBytes = Value(sizeBytes),
       createdAt = Value(createdAt);
  static Insertable<LocalBlob> custom({
    Expression<String>? id,
    Expression<int>? sizeBytes,
    Expression<String>? mimeType,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastAccessedAt,
    Expression<bool>? isUploaded,
    Expression<bool>? isDownloaded,
    Expression<bool>? isPinned,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (mimeType != null) 'mime_type': mimeType,
      if (createdAt != null) 'created_at': createdAt,
      if (lastAccessedAt != null) 'last_accessed_at': lastAccessedAt,
      if (isUploaded != null) 'is_uploaded': isUploaded,
      if (isDownloaded != null) 'is_downloaded': isDownloaded,
      if (isPinned != null) 'is_pinned': isPinned,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalBlobsCompanion copyWith({
    Value<String>? id,
    Value<int>? sizeBytes,
    Value<String?>? mimeType,
    Value<DateTime>? createdAt,
    Value<DateTime?>? lastAccessedAt,
    Value<bool>? isUploaded,
    Value<bool>? isDownloaded,
    Value<bool>? isPinned,
    Value<int>? rowid,
  }) {
    return LocalBlobsCompanion(
      id: id ?? this.id,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      isUploaded: isUploaded ?? this.isUploaded,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      isPinned: isPinned ?? this.isPinned,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastAccessedAt.present) {
      map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt.value);
    }
    if (isUploaded.present) {
      map['is_uploaded'] = Variable<bool>(isUploaded.value);
    }
    if (isDownloaded.present) {
      map['is_downloaded'] = Variable<bool>(isDownloaded.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalBlobsCompanion(')
          ..write('id: $id, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastAccessedAt: $lastAccessedAt, ')
          ..write('isUploaded: $isUploaded, ')
          ..write('isDownloaded: $isDownloaded, ')
          ..write('isPinned: $isPinned, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $VaultConfigsTable vaultConfigs = $VaultConfigsTable(this);
  late final $EncryptedNotesTable encryptedNotes = $EncryptedNotesTable(this);
  late final $EncryptedBlocksTable encryptedBlocks = $EncryptedBlocksTable(
    this,
  );
  late final $SyncSettingsTable syncSettings = $SyncSettingsTable(this);
  late final $LocalBlobsTable localBlobs = $LocalBlobsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    vaultConfigs,
    encryptedNotes,
    encryptedBlocks,
    syncSettings,
    localBlobs,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$VaultConfigsTableCreateCompanionBuilder =
    VaultConfigsCompanion Function({
      required String id,
      required Uint8List salt,
      required Uint8List canaryNonce,
      required Uint8List canaryCiphertext,
      required Uint8List canaryMac,
      Value<int> rowid,
    });
typedef $$VaultConfigsTableUpdateCompanionBuilder =
    VaultConfigsCompanion Function({
      Value<String> id,
      Value<Uint8List> salt,
      Value<Uint8List> canaryNonce,
      Value<Uint8List> canaryCiphertext,
      Value<Uint8List> canaryMac,
      Value<int> rowid,
    });

class $$VaultConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $VaultConfigsTable> {
  $$VaultConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get canaryNonce => $composableBuilder(
    column: $table.canaryNonce,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get canaryCiphertext => $composableBuilder(
    column: $table.canaryCiphertext,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get canaryMac => $composableBuilder(
    column: $table.canaryMac,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultConfigsTable> {
  $$VaultConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get canaryNonce => $composableBuilder(
    column: $table.canaryNonce,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get canaryCiphertext => $composableBuilder(
    column: $table.canaryCiphertext,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get canaryMac => $composableBuilder(
    column: $table.canaryMac,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultConfigsTable> {
  $$VaultConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<Uint8List> get canaryNonce => $composableBuilder(
    column: $table.canaryNonce,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get canaryCiphertext => $composableBuilder(
    column: $table.canaryCiphertext,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get canaryMac =>
      $composableBuilder(column: $table.canaryMac, builder: (column) => column);
}

class $$VaultConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultConfigsTable,
          VaultConfig,
          $$VaultConfigsTableFilterComposer,
          $$VaultConfigsTableOrderingComposer,
          $$VaultConfigsTableAnnotationComposer,
          $$VaultConfigsTableCreateCompanionBuilder,
          $$VaultConfigsTableUpdateCompanionBuilder,
          (
            VaultConfig,
            BaseReferences<_$AppDatabase, $VaultConfigsTable, VaultConfig>,
          ),
          VaultConfig,
          PrefetchHooks Function()
        > {
  $$VaultConfigsTableTableManager(_$AppDatabase db, $VaultConfigsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<Uint8List> salt = const Value.absent(),
                Value<Uint8List> canaryNonce = const Value.absent(),
                Value<Uint8List> canaryCiphertext = const Value.absent(),
                Value<Uint8List> canaryMac = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultConfigsCompanion(
                id: id,
                salt: salt,
                canaryNonce: canaryNonce,
                canaryCiphertext: canaryCiphertext,
                canaryMac: canaryMac,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List salt,
                required Uint8List canaryNonce,
                required Uint8List canaryCiphertext,
                required Uint8List canaryMac,
                Value<int> rowid = const Value.absent(),
              }) => VaultConfigsCompanion.insert(
                id: id,
                salt: salt,
                canaryNonce: canaryNonce,
                canaryCiphertext: canaryCiphertext,
                canaryMac: canaryMac,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultConfigsTable, VaultConfig>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VaultConfigsTable,
                    VaultConfig
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultConfigsTable,
      VaultConfig,
      $$VaultConfigsTableFilterComposer,
      $$VaultConfigsTableOrderingComposer,
      $$VaultConfigsTableAnnotationComposer,
      $$VaultConfigsTableCreateCompanionBuilder,
      $$VaultConfigsTableUpdateCompanionBuilder,
      (
        VaultConfig,
        BaseReferences<_$AppDatabase, $VaultConfigsTable, VaultConfig>,
      ),
      VaultConfig,
      PrefetchHooks Function()
    >;
typedef $$EncryptedNotesTableCreateCompanionBuilder =
    EncryptedNotesCompanion Function({
      required String id,
      required String folder,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> version,
      Value<bool> deleted,
      required Uint8List nonce,
      required Uint8List ciphertext,
      required Uint8List mac,
      Value<String> blockOrder,
      Value<DateTime> blockOrderUpdatedAt,
      Value<bool> isDirty,
      Value<DateTime?> trashedAt,
      Value<int> rowid,
    });
typedef $$EncryptedNotesTableUpdateCompanionBuilder =
    EncryptedNotesCompanion Function({
      Value<String> id,
      Value<String> folder,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> version,
      Value<bool> deleted,
      Value<Uint8List> nonce,
      Value<Uint8List> ciphertext,
      Value<Uint8List> mac,
      Value<String> blockOrder,
      Value<DateTime> blockOrderUpdatedAt,
      Value<bool> isDirty,
      Value<DateTime?> trashedAt,
      Value<int> rowid,
    });

class $$EncryptedNotesTableFilterComposer
    extends Composer<_$AppDatabase, $EncryptedNotesTable> {
  $$EncryptedNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get nonce => $composableBuilder(
    column: $table.nonce,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get blockOrder => $composableBuilder(
    column: $table.blockOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get blockOrderUpdatedAt => $composableBuilder(
    column: $table.blockOrderUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get trashedAt => $composableBuilder(
    column: $table.trashedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EncryptedNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $EncryptedNotesTable> {
  $$EncryptedNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get nonce => $composableBuilder(
    column: $table.nonce,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get blockOrder => $composableBuilder(
    column: $table.blockOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get blockOrderUpdatedAt => $composableBuilder(
    column: $table.blockOrderUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get trashedAt => $composableBuilder(
    column: $table.trashedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EncryptedNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EncryptedNotesTable> {
  $$EncryptedNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<Uint8List> get nonce =>
      $composableBuilder(column: $table.nonce, builder: (column) => column);

  GeneratedColumn<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get mac =>
      $composableBuilder(column: $table.mac, builder: (column) => column);

  GeneratedColumn<String> get blockOrder => $composableBuilder(
    column: $table.blockOrder,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get blockOrderUpdatedAt => $composableBuilder(
    column: $table.blockOrderUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get trashedAt =>
      $composableBuilder(column: $table.trashedAt, builder: (column) => column);
}

class $$EncryptedNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EncryptedNotesTable,
          EncryptedNote,
          $$EncryptedNotesTableFilterComposer,
          $$EncryptedNotesTableOrderingComposer,
          $$EncryptedNotesTableAnnotationComposer,
          $$EncryptedNotesTableCreateCompanionBuilder,
          $$EncryptedNotesTableUpdateCompanionBuilder,
          (
            EncryptedNote,
            BaseReferences<_$AppDatabase, $EncryptedNotesTable, EncryptedNote>,
          ),
          EncryptedNote,
          PrefetchHooks Function()
        > {
  $$EncryptedNotesTableTableManager(
    _$AppDatabase db,
    $EncryptedNotesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EncryptedNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EncryptedNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EncryptedNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<Uint8List> nonce = const Value.absent(),
                Value<Uint8List> ciphertext = const Value.absent(),
                Value<Uint8List> mac = const Value.absent(),
                Value<String> blockOrder = const Value.absent(),
                Value<DateTime> blockOrderUpdatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> trashedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion(
                id: id,
                folder: folder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                deleted: deleted,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
                blockOrder: blockOrder,
                blockOrderUpdatedAt: blockOrderUpdatedAt,
                isDirty: isDirty,
                trashedAt: trashedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String folder,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> version = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                required Uint8List nonce,
                required Uint8List ciphertext,
                required Uint8List mac,
                Value<String> blockOrder = const Value.absent(),
                Value<DateTime> blockOrderUpdatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> trashedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion.insert(
                id: id,
                folder: folder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                deleted: deleted,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
                blockOrder: blockOrder,
                blockOrderUpdatedAt: blockOrderUpdatedAt,
                isDirty: isDirty,
                trashedAt: trashedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EncryptedNotesTable, EncryptedNote>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $EncryptedNotesTable,
                    EncryptedNote
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EncryptedNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EncryptedNotesTable,
      EncryptedNote,
      $$EncryptedNotesTableFilterComposer,
      $$EncryptedNotesTableOrderingComposer,
      $$EncryptedNotesTableAnnotationComposer,
      $$EncryptedNotesTableCreateCompanionBuilder,
      $$EncryptedNotesTableUpdateCompanionBuilder,
      (
        EncryptedNote,
        BaseReferences<_$AppDatabase, $EncryptedNotesTable, EncryptedNote>,
      ),
      EncryptedNote,
      PrefetchHooks Function()
    >;
typedef $$EncryptedBlocksTableCreateCompanionBuilder =
    EncryptedBlocksCompanion Function({
      required String id,
      required String noteId,
      required DateTime updatedAt,
      Value<bool> deleted,
      required Uint8List nonce,
      required Uint8List ciphertext,
      required Uint8List mac,
      Value<bool> isDirty,
      Value<int> rowid,
    });
typedef $$EncryptedBlocksTableUpdateCompanionBuilder =
    EncryptedBlocksCompanion Function({
      Value<String> id,
      Value<String> noteId,
      Value<DateTime> updatedAt,
      Value<bool> deleted,
      Value<Uint8List> nonce,
      Value<Uint8List> ciphertext,
      Value<Uint8List> mac,
      Value<bool> isDirty,
      Value<int> rowid,
    });

class $$EncryptedBlocksTableFilterComposer
    extends Composer<_$AppDatabase, $EncryptedBlocksTable> {
  $$EncryptedBlocksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get nonce => $composableBuilder(
    column: $table.nonce,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EncryptedBlocksTableOrderingComposer
    extends Composer<_$AppDatabase, $EncryptedBlocksTable> {
  $$EncryptedBlocksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get nonce => $composableBuilder(
    column: $table.nonce,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EncryptedBlocksTableAnnotationComposer
    extends Composer<_$AppDatabase, $EncryptedBlocksTable> {
  $$EncryptedBlocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteId =>
      $composableBuilder(column: $table.noteId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<Uint8List> get nonce =>
      $composableBuilder(column: $table.nonce, builder: (column) => column);

  GeneratedColumn<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get mac =>
      $composableBuilder(column: $table.mac, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);
}

class $$EncryptedBlocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EncryptedBlocksTable,
          EncryptedBlock,
          $$EncryptedBlocksTableFilterComposer,
          $$EncryptedBlocksTableOrderingComposer,
          $$EncryptedBlocksTableAnnotationComposer,
          $$EncryptedBlocksTableCreateCompanionBuilder,
          $$EncryptedBlocksTableUpdateCompanionBuilder,
          (
            EncryptedBlock,
            BaseReferences<
              _$AppDatabase,
              $EncryptedBlocksTable,
              EncryptedBlock
            >,
          ),
          EncryptedBlock,
          PrefetchHooks Function()
        > {
  $$EncryptedBlocksTableTableManager(
    _$AppDatabase db,
    $EncryptedBlocksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EncryptedBlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EncryptedBlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EncryptedBlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> noteId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<Uint8List> nonce = const Value.absent(),
                Value<Uint8List> ciphertext = const Value.absent(),
                Value<Uint8List> mac = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedBlocksCompanion(
                id: id,
                noteId: noteId,
                updatedAt: updatedAt,
                deleted: deleted,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
                isDirty: isDirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String noteId,
                required DateTime updatedAt,
                Value<bool> deleted = const Value.absent(),
                required Uint8List nonce,
                required Uint8List ciphertext,
                required Uint8List mac,
                Value<bool> isDirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedBlocksCompanion.insert(
                id: id,
                noteId: noteId,
                updatedAt: updatedAt,
                deleted: deleted,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
                isDirty: isDirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EncryptedBlocksTable, EncryptedBlock>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $EncryptedBlocksTable,
                    EncryptedBlock
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EncryptedBlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EncryptedBlocksTable,
      EncryptedBlock,
      $$EncryptedBlocksTableFilterComposer,
      $$EncryptedBlocksTableOrderingComposer,
      $$EncryptedBlocksTableAnnotationComposer,
      $$EncryptedBlocksTableCreateCompanionBuilder,
      $$EncryptedBlocksTableUpdateCompanionBuilder,
      (
        EncryptedBlock,
        BaseReferences<_$AppDatabase, $EncryptedBlocksTable, EncryptedBlock>,
      ),
      EncryptedBlock,
      PrefetchHooks Function()
    >;
typedef $$SyncSettingsTableCreateCompanionBuilder =
    SyncSettingsCompanion Function({
      required String id,
      Value<String> serverUrl,
      Value<String> serverToken,
      Value<int> lastCursor,
      Value<bool> isEnabled,
      Value<DateTime?> lastSyncedAt,
      Value<int> autoDownloadThresholdBytes,
      Value<int> maxCacheBytes,
      Value<int> rowid,
    });
typedef $$SyncSettingsTableUpdateCompanionBuilder =
    SyncSettingsCompanion Function({
      Value<String> id,
      Value<String> serverUrl,
      Value<String> serverToken,
      Value<int> lastCursor,
      Value<bool> isEnabled,
      Value<DateTime?> lastSyncedAt,
      Value<int> autoDownloadThresholdBytes,
      Value<int> maxCacheBytes,
      Value<int> rowid,
    });

class $$SyncSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncSettingsTable> {
  $$SyncSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverUrl => $composableBuilder(
    column: $table.serverUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverToken => $composableBuilder(
    column: $table.serverToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get autoDownloadThresholdBytes => $composableBuilder(
    column: $table.autoDownloadThresholdBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxCacheBytes => $composableBuilder(
    column: $table.maxCacheBytes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncSettingsTable> {
  $$SyncSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverUrl => $composableBuilder(
    column: $table.serverUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverToken => $composableBuilder(
    column: $table.serverToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get autoDownloadThresholdBytes => $composableBuilder(
    column: $table.autoDownloadThresholdBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxCacheBytes => $composableBuilder(
    column: $table.maxCacheBytes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncSettingsTable> {
  $$SyncSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverUrl =>
      $composableBuilder(column: $table.serverUrl, builder: (column) => column);

  GeneratedColumn<String> get serverToken => $composableBuilder(
    column: $table.serverToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get autoDownloadThresholdBytes => $composableBuilder(
    column: $table.autoDownloadThresholdBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxCacheBytes => $composableBuilder(
    column: $table.maxCacheBytes,
    builder: (column) => column,
  );
}

class $$SyncSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncSettingsTable,
          SyncSetting,
          $$SyncSettingsTableFilterComposer,
          $$SyncSettingsTableOrderingComposer,
          $$SyncSettingsTableAnnotationComposer,
          $$SyncSettingsTableCreateCompanionBuilder,
          $$SyncSettingsTableUpdateCompanionBuilder,
          (
            SyncSetting,
            BaseReferences<_$AppDatabase, $SyncSettingsTable, SyncSetting>,
          ),
          SyncSetting,
          PrefetchHooks Function()
        > {
  $$SyncSettingsTableTableManager(_$AppDatabase db, $SyncSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> serverUrl = const Value.absent(),
                Value<String> serverToken = const Value.absent(),
                Value<int> lastCursor = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<int> autoDownloadThresholdBytes = const Value.absent(),
                Value<int> maxCacheBytes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncSettingsCompanion(
                id: id,
                serverUrl: serverUrl,
                serverToken: serverToken,
                lastCursor: lastCursor,
                isEnabled: isEnabled,
                lastSyncedAt: lastSyncedAt,
                autoDownloadThresholdBytes: autoDownloadThresholdBytes,
                maxCacheBytes: maxCacheBytes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> serverUrl = const Value.absent(),
                Value<String> serverToken = const Value.absent(),
                Value<int> lastCursor = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<int> autoDownloadThresholdBytes = const Value.absent(),
                Value<int> maxCacheBytes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncSettingsCompanion.insert(
                id: id,
                serverUrl: serverUrl,
                serverToken: serverToken,
                lastCursor: lastCursor,
                isEnabled: isEnabled,
                lastSyncedAt: lastSyncedAt,
                autoDownloadThresholdBytes: autoDownloadThresholdBytes,
                maxCacheBytes: maxCacheBytes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncSettingsTable, SyncSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncSettingsTable,
                    SyncSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncSettingsTable,
      SyncSetting,
      $$SyncSettingsTableFilterComposer,
      $$SyncSettingsTableOrderingComposer,
      $$SyncSettingsTableAnnotationComposer,
      $$SyncSettingsTableCreateCompanionBuilder,
      $$SyncSettingsTableUpdateCompanionBuilder,
      (
        SyncSetting,
        BaseReferences<_$AppDatabase, $SyncSettingsTable, SyncSetting>,
      ),
      SyncSetting,
      PrefetchHooks Function()
    >;
typedef $$LocalBlobsTableCreateCompanionBuilder = LocalBlobsCompanion Function({
  required String id,
  required int sizeBytes,
  Value<String?> mimeType,
  required DateTime createdAt,
  Value<DateTime?> lastAccessedAt,
  Value<bool> isUploaded,
  Value<bool> isDownloaded,
  Value<bool> isPinned,
  Value<int> rowid,
});
typedef $$LocalBlobsTableUpdateCompanionBuilder = LocalBlobsCompanion Function({
  Value<String> id,
  Value<int> sizeBytes,
  Value<String?> mimeType,
  Value<DateTime> createdAt,
  Value<DateTime?> lastAccessedAt,
  Value<bool> isUploaded,
  Value<bool> isDownloaded,
  Value<bool> isPinned,
  Value<int> rowid,
});

class $$LocalBlobsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalBlobsTable> {
  $$LocalBlobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isUploaded => $composableBuilder(
    column: $table.isUploaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDownloaded => $composableBuilder(
    column: $table.isDownloaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalBlobsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalBlobsTable> {
  $$LocalBlobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isUploaded => $composableBuilder(
    column: $table.isUploaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDownloaded => $composableBuilder(
    column: $table.isDownloaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalBlobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalBlobsTable> {
  $$LocalBlobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isUploaded => $composableBuilder(
    column: $table.isUploaded,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDownloaded => $composableBuilder(
    column: $table.isDownloaded,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);
}

class $$LocalBlobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalBlobsTable,
          LocalBlob,
          $$LocalBlobsTableFilterComposer,
          $$LocalBlobsTableOrderingComposer,
          $$LocalBlobsTableAnnotationComposer,
          $$LocalBlobsTableCreateCompanionBuilder,
          $$LocalBlobsTableUpdateCompanionBuilder,
          (
            LocalBlob,
            BaseReferences<_$AppDatabase, $LocalBlobsTable, LocalBlob>,
          ),
          LocalBlob,
          PrefetchHooks Function()
        > {
  $$LocalBlobsTableTableManager(_$AppDatabase db, $LocalBlobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalBlobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalBlobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalBlobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastAccessedAt = const Value.absent(),
                Value<bool> isUploaded = const Value.absent(),
                Value<bool> isDownloaded = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBlobsCompanion(
                id: id,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                createdAt: createdAt,
                lastAccessedAt: lastAccessedAt,
                isUploaded: isUploaded,
                isDownloaded: isDownloaded,
                isPinned: isPinned,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int sizeBytes,
                Value<String?> mimeType = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> lastAccessedAt = const Value.absent(),
                Value<bool> isUploaded = const Value.absent(),
                Value<bool> isDownloaded = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBlobsCompanion.insert(
                id: id,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                createdAt: createdAt,
                lastAccessedAt: lastAccessedAt,
                isUploaded: isUploaded,
                isDownloaded: isDownloaded,
                isPinned: isPinned,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalBlobsTable, LocalBlob>(table),
                  BaseReferences<_$AppDatabase, $LocalBlobsTable, LocalBlob>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalBlobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalBlobsTable,
      LocalBlob,
      $$LocalBlobsTableFilterComposer,
      $$LocalBlobsTableOrderingComposer,
      $$LocalBlobsTableAnnotationComposer,
      $$LocalBlobsTableCreateCompanionBuilder,
      $$LocalBlobsTableUpdateCompanionBuilder,
      (LocalBlob, BaseReferences<_$AppDatabase, $LocalBlobsTable, LocalBlob>),
      LocalBlob,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VaultConfigsTableTableManager get vaultConfigs =>
      $$VaultConfigsTableTableManager(_db, _db.vaultConfigs);
  $$EncryptedNotesTableTableManager get encryptedNotes =>
      $$EncryptedNotesTableTableManager(_db, _db.encryptedNotes);
  $$EncryptedBlocksTableTableManager get encryptedBlocks =>
      $$EncryptedBlocksTableTableManager(_db, _db.encryptedBlocks);
  $$SyncSettingsTableTableManager get syncSettings =>
      $$SyncSettingsTableTableManager(_db, _db.syncSettings);
  $$LocalBlobsTableTableManager get localBlobs =>
      $$LocalBlobsTableTableManager(_db, _db.localBlobs);
}
