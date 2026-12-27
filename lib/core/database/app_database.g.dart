// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalProfilesTable extends LocalProfiles
    with TableInfo<$LocalProfilesTable, LocalProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ageYearsMeta = const VerificationMeta(
    'ageYears',
  );
  @override
  late final GeneratedColumn<int> ageYears = GeneratedColumn<int>(
    'age_years',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightCmMeta = const VerificationMeta(
    'heightCm',
  );
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
    'height_cm',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta(
    'weightKg',
  );
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _goalsJsonMeta = const VerificationMeta(
    'goalsJson',
  );
  @override
  late final GeneratedColumn<String> goalsJson = GeneratedColumn<String>(
    'goals_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activityLevelMeta = const VerificationMeta(
    'activityLevel',
  );
  @override
  late final GeneratedColumn<String> activityLevel = GeneratedColumn<String>(
    'activity_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nutritionPreferencesJsonMeta =
      const VerificationMeta('nutritionPreferencesJson');
  @override
  late final GeneratedColumn<String> nutritionPreferencesJson =
      GeneratedColumn<String>(
        'nutrition_preferences_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _languageCodeMeta = const VerificationMeta(
    'languageCode',
  );
  @override
  late final GeneratedColumn<String> languageCode = GeneratedColumn<String>(
    'language_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _dietaryIdentityMeta = const VerificationMeta(
    'dietaryIdentity',
  );
  @override
  late final GeneratedColumn<String> dietaryIdentity = GeneratedColumn<String>(
    'dietary_identity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notificationPreferencesJsonMeta =
      const VerificationMeta('notificationPreferencesJson');
  @override
  late final GeneratedColumn<String> notificationPreferencesJson =
      GeneratedColumn<String>(
        'notification_preferences_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _doshaPreferenceMeta = const VerificationMeta(
    'doshaPreference',
  );
  @override
  late final GeneratedColumn<String> doshaPreference = GeneratedColumn<String>(
    'dosha_preference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _healthSyncEnabledMeta = const VerificationMeta(
    'healthSyncEnabled',
  );
  @override
  late final GeneratedColumn<bool> healthSyncEnabled = GeneratedColumn<bool>(
    'health_sync_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("health_sync_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _consentAcceptedAtMeta = const VerificationMeta(
    'consentAcceptedAt',
  );
  @override
  late final GeneratedColumn<DateTime> consentAcceptedAt =
      GeneratedColumn<DateTime>(
        'consent_accepted_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isSyncedMeta = const VerificationMeta(
    'isSynced',
  );
  @override
  late final GeneratedColumn<bool> isSynced = GeneratedColumn<bool>(
    'is_synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    displayName,
    ageYears,
    sex,
    heightCm,
    weightKg,
    goalsJson,
    activityLevel,
    nutritionPreferencesJson,
    languageCode,
    dietaryIdentity,
    notificationPreferencesJson,
    doshaPreference,
    healthSyncEnabled,
    consentAcceptedAt,
    isSynced,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('age_years')) {
      context.handle(
        _ageYearsMeta,
        ageYears.isAcceptableOrUnknown(data['age_years']!, _ageYearsMeta),
      );
    } else if (isInserting) {
      context.missing(_ageYearsMeta);
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    } else if (isInserting) {
      context.missing(_sexMeta);
    }
    if (data.containsKey('height_cm')) {
      context.handle(
        _heightCmMeta,
        heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta),
      );
    } else if (isInserting) {
      context.missing(_heightCmMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(
        _weightKgMeta,
        weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta),
      );
    } else if (isInserting) {
      context.missing(_weightKgMeta);
    }
    if (data.containsKey('goals_json')) {
      context.handle(
        _goalsJsonMeta,
        goalsJson.isAcceptableOrUnknown(data['goals_json']!, _goalsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_goalsJsonMeta);
    }
    if (data.containsKey('activity_level')) {
      context.handle(
        _activityLevelMeta,
        activityLevel.isAcceptableOrUnknown(
          data['activity_level']!,
          _activityLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_activityLevelMeta);
    }
    if (data.containsKey('nutrition_preferences_json')) {
      context.handle(
        _nutritionPreferencesJsonMeta,
        nutritionPreferencesJson.isAcceptableOrUnknown(
          data['nutrition_preferences_json']!,
          _nutritionPreferencesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nutritionPreferencesJsonMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
        _languageCodeMeta,
        languageCode.isAcceptableOrUnknown(
          data['language_code']!,
          _languageCodeMeta,
        ),
      );
    }
    if (data.containsKey('dietary_identity')) {
      context.handle(
        _dietaryIdentityMeta,
        dietaryIdentity.isAcceptableOrUnknown(
          data['dietary_identity']!,
          _dietaryIdentityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dietaryIdentityMeta);
    }
    if (data.containsKey('notification_preferences_json')) {
      context.handle(
        _notificationPreferencesJsonMeta,
        notificationPreferencesJson.isAcceptableOrUnknown(
          data['notification_preferences_json']!,
          _notificationPreferencesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationPreferencesJsonMeta);
    }
    if (data.containsKey('dosha_preference')) {
      context.handle(
        _doshaPreferenceMeta,
        doshaPreference.isAcceptableOrUnknown(
          data['dosha_preference']!,
          _doshaPreferenceMeta,
        ),
      );
    }
    if (data.containsKey('health_sync_enabled')) {
      context.handle(
        _healthSyncEnabledMeta,
        healthSyncEnabled.isAcceptableOrUnknown(
          data['health_sync_enabled']!,
          _healthSyncEnabledMeta,
        ),
      );
    }
    if (data.containsKey('consent_accepted_at')) {
      context.handle(
        _consentAcceptedAtMeta,
        consentAcceptedAt.isAcceptableOrUnknown(
          data['consent_accepted_at']!,
          _consentAcceptedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_synced')) {
      context.handle(
        _isSyncedMeta,
        isSynced.isAcceptableOrUnknown(data['is_synced']!, _isSyncedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  LocalProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      ageYears: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}age_years'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      )!,
      heightCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_cm'],
      )!,
      weightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_kg'],
      )!,
      goalsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goals_json'],
      )!,
      activityLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_level'],
      )!,
      nutritionPreferencesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nutrition_preferences_json'],
      )!,
      languageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language_code'],
      )!,
      dietaryIdentity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dietary_identity'],
      )!,
      notificationPreferencesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_preferences_json'],
      )!,
      doshaPreference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dosha_preference'],
      ),
      healthSyncEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}health_sync_enabled'],
      )!,
      consentAcceptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}consent_accepted_at'],
      ),
      isSynced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_synced'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalProfilesTable createAlias(String alias) {
    return $LocalProfilesTable(attachedDatabase, alias);
  }
}

class LocalProfile extends DataClass implements Insertable<LocalProfile> {
  final String userId;
  final String? displayName;
  final int ageYears;
  final String sex;
  final double heightCm;
  final double weightKg;
  final String goalsJson;
  final String activityLevel;
  final String nutritionPreferencesJson;
  final String languageCode;
  final String dietaryIdentity;
  final String notificationPreferencesJson;
  final String? doshaPreference;
  final bool healthSyncEnabled;
  final DateTime? consentAcceptedAt;
  final bool isSynced;
  final DateTime updatedAt;
  const LocalProfile({
    required this.userId,
    this.displayName,
    required this.ageYears,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.goalsJson,
    required this.activityLevel,
    required this.nutritionPreferencesJson,
    required this.languageCode,
    required this.dietaryIdentity,
    required this.notificationPreferencesJson,
    this.doshaPreference,
    required this.healthSyncEnabled,
    this.consentAcceptedAt,
    required this.isSynced,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['age_years'] = Variable<int>(ageYears);
    map['sex'] = Variable<String>(sex);
    map['height_cm'] = Variable<double>(heightCm);
    map['weight_kg'] = Variable<double>(weightKg);
    map['goals_json'] = Variable<String>(goalsJson);
    map['activity_level'] = Variable<String>(activityLevel);
    map['nutrition_preferences_json'] = Variable<String>(
      nutritionPreferencesJson,
    );
    map['language_code'] = Variable<String>(languageCode);
    map['dietary_identity'] = Variable<String>(dietaryIdentity);
    map['notification_preferences_json'] = Variable<String>(
      notificationPreferencesJson,
    );
    if (!nullToAbsent || doshaPreference != null) {
      map['dosha_preference'] = Variable<String>(doshaPreference);
    }
    map['health_sync_enabled'] = Variable<bool>(healthSyncEnabled);
    if (!nullToAbsent || consentAcceptedAt != null) {
      map['consent_accepted_at'] = Variable<DateTime>(consentAcceptedAt);
    }
    map['is_synced'] = Variable<bool>(isSynced);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalProfilesCompanion toCompanion(bool nullToAbsent) {
    return LocalProfilesCompanion(
      userId: Value(userId),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      ageYears: Value(ageYears),
      sex: Value(sex),
      heightCm: Value(heightCm),
      weightKg: Value(weightKg),
      goalsJson: Value(goalsJson),
      activityLevel: Value(activityLevel),
      nutritionPreferencesJson: Value(nutritionPreferencesJson),
      languageCode: Value(languageCode),
      dietaryIdentity: Value(dietaryIdentity),
      notificationPreferencesJson: Value(notificationPreferencesJson),
      doshaPreference: doshaPreference == null && nullToAbsent
          ? const Value.absent()
          : Value(doshaPreference),
      healthSyncEnabled: Value(healthSyncEnabled),
      consentAcceptedAt: consentAcceptedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(consentAcceptedAt),
      isSynced: Value(isSynced),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProfile(
      userId: serializer.fromJson<String>(json['userId']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      ageYears: serializer.fromJson<int>(json['ageYears']),
      sex: serializer.fromJson<String>(json['sex']),
      heightCm: serializer.fromJson<double>(json['heightCm']),
      weightKg: serializer.fromJson<double>(json['weightKg']),
      goalsJson: serializer.fromJson<String>(json['goalsJson']),
      activityLevel: serializer.fromJson<String>(json['activityLevel']),
      nutritionPreferencesJson: serializer.fromJson<String>(
        json['nutritionPreferencesJson'],
      ),
      languageCode: serializer.fromJson<String>(json['languageCode']),
      dietaryIdentity: serializer.fromJson<String>(json['dietaryIdentity']),
      notificationPreferencesJson: serializer.fromJson<String>(
        json['notificationPreferencesJson'],
      ),
      doshaPreference: serializer.fromJson<String?>(json['doshaPreference']),
      healthSyncEnabled: serializer.fromJson<bool>(json['healthSyncEnabled']),
      consentAcceptedAt: serializer.fromJson<DateTime?>(
        json['consentAcceptedAt'],
      ),
      isSynced: serializer.fromJson<bool>(json['isSynced']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'displayName': serializer.toJson<String?>(displayName),
      'ageYears': serializer.toJson<int>(ageYears),
      'sex': serializer.toJson<String>(sex),
      'heightCm': serializer.toJson<double>(heightCm),
      'weightKg': serializer.toJson<double>(weightKg),
      'goalsJson': serializer.toJson<String>(goalsJson),
      'activityLevel': serializer.toJson<String>(activityLevel),
      'nutritionPreferencesJson': serializer.toJson<String>(
        nutritionPreferencesJson,
      ),
      'languageCode': serializer.toJson<String>(languageCode),
      'dietaryIdentity': serializer.toJson<String>(dietaryIdentity),
      'notificationPreferencesJson': serializer.toJson<String>(
        notificationPreferencesJson,
      ),
      'doshaPreference': serializer.toJson<String?>(doshaPreference),
      'healthSyncEnabled': serializer.toJson<bool>(healthSyncEnabled),
      'consentAcceptedAt': serializer.toJson<DateTime?>(consentAcceptedAt),
      'isSynced': serializer.toJson<bool>(isSynced),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalProfile copyWith({
    String? userId,
    Value<String?> displayName = const Value.absent(),
    int? ageYears,
    String? sex,
    double? heightCm,
    double? weightKg,
    String? goalsJson,
    String? activityLevel,
    String? nutritionPreferencesJson,
    String? languageCode,
    String? dietaryIdentity,
    String? notificationPreferencesJson,
    Value<String?> doshaPreference = const Value.absent(),
    bool? healthSyncEnabled,
    Value<DateTime?> consentAcceptedAt = const Value.absent(),
    bool? isSynced,
    DateTime? updatedAt,
  }) => LocalProfile(
    userId: userId ?? this.userId,
    displayName: displayName.present ? displayName.value : this.displayName,
    ageYears: ageYears ?? this.ageYears,
    sex: sex ?? this.sex,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    goalsJson: goalsJson ?? this.goalsJson,
    activityLevel: activityLevel ?? this.activityLevel,
    nutritionPreferencesJson:
        nutritionPreferencesJson ?? this.nutritionPreferencesJson,
    languageCode: languageCode ?? this.languageCode,
    dietaryIdentity: dietaryIdentity ?? this.dietaryIdentity,
    notificationPreferencesJson:
        notificationPreferencesJson ?? this.notificationPreferencesJson,
    doshaPreference: doshaPreference.present
        ? doshaPreference.value
        : this.doshaPreference,
    healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
    consentAcceptedAt: consentAcceptedAt.present
        ? consentAcceptedAt.value
        : this.consentAcceptedAt,
    isSynced: isSynced ?? this.isSynced,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalProfile copyWithCompanion(LocalProfilesCompanion data) {
    return LocalProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      ageYears: data.ageYears.present ? data.ageYears.value : this.ageYears,
      sex: data.sex.present ? data.sex.value : this.sex,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      goalsJson: data.goalsJson.present ? data.goalsJson.value : this.goalsJson,
      activityLevel: data.activityLevel.present
          ? data.activityLevel.value
          : this.activityLevel,
      nutritionPreferencesJson: data.nutritionPreferencesJson.present
          ? data.nutritionPreferencesJson.value
          : this.nutritionPreferencesJson,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      dietaryIdentity: data.dietaryIdentity.present
          ? data.dietaryIdentity.value
          : this.dietaryIdentity,
      notificationPreferencesJson: data.notificationPreferencesJson.present
          ? data.notificationPreferencesJson.value
          : this.notificationPreferencesJson,
      doshaPreference: data.doshaPreference.present
          ? data.doshaPreference.value
          : this.doshaPreference,
      healthSyncEnabled: data.healthSyncEnabled.present
          ? data.healthSyncEnabled.value
          : this.healthSyncEnabled,
      consentAcceptedAt: data.consentAcceptedAt.present
          ? data.consentAcceptedAt.value
          : this.consentAcceptedAt,
      isSynced: data.isSynced.present ? data.isSynced.value : this.isSynced,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfile(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('ageYears: $ageYears, ')
          ..write('sex: $sex, ')
          ..write('heightCm: $heightCm, ')
          ..write('weightKg: $weightKg, ')
          ..write('goalsJson: $goalsJson, ')
          ..write('activityLevel: $activityLevel, ')
          ..write('nutritionPreferencesJson: $nutritionPreferencesJson, ')
          ..write('languageCode: $languageCode, ')
          ..write('dietaryIdentity: $dietaryIdentity, ')
          ..write('notificationPreferencesJson: $notificationPreferencesJson, ')
          ..write('doshaPreference: $doshaPreference, ')
          ..write('healthSyncEnabled: $healthSyncEnabled, ')
          ..write('consentAcceptedAt: $consentAcceptedAt, ')
          ..write('isSynced: $isSynced, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    displayName,
    ageYears,
    sex,
    heightCm,
    weightKg,
    goalsJson,
    activityLevel,
    nutritionPreferencesJson,
    languageCode,
    dietaryIdentity,
    notificationPreferencesJson,
    doshaPreference,
    healthSyncEnabled,
    consentAcceptedAt,
    isSynced,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProfile &&
          other.userId == this.userId &&
          other.displayName == this.displayName &&
          other.ageYears == this.ageYears &&
          other.sex == this.sex &&
          other.heightCm == this.heightCm &&
          other.weightKg == this.weightKg &&
          other.goalsJson == this.goalsJson &&
          other.activityLevel == this.activityLevel &&
          other.nutritionPreferencesJson == this.nutritionPreferencesJson &&
          other.languageCode == this.languageCode &&
          other.dietaryIdentity == this.dietaryIdentity &&
          other.notificationPreferencesJson ==
              this.notificationPreferencesJson &&
          other.doshaPreference == this.doshaPreference &&
          other.healthSyncEnabled == this.healthSyncEnabled &&
          other.consentAcceptedAt == this.consentAcceptedAt &&
          other.isSynced == this.isSynced &&
          other.updatedAt == this.updatedAt);
}

class LocalProfilesCompanion extends UpdateCompanion<LocalProfile> {
  final Value<String> userId;
  final Value<String?> displayName;
  final Value<int> ageYears;
  final Value<String> sex;
  final Value<double> heightCm;
  final Value<double> weightKg;
  final Value<String> goalsJson;
  final Value<String> activityLevel;
  final Value<String> nutritionPreferencesJson;
  final Value<String> languageCode;
  final Value<String> dietaryIdentity;
  final Value<String> notificationPreferencesJson;
  final Value<String?> doshaPreference;
  final Value<bool> healthSyncEnabled;
  final Value<DateTime?> consentAcceptedAt;
  final Value<bool> isSynced;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalProfilesCompanion({
    this.userId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.ageYears = const Value.absent(),
    this.sex = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.goalsJson = const Value.absent(),
    this.activityLevel = const Value.absent(),
    this.nutritionPreferencesJson = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.dietaryIdentity = const Value.absent(),
    this.notificationPreferencesJson = const Value.absent(),
    this.doshaPreference = const Value.absent(),
    this.healthSyncEnabled = const Value.absent(),
    this.consentAcceptedAt = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProfilesCompanion.insert({
    required String userId,
    this.displayName = const Value.absent(),
    required int ageYears,
    required String sex,
    required double heightCm,
    required double weightKg,
    required String goalsJson,
    required String activityLevel,
    required String nutritionPreferencesJson,
    this.languageCode = const Value.absent(),
    required String dietaryIdentity,
    required String notificationPreferencesJson,
    this.doshaPreference = const Value.absent(),
    this.healthSyncEnabled = const Value.absent(),
    this.consentAcceptedAt = const Value.absent(),
    this.isSynced = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       ageYears = Value(ageYears),
       sex = Value(sex),
       heightCm = Value(heightCm),
       weightKg = Value(weightKg),
       goalsJson = Value(goalsJson),
       activityLevel = Value(activityLevel),
       nutritionPreferencesJson = Value(nutritionPreferencesJson),
       dietaryIdentity = Value(dietaryIdentity),
       notificationPreferencesJson = Value(notificationPreferencesJson),
       updatedAt = Value(updatedAt);
  static Insertable<LocalProfile> custom({
    Expression<String>? userId,
    Expression<String>? displayName,
    Expression<int>? ageYears,
    Expression<String>? sex,
    Expression<double>? heightCm,
    Expression<double>? weightKg,
    Expression<String>? goalsJson,
    Expression<String>? activityLevel,
    Expression<String>? nutritionPreferencesJson,
    Expression<String>? languageCode,
    Expression<String>? dietaryIdentity,
    Expression<String>? notificationPreferencesJson,
    Expression<String>? doshaPreference,
    Expression<bool>? healthSyncEnabled,
    Expression<DateTime>? consentAcceptedAt,
    Expression<bool>? isSynced,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (displayName != null) 'display_name': displayName,
      if (ageYears != null) 'age_years': ageYears,
      if (sex != null) 'sex': sex,
      if (heightCm != null) 'height_cm': heightCm,
      if (weightKg != null) 'weight_kg': weightKg,
      if (goalsJson != null) 'goals_json': goalsJson,
      if (activityLevel != null) 'activity_level': activityLevel,
      if (nutritionPreferencesJson != null)
        'nutrition_preferences_json': nutritionPreferencesJson,
      if (languageCode != null) 'language_code': languageCode,
      if (dietaryIdentity != null) 'dietary_identity': dietaryIdentity,
      if (notificationPreferencesJson != null)
        'notification_preferences_json': notificationPreferencesJson,
      if (doshaPreference != null) 'dosha_preference': doshaPreference,
      if (healthSyncEnabled != null) 'health_sync_enabled': healthSyncEnabled,
      if (consentAcceptedAt != null) 'consent_accepted_at': consentAcceptedAt,
      if (isSynced != null) 'is_synced': isSynced,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProfilesCompanion copyWith({
    Value<String>? userId,
    Value<String?>? displayName,
    Value<int>? ageYears,
    Value<String>? sex,
    Value<double>? heightCm,
    Value<double>? weightKg,
    Value<String>? goalsJson,
    Value<String>? activityLevel,
    Value<String>? nutritionPreferencesJson,
    Value<String>? languageCode,
    Value<String>? dietaryIdentity,
    Value<String>? notificationPreferencesJson,
    Value<String?>? doshaPreference,
    Value<bool>? healthSyncEnabled,
    Value<DateTime?>? consentAcceptedAt,
    Value<bool>? isSynced,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalProfilesCompanion(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      ageYears: ageYears ?? this.ageYears,
      sex: sex ?? this.sex,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goalsJson: goalsJson ?? this.goalsJson,
      activityLevel: activityLevel ?? this.activityLevel,
      nutritionPreferencesJson:
          nutritionPreferencesJson ?? this.nutritionPreferencesJson,
      languageCode: languageCode ?? this.languageCode,
      dietaryIdentity: dietaryIdentity ?? this.dietaryIdentity,
      notificationPreferencesJson:
          notificationPreferencesJson ?? this.notificationPreferencesJson,
      doshaPreference: doshaPreference ?? this.doshaPreference,
      healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (ageYears.present) {
      map['age_years'] = Variable<int>(ageYears.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (goalsJson.present) {
      map['goals_json'] = Variable<String>(goalsJson.value);
    }
    if (activityLevel.present) {
      map['activity_level'] = Variable<String>(activityLevel.value);
    }
    if (nutritionPreferencesJson.present) {
      map['nutrition_preferences_json'] = Variable<String>(
        nutritionPreferencesJson.value,
      );
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (dietaryIdentity.present) {
      map['dietary_identity'] = Variable<String>(dietaryIdentity.value);
    }
    if (notificationPreferencesJson.present) {
      map['notification_preferences_json'] = Variable<String>(
        notificationPreferencesJson.value,
      );
    }
    if (doshaPreference.present) {
      map['dosha_preference'] = Variable<String>(doshaPreference.value);
    }
    if (healthSyncEnabled.present) {
      map['health_sync_enabled'] = Variable<bool>(healthSyncEnabled.value);
    }
    if (consentAcceptedAt.present) {
      map['consent_accepted_at'] = Variable<DateTime>(consentAcceptedAt.value);
    }
    if (isSynced.present) {
      map['is_synced'] = Variable<bool>(isSynced.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('ageYears: $ageYears, ')
          ..write('sex: $sex, ')
          ..write('heightCm: $heightCm, ')
          ..write('weightKg: $weightKg, ')
          ..write('goalsJson: $goalsJson, ')
          ..write('activityLevel: $activityLevel, ')
          ..write('nutritionPreferencesJson: $nutritionPreferencesJson, ')
          ..write('languageCode: $languageCode, ')
          ..write('dietaryIdentity: $dietaryIdentity, ')
          ..write('notificationPreferencesJson: $notificationPreferencesJson, ')
          ..write('doshaPreference: $doshaPreference, ')
          ..write('healthSyncEnabled: $healthSyncEnabled, ')
          ..write('consentAcceptedAt: $consentAcceptedAt, ')
          ..write('isSynced: $isSynced, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalWellnessProfilesTable extends LocalWellnessProfiles
    with TableInfo<$LocalWellnessProfilesTable, LocalWellnessProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalWellnessProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answersJsonMeta = const VerificationMeta(
    'answersJson',
  );
  @override
  late final GeneratedColumn<String> answersJson = GeneratedColumn<String>(
    'answers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreBreakdownJsonMeta =
      const VerificationMeta('scoreBreakdownJson');
  @override
  late final GeneratedColumn<String> scoreBreakdownJson =
      GeneratedColumn<String>(
        'score_breakdown_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recommendationsJsonMeta =
      const VerificationMeta('recommendationsJson');
  @override
  late final GeneratedColumn<String> recommendationsJson =
      GeneratedColumn<String>(
        'recommendations_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _isSkippedMeta = const VerificationMeta(
    'isSkipped',
  );
  @override
  late final GeneratedColumn<bool> isSkipped = GeneratedColumn<bool>(
    'is_skipped',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_skipped" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    answersJson,
    scoreBreakdownJson,
    recommendationsJson,
    isSkipped,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_wellness_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalWellnessProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('answers_json')) {
      context.handle(
        _answersJsonMeta,
        answersJson.isAcceptableOrUnknown(
          data['answers_json']!,
          _answersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_answersJsonMeta);
    }
    if (data.containsKey('score_breakdown_json')) {
      context.handle(
        _scoreBreakdownJsonMeta,
        scoreBreakdownJson.isAcceptableOrUnknown(
          data['score_breakdown_json']!,
          _scoreBreakdownJsonMeta,
        ),
      );
    }
    if (data.containsKey('recommendations_json')) {
      context.handle(
        _recommendationsJsonMeta,
        recommendationsJson.isAcceptableOrUnknown(
          data['recommendations_json']!,
          _recommendationsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recommendationsJsonMeta);
    }
    if (data.containsKey('is_skipped')) {
      context.handle(
        _isSkippedMeta,
        isSkipped.isAcceptableOrUnknown(data['is_skipped']!, _isSkippedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  LocalWellnessProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalWellnessProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      answersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answers_json'],
      )!,
      scoreBreakdownJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}score_breakdown_json'],
      ),
      recommendationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recommendations_json'],
      )!,
      isSkipped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_skipped'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalWellnessProfilesTable createAlias(String alias) {
    return $LocalWellnessProfilesTable(attachedDatabase, alias);
  }
}

class LocalWellnessProfile extends DataClass
    implements Insertable<LocalWellnessProfile> {
  final String userId;
  final String answersJson;
  final String? scoreBreakdownJson;
  final String recommendationsJson;
  final bool isSkipped;
  final DateTime updatedAt;
  const LocalWellnessProfile({
    required this.userId,
    required this.answersJson,
    this.scoreBreakdownJson,
    required this.recommendationsJson,
    required this.isSkipped,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['answers_json'] = Variable<String>(answersJson);
    if (!nullToAbsent || scoreBreakdownJson != null) {
      map['score_breakdown_json'] = Variable<String>(scoreBreakdownJson);
    }
    map['recommendations_json'] = Variable<String>(recommendationsJson);
    map['is_skipped'] = Variable<bool>(isSkipped);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalWellnessProfilesCompanion toCompanion(bool nullToAbsent) {
    return LocalWellnessProfilesCompanion(
      userId: Value(userId),
      answersJson: Value(answersJson),
      scoreBreakdownJson: scoreBreakdownJson == null && nullToAbsent
          ? const Value.absent()
          : Value(scoreBreakdownJson),
      recommendationsJson: Value(recommendationsJson),
      isSkipped: Value(isSkipped),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalWellnessProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalWellnessProfile(
      userId: serializer.fromJson<String>(json['userId']),
      answersJson: serializer.fromJson<String>(json['answersJson']),
      scoreBreakdownJson: serializer.fromJson<String?>(
        json['scoreBreakdownJson'],
      ),
      recommendationsJson: serializer.fromJson<String>(
        json['recommendationsJson'],
      ),
      isSkipped: serializer.fromJson<bool>(json['isSkipped']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'answersJson': serializer.toJson<String>(answersJson),
      'scoreBreakdownJson': serializer.toJson<String?>(scoreBreakdownJson),
      'recommendationsJson': serializer.toJson<String>(recommendationsJson),
      'isSkipped': serializer.toJson<bool>(isSkipped),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalWellnessProfile copyWith({
    String? userId,
    String? answersJson,
    Value<String?> scoreBreakdownJson = const Value.absent(),
    String? recommendationsJson,
    bool? isSkipped,
    DateTime? updatedAt,
  }) => LocalWellnessProfile(
    userId: userId ?? this.userId,
    answersJson: answersJson ?? this.answersJson,
    scoreBreakdownJson: scoreBreakdownJson.present
        ? scoreBreakdownJson.value
        : this.scoreBreakdownJson,
    recommendationsJson: recommendationsJson ?? this.recommendationsJson,
    isSkipped: isSkipped ?? this.isSkipped,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalWellnessProfile copyWithCompanion(LocalWellnessProfilesCompanion data) {
    return LocalWellnessProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      answersJson: data.answersJson.present
          ? data.answersJson.value
          : this.answersJson,
      scoreBreakdownJson: data.scoreBreakdownJson.present
          ? data.scoreBreakdownJson.value
          : this.scoreBreakdownJson,
      recommendationsJson: data.recommendationsJson.present
          ? data.recommendationsJson.value
          : this.recommendationsJson,
      isSkipped: data.isSkipped.present ? data.isSkipped.value : this.isSkipped,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalWellnessProfile(')
          ..write('userId: $userId, ')
          ..write('answersJson: $answersJson, ')
          ..write('scoreBreakdownJson: $scoreBreakdownJson, ')
          ..write('recommendationsJson: $recommendationsJson, ')
          ..write('isSkipped: $isSkipped, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    answersJson,
    scoreBreakdownJson,
    recommendationsJson,
    isSkipped,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalWellnessProfile &&
          other.userId == this.userId &&
          other.answersJson == this.answersJson &&
          other.scoreBreakdownJson == this.scoreBreakdownJson &&
          other.recommendationsJson == this.recommendationsJson &&
          other.isSkipped == this.isSkipped &&
          other.updatedAt == this.updatedAt);
}

class LocalWellnessProfilesCompanion
    extends UpdateCompanion<LocalWellnessProfile> {
  final Value<String> userId;
  final Value<String> answersJson;
  final Value<String?> scoreBreakdownJson;
  final Value<String> recommendationsJson;
  final Value<bool> isSkipped;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalWellnessProfilesCompanion({
    this.userId = const Value.absent(),
    this.answersJson = const Value.absent(),
    this.scoreBreakdownJson = const Value.absent(),
    this.recommendationsJson = const Value.absent(),
    this.isSkipped = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalWellnessProfilesCompanion.insert({
    required String userId,
    required String answersJson,
    this.scoreBreakdownJson = const Value.absent(),
    required String recommendationsJson,
    this.isSkipped = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       answersJson = Value(answersJson),
       recommendationsJson = Value(recommendationsJson),
       updatedAt = Value(updatedAt);
  static Insertable<LocalWellnessProfile> custom({
    Expression<String>? userId,
    Expression<String>? answersJson,
    Expression<String>? scoreBreakdownJson,
    Expression<String>? recommendationsJson,
    Expression<bool>? isSkipped,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (answersJson != null) 'answers_json': answersJson,
      if (scoreBreakdownJson != null)
        'score_breakdown_json': scoreBreakdownJson,
      if (recommendationsJson != null)
        'recommendations_json': recommendationsJson,
      if (isSkipped != null) 'is_skipped': isSkipped,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalWellnessProfilesCompanion copyWith({
    Value<String>? userId,
    Value<String>? answersJson,
    Value<String?>? scoreBreakdownJson,
    Value<String>? recommendationsJson,
    Value<bool>? isSkipped,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalWellnessProfilesCompanion(
      userId: userId ?? this.userId,
      answersJson: answersJson ?? this.answersJson,
      scoreBreakdownJson: scoreBreakdownJson ?? this.scoreBreakdownJson,
      recommendationsJson: recommendationsJson ?? this.recommendationsJson,
      isSkipped: isSkipped ?? this.isSkipped,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (answersJson.present) {
      map['answers_json'] = Variable<String>(answersJson.value);
    }
    if (scoreBreakdownJson.present) {
      map['score_breakdown_json'] = Variable<String>(scoreBreakdownJson.value);
    }
    if (recommendationsJson.present) {
      map['recommendations_json'] = Variable<String>(recommendationsJson.value);
    }
    if (isSkipped.present) {
      map['is_skipped'] = Variable<bool>(isSkipped.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalWellnessProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('answersJson: $answersJson, ')
          ..write('scoreBreakdownJson: $scoreBreakdownJson, ')
          ..write('recommendationsJson: $recommendationsJson, ')
          ..write('isSkipped: $isSkipped, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSyncOutboxTable extends LocalSyncOutbox
    with TableInfo<$LocalSyncOutboxTable, LocalSyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _maxRetriesMeta = const VerificationMeta(
    'maxRetries',
  );
  @override
  late final GeneratedColumn<int> maxRetries = GeneratedColumn<int>(
    'max_retries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entityType,
    entityId,
    operation,
    payloadJson,
    idempotencyKey,
    retryCount,
    maxRetries,
    status,
    lastError,
    lastErrorCode,
    metadataJson,
    nextRetryAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSyncOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('max_retries')) {
      context.handle(
        _maxRetriesMeta,
        maxRetries.isAcceptableOrUnknown(data['max_retries']!, _maxRetriesMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSyncOutboxData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      maxRetries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_retries'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalSyncOutboxTable createAlias(String alias) {
    return $LocalSyncOutboxTable(attachedDatabase, alias);
  }
}

class LocalSyncOutboxData extends DataClass
    implements Insertable<LocalSyncOutboxData> {
  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final String idempotencyKey;
  final int retryCount;
  final int maxRetries;
  final String status;
  final String? lastError;
  final String? lastErrorCode;
  final String? metadataJson;
  final DateTime? nextRetryAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const LocalSyncOutboxData({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    required this.idempotencyKey,
    required this.retryCount,
    required this.maxRetries,
    required this.status,
    this.lastError,
    this.lastErrorCode,
    this.metadataJson,
    this.nextRetryAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    map['payload_json'] = Variable<String>(payloadJson);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['retry_count'] = Variable<int>(retryCount);
    map['max_retries'] = Variable<int>(maxRetries);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalSyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return LocalSyncOutboxCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      payloadJson: Value(payloadJson),
      idempotencyKey: Value(idempotencyKey),
      retryCount: Value(retryCount),
      maxRetries: Value(maxRetries),
      status: Value(status),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalSyncOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSyncOutboxData(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      maxRetries: serializer.fromJson<int>(json['maxRetries']),
      status: serializer.fromJson<String>(json['status']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'retryCount': serializer.toJson<int>(retryCount),
      'maxRetries': serializer.toJson<int>(maxRetries),
      'status': serializer.toJson<String>(status),
      'lastError': serializer.toJson<String?>(lastError),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
      'metadataJson': serializer.toJson<String?>(metadataJson),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalSyncOutboxData copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? operation,
    String? payloadJson,
    String? idempotencyKey,
    int? retryCount,
    int? maxRetries,
    String? status,
    Value<String?> lastError = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
    Value<DateTime?> nextRetryAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => LocalSyncOutboxData(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    operation: operation ?? this.operation,
    payloadJson: payloadJson ?? this.payloadJson,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    retryCount: retryCount ?? this.retryCount,
    maxRetries: maxRetries ?? this.maxRetries,
    status: status ?? this.status,
    lastError: lastError.present ? lastError.value : this.lastError,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalSyncOutboxData copyWithCompanion(LocalSyncOutboxCompanion data) {
    return LocalSyncOutboxData(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      maxRetries: data.maxRetries.present
          ? data.maxRetries.value
          : this.maxRetries,
      status: data.status.present ? data.status.value : this.status,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSyncOutboxData(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('retryCount: $retryCount, ')
          ..write('maxRetries: $maxRetries, ')
          ..write('status: $status, ')
          ..write('lastError: $lastError, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entityType,
    entityId,
    operation,
    payloadJson,
    idempotencyKey,
    retryCount,
    maxRetries,
    status,
    lastError,
    lastErrorCode,
    metadataJson,
    nextRetryAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSyncOutboxData &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.payloadJson == this.payloadJson &&
          other.idempotencyKey == this.idempotencyKey &&
          other.retryCount == this.retryCount &&
          other.maxRetries == this.maxRetries &&
          other.status == this.status &&
          other.lastError == this.lastError &&
          other.lastErrorCode == this.lastErrorCode &&
          other.metadataJson == this.metadataJson &&
          other.nextRetryAt == this.nextRetryAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LocalSyncOutboxCompanion extends UpdateCompanion<LocalSyncOutboxData> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<String> payloadJson;
  final Value<String> idempotencyKey;
  final Value<int> retryCount;
  final Value<int> maxRetries;
  final Value<String> status;
  final Value<String?> lastError;
  final Value<String?> lastErrorCode;
  final Value<String?> metadataJson;
  final Value<DateTime?> nextRetryAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalSyncOutboxCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.maxRetries = const Value.absent(),
    this.status = const Value.absent(),
    this.lastError = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSyncOutboxCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
    required String idempotencyKey,
    this.retryCount = const Value.absent(),
    this.maxRetries = const Value.absent(),
    this.status = const Value.absent(),
    this.lastError = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entityType = Value(entityType),
       entityId = Value(entityId),
       operation = Value(operation),
       payloadJson = Value(payloadJson),
       idempotencyKey = Value(idempotencyKey),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<LocalSyncOutboxData> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<String>? payloadJson,
    Expression<String>? idempotencyKey,
    Expression<int>? retryCount,
    Expression<int>? maxRetries,
    Expression<String>? status,
    Expression<String>? lastError,
    Expression<String>? lastErrorCode,
    Expression<String>? metadataJson,
    Expression<DateTime>? nextRetryAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (retryCount != null) 'retry_count': retryCount,
      if (maxRetries != null) 'max_retries': maxRetries,
      if (status != null) 'status': status,
      if (lastError != null) 'last_error': lastError,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSyncOutboxCompanion copyWith({
    Value<String>? id,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? operation,
    Value<String>? payloadJson,
    Value<String>? idempotencyKey,
    Value<int>? retryCount,
    Value<int>? maxRetries,
    Value<String>? status,
    Value<String?>? lastError,
    Value<String?>? lastErrorCode,
    Value<String?>? metadataJson,
    Value<DateTime?>? nextRetryAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalSyncOutboxCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payloadJson: payloadJson ?? this.payloadJson,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      retryCount: retryCount ?? this.retryCount,
      maxRetries: maxRetries ?? this.maxRetries,
      status: status ?? this.status,
      lastError: lastError ?? this.lastError,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      metadataJson: metadataJson ?? this.metadataJson,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (maxRetries.present) {
      map['max_retries'] = Variable<int>(maxRetries.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSyncOutboxCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('retryCount: $retryCount, ')
          ..write('maxRetries: $maxRetries, ')
          ..write('status: $status, ')
          ..write('lastError: $lastError, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAppSettingsTable extends LocalAppSettings
    with TableInfo<$LocalAppSettingsTable, LocalAppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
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
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalAppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalAppSettingsTable createAlias(String alias) {
    return $LocalAppSettingsTable(attachedDatabase, alias);
  }
}

class LocalAppSetting extends DataClass implements Insertable<LocalAppSetting> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const LocalAppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalAppSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalAppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalAppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalAppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      LocalAppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalAppSetting copyWithCompanion(LocalAppSettingsCompanion data) {
    return LocalAppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class LocalAppSettingsCompanion extends UpdateCompanion<LocalAppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalAppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<LocalAppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalAppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalNutritionCatalogItemsTable extends LocalNutritionCatalogItems
    with
        TableInfo<$LocalNutritionCatalogItemsTable, LocalNutritionCatalogItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNutritionCatalogItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordKindMeta = const VerificationMeta(
    'recordKind',
  );
  @override
  late final GeneratedColumn<String> recordKind = GeneratedColumn<String>(
    'record_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _regionTagMeta = const VerificationMeta(
    'regionTag',
  );
  @override
  late final GeneratedColumn<String> regionTag = GeneratedColumn<String>(
    'region_tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceOriginMeta = const VerificationMeta(
    'sourceOrigin',
  );
  @override
  late final GeneratedColumn<String> sourceOrigin = GeneratedColumn<String>(
    'source_origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePriorityRankMeta =
      const VerificationMeta('sourcePriorityRank');
  @override
  late final GeneratedColumn<int> sourcePriorityRank = GeneratedColumn<int>(
    'source_priority_rank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewStatusMeta = const VerificationMeta(
    'reviewStatus',
  );
  @override
  late final GeneratedColumn<String> reviewStatus = GeneratedColumn<String>(
    'review_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catalogVersionMeta = const VerificationMeta(
    'catalogVersion',
  );
  @override
  late final GeneratedColumn<String> catalogVersion = GeneratedColumn<String>(
    'catalog_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isSeedDataMeta = const VerificationMeta(
    'isSeedData',
  );
  @override
  late final GeneratedColumn<bool> isSeedData = GeneratedColumn<bool>(
    'is_seed_data',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_seed_data" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    recordKind,
    name,
    category,
    regionTag,
    sourceOrigin,
    sourcePriorityRank,
    reviewStatus,
    catalogVersion,
    isSeedData,
    payloadJson,
    isDeleted,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_nutrition_catalog_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNutritionCatalogItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('record_kind')) {
      context.handle(
        _recordKindMeta,
        recordKind.isAcceptableOrUnknown(data['record_kind']!, _recordKindMeta),
      );
    } else if (isInserting) {
      context.missing(_recordKindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('region_tag')) {
      context.handle(
        _regionTagMeta,
        regionTag.isAcceptableOrUnknown(data['region_tag']!, _regionTagMeta),
      );
    }
    if (data.containsKey('source_origin')) {
      context.handle(
        _sourceOriginMeta,
        sourceOrigin.isAcceptableOrUnknown(
          data['source_origin']!,
          _sourceOriginMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceOriginMeta);
    }
    if (data.containsKey('source_priority_rank')) {
      context.handle(
        _sourcePriorityRankMeta,
        sourcePriorityRank.isAcceptableOrUnknown(
          data['source_priority_rank']!,
          _sourcePriorityRankMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePriorityRankMeta);
    }
    if (data.containsKey('review_status')) {
      context.handle(
        _reviewStatusMeta,
        reviewStatus.isAcceptableOrUnknown(
          data['review_status']!,
          _reviewStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reviewStatusMeta);
    }
    if (data.containsKey('catalog_version')) {
      context.handle(
        _catalogVersionMeta,
        catalogVersion.isAcceptableOrUnknown(
          data['catalog_version']!,
          _catalogVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_catalogVersionMeta);
    }
    if (data.containsKey('is_seed_data')) {
      context.handle(
        _isSeedDataMeta,
        isSeedData.isAcceptableOrUnknown(
          data['is_seed_data']!,
          _isSeedDataMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNutritionCatalogItem map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNutritionCatalogItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      recordKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      regionTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}region_tag'],
      ),
      sourceOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_origin'],
      )!,
      sourcePriorityRank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_priority_rank'],
      )!,
      reviewStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_status'],
      )!,
      catalogVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_version'],
      )!,
      isSeedData: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_seed_data'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalNutritionCatalogItemsTable createAlias(String alias) {
    return $LocalNutritionCatalogItemsTable(attachedDatabase, alias);
  }
}

class LocalNutritionCatalogItem extends DataClass
    implements Insertable<LocalNutritionCatalogItem> {
  final String id;
  final String recordKind;
  final String name;
  final String category;
  final String? regionTag;
  final String sourceOrigin;
  final int sourcePriorityRank;
  final String reviewStatus;
  final String catalogVersion;
  final bool isSeedData;
  final String payloadJson;
  final bool isDeleted;
  final DateTime updatedAt;
  const LocalNutritionCatalogItem({
    required this.id,
    required this.recordKind,
    required this.name,
    required this.category,
    this.regionTag,
    required this.sourceOrigin,
    required this.sourcePriorityRank,
    required this.reviewStatus,
    required this.catalogVersion,
    required this.isSeedData,
    required this.payloadJson,
    required this.isDeleted,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['record_kind'] = Variable<String>(recordKind);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || regionTag != null) {
      map['region_tag'] = Variable<String>(regionTag);
    }
    map['source_origin'] = Variable<String>(sourceOrigin);
    map['source_priority_rank'] = Variable<int>(sourcePriorityRank);
    map['review_status'] = Variable<String>(reviewStatus);
    map['catalog_version'] = Variable<String>(catalogVersion);
    map['is_seed_data'] = Variable<bool>(isSeedData);
    map['payload_json'] = Variable<String>(payloadJson);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalNutritionCatalogItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalNutritionCatalogItemsCompanion(
      id: Value(id),
      recordKind: Value(recordKind),
      name: Value(name),
      category: Value(category),
      regionTag: regionTag == null && nullToAbsent
          ? const Value.absent()
          : Value(regionTag),
      sourceOrigin: Value(sourceOrigin),
      sourcePriorityRank: Value(sourcePriorityRank),
      reviewStatus: Value(reviewStatus),
      catalogVersion: Value(catalogVersion),
      isSeedData: Value(isSeedData),
      payloadJson: Value(payloadJson),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalNutritionCatalogItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNutritionCatalogItem(
      id: serializer.fromJson<String>(json['id']),
      recordKind: serializer.fromJson<String>(json['recordKind']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      regionTag: serializer.fromJson<String?>(json['regionTag']),
      sourceOrigin: serializer.fromJson<String>(json['sourceOrigin']),
      sourcePriorityRank: serializer.fromJson<int>(json['sourcePriorityRank']),
      reviewStatus: serializer.fromJson<String>(json['reviewStatus']),
      catalogVersion: serializer.fromJson<String>(json['catalogVersion']),
      isSeedData: serializer.fromJson<bool>(json['isSeedData']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'recordKind': serializer.toJson<String>(recordKind),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'regionTag': serializer.toJson<String?>(regionTag),
      'sourceOrigin': serializer.toJson<String>(sourceOrigin),
      'sourcePriorityRank': serializer.toJson<int>(sourcePriorityRank),
      'reviewStatus': serializer.toJson<String>(reviewStatus),
      'catalogVersion': serializer.toJson<String>(catalogVersion),
      'isSeedData': serializer.toJson<bool>(isSeedData),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalNutritionCatalogItem copyWith({
    String? id,
    String? recordKind,
    String? name,
    String? category,
    Value<String?> regionTag = const Value.absent(),
    String? sourceOrigin,
    int? sourcePriorityRank,
    String? reviewStatus,
    String? catalogVersion,
    bool? isSeedData,
    String? payloadJson,
    bool? isDeleted,
    DateTime? updatedAt,
  }) => LocalNutritionCatalogItem(
    id: id ?? this.id,
    recordKind: recordKind ?? this.recordKind,
    name: name ?? this.name,
    category: category ?? this.category,
    regionTag: regionTag.present ? regionTag.value : this.regionTag,
    sourceOrigin: sourceOrigin ?? this.sourceOrigin,
    sourcePriorityRank: sourcePriorityRank ?? this.sourcePriorityRank,
    reviewStatus: reviewStatus ?? this.reviewStatus,
    catalogVersion: catalogVersion ?? this.catalogVersion,
    isSeedData: isSeedData ?? this.isSeedData,
    payloadJson: payloadJson ?? this.payloadJson,
    isDeleted: isDeleted ?? this.isDeleted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalNutritionCatalogItem copyWithCompanion(
    LocalNutritionCatalogItemsCompanion data,
  ) {
    return LocalNutritionCatalogItem(
      id: data.id.present ? data.id.value : this.id,
      recordKind: data.recordKind.present
          ? data.recordKind.value
          : this.recordKind,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      regionTag: data.regionTag.present ? data.regionTag.value : this.regionTag,
      sourceOrigin: data.sourceOrigin.present
          ? data.sourceOrigin.value
          : this.sourceOrigin,
      sourcePriorityRank: data.sourcePriorityRank.present
          ? data.sourcePriorityRank.value
          : this.sourcePriorityRank,
      reviewStatus: data.reviewStatus.present
          ? data.reviewStatus.value
          : this.reviewStatus,
      catalogVersion: data.catalogVersion.present
          ? data.catalogVersion.value
          : this.catalogVersion,
      isSeedData: data.isSeedData.present
          ? data.isSeedData.value
          : this.isSeedData,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNutritionCatalogItem(')
          ..write('id: $id, ')
          ..write('recordKind: $recordKind, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('regionTag: $regionTag, ')
          ..write('sourceOrigin: $sourceOrigin, ')
          ..write('sourcePriorityRank: $sourcePriorityRank, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('catalogVersion: $catalogVersion, ')
          ..write('isSeedData: $isSeedData, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    recordKind,
    name,
    category,
    regionTag,
    sourceOrigin,
    sourcePriorityRank,
    reviewStatus,
    catalogVersion,
    isSeedData,
    payloadJson,
    isDeleted,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNutritionCatalogItem &&
          other.id == this.id &&
          other.recordKind == this.recordKind &&
          other.name == this.name &&
          other.category == this.category &&
          other.regionTag == this.regionTag &&
          other.sourceOrigin == this.sourceOrigin &&
          other.sourcePriorityRank == this.sourcePriorityRank &&
          other.reviewStatus == this.reviewStatus &&
          other.catalogVersion == this.catalogVersion &&
          other.isSeedData == this.isSeedData &&
          other.payloadJson == this.payloadJson &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt);
}

class LocalNutritionCatalogItemsCompanion
    extends UpdateCompanion<LocalNutritionCatalogItem> {
  final Value<String> id;
  final Value<String> recordKind;
  final Value<String> name;
  final Value<String> category;
  final Value<String?> regionTag;
  final Value<String> sourceOrigin;
  final Value<int> sourcePriorityRank;
  final Value<String> reviewStatus;
  final Value<String> catalogVersion;
  final Value<bool> isSeedData;
  final Value<String> payloadJson;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalNutritionCatalogItemsCompanion({
    this.id = const Value.absent(),
    this.recordKind = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.regionTag = const Value.absent(),
    this.sourceOrigin = const Value.absent(),
    this.sourcePriorityRank = const Value.absent(),
    this.reviewStatus = const Value.absent(),
    this.catalogVersion = const Value.absent(),
    this.isSeedData = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalNutritionCatalogItemsCompanion.insert({
    required String id,
    required String recordKind,
    required String name,
    required String category,
    this.regionTag = const Value.absent(),
    required String sourceOrigin,
    required int sourcePriorityRank,
    required String reviewStatus,
    required String catalogVersion,
    this.isSeedData = const Value.absent(),
    required String payloadJson,
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       recordKind = Value(recordKind),
       name = Value(name),
       category = Value(category),
       sourceOrigin = Value(sourceOrigin),
       sourcePriorityRank = Value(sourcePriorityRank),
       reviewStatus = Value(reviewStatus),
       catalogVersion = Value(catalogVersion),
       payloadJson = Value(payloadJson),
       updatedAt = Value(updatedAt);
  static Insertable<LocalNutritionCatalogItem> custom({
    Expression<String>? id,
    Expression<String>? recordKind,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? regionTag,
    Expression<String>? sourceOrigin,
    Expression<int>? sourcePriorityRank,
    Expression<String>? reviewStatus,
    Expression<String>? catalogVersion,
    Expression<bool>? isSeedData,
    Expression<String>? payloadJson,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (recordKind != null) 'record_kind': recordKind,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (regionTag != null) 'region_tag': regionTag,
      if (sourceOrigin != null) 'source_origin': sourceOrigin,
      if (sourcePriorityRank != null)
        'source_priority_rank': sourcePriorityRank,
      if (reviewStatus != null) 'review_status': reviewStatus,
      if (catalogVersion != null) 'catalog_version': catalogVersion,
      if (isSeedData != null) 'is_seed_data': isSeedData,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalNutritionCatalogItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? recordKind,
    Value<String>? name,
    Value<String>? category,
    Value<String?>? regionTag,
    Value<String>? sourceOrigin,
    Value<int>? sourcePriorityRank,
    Value<String>? reviewStatus,
    Value<String>? catalogVersion,
    Value<bool>? isSeedData,
    Value<String>? payloadJson,
    Value<bool>? isDeleted,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalNutritionCatalogItemsCompanion(
      id: id ?? this.id,
      recordKind: recordKind ?? this.recordKind,
      name: name ?? this.name,
      category: category ?? this.category,
      regionTag: regionTag ?? this.regionTag,
      sourceOrigin: sourceOrigin ?? this.sourceOrigin,
      sourcePriorityRank: sourcePriorityRank ?? this.sourcePriorityRank,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      catalogVersion: catalogVersion ?? this.catalogVersion,
      isSeedData: isSeedData ?? this.isSeedData,
      payloadJson: payloadJson ?? this.payloadJson,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (recordKind.present) {
      map['record_kind'] = Variable<String>(recordKind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (regionTag.present) {
      map['region_tag'] = Variable<String>(regionTag.value);
    }
    if (sourceOrigin.present) {
      map['source_origin'] = Variable<String>(sourceOrigin.value);
    }
    if (sourcePriorityRank.present) {
      map['source_priority_rank'] = Variable<int>(sourcePriorityRank.value);
    }
    if (reviewStatus.present) {
      map['review_status'] = Variable<String>(reviewStatus.value);
    }
    if (catalogVersion.present) {
      map['catalog_version'] = Variable<String>(catalogVersion.value);
    }
    if (isSeedData.present) {
      map['is_seed_data'] = Variable<bool>(isSeedData.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNutritionCatalogItemsCompanion(')
          ..write('id: $id, ')
          ..write('recordKind: $recordKind, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('regionTag: $regionTag, ')
          ..write('sourceOrigin: $sourceOrigin, ')
          ..write('sourcePriorityRank: $sourcePriorityRank, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('catalogVersion: $catalogVersion, ')
          ..write('isSeedData: $isSeedData, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalNutritionCatalogVersionsTable extends LocalNutritionCatalogVersions
    with
        TableInfo<
          $LocalNutritionCatalogVersionsTable,
          LocalNutritionCatalogVersion
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNutritionCatalogVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _catalogKeyMeta = const VerificationMeta(
    'catalogKey',
  );
  @override
  late final GeneratedColumn<String> catalogKey = GeneratedColumn<String>(
    'catalog_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentVersionMeta = const VerificationMeta(
    'currentVersion',
  );
  @override
  late final GeneratedColumn<String> currentVersion = GeneratedColumn<String>(
    'current_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta(
    'appliedAt',
  );
  @override
  late final GeneratedColumn<DateTime> appliedAt = GeneratedColumn<DateTime>(
    'applied_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalItemsMeta = const VerificationMeta(
    'totalItems',
  );
  @override
  late final GeneratedColumn<int> totalItems = GeneratedColumn<int>(
    'total_items',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seedItemCountMeta = const VerificationMeta(
    'seedItemCount',
  );
  @override
  late final GeneratedColumn<int> seedItemCount = GeneratedColumn<int>(
    'seed_item_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    catalogKey,
    currentVersion,
    appliedAt,
    totalItems,
    seedItemCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_nutrition_catalog_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNutritionCatalogVersion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('catalog_key')) {
      context.handle(
        _catalogKeyMeta,
        catalogKey.isAcceptableOrUnknown(data['catalog_key']!, _catalogKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_catalogKeyMeta);
    }
    if (data.containsKey('current_version')) {
      context.handle(
        _currentVersionMeta,
        currentVersion.isAcceptableOrUnknown(
          data['current_version']!,
          _currentVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentVersionMeta);
    }
    if (data.containsKey('applied_at')) {
      context.handle(
        _appliedAtMeta,
        appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_appliedAtMeta);
    }
    if (data.containsKey('total_items')) {
      context.handle(
        _totalItemsMeta,
        totalItems.isAcceptableOrUnknown(data['total_items']!, _totalItemsMeta),
      );
    } else if (isInserting) {
      context.missing(_totalItemsMeta);
    }
    if (data.containsKey('seed_item_count')) {
      context.handle(
        _seedItemCountMeta,
        seedItemCount.isAcceptableOrUnknown(
          data['seed_item_count']!,
          _seedItemCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_seedItemCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {catalogKey};
  @override
  LocalNutritionCatalogVersion map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNutritionCatalogVersion(
      catalogKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_key'],
      )!,
      currentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_version'],
      )!,
      appliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}applied_at'],
      )!,
      totalItems: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_items'],
      )!,
      seedItemCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seed_item_count'],
      )!,
    );
  }

  @override
  $LocalNutritionCatalogVersionsTable createAlias(String alias) {
    return $LocalNutritionCatalogVersionsTable(attachedDatabase, alias);
  }
}

class LocalNutritionCatalogVersion extends DataClass
    implements Insertable<LocalNutritionCatalogVersion> {
  final String catalogKey;
  final String currentVersion;
  final DateTime appliedAt;
  final int totalItems;
  final int seedItemCount;
  const LocalNutritionCatalogVersion({
    required this.catalogKey,
    required this.currentVersion,
    required this.appliedAt,
    required this.totalItems,
    required this.seedItemCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['catalog_key'] = Variable<String>(catalogKey);
    map['current_version'] = Variable<String>(currentVersion);
    map['applied_at'] = Variable<DateTime>(appliedAt);
    map['total_items'] = Variable<int>(totalItems);
    map['seed_item_count'] = Variable<int>(seedItemCount);
    return map;
  }

  LocalNutritionCatalogVersionsCompanion toCompanion(bool nullToAbsent) {
    return LocalNutritionCatalogVersionsCompanion(
      catalogKey: Value(catalogKey),
      currentVersion: Value(currentVersion),
      appliedAt: Value(appliedAt),
      totalItems: Value(totalItems),
      seedItemCount: Value(seedItemCount),
    );
  }

  factory LocalNutritionCatalogVersion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNutritionCatalogVersion(
      catalogKey: serializer.fromJson<String>(json['catalogKey']),
      currentVersion: serializer.fromJson<String>(json['currentVersion']),
      appliedAt: serializer.fromJson<DateTime>(json['appliedAt']),
      totalItems: serializer.fromJson<int>(json['totalItems']),
      seedItemCount: serializer.fromJson<int>(json['seedItemCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'catalogKey': serializer.toJson<String>(catalogKey),
      'currentVersion': serializer.toJson<String>(currentVersion),
      'appliedAt': serializer.toJson<DateTime>(appliedAt),
      'totalItems': serializer.toJson<int>(totalItems),
      'seedItemCount': serializer.toJson<int>(seedItemCount),
    };
  }

  LocalNutritionCatalogVersion copyWith({
    String? catalogKey,
    String? currentVersion,
    DateTime? appliedAt,
    int? totalItems,
    int? seedItemCount,
  }) => LocalNutritionCatalogVersion(
    catalogKey: catalogKey ?? this.catalogKey,
    currentVersion: currentVersion ?? this.currentVersion,
    appliedAt: appliedAt ?? this.appliedAt,
    totalItems: totalItems ?? this.totalItems,
    seedItemCount: seedItemCount ?? this.seedItemCount,
  );
  LocalNutritionCatalogVersion copyWithCompanion(
    LocalNutritionCatalogVersionsCompanion data,
  ) {
    return LocalNutritionCatalogVersion(
      catalogKey: data.catalogKey.present
          ? data.catalogKey.value
          : this.catalogKey,
      currentVersion: data.currentVersion.present
          ? data.currentVersion.value
          : this.currentVersion,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
      totalItems: data.totalItems.present
          ? data.totalItems.value
          : this.totalItems,
      seedItemCount: data.seedItemCount.present
          ? data.seedItemCount.value
          : this.seedItemCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNutritionCatalogVersion(')
          ..write('catalogKey: $catalogKey, ')
          ..write('currentVersion: $currentVersion, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('totalItems: $totalItems, ')
          ..write('seedItemCount: $seedItemCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    catalogKey,
    currentVersion,
    appliedAt,
    totalItems,
    seedItemCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNutritionCatalogVersion &&
          other.catalogKey == this.catalogKey &&
          other.currentVersion == this.currentVersion &&
          other.appliedAt == this.appliedAt &&
          other.totalItems == this.totalItems &&
          other.seedItemCount == this.seedItemCount);
}

class LocalNutritionCatalogVersionsCompanion
    extends UpdateCompanion<LocalNutritionCatalogVersion> {
  final Value<String> catalogKey;
  final Value<String> currentVersion;
  final Value<DateTime> appliedAt;
  final Value<int> totalItems;
  final Value<int> seedItemCount;
  final Value<int> rowid;
  const LocalNutritionCatalogVersionsCompanion({
    this.catalogKey = const Value.absent(),
    this.currentVersion = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.totalItems = const Value.absent(),
    this.seedItemCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalNutritionCatalogVersionsCompanion.insert({
    required String catalogKey,
    required String currentVersion,
    required DateTime appliedAt,
    required int totalItems,
    required int seedItemCount,
    this.rowid = const Value.absent(),
  }) : catalogKey = Value(catalogKey),
       currentVersion = Value(currentVersion),
       appliedAt = Value(appliedAt),
       totalItems = Value(totalItems),
       seedItemCount = Value(seedItemCount);
  static Insertable<LocalNutritionCatalogVersion> custom({
    Expression<String>? catalogKey,
    Expression<String>? currentVersion,
    Expression<DateTime>? appliedAt,
    Expression<int>? totalItems,
    Expression<int>? seedItemCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (catalogKey != null) 'catalog_key': catalogKey,
      if (currentVersion != null) 'current_version': currentVersion,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (totalItems != null) 'total_items': totalItems,
      if (seedItemCount != null) 'seed_item_count': seedItemCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalNutritionCatalogVersionsCompanion copyWith({
    Value<String>? catalogKey,
    Value<String>? currentVersion,
    Value<DateTime>? appliedAt,
    Value<int>? totalItems,
    Value<int>? seedItemCount,
    Value<int>? rowid,
  }) {
    return LocalNutritionCatalogVersionsCompanion(
      catalogKey: catalogKey ?? this.catalogKey,
      currentVersion: currentVersion ?? this.currentVersion,
      appliedAt: appliedAt ?? this.appliedAt,
      totalItems: totalItems ?? this.totalItems,
      seedItemCount: seedItemCount ?? this.seedItemCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (catalogKey.present) {
      map['catalog_key'] = Variable<String>(catalogKey.value);
    }
    if (currentVersion.present) {
      map['current_version'] = Variable<String>(currentVersion.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<DateTime>(appliedAt.value);
    }
    if (totalItems.present) {
      map['total_items'] = Variable<int>(totalItems.value);
    }
    if (seedItemCount.present) {
      map['seed_item_count'] = Variable<int>(seedItemCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNutritionCatalogVersionsCompanion(')
          ..write('catalogKey: $catalogKey, ')
          ..write('currentVersion: $currentVersion, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('totalItems: $totalItems, ')
          ..write('seedItemCount: $seedItemCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalProfilesTable localProfiles = $LocalProfilesTable(this);
  late final $LocalWellnessProfilesTable localWellnessProfiles =
      $LocalWellnessProfilesTable(this);
  late final $LocalSyncOutboxTable localSyncOutbox = $LocalSyncOutboxTable(
    this,
  );
  late final $LocalAppSettingsTable localAppSettings = $LocalAppSettingsTable(
    this,
  );
  late final $LocalNutritionCatalogItemsTable localNutritionCatalogItems =
      $LocalNutritionCatalogItemsTable(this);
  late final $LocalNutritionCatalogVersionsTable localNutritionCatalogVersions =
      $LocalNutritionCatalogVersionsTable(this);
  late final ProfileDao profileDao = ProfileDao(this as AppDatabase);
  late final WellnessProfileDao wellnessProfileDao = WellnessProfileDao(
    this as AppDatabase,
  );
  late final SyncOutboxDao syncOutboxDao = SyncOutboxDao(this as AppDatabase);
  late final AppSettingsDao appSettingsDao = AppSettingsDao(
    this as AppDatabase,
  );
  late final NutritionCatalogDao nutritionCatalogDao = NutritionCatalogDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localProfiles,
    localWellnessProfiles,
    localSyncOutbox,
    localAppSettings,
    localNutritionCatalogItems,
    localNutritionCatalogVersions,
  ];
}

typedef $$LocalProfilesTableCreateCompanionBuilder =
    LocalProfilesCompanion Function({
      required String userId,
      Value<String?> displayName,
      required int ageYears,
      required String sex,
      required double heightCm,
      required double weightKg,
      required String goalsJson,
      required String activityLevel,
      required String nutritionPreferencesJson,
      Value<String> languageCode,
      required String dietaryIdentity,
      required String notificationPreferencesJson,
      Value<String?> doshaPreference,
      Value<bool> healthSyncEnabled,
      Value<DateTime?> consentAcceptedAt,
      Value<bool> isSynced,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalProfilesTableUpdateCompanionBuilder =
    LocalProfilesCompanion Function({
      Value<String> userId,
      Value<String?> displayName,
      Value<int> ageYears,
      Value<String> sex,
      Value<double> heightCm,
      Value<double> weightKg,
      Value<String> goalsJson,
      Value<String> activityLevel,
      Value<String> nutritionPreferencesJson,
      Value<String> languageCode,
      Value<String> dietaryIdentity,
      Value<String> notificationPreferencesJson,
      Value<String?> doshaPreference,
      Value<bool> healthSyncEnabled,
      Value<DateTime?> consentAcceptedAt,
      Value<bool> isSynced,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalProfilesTable> {
  $$LocalProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ageYears => $composableBuilder(
    column: $table.ageYears,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalsJson => $composableBuilder(
    column: $table.goalsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityLevel => $composableBuilder(
    column: $table.activityLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nutritionPreferencesJson => $composableBuilder(
    column: $table.nutritionPreferencesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dietaryIdentity => $composableBuilder(
    column: $table.dietaryIdentity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationPreferencesJson => $composableBuilder(
    column: $table.notificationPreferencesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doshaPreference => $composableBuilder(
    column: $table.doshaPreference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get consentAcceptedAt => $composableBuilder(
    column: $table.consentAcceptedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSynced => $composableBuilder(
    column: $table.isSynced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalProfilesTable> {
  $$LocalProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ageYears => $composableBuilder(
    column: $table.ageYears,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalsJson => $composableBuilder(
    column: $table.goalsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityLevel => $composableBuilder(
    column: $table.activityLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nutritionPreferencesJson => $composableBuilder(
    column: $table.nutritionPreferencesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dietaryIdentity => $composableBuilder(
    column: $table.dietaryIdentity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationPreferencesJson => $composableBuilder(
    column: $table.notificationPreferencesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doshaPreference => $composableBuilder(
    column: $table.doshaPreference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get consentAcceptedAt => $composableBuilder(
    column: $table.consentAcceptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSynced => $composableBuilder(
    column: $table.isSynced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalProfilesTable> {
  $$LocalProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ageYears =>
      $composableBuilder(column: $table.ageYears, builder: (column) => column);

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<String> get goalsJson =>
      $composableBuilder(column: $table.goalsJson, builder: (column) => column);

  GeneratedColumn<String> get activityLevel => $composableBuilder(
    column: $table.activityLevel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nutritionPreferencesJson => $composableBuilder(
    column: $table.nutritionPreferencesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dietaryIdentity => $composableBuilder(
    column: $table.dietaryIdentity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationPreferencesJson => $composableBuilder(
    column: $table.notificationPreferencesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doshaPreference => $composableBuilder(
    column: $table.doshaPreference,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get consentAcceptedAt => $composableBuilder(
    column: $table.consentAcceptedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSynced =>
      $composableBuilder(column: $table.isSynced, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalProfilesTable,
          LocalProfile,
          $$LocalProfilesTableFilterComposer,
          $$LocalProfilesTableOrderingComposer,
          $$LocalProfilesTableAnnotationComposer,
          $$LocalProfilesTableCreateCompanionBuilder,
          $$LocalProfilesTableUpdateCompanionBuilder,
          (
            LocalProfile,
            BaseReferences<_$AppDatabase, $LocalProfilesTable, LocalProfile>,
          ),
          LocalProfile,
          PrefetchHooks Function()
        > {
  $$LocalProfilesTableTableManager(_$AppDatabase db, $LocalProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<int> ageYears = const Value.absent(),
                Value<String> sex = const Value.absent(),
                Value<double> heightCm = const Value.absent(),
                Value<double> weightKg = const Value.absent(),
                Value<String> goalsJson = const Value.absent(),
                Value<String> activityLevel = const Value.absent(),
                Value<String> nutritionPreferencesJson = const Value.absent(),
                Value<String> languageCode = const Value.absent(),
                Value<String> dietaryIdentity = const Value.absent(),
                Value<String> notificationPreferencesJson =
                    const Value.absent(),
                Value<String?> doshaPreference = const Value.absent(),
                Value<bool> healthSyncEnabled = const Value.absent(),
                Value<DateTime?> consentAcceptedAt = const Value.absent(),
                Value<bool> isSynced = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion(
                userId: userId,
                displayName: displayName,
                ageYears: ageYears,
                sex: sex,
                heightCm: heightCm,
                weightKg: weightKg,
                goalsJson: goalsJson,
                activityLevel: activityLevel,
                nutritionPreferencesJson: nutritionPreferencesJson,
                languageCode: languageCode,
                dietaryIdentity: dietaryIdentity,
                notificationPreferencesJson: notificationPreferencesJson,
                doshaPreference: doshaPreference,
                healthSyncEnabled: healthSyncEnabled,
                consentAcceptedAt: consentAcceptedAt,
                isSynced: isSynced,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                Value<String?> displayName = const Value.absent(),
                required int ageYears,
                required String sex,
                required double heightCm,
                required double weightKg,
                required String goalsJson,
                required String activityLevel,
                required String nutritionPreferencesJson,
                Value<String> languageCode = const Value.absent(),
                required String dietaryIdentity,
                required String notificationPreferencesJson,
                Value<String?> doshaPreference = const Value.absent(),
                Value<bool> healthSyncEnabled = const Value.absent(),
                Value<DateTime?> consentAcceptedAt = const Value.absent(),
                Value<bool> isSynced = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion.insert(
                userId: userId,
                displayName: displayName,
                ageYears: ageYears,
                sex: sex,
                heightCm: heightCm,
                weightKg: weightKg,
                goalsJson: goalsJson,
                activityLevel: activityLevel,
                nutritionPreferencesJson: nutritionPreferencesJson,
                languageCode: languageCode,
                dietaryIdentity: dietaryIdentity,
                notificationPreferencesJson: notificationPreferencesJson,
                doshaPreference: doshaPreference,
                healthSyncEnabled: healthSyncEnabled,
                consentAcceptedAt: consentAcceptedAt,
                isSynced: isSynced,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalProfilesTable, LocalProfile>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalProfilesTable,
                    LocalProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalProfilesTable,
      LocalProfile,
      $$LocalProfilesTableFilterComposer,
      $$LocalProfilesTableOrderingComposer,
      $$LocalProfilesTableAnnotationComposer,
      $$LocalProfilesTableCreateCompanionBuilder,
      $$LocalProfilesTableUpdateCompanionBuilder,
      (
        LocalProfile,
        BaseReferences<_$AppDatabase, $LocalProfilesTable, LocalProfile>,
      ),
      LocalProfile,
      PrefetchHooks Function()
    >;
typedef $$LocalWellnessProfilesTableCreateCompanionBuilder =
    LocalWellnessProfilesCompanion Function({
      required String userId,
      required String answersJson,
      Value<String?> scoreBreakdownJson,
      required String recommendationsJson,
      Value<bool> isSkipped,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalWellnessProfilesTableUpdateCompanionBuilder =
    LocalWellnessProfilesCompanion Function({
      Value<String> userId,
      Value<String> answersJson,
      Value<String?> scoreBreakdownJson,
      Value<String> recommendationsJson,
      Value<bool> isSkipped,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalWellnessProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalWellnessProfilesTable> {
  $$LocalWellnessProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scoreBreakdownJson => $composableBuilder(
    column: $table.scoreBreakdownJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recommendationsJson => $composableBuilder(
    column: $table.recommendationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSkipped => $composableBuilder(
    column: $table.isSkipped,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalWellnessProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalWellnessProfilesTable> {
  $$LocalWellnessProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scoreBreakdownJson => $composableBuilder(
    column: $table.scoreBreakdownJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recommendationsJson => $composableBuilder(
    column: $table.recommendationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSkipped => $composableBuilder(
    column: $table.isSkipped,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalWellnessProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalWellnessProfilesTable> {
  $$LocalWellnessProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scoreBreakdownJson => $composableBuilder(
    column: $table.scoreBreakdownJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recommendationsJson => $composableBuilder(
    column: $table.recommendationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSkipped =>
      $composableBuilder(column: $table.isSkipped, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalWellnessProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalWellnessProfilesTable,
          LocalWellnessProfile,
          $$LocalWellnessProfilesTableFilterComposer,
          $$LocalWellnessProfilesTableOrderingComposer,
          $$LocalWellnessProfilesTableAnnotationComposer,
          $$LocalWellnessProfilesTableCreateCompanionBuilder,
          $$LocalWellnessProfilesTableUpdateCompanionBuilder,
          (
            LocalWellnessProfile,
            BaseReferences<
              _$AppDatabase,
              $LocalWellnessProfilesTable,
              LocalWellnessProfile
            >,
          ),
          LocalWellnessProfile,
          PrefetchHooks Function()
        > {
  $$LocalWellnessProfilesTableTableManager(
    _$AppDatabase db,
    $LocalWellnessProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalWellnessProfilesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalWellnessProfilesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalWellnessProfilesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> answersJson = const Value.absent(),
                Value<String?> scoreBreakdownJson = const Value.absent(),
                Value<String> recommendationsJson = const Value.absent(),
                Value<bool> isSkipped = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalWellnessProfilesCompanion(
                userId: userId,
                answersJson: answersJson,
                scoreBreakdownJson: scoreBreakdownJson,
                recommendationsJson: recommendationsJson,
                isSkipped: isSkipped,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String answersJson,
                Value<String?> scoreBreakdownJson = const Value.absent(),
                required String recommendationsJson,
                Value<bool> isSkipped = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalWellnessProfilesCompanion.insert(
                userId: userId,
                answersJson: answersJson,
                scoreBreakdownJson: scoreBreakdownJson,
                recommendationsJson: recommendationsJson,
                isSkipped: isSkipped,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LocalWellnessProfilesTable,
                    LocalWellnessProfile
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalWellnessProfilesTable,
                    LocalWellnessProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalWellnessProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalWellnessProfilesTable,
      LocalWellnessProfile,
      $$LocalWellnessProfilesTableFilterComposer,
      $$LocalWellnessProfilesTableOrderingComposer,
      $$LocalWellnessProfilesTableAnnotationComposer,
      $$LocalWellnessProfilesTableCreateCompanionBuilder,
      $$LocalWellnessProfilesTableUpdateCompanionBuilder,
      (
        LocalWellnessProfile,
        BaseReferences<
          _$AppDatabase,
          $LocalWellnessProfilesTable,
          LocalWellnessProfile
        >,
      ),
      LocalWellnessProfile,
      PrefetchHooks Function()
    >;
typedef $$LocalSyncOutboxTableCreateCompanionBuilder =
    LocalSyncOutboxCompanion Function({
      required String id,
      required String entityType,
      required String entityId,
      required String operation,
      required String payloadJson,
      required String idempotencyKey,
      Value<int> retryCount,
      Value<int> maxRetries,
      Value<String> status,
      Value<String?> lastError,
      Value<String?> lastErrorCode,
      Value<String?> metadataJson,
      Value<DateTime?> nextRetryAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalSyncOutboxTableUpdateCompanionBuilder =
    LocalSyncOutboxCompanion Function({
      Value<String> id,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> operation,
      Value<String> payloadJson,
      Value<String> idempotencyKey,
      Value<int> retryCount,
      Value<int> maxRetries,
      Value<String> status,
      Value<String?> lastError,
      Value<String?> lastErrorCode,
      Value<String?> metadataJson,
      Value<DateTime?> nextRetryAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalSyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSyncOutboxTable> {
  $$LocalSyncOutboxTableFilterComposer({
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

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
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
}

class $$LocalSyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSyncOutboxTable> {
  $$LocalSyncOutboxTableOrderingComposer({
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

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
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
}

class $$LocalSyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSyncOutboxTable> {
  $$LocalSyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalSyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSyncOutboxTable,
          LocalSyncOutboxData,
          $$LocalSyncOutboxTableFilterComposer,
          $$LocalSyncOutboxTableOrderingComposer,
          $$LocalSyncOutboxTableAnnotationComposer,
          $$LocalSyncOutboxTableCreateCompanionBuilder,
          $$LocalSyncOutboxTableUpdateCompanionBuilder,
          (
            LocalSyncOutboxData,
            BaseReferences<
              _$AppDatabase,
              $LocalSyncOutboxTable,
              LocalSyncOutboxData
            >,
          ),
          LocalSyncOutboxData,
          PrefetchHooks Function()
        > {
  $$LocalSyncOutboxTableTableManager(
    _$AppDatabase db,
    $LocalSyncOutboxTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<int> maxRetries = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSyncOutboxCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                retryCount: retryCount,
                maxRetries: maxRetries,
                status: status,
                lastError: lastError,
                lastErrorCode: lastErrorCode,
                metadataJson: metadataJson,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entityType,
                required String entityId,
                required String operation,
                required String payloadJson,
                required String idempotencyKey,
                Value<int> retryCount = const Value.absent(),
                Value<int> maxRetries = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalSyncOutboxCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                retryCount: retryCount,
                maxRetries: maxRetries,
                status: status,
                lastError: lastError,
                lastErrorCode: lastErrorCode,
                metadataJson: metadataJson,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSyncOutboxTable, LocalSyncOutboxData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSyncOutboxTable,
                    LocalSyncOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSyncOutboxTable,
      LocalSyncOutboxData,
      $$LocalSyncOutboxTableFilterComposer,
      $$LocalSyncOutboxTableOrderingComposer,
      $$LocalSyncOutboxTableAnnotationComposer,
      $$LocalSyncOutboxTableCreateCompanionBuilder,
      $$LocalSyncOutboxTableUpdateCompanionBuilder,
      (
        LocalSyncOutboxData,
        BaseReferences<
          _$AppDatabase,
          $LocalSyncOutboxTable,
          LocalSyncOutboxData
        >,
      ),
      LocalSyncOutboxData,
      PrefetchHooks Function()
    >;
typedef $$LocalAppSettingsTableCreateCompanionBuilder =
    LocalAppSettingsCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalAppSettingsTableUpdateCompanionBuilder =
    LocalAppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalAppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalAppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalAppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalAppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAppSettingsTable,
          LocalAppSetting,
          $$LocalAppSettingsTableFilterComposer,
          $$LocalAppSettingsTableOrderingComposer,
          $$LocalAppSettingsTableAnnotationComposer,
          $$LocalAppSettingsTableCreateCompanionBuilder,
          $$LocalAppSettingsTableUpdateCompanionBuilder,
          (
            LocalAppSetting,
            BaseReferences<
              _$AppDatabase,
              $LocalAppSettingsTable,
              LocalAppSetting
            >,
          ),
          LocalAppSetting,
          PrefetchHooks Function()
        > {
  $$LocalAppSettingsTableTableManager(
    _$AppDatabase db,
    $LocalAppSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalAppSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAppSettingsTable, LocalAppSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalAppSettingsTable,
                    LocalAppSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAppSettingsTable,
      LocalAppSetting,
      $$LocalAppSettingsTableFilterComposer,
      $$LocalAppSettingsTableOrderingComposer,
      $$LocalAppSettingsTableAnnotationComposer,
      $$LocalAppSettingsTableCreateCompanionBuilder,
      $$LocalAppSettingsTableUpdateCompanionBuilder,
      (
        LocalAppSetting,
        BaseReferences<_$AppDatabase, $LocalAppSettingsTable, LocalAppSetting>,
      ),
      LocalAppSetting,
      PrefetchHooks Function()
    >;
typedef $$LocalNutritionCatalogItemsTableCreateCompanionBuilder =
    LocalNutritionCatalogItemsCompanion Function({
      required String id,
      required String recordKind,
      required String name,
      required String category,
      Value<String?> regionTag,
      required String sourceOrigin,
      required int sourcePriorityRank,
      required String reviewStatus,
      required String catalogVersion,
      Value<bool> isSeedData,
      required String payloadJson,
      Value<bool> isDeleted,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalNutritionCatalogItemsTableUpdateCompanionBuilder =
    LocalNutritionCatalogItemsCompanion Function({
      Value<String> id,
      Value<String> recordKind,
      Value<String> name,
      Value<String> category,
      Value<String?> regionTag,
      Value<String> sourceOrigin,
      Value<int> sourcePriorityRank,
      Value<String> reviewStatus,
      Value<String> catalogVersion,
      Value<bool> isSeedData,
      Value<String> payloadJson,
      Value<bool> isDeleted,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalNutritionCatalogItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogItemsTable> {
  $$LocalNutritionCatalogItemsTableFilterComposer({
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

  ColumnFilters<String> get recordKind => $composableBuilder(
    column: $table.recordKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get regionTag => $composableBuilder(
    column: $table.regionTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceOrigin => $composableBuilder(
    column: $table.sourceOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourcePriorityRank => $composableBuilder(
    column: $table.sourcePriorityRank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSeedData => $composableBuilder(
    column: $table.isSeedData,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalNutritionCatalogItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogItemsTable> {
  $$LocalNutritionCatalogItemsTableOrderingComposer({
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

  ColumnOrderings<String> get recordKind => $composableBuilder(
    column: $table.recordKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get regionTag => $composableBuilder(
    column: $table.regionTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceOrigin => $composableBuilder(
    column: $table.sourceOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourcePriorityRank => $composableBuilder(
    column: $table.sourcePriorityRank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSeedData => $composableBuilder(
    column: $table.isSeedData,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalNutritionCatalogItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogItemsTable> {
  $$LocalNutritionCatalogItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get recordKind => $composableBuilder(
    column: $table.recordKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get regionTag =>
      $composableBuilder(column: $table.regionTag, builder: (column) => column);

  GeneratedColumn<String> get sourceOrigin => $composableBuilder(
    column: $table.sourceOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sourcePriorityRank => $composableBuilder(
    column: $table.sourcePriorityRank,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSeedData => $composableBuilder(
    column: $table.isSeedData,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalNutritionCatalogItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalNutritionCatalogItemsTable,
          LocalNutritionCatalogItem,
          $$LocalNutritionCatalogItemsTableFilterComposer,
          $$LocalNutritionCatalogItemsTableOrderingComposer,
          $$LocalNutritionCatalogItemsTableAnnotationComposer,
          $$LocalNutritionCatalogItemsTableCreateCompanionBuilder,
          $$LocalNutritionCatalogItemsTableUpdateCompanionBuilder,
          (
            LocalNutritionCatalogItem,
            BaseReferences<
              _$AppDatabase,
              $LocalNutritionCatalogItemsTable,
              LocalNutritionCatalogItem
            >,
          ),
          LocalNutritionCatalogItem,
          PrefetchHooks Function()
        > {
  $$LocalNutritionCatalogItemsTableTableManager(
    _$AppDatabase db,
    $LocalNutritionCatalogItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNutritionCatalogItemsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalNutritionCatalogItemsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalNutritionCatalogItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> recordKind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String?> regionTag = const Value.absent(),
                Value<String> sourceOrigin = const Value.absent(),
                Value<int> sourcePriorityRank = const Value.absent(),
                Value<String> reviewStatus = const Value.absent(),
                Value<String> catalogVersion = const Value.absent(),
                Value<bool> isSeedData = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNutritionCatalogItemsCompanion(
                id: id,
                recordKind: recordKind,
                name: name,
                category: category,
                regionTag: regionTag,
                sourceOrigin: sourceOrigin,
                sourcePriorityRank: sourcePriorityRank,
                reviewStatus: reviewStatus,
                catalogVersion: catalogVersion,
                isSeedData: isSeedData,
                payloadJson: payloadJson,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String recordKind,
                required String name,
                required String category,
                Value<String?> regionTag = const Value.absent(),
                required String sourceOrigin,
                required int sourcePriorityRank,
                required String reviewStatus,
                required String catalogVersion,
                Value<bool> isSeedData = const Value.absent(),
                required String payloadJson,
                Value<bool> isDeleted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalNutritionCatalogItemsCompanion.insert(
                id: id,
                recordKind: recordKind,
                name: name,
                category: category,
                regionTag: regionTag,
                sourceOrigin: sourceOrigin,
                sourcePriorityRank: sourcePriorityRank,
                reviewStatus: reviewStatus,
                catalogVersion: catalogVersion,
                isSeedData: isSeedData,
                payloadJson: payloadJson,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LocalNutritionCatalogItemsTable,
                    LocalNutritionCatalogItem
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalNutritionCatalogItemsTable,
                    LocalNutritionCatalogItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalNutritionCatalogItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalNutritionCatalogItemsTable,
      LocalNutritionCatalogItem,
      $$LocalNutritionCatalogItemsTableFilterComposer,
      $$LocalNutritionCatalogItemsTableOrderingComposer,
      $$LocalNutritionCatalogItemsTableAnnotationComposer,
      $$LocalNutritionCatalogItemsTableCreateCompanionBuilder,
      $$LocalNutritionCatalogItemsTableUpdateCompanionBuilder,
      (
        LocalNutritionCatalogItem,
        BaseReferences<
          _$AppDatabase,
          $LocalNutritionCatalogItemsTable,
          LocalNutritionCatalogItem
        >,
      ),
      LocalNutritionCatalogItem,
      PrefetchHooks Function()
    >;
typedef $$LocalNutritionCatalogVersionsTableCreateCompanionBuilder =
    LocalNutritionCatalogVersionsCompanion Function({
      required String catalogKey,
      required String currentVersion,
      required DateTime appliedAt,
      required int totalItems,
      required int seedItemCount,
      Value<int> rowid,
    });
typedef $$LocalNutritionCatalogVersionsTableUpdateCompanionBuilder =
    LocalNutritionCatalogVersionsCompanion Function({
      Value<String> catalogKey,
      Value<String> currentVersion,
      Value<DateTime> appliedAt,
      Value<int> totalItems,
      Value<int> seedItemCount,
      Value<int> rowid,
    });

class $$LocalNutritionCatalogVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogVersionsTable> {
  $$LocalNutritionCatalogVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get catalogKey => $composableBuilder(
    column: $table.catalogKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currentVersion => $composableBuilder(
    column: $table.currentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalItems => $composableBuilder(
    column: $table.totalItems,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seedItemCount => $composableBuilder(
    column: $table.seedItemCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalNutritionCatalogVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogVersionsTable> {
  $$LocalNutritionCatalogVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get catalogKey => $composableBuilder(
    column: $table.catalogKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currentVersion => $composableBuilder(
    column: $table.currentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalItems => $composableBuilder(
    column: $table.totalItems,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seedItemCount => $composableBuilder(
    column: $table.seedItemCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalNutritionCatalogVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalNutritionCatalogVersionsTable> {
  $$LocalNutritionCatalogVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get catalogKey => $composableBuilder(
    column: $table.catalogKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currentVersion => $composableBuilder(
    column: $table.currentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);

  GeneratedColumn<int> get totalItems => $composableBuilder(
    column: $table.totalItems,
    builder: (column) => column,
  );

  GeneratedColumn<int> get seedItemCount => $composableBuilder(
    column: $table.seedItemCount,
    builder: (column) => column,
  );
}

class $$LocalNutritionCatalogVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalNutritionCatalogVersionsTable,
          LocalNutritionCatalogVersion,
          $$LocalNutritionCatalogVersionsTableFilterComposer,
          $$LocalNutritionCatalogVersionsTableOrderingComposer,
          $$LocalNutritionCatalogVersionsTableAnnotationComposer,
          $$LocalNutritionCatalogVersionsTableCreateCompanionBuilder,
          $$LocalNutritionCatalogVersionsTableUpdateCompanionBuilder,
          (
            LocalNutritionCatalogVersion,
            BaseReferences<
              _$AppDatabase,
              $LocalNutritionCatalogVersionsTable,
              LocalNutritionCatalogVersion
            >,
          ),
          LocalNutritionCatalogVersion,
          PrefetchHooks Function()
        > {
  $$LocalNutritionCatalogVersionsTableTableManager(
    _$AppDatabase db,
    $LocalNutritionCatalogVersionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNutritionCatalogVersionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalNutritionCatalogVersionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalNutritionCatalogVersionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> catalogKey = const Value.absent(),
                Value<String> currentVersion = const Value.absent(),
                Value<DateTime> appliedAt = const Value.absent(),
                Value<int> totalItems = const Value.absent(),
                Value<int> seedItemCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNutritionCatalogVersionsCompanion(
                catalogKey: catalogKey,
                currentVersion: currentVersion,
                appliedAt: appliedAt,
                totalItems: totalItems,
                seedItemCount: seedItemCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String catalogKey,
                required String currentVersion,
                required DateTime appliedAt,
                required int totalItems,
                required int seedItemCount,
                Value<int> rowid = const Value.absent(),
              }) => LocalNutritionCatalogVersionsCompanion.insert(
                catalogKey: catalogKey,
                currentVersion: currentVersion,
                appliedAt: appliedAt,
                totalItems: totalItems,
                seedItemCount: seedItemCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $LocalNutritionCatalogVersionsTable,
                    LocalNutritionCatalogVersion
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalNutritionCatalogVersionsTable,
                    LocalNutritionCatalogVersion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalNutritionCatalogVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalNutritionCatalogVersionsTable,
      LocalNutritionCatalogVersion,
      $$LocalNutritionCatalogVersionsTableFilterComposer,
      $$LocalNutritionCatalogVersionsTableOrderingComposer,
      $$LocalNutritionCatalogVersionsTableAnnotationComposer,
      $$LocalNutritionCatalogVersionsTableCreateCompanionBuilder,
      $$LocalNutritionCatalogVersionsTableUpdateCompanionBuilder,
      (
        LocalNutritionCatalogVersion,
        BaseReferences<
          _$AppDatabase,
          $LocalNutritionCatalogVersionsTable,
          LocalNutritionCatalogVersion
        >,
      ),
      LocalNutritionCatalogVersion,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalProfilesTableTableManager get localProfiles =>
      $$LocalProfilesTableTableManager(_db, _db.localProfiles);
  $$LocalWellnessProfilesTableTableManager get localWellnessProfiles =>
      $$LocalWellnessProfilesTableTableManager(_db, _db.localWellnessProfiles);
  $$LocalSyncOutboxTableTableManager get localSyncOutbox =>
      $$LocalSyncOutboxTableTableManager(_db, _db.localSyncOutbox);
  $$LocalAppSettingsTableTableManager get localAppSettings =>
      $$LocalAppSettingsTableTableManager(_db, _db.localAppSettings);
  $$LocalNutritionCatalogItemsTableTableManager
  get localNutritionCatalogItems =>
      $$LocalNutritionCatalogItemsTableTableManager(
        _db,
        _db.localNutritionCatalogItems,
      );
  $$LocalNutritionCatalogVersionsTableTableManager
  get localNutritionCatalogVersions =>
      $$LocalNutritionCatalogVersionsTableTableManager(
        _db,
        _db.localNutritionCatalogVersions,
      );
}
