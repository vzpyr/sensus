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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    folder,
    createdAt,
    updatedAt,
    version,
    nonce,
    ciphertext,
    mac,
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
  final Uint8List nonce;
  final Uint8List ciphertext;
  final Uint8List mac;
  const EncryptedNote({
    required this.id,
    required this.folder,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
    required this.nonce,
    required this.ciphertext,
    required this.mac,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['folder'] = Variable<String>(folder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['version'] = Variable<int>(version);
    map['nonce'] = Variable<Uint8List>(nonce);
    map['ciphertext'] = Variable<Uint8List>(ciphertext);
    map['mac'] = Variable<Uint8List>(mac);
    return map;
  }

  EncryptedNotesCompanion toCompanion(bool nullToAbsent) {
    return EncryptedNotesCompanion(
      id: Value(id),
      folder: Value(folder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(version),
      nonce: Value(nonce),
      ciphertext: Value(ciphertext),
      mac: Value(mac),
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
      nonce: serializer.fromJson<Uint8List>(json['nonce']),
      ciphertext: serializer.fromJson<Uint8List>(json['ciphertext']),
      mac: serializer.fromJson<Uint8List>(json['mac']),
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
      'nonce': serializer.toJson<Uint8List>(nonce),
      'ciphertext': serializer.toJson<Uint8List>(ciphertext),
      'mac': serializer.toJson<Uint8List>(mac),
    };
  }

  EncryptedNote copyWith({
    String? id,
    String? folder,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? version,
    Uint8List? nonce,
    Uint8List? ciphertext,
    Uint8List? mac,
  }) => EncryptedNote(
    id: id ?? this.id,
    folder: folder ?? this.folder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
    nonce: nonce ?? this.nonce,
    ciphertext: ciphertext ?? this.ciphertext,
    mac: mac ?? this.mac,
  );
  EncryptedNote copyWithCompanion(EncryptedNotesCompanion data) {
    return EncryptedNote(
      id: data.id.present ? data.id.value : this.id,
      folder: data.folder.present ? data.folder.value : this.folder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      version: data.version.present ? data.version.value : this.version,
      nonce: data.nonce.present ? data.nonce.value : this.nonce,
      ciphertext: data.ciphertext.present
          ? data.ciphertext.value
          : this.ciphertext,
      mac: data.mac.present ? data.mac.value : this.mac,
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
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac')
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
    $driftBlobEquality.hash(nonce),
    $driftBlobEquality.hash(ciphertext),
    $driftBlobEquality.hash(mac),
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
          $driftBlobEquality.equals(other.nonce, this.nonce) &&
          $driftBlobEquality.equals(other.ciphertext, this.ciphertext) &&
          $driftBlobEquality.equals(other.mac, this.mac));
}

class EncryptedNotesCompanion extends UpdateCompanion<EncryptedNote> {
  final Value<String> id;
  final Value<String> folder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> version;
  final Value<Uint8List> nonce;
  final Value<Uint8List> ciphertext;
  final Value<Uint8List> mac;
  final Value<int> rowid;
  const EncryptedNotesCompanion({
    this.id = const Value.absent(),
    this.folder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.nonce = const Value.absent(),
    this.ciphertext = const Value.absent(),
    this.mac = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EncryptedNotesCompanion.insert({
    required String id,
    required String folder,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.version = const Value.absent(),
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List mac,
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
    Expression<Uint8List>? nonce,
    Expression<Uint8List>? ciphertext,
    Expression<Uint8List>? mac,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folder != null) 'folder': folder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (version != null) 'version': version,
      if (nonce != null) 'nonce': nonce,
      if (ciphertext != null) 'ciphertext': ciphertext,
      if (mac != null) 'mac': mac,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EncryptedNotesCompanion copyWith({
    Value<String>? id,
    Value<String>? folder,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? version,
    Value<Uint8List>? nonce,
    Value<Uint8List>? ciphertext,
    Value<Uint8List>? mac,
    Value<int>? rowid,
  }) {
    return EncryptedNotesCompanion(
      id: id ?? this.id,
      folder: folder ?? this.folder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      nonce: nonce ?? this.nonce,
      ciphertext: ciphertext ?? this.ciphertext,
      mac: mac ?? this.mac,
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
    if (nonce.present) {
      map['nonce'] = Variable<Uint8List>(nonce.value);
    }
    if (ciphertext.present) {
      map['ciphertext'] = Variable<Uint8List>(ciphertext.value);
    }
    if (mac.present) {
      map['mac'] = Variable<Uint8List>(mac.value);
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
          ..write('nonce: $nonce, ')
          ..write('ciphertext: $ciphertext, ')
          ..write('mac: $mac, ')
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
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    vaultConfigs,
    encryptedNotes,
  ];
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
      required Uint8List nonce,
      required Uint8List ciphertext,
      required Uint8List mac,
      Value<int> rowid,
    });
typedef $$EncryptedNotesTableUpdateCompanionBuilder =
    EncryptedNotesCompanion Function({
      Value<String> id,
      Value<String> folder,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> version,
      Value<Uint8List> nonce,
      Value<Uint8List> ciphertext,
      Value<Uint8List> mac,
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

  GeneratedColumn<Uint8List> get nonce =>
      $composableBuilder(column: $table.nonce, builder: (column) => column);

  GeneratedColumn<Uint8List> get ciphertext => $composableBuilder(
    column: $table.ciphertext,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get mac =>
      $composableBuilder(column: $table.mac, builder: (column) => column);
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
                Value<Uint8List> nonce = const Value.absent(),
                Value<Uint8List> ciphertext = const Value.absent(),
                Value<Uint8List> mac = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion(
                id: id,
                folder: folder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String folder,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> version = const Value.absent(),
                required Uint8List nonce,
                required Uint8List ciphertext,
                required Uint8List mac,
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion.insert(
                id: id,
                folder: folder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                nonce: nonce,
                ciphertext: ciphertext,
                mac: mac,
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VaultConfigsTableTableManager get vaultConfigs =>
      $$VaultConfigsTableTableManager(_db, _db.vaultConfigs);
  $$EncryptedNotesTableTableManager get encryptedNotes =>
      $$EncryptedNotesTableTableManager(_db, _db.encryptedNotes);
}
