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
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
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
  static const VerificationMeta _remoteEtagMeta = const VerificationMeta(
    'remoteEtag',
  );
  @override
  late final GeneratedColumn<String> remoteEtag = GeneratedColumn<String>(
    'remote_etag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta(
    'orderId',
  );
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderPayloadMeta = const VerificationMeta(
    'orderPayload',
  );
  @override
  late final GeneratedColumn<Uint8List> orderPayload =
      GeneratedColumn<Uint8List>(
        'order_payload',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _orderIsDirtyMeta = const VerificationMeta(
    'orderIsDirty',
  );
  @override
  late final GeneratedColumn<bool> orderIsDirty = GeneratedColumn<bool>(
    'order_is_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("order_is_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _orderRemoteEtagMeta = const VerificationMeta(
    'orderRemoteEtag',
  );
  @override
  late final GeneratedColumn<String> orderRemoteEtag = GeneratedColumn<String>(
    'order_remote_etag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    isDirty,
    remoteEtag,
    orderId,
    orderPayload,
    orderIsDirty,
    orderRemoteEtag,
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
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('remote_etag')) {
      context.handle(
        _remoteEtagMeta,
        remoteEtag.isAcceptableOrUnknown(data['remote_etag']!, _remoteEtagMeta),
      );
    }
    if (data.containsKey('order_id')) {
      context.handle(
        _orderIdMeta,
        orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('order_payload')) {
      context.handle(
        _orderPayloadMeta,
        orderPayload.isAcceptableOrUnknown(
          data['order_payload']!,
          _orderPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderPayloadMeta);
    }
    if (data.containsKey('order_is_dirty')) {
      context.handle(
        _orderIsDirtyMeta,
        orderIsDirty.isAcceptableOrUnknown(
          data['order_is_dirty']!,
          _orderIsDirtyMeta,
        ),
      );
    }
    if (data.containsKey('order_remote_etag')) {
      context.handle(
        _orderRemoteEtagMeta,
        orderRemoteEtag.isAcceptableOrUnknown(
          data['order_remote_etag']!,
          _orderRemoteEtagMeta,
        ),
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
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      remoteEtag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_etag'],
      )!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      orderPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}order_payload'],
      )!,
      orderIsDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}order_is_dirty'],
      )!,
      orderRemoteEtag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_remote_etag'],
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
  final Uint8List payload;
  final bool isDirty;
  final String remoteEtag;
  final String orderId;
  final Uint8List orderPayload;
  final bool orderIsDirty;
  final String orderRemoteEtag;
  const EncryptedNote({
    required this.id,
    required this.payload,
    required this.isDirty,
    required this.remoteEtag,
    required this.orderId,
    required this.orderPayload,
    required this.orderIsDirty,
    required this.orderRemoteEtag,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<Uint8List>(payload);
    map['is_dirty'] = Variable<bool>(isDirty);
    map['remote_etag'] = Variable<String>(remoteEtag);
    map['order_id'] = Variable<String>(orderId);
    map['order_payload'] = Variable<Uint8List>(orderPayload);
    map['order_is_dirty'] = Variable<bool>(orderIsDirty);
    map['order_remote_etag'] = Variable<String>(orderRemoteEtag);
    return map;
  }

  EncryptedNotesCompanion toCompanion(bool nullToAbsent) {
    return EncryptedNotesCompanion(
      id: Value(id),
      payload: Value(payload),
      isDirty: Value(isDirty),
      remoteEtag: Value(remoteEtag),
      orderId: Value(orderId),
      orderPayload: Value(orderPayload),
      orderIsDirty: Value(orderIsDirty),
      orderRemoteEtag: Value(orderRemoteEtag),
    );
  }

  factory EncryptedNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EncryptedNote(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      remoteEtag: serializer.fromJson<String>(json['remoteEtag']),
      orderId: serializer.fromJson<String>(json['orderId']),
      orderPayload: serializer.fromJson<Uint8List>(json['orderPayload']),
      orderIsDirty: serializer.fromJson<bool>(json['orderIsDirty']),
      orderRemoteEtag: serializer.fromJson<String>(json['orderRemoteEtag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<Uint8List>(payload),
      'isDirty': serializer.toJson<bool>(isDirty),
      'remoteEtag': serializer.toJson<String>(remoteEtag),
      'orderId': serializer.toJson<String>(orderId),
      'orderPayload': serializer.toJson<Uint8List>(orderPayload),
      'orderIsDirty': serializer.toJson<bool>(orderIsDirty),
      'orderRemoteEtag': serializer.toJson<String>(orderRemoteEtag),
    };
  }

  EncryptedNote copyWith({
    String? id,
    Uint8List? payload,
    bool? isDirty,
    String? remoteEtag,
    String? orderId,
    Uint8List? orderPayload,
    bool? orderIsDirty,
    String? orderRemoteEtag,
  }) => EncryptedNote(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    isDirty: isDirty ?? this.isDirty,
    remoteEtag: remoteEtag ?? this.remoteEtag,
    orderId: orderId ?? this.orderId,
    orderPayload: orderPayload ?? this.orderPayload,
    orderIsDirty: orderIsDirty ?? this.orderIsDirty,
    orderRemoteEtag: orderRemoteEtag ?? this.orderRemoteEtag,
  );
  EncryptedNote copyWithCompanion(EncryptedNotesCompanion data) {
    return EncryptedNote(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      remoteEtag: data.remoteEtag.present
          ? data.remoteEtag.value
          : this.remoteEtag,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      orderPayload: data.orderPayload.present
          ? data.orderPayload.value
          : this.orderPayload,
      orderIsDirty: data.orderIsDirty.present
          ? data.orderIsDirty.value
          : this.orderIsDirty,
      orderRemoteEtag: data.orderRemoteEtag.present
          ? data.orderRemoteEtag.value
          : this.orderRemoteEtag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedNote(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('isDirty: $isDirty, ')
          ..write('remoteEtag: $remoteEtag, ')
          ..write('orderId: $orderId, ')
          ..write('orderPayload: $orderPayload, ')
          ..write('orderIsDirty: $orderIsDirty, ')
          ..write('orderRemoteEtag: $orderRemoteEtag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    $driftBlobEquality.hash(payload),
    isDirty,
    remoteEtag,
    orderId,
    $driftBlobEquality.hash(orderPayload),
    orderIsDirty,
    orderRemoteEtag,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EncryptedNote &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.isDirty == this.isDirty &&
          other.remoteEtag == this.remoteEtag &&
          other.orderId == this.orderId &&
          $driftBlobEquality.equals(other.orderPayload, this.orderPayload) &&
          other.orderIsDirty == this.orderIsDirty &&
          other.orderRemoteEtag == this.orderRemoteEtag);
}

class EncryptedNotesCompanion extends UpdateCompanion<EncryptedNote> {
  final Value<String> id;
  final Value<Uint8List> payload;
  final Value<bool> isDirty;
  final Value<String> remoteEtag;
  final Value<String> orderId;
  final Value<Uint8List> orderPayload;
  final Value<bool> orderIsDirty;
  final Value<String> orderRemoteEtag;
  final Value<int> rowid;
  const EncryptedNotesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.remoteEtag = const Value.absent(),
    this.orderId = const Value.absent(),
    this.orderPayload = const Value.absent(),
    this.orderIsDirty = const Value.absent(),
    this.orderRemoteEtag = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EncryptedNotesCompanion.insert({
    required String id,
    required Uint8List payload,
    this.isDirty = const Value.absent(),
    this.remoteEtag = const Value.absent(),
    required String orderId,
    required Uint8List orderPayload,
    this.orderIsDirty = const Value.absent(),
    this.orderRemoteEtag = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       orderId = Value(orderId),
       orderPayload = Value(orderPayload);
  static Insertable<EncryptedNote> custom({
    Expression<String>? id,
    Expression<Uint8List>? payload,
    Expression<bool>? isDirty,
    Expression<String>? remoteEtag,
    Expression<String>? orderId,
    Expression<Uint8List>? orderPayload,
    Expression<bool>? orderIsDirty,
    Expression<String>? orderRemoteEtag,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (isDirty != null) 'is_dirty': isDirty,
      if (remoteEtag != null) 'remote_etag': remoteEtag,
      if (orderId != null) 'order_id': orderId,
      if (orderPayload != null) 'order_payload': orderPayload,
      if (orderIsDirty != null) 'order_is_dirty': orderIsDirty,
      if (orderRemoteEtag != null) 'order_remote_etag': orderRemoteEtag,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EncryptedNotesCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? payload,
    Value<bool>? isDirty,
    Value<String>? remoteEtag,
    Value<String>? orderId,
    Value<Uint8List>? orderPayload,
    Value<bool>? orderIsDirty,
    Value<String>? orderRemoteEtag,
    Value<int>? rowid,
  }) {
    return EncryptedNotesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      isDirty: isDirty ?? this.isDirty,
      remoteEtag: remoteEtag ?? this.remoteEtag,
      orderId: orderId ?? this.orderId,
      orderPayload: orderPayload ?? this.orderPayload,
      orderIsDirty: orderIsDirty ?? this.orderIsDirty,
      orderRemoteEtag: orderRemoteEtag ?? this.orderRemoteEtag,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (remoteEtag.present) {
      map['remote_etag'] = Variable<String>(remoteEtag.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (orderPayload.present) {
      map['order_payload'] = Variable<Uint8List>(orderPayload.value);
    }
    if (orderIsDirty.present) {
      map['order_is_dirty'] = Variable<bool>(orderIsDirty.value);
    }
    if (orderRemoteEtag.present) {
      map['order_remote_etag'] = Variable<String>(orderRemoteEtag.value);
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
          ..write('payload: $payload, ')
          ..write('isDirty: $isDirty, ')
          ..write('remoteEtag: $remoteEtag, ')
          ..write('orderId: $orderId, ')
          ..write('orderPayload: $orderPayload, ')
          ..write('orderIsDirty: $orderIsDirty, ')
          ..write('orderRemoteEtag: $orderRemoteEtag, ')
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
  static const VerificationMeta _noteIdHashMeta = const VerificationMeta(
    'noteIdHash',
  );
  @override
  late final GeneratedColumn<String> noteIdHash = GeneratedColumn<String>(
    'note_id_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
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
  static const VerificationMeta _remoteEtagMeta = const VerificationMeta(
    'remoteEtag',
  );
  @override
  late final GeneratedColumn<String> remoteEtag = GeneratedColumn<String>(
    'remote_etag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noteIdHash,
    payload,
    isDirty,
    remoteEtag,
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
    if (data.containsKey('note_id_hash')) {
      context.handle(
        _noteIdHashMeta,
        noteIdHash.isAcceptableOrUnknown(
          data['note_id_hash']!,
          _noteIdHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_noteIdHashMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('remote_etag')) {
      context.handle(
        _remoteEtagMeta,
        remoteEtag.isAcceptableOrUnknown(data['remote_etag']!, _remoteEtagMeta),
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
      noteIdHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_id_hash'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      remoteEtag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_etag'],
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
  final String noteIdHash;
  final Uint8List payload;
  final bool isDirty;
  final String remoteEtag;
  const EncryptedBlock({
    required this.id,
    required this.noteIdHash,
    required this.payload,
    required this.isDirty,
    required this.remoteEtag,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['note_id_hash'] = Variable<String>(noteIdHash);
    map['payload'] = Variable<Uint8List>(payload);
    map['is_dirty'] = Variable<bool>(isDirty);
    map['remote_etag'] = Variable<String>(remoteEtag);
    return map;
  }

  EncryptedBlocksCompanion toCompanion(bool nullToAbsent) {
    return EncryptedBlocksCompanion(
      id: Value(id),
      noteIdHash: Value(noteIdHash),
      payload: Value(payload),
      isDirty: Value(isDirty),
      remoteEtag: Value(remoteEtag),
    );
  }

  factory EncryptedBlock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EncryptedBlock(
      id: serializer.fromJson<String>(json['id']),
      noteIdHash: serializer.fromJson<String>(json['noteIdHash']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      remoteEtag: serializer.fromJson<String>(json['remoteEtag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'noteIdHash': serializer.toJson<String>(noteIdHash),
      'payload': serializer.toJson<Uint8List>(payload),
      'isDirty': serializer.toJson<bool>(isDirty),
      'remoteEtag': serializer.toJson<String>(remoteEtag),
    };
  }

  EncryptedBlock copyWith({
    String? id,
    String? noteIdHash,
    Uint8List? payload,
    bool? isDirty,
    String? remoteEtag,
  }) => EncryptedBlock(
    id: id ?? this.id,
    noteIdHash: noteIdHash ?? this.noteIdHash,
    payload: payload ?? this.payload,
    isDirty: isDirty ?? this.isDirty,
    remoteEtag: remoteEtag ?? this.remoteEtag,
  );
  EncryptedBlock copyWithCompanion(EncryptedBlocksCompanion data) {
    return EncryptedBlock(
      id: data.id.present ? data.id.value : this.id,
      noteIdHash: data.noteIdHash.present
          ? data.noteIdHash.value
          : this.noteIdHash,
      payload: data.payload.present ? data.payload.value : this.payload,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      remoteEtag: data.remoteEtag.present
          ? data.remoteEtag.value
          : this.remoteEtag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EncryptedBlock(')
          ..write('id: $id, ')
          ..write('noteIdHash: $noteIdHash, ')
          ..write('payload: $payload, ')
          ..write('isDirty: $isDirty, ')
          ..write('remoteEtag: $remoteEtag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteIdHash,
    $driftBlobEquality.hash(payload),
    isDirty,
    remoteEtag,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EncryptedBlock &&
          other.id == this.id &&
          other.noteIdHash == this.noteIdHash &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.isDirty == this.isDirty &&
          other.remoteEtag == this.remoteEtag);
}

class EncryptedBlocksCompanion extends UpdateCompanion<EncryptedBlock> {
  final Value<String> id;
  final Value<String> noteIdHash;
  final Value<Uint8List> payload;
  final Value<bool> isDirty;
  final Value<String> remoteEtag;
  final Value<int> rowid;
  const EncryptedBlocksCompanion({
    this.id = const Value.absent(),
    this.noteIdHash = const Value.absent(),
    this.payload = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.remoteEtag = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EncryptedBlocksCompanion.insert({
    required String id,
    required String noteIdHash,
    required Uint8List payload,
    this.isDirty = const Value.absent(),
    this.remoteEtag = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       noteIdHash = Value(noteIdHash),
       payload = Value(payload);
  static Insertable<EncryptedBlock> custom({
    Expression<String>? id,
    Expression<String>? noteIdHash,
    Expression<Uint8List>? payload,
    Expression<bool>? isDirty,
    Expression<String>? remoteEtag,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteIdHash != null) 'note_id_hash': noteIdHash,
      if (payload != null) 'payload': payload,
      if (isDirty != null) 'is_dirty': isDirty,
      if (remoteEtag != null) 'remote_etag': remoteEtag,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EncryptedBlocksCompanion copyWith({
    Value<String>? id,
    Value<String>? noteIdHash,
    Value<Uint8List>? payload,
    Value<bool>? isDirty,
    Value<String>? remoteEtag,
    Value<int>? rowid,
  }) {
    return EncryptedBlocksCompanion(
      id: id ?? this.id,
      noteIdHash: noteIdHash ?? this.noteIdHash,
      payload: payload ?? this.payload,
      isDirty: isDirty ?? this.isDirty,
      remoteEtag: remoteEtag ?? this.remoteEtag,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (noteIdHash.present) {
      map['note_id_hash'] = Variable<String>(noteIdHash.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (remoteEtag.present) {
      map['remote_etag'] = Variable<String>(remoteEtag.value);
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
          ..write('noteIdHash: $noteIdHash, ')
          ..write('payload: $payload, ')
          ..write('isDirty: $isDirty, ')
          ..write('remoteEtag: $remoteEtag, ')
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
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload];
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
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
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
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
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
  final Uint8List payload;
  const SyncSetting({required this.id, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<Uint8List>(payload);
    return map;
  }

  SyncSettingsCompanion toCompanion(bool nullToAbsent) {
    return SyncSettingsCompanion(id: Value(id), payload: Value(payload));
  }

  factory SyncSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncSetting(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<Uint8List>(payload),
    };
  }

  SyncSetting copyWith({String? id, Uint8List? payload}) =>
      SyncSetting(id: id ?? this.id, payload: payload ?? this.payload);
  SyncSetting copyWithCompanion(SyncSettingsCompanion data) {
    return SyncSetting(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncSetting(')
          ..write('id: $id, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, $driftBlobEquality.hash(payload));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncSetting &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.payload, this.payload));
}

class SyncSettingsCompanion extends UpdateCompanion<SyncSetting> {
  final Value<String> id;
  final Value<Uint8List> payload;
  final Value<int> rowid;
  const SyncSettingsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncSettingsCompanion.insert({
    required String id,
    required Uint8List payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload);
  static Insertable<SyncSetting> custom({
    Expression<String>? id,
    Expression<Uint8List>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncSettingsCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? payload,
    Value<int>? rowid,
  }) {
    return SyncSettingsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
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
          ..write('payload: $payload, ')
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
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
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
    payload,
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
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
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
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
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
  final Uint8List payload;
  final bool isUploaded;
  final bool isDownloaded;
  final bool isPinned;
  const LocalBlob({
    required this.id,
    required this.payload,
    required this.isUploaded,
    required this.isDownloaded,
    required this.isPinned,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<Uint8List>(payload);
    map['is_uploaded'] = Variable<bool>(isUploaded);
    map['is_downloaded'] = Variable<bool>(isDownloaded);
    map['is_pinned'] = Variable<bool>(isPinned);
    return map;
  }

  LocalBlobsCompanion toCompanion(bool nullToAbsent) {
    return LocalBlobsCompanion(
      id: Value(id),
      payload: Value(payload),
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
      payload: serializer.fromJson<Uint8List>(json['payload']),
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
      'payload': serializer.toJson<Uint8List>(payload),
      'isUploaded': serializer.toJson<bool>(isUploaded),
      'isDownloaded': serializer.toJson<bool>(isDownloaded),
      'isPinned': serializer.toJson<bool>(isPinned),
    };
  }

  LocalBlob copyWith({
    String? id,
    Uint8List? payload,
    bool? isUploaded,
    bool? isDownloaded,
    bool? isPinned,
  }) => LocalBlob(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    isUploaded: isUploaded ?? this.isUploaded,
    isDownloaded: isDownloaded ?? this.isDownloaded,
    isPinned: isPinned ?? this.isPinned,
  );
  LocalBlob copyWithCompanion(LocalBlobsCompanion data) {
    return LocalBlob(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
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
          ..write('payload: $payload, ')
          ..write('isUploaded: $isUploaded, ')
          ..write('isDownloaded: $isDownloaded, ')
          ..write('isPinned: $isPinned')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    $driftBlobEquality.hash(payload),
    isUploaded,
    isDownloaded,
    isPinned,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalBlob &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.isUploaded == this.isUploaded &&
          other.isDownloaded == this.isDownloaded &&
          other.isPinned == this.isPinned);
}

class LocalBlobsCompanion extends UpdateCompanion<LocalBlob> {
  final Value<String> id;
  final Value<Uint8List> payload;
  final Value<bool> isUploaded;
  final Value<bool> isDownloaded;
  final Value<bool> isPinned;
  final Value<int> rowid;
  const LocalBlobsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.isUploaded = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalBlobsCompanion.insert({
    required String id,
    required Uint8List payload,
    this.isUploaded = const Value.absent(),
    this.isDownloaded = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload);
  static Insertable<LocalBlob> custom({
    Expression<String>? id,
    Expression<Uint8List>? payload,
    Expression<bool>? isUploaded,
    Expression<bool>? isDownloaded,
    Expression<bool>? isPinned,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (isUploaded != null) 'is_uploaded': isUploaded,
      if (isDownloaded != null) 'is_downloaded': isDownloaded,
      if (isPinned != null) 'is_pinned': isPinned,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalBlobsCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? payload,
    Value<bool>? isUploaded,
    Value<bool>? isDownloaded,
    Value<bool>? isPinned,
    Value<int>? rowid,
  }) {
    return LocalBlobsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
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
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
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
          ..write('payload: $payload, ')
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
      required Uint8List payload,
      Value<bool> isDirty,
      Value<String> remoteEtag,
      required String orderId,
      required Uint8List orderPayload,
      Value<bool> orderIsDirty,
      Value<String> orderRemoteEtag,
      Value<int> rowid,
    });
typedef $$EncryptedNotesTableUpdateCompanionBuilder =
    EncryptedNotesCompanion Function({
      Value<String> id,
      Value<Uint8List> payload,
      Value<bool> isDirty,
      Value<String> remoteEtag,
      Value<String> orderId,
      Value<Uint8List> orderPayload,
      Value<bool> orderIsDirty,
      Value<String> orderRemoteEtag,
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

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get orderPayload => $composableBuilder(
    column: $table.orderPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get orderIsDirty => $composableBuilder(
    column: $table.orderIsDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderRemoteEtag => $composableBuilder(
    column: $table.orderRemoteEtag,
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

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get orderPayload => $composableBuilder(
    column: $table.orderPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get orderIsDirty => $composableBuilder(
    column: $table.orderIsDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderRemoteEtag => $composableBuilder(
    column: $table.orderRemoteEtag,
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

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orderId =>
      $composableBuilder(column: $table.orderId, builder: (column) => column);

  GeneratedColumn<Uint8List> get orderPayload => $composableBuilder(
    column: $table.orderPayload,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get orderIsDirty => $composableBuilder(
    column: $table.orderIsDirty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orderRemoteEtag => $composableBuilder(
    column: $table.orderRemoteEtag,
    builder: (column) => column,
  );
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
                Value<Uint8List> payload = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<String> remoteEtag = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<Uint8List> orderPayload = const Value.absent(),
                Value<bool> orderIsDirty = const Value.absent(),
                Value<String> orderRemoteEtag = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion(
                id: id,
                payload: payload,
                isDirty: isDirty,
                remoteEtag: remoteEtag,
                orderId: orderId,
                orderPayload: orderPayload,
                orderIsDirty: orderIsDirty,
                orderRemoteEtag: orderRemoteEtag,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List payload,
                Value<bool> isDirty = const Value.absent(),
                Value<String> remoteEtag = const Value.absent(),
                required String orderId,
                required Uint8List orderPayload,
                Value<bool> orderIsDirty = const Value.absent(),
                Value<String> orderRemoteEtag = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedNotesCompanion.insert(
                id: id,
                payload: payload,
                isDirty: isDirty,
                remoteEtag: remoteEtag,
                orderId: orderId,
                orderPayload: orderPayload,
                orderIsDirty: orderIsDirty,
                orderRemoteEtag: orderRemoteEtag,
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
      required String noteIdHash,
      required Uint8List payload,
      Value<bool> isDirty,
      Value<String> remoteEtag,
      Value<int> rowid,
    });
typedef $$EncryptedBlocksTableUpdateCompanionBuilder =
    EncryptedBlocksCompanion Function({
      Value<String> id,
      Value<String> noteIdHash,
      Value<Uint8List> payload,
      Value<bool> isDirty,
      Value<String> remoteEtag,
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

  ColumnFilters<String> get noteIdHash => $composableBuilder(
    column: $table.noteIdHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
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

  ColumnOrderings<String> get noteIdHash => $composableBuilder(
    column: $table.noteIdHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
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

  GeneratedColumn<String> get noteIdHash => $composableBuilder(
    column: $table.noteIdHash,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<String> get remoteEtag => $composableBuilder(
    column: $table.remoteEtag,
    builder: (column) => column,
  );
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
                Value<String> noteIdHash = const Value.absent(),
                Value<Uint8List> payload = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<String> remoteEtag = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedBlocksCompanion(
                id: id,
                noteIdHash: noteIdHash,
                payload: payload,
                isDirty: isDirty,
                remoteEtag: remoteEtag,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String noteIdHash,
                required Uint8List payload,
                Value<bool> isDirty = const Value.absent(),
                Value<String> remoteEtag = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EncryptedBlocksCompanion.insert(
                id: id,
                noteIdHash: noteIdHash,
                payload: payload,
                isDirty: isDirty,
                remoteEtag: remoteEtag,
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
      required Uint8List payload,
      Value<int> rowid,
    });
typedef $$SyncSettingsTableUpdateCompanionBuilder =
    SyncSettingsCompanion Function({
      Value<String> id,
      Value<Uint8List> payload,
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

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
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

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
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

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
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
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<Uint8List> payload = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncSettingsCompanion(id: id, payload: payload, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List payload,
                Value<int> rowid = const Value.absent(),
              }) => SyncSettingsCompanion.insert(
                id: id,
                payload: payload,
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
  required Uint8List payload,
  Value<bool> isUploaded,
  Value<bool> isDownloaded,
  Value<bool> isPinned,
  Value<int> rowid,
});
typedef $$LocalBlobsTableUpdateCompanionBuilder = LocalBlobsCompanion Function({
  Value<String> id,
  Value<Uint8List> payload,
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

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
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

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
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

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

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
                Value<Uint8List> payload = const Value.absent(),
                Value<bool> isUploaded = const Value.absent(),
                Value<bool> isDownloaded = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBlobsCompanion(
                id: id,
                payload: payload,
                isUploaded: isUploaded,
                isDownloaded: isDownloaded,
                isPinned: isPinned,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List payload,
                Value<bool> isUploaded = const Value.absent(),
                Value<bool> isDownloaded = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBlobsCompanion.insert(
                id: id,
                payload: payload,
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
