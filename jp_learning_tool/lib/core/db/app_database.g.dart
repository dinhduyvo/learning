// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UsersTable extends Users with TableInfo<$UsersTable, User> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetLevelMeta = const VerificationMeta(
    'targetLevel',
  );
  @override
  late final GeneratedColumn<String> targetLevel = GeneratedColumn<String>(
    'target_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('N5'),
  );
  static const VerificationMeta _needsOnboardingMeta = const VerificationMeta(
    'needsOnboarding',
  );
  @override
  late final GeneratedColumn<bool> needsOnboarding = GeneratedColumn<bool>(
    'needs_onboarding',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_onboarding" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _themeModeMeta = const VerificationMeta(
    'themeMode',
  );
  @override
  late final GeneratedColumn<String> themeMode = GeneratedColumn<String>(
    'theme_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _showReadingMeta = const VerificationMeta(
    'showReading',
  );
  @override
  late final GeneratedColumn<bool> showReading = GeneratedColumn<bool>(
    'show_reading',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_reading" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _showMeaningViMeta = const VerificationMeta(
    'showMeaningVi',
  );
  @override
  late final GeneratedColumn<bool> showMeaningVi = GeneratedColumn<bool>(
    'show_meaning_vi',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_meaning_vi" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    defaultValue: const Constant(false),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    email,
    displayName,
    targetLevel,
    needsOnboarding,
    themeMode,
    showReading,
    showMeaningVi,
    updatedAt,
    isDirty,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<User> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('target_level')) {
      context.handle(
        _targetLevelMeta,
        targetLevel.isAcceptableOrUnknown(
          data['target_level']!,
          _targetLevelMeta,
        ),
      );
    }
    if (data.containsKey('needs_onboarding')) {
      context.handle(
        _needsOnboardingMeta,
        needsOnboarding.isAcceptableOrUnknown(
          data['needs_onboarding']!,
          _needsOnboardingMeta,
        ),
      );
    }
    if (data.containsKey('theme_mode')) {
      context.handle(
        _themeModeMeta,
        themeMode.isAcceptableOrUnknown(data['theme_mode']!, _themeModeMeta),
      );
    }
    if (data.containsKey('show_reading')) {
      context.handle(
        _showReadingMeta,
        showReading.isAcceptableOrUnknown(
          data['show_reading']!,
          _showReadingMeta,
        ),
      );
    }
    if (data.containsKey('show_meaning_vi')) {
      context.handle(
        _showMeaningViMeta,
        showMeaningVi.isAcceptableOrUnknown(
          data['show_meaning_vi']!,
          _showMeaningViMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  User map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return User(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      targetLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_level'],
      )!,
      needsOnboarding: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_onboarding'],
      )!,
      themeMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_mode'],
      )!,
      showReading: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_reading'],
      )!,
      showMeaningVi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_meaning_vi'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UsersTable createAlias(String alias) {
    return $UsersTable(attachedDatabase, alias);
  }
}

class User extends DataClass implements Insertable<User> {
  final String id;
  final String email;
  final String displayName;
  final String targetLevel;
  final bool needsOnboarding;
  final String themeMode;
  final bool showReading;
  final bool showMeaningVi;
  final DateTime updatedAt;
  final bool isDirty;
  final DateTime createdAt;
  const User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.targetLevel,
    required this.needsOnboarding,
    required this.themeMode,
    required this.showReading,
    required this.showMeaningVi,
    required this.updatedAt,
    required this.isDirty,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['email'] = Variable<String>(email);
    map['display_name'] = Variable<String>(displayName);
    map['target_level'] = Variable<String>(targetLevel);
    map['needs_onboarding'] = Variable<bool>(needsOnboarding);
    map['theme_mode'] = Variable<String>(themeMode);
    map['show_reading'] = Variable<bool>(showReading);
    map['show_meaning_vi'] = Variable<bool>(showMeaningVi);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      email: Value(email),
      displayName: Value(displayName),
      targetLevel: Value(targetLevel),
      needsOnboarding: Value(needsOnboarding),
      themeMode: Value(themeMode),
      showReading: Value(showReading),
      showMeaningVi: Value(showMeaningVi),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
      createdAt: Value(createdAt),
    );
  }

  factory User.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return User(
      id: serializer.fromJson<String>(json['id']),
      email: serializer.fromJson<String>(json['email']),
      displayName: serializer.fromJson<String>(json['displayName']),
      targetLevel: serializer.fromJson<String>(json['targetLevel']),
      needsOnboarding: serializer.fromJson<bool>(json['needsOnboarding']),
      themeMode: serializer.fromJson<String>(json['themeMode']),
      showReading: serializer.fromJson<bool>(json['showReading']),
      showMeaningVi: serializer.fromJson<bool>(json['showMeaningVi']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'email': serializer.toJson<String>(email),
      'displayName': serializer.toJson<String>(displayName),
      'targetLevel': serializer.toJson<String>(targetLevel),
      'needsOnboarding': serializer.toJson<bool>(needsOnboarding),
      'themeMode': serializer.toJson<String>(themeMode),
      'showReading': serializer.toJson<bool>(showReading),
      'showMeaningVi': serializer.toJson<bool>(showMeaningVi),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  User copyWith({
    String? id,
    String? email,
    String? displayName,
    String? targetLevel,
    bool? needsOnboarding,
    String? themeMode,
    bool? showReading,
    bool? showMeaningVi,
    DateTime? updatedAt,
    bool? isDirty,
    DateTime? createdAt,
  }) => User(
    id: id ?? this.id,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    targetLevel: targetLevel ?? this.targetLevel,
    needsOnboarding: needsOnboarding ?? this.needsOnboarding,
    themeMode: themeMode ?? this.themeMode,
    showReading: showReading ?? this.showReading,
    showMeaningVi: showMeaningVi ?? this.showMeaningVi,
    updatedAt: updatedAt ?? this.updatedAt,
    isDirty: isDirty ?? this.isDirty,
    createdAt: createdAt ?? this.createdAt,
  );
  User copyWithCompanion(UsersCompanion data) {
    return User(
      id: data.id.present ? data.id.value : this.id,
      email: data.email.present ? data.email.value : this.email,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      targetLevel: data.targetLevel.present
          ? data.targetLevel.value
          : this.targetLevel,
      needsOnboarding: data.needsOnboarding.present
          ? data.needsOnboarding.value
          : this.needsOnboarding,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      showReading: data.showReading.present
          ? data.showReading.value
          : this.showReading,
      showMeaningVi: data.showMeaningVi.present
          ? data.showMeaningVi.value
          : this.showMeaningVi,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('User(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('targetLevel: $targetLevel, ')
          ..write('needsOnboarding: $needsOnboarding, ')
          ..write('themeMode: $themeMode, ')
          ..write('showReading: $showReading, ')
          ..write('showMeaningVi: $showMeaningVi, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    email,
    displayName,
    targetLevel,
    needsOnboarding,
    themeMode,
    showReading,
    showMeaningVi,
    updatedAt,
    isDirty,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is User &&
          other.id == this.id &&
          other.email == this.email &&
          other.displayName == this.displayName &&
          other.targetLevel == this.targetLevel &&
          other.needsOnboarding == this.needsOnboarding &&
          other.themeMode == this.themeMode &&
          other.showReading == this.showReading &&
          other.showMeaningVi == this.showMeaningVi &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty &&
          other.createdAt == this.createdAt);
}

class UsersCompanion extends UpdateCompanion<User> {
  final Value<String> id;
  final Value<String> email;
  final Value<String> displayName;
  final Value<String> targetLevel;
  final Value<bool> needsOnboarding;
  final Value<String> themeMode;
  final Value<bool> showReading;
  final Value<bool> showMeaningVi;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.targetLevel = const Value.absent(),
    this.needsOnboarding = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.showReading = const Value.absent(),
    this.showMeaningVi = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsersCompanion.insert({
    required String id,
    required String email,
    required String displayName,
    this.targetLevel = const Value.absent(),
    this.needsOnboarding = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.showReading = const Value.absent(),
    this.showMeaningVi = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       email = Value(email),
       displayName = Value(displayName);
  static Insertable<User> custom({
    Expression<String>? id,
    Expression<String>? email,
    Expression<String>? displayName,
    Expression<String>? targetLevel,
    Expression<bool>? needsOnboarding,
    Expression<String>? themeMode,
    Expression<bool>? showReading,
    Expression<bool>? showMeaningVi,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (email != null) 'email': email,
      if (displayName != null) 'display_name': displayName,
      if (targetLevel != null) 'target_level': targetLevel,
      if (needsOnboarding != null) 'needs_onboarding': needsOnboarding,
      if (themeMode != null) 'theme_mode': themeMode,
      if (showReading != null) 'show_reading': showReading,
      if (showMeaningVi != null) 'show_meaning_vi': showMeaningVi,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsersCompanion copyWith({
    Value<String>? id,
    Value<String>? email,
    Value<String>? displayName,
    Value<String>? targetLevel,
    Value<bool>? needsOnboarding,
    Value<String>? themeMode,
    Value<bool>? showReading,
    Value<bool>? showMeaningVi,
    Value<DateTime>? updatedAt,
    Value<bool>? isDirty,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return UsersCompanion(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      targetLevel: targetLevel ?? this.targetLevel,
      needsOnboarding: needsOnboarding ?? this.needsOnboarding,
      themeMode: themeMode ?? this.themeMode,
      showReading: showReading ?? this.showReading,
      showMeaningVi: showMeaningVi ?? this.showMeaningVi,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (targetLevel.present) {
      map['target_level'] = Variable<String>(targetLevel.value);
    }
    if (needsOnboarding.present) {
      map['needs_onboarding'] = Variable<bool>(needsOnboarding.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(themeMode.value);
    }
    if (showReading.present) {
      map['show_reading'] = Variable<bool>(showReading.value);
    }
    if (showMeaningVi.present) {
      map['show_meaning_vi'] = Variable<bool>(showMeaningVi.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('targetLevel: $targetLevel, ')
          ..write('needsOnboarding: $needsOnboarding, ')
          ..write('themeMode: $themeMode, ')
          ..write('showReading: $showReading, ')
          ..write('showMeaningVi: $showMeaningVi, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LessonsTable extends Lessons with TableInfo<$LessonsTable, Lesson> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LessonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ja'),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonNumberMeta = const VerificationMeta(
    'lessonNumber',
  );
  @override
  late final GeneratedColumn<int> lessonNumber = GeneratedColumn<int>(
    'lesson_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    language,
    level,
    lessonNumber,
    title,
    description,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lessons';
  @override
  VerificationContext validateIntegrity(
    Insertable<Lesson> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('lesson_number')) {
      context.handle(
        _lessonNumberMeta,
        lessonNumber.isAcceptableOrUnknown(
          data['lesson_number']!,
          _lessonNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lessonNumberMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Lesson map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Lesson(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      lessonNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lesson_number'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
    );
  }

  @override
  $LessonsTable createAlias(String alias) {
    return $LessonsTable(attachedDatabase, alias);
  }
}

class Lesson extends DataClass implements Insertable<Lesson> {
  final String id;
  final String language;
  final String level;
  final int lessonNumber;
  final String title;
  final String description;
  const Lesson({
    required this.id,
    required this.language,
    required this.level,
    required this.lessonNumber,
    required this.title,
    required this.description,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['language'] = Variable<String>(language);
    map['level'] = Variable<String>(level);
    map['lesson_number'] = Variable<int>(lessonNumber);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    return map;
  }

  LessonsCompanion toCompanion(bool nullToAbsent) {
    return LessonsCompanion(
      id: Value(id),
      language: Value(language),
      level: Value(level),
      lessonNumber: Value(lessonNumber),
      title: Value(title),
      description: Value(description),
    );
  }

  factory Lesson.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Lesson(
      id: serializer.fromJson<String>(json['id']),
      language: serializer.fromJson<String>(json['language']),
      level: serializer.fromJson<String>(json['level']),
      lessonNumber: serializer.fromJson<int>(json['lessonNumber']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'language': serializer.toJson<String>(language),
      'level': serializer.toJson<String>(level),
      'lessonNumber': serializer.toJson<int>(lessonNumber),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
    };
  }

  Lesson copyWith({
    String? id,
    String? language,
    String? level,
    int? lessonNumber,
    String? title,
    String? description,
  }) => Lesson(
    id: id ?? this.id,
    language: language ?? this.language,
    level: level ?? this.level,
    lessonNumber: lessonNumber ?? this.lessonNumber,
    title: title ?? this.title,
    description: description ?? this.description,
  );
  Lesson copyWithCompanion(LessonsCompanion data) {
    return Lesson(
      id: data.id.present ? data.id.value : this.id,
      language: data.language.present ? data.language.value : this.language,
      level: data.level.present ? data.level.value : this.level,
      lessonNumber: data.lessonNumber.present
          ? data.lessonNumber.value
          : this.lessonNumber,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Lesson(')
          ..write('id: $id, ')
          ..write('language: $language, ')
          ..write('level: $level, ')
          ..write('lessonNumber: $lessonNumber, ')
          ..write('title: $title, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, language, level, lessonNumber, title, description);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Lesson &&
          other.id == this.id &&
          other.language == this.language &&
          other.level == this.level &&
          other.lessonNumber == this.lessonNumber &&
          other.title == this.title &&
          other.description == this.description);
}

class LessonsCompanion extends UpdateCompanion<Lesson> {
  final Value<String> id;
  final Value<String> language;
  final Value<String> level;
  final Value<int> lessonNumber;
  final Value<String> title;
  final Value<String> description;
  final Value<int> rowid;
  const LessonsCompanion({
    this.id = const Value.absent(),
    this.language = const Value.absent(),
    this.level = const Value.absent(),
    this.lessonNumber = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LessonsCompanion.insert({
    required String id,
    this.language = const Value.absent(),
    required String level,
    required int lessonNumber,
    required String title,
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       level = Value(level),
       lessonNumber = Value(lessonNumber),
       title = Value(title);
  static Insertable<Lesson> custom({
    Expression<String>? id,
    Expression<String>? language,
    Expression<String>? level,
    Expression<int>? lessonNumber,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (language != null) 'language': language,
      if (level != null) 'level': level,
      if (lessonNumber != null) 'lesson_number': lessonNumber,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LessonsCompanion copyWith({
    Value<String>? id,
    Value<String>? language,
    Value<String>? level,
    Value<int>? lessonNumber,
    Value<String>? title,
    Value<String>? description,
    Value<int>? rowid,
  }) {
    return LessonsCompanion(
      id: id ?? this.id,
      language: language ?? this.language,
      level: level ?? this.level,
      lessonNumber: lessonNumber ?? this.lessonNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (lessonNumber.present) {
      map['lesson_number'] = Variable<int>(lessonNumber.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LessonsCompanion(')
          ..write('id: $id, ')
          ..write('language: $language, ')
          ..write('level: $level, ')
          ..write('lessonNumber: $lessonNumber, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VocabItemsTable extends VocabItems
    with TableInfo<$VocabItemsTable, VocabItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VocabItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  @override
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
    'word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meaningMeta = const VerificationMeta(
    'meaning',
  );
  @override
  late final GeneratedColumn<String> meaning = GeneratedColumn<String>(
    'meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partOfSpeechMeta = const VerificationMeta(
    'partOfSpeech',
  );
  @override
  late final GeneratedColumn<String> partOfSpeech = GeneratedColumn<String>(
    'part_of_speech',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _exampleJpMeta = const VerificationMeta(
    'exampleJp',
  );
  @override
  late final GeneratedColumn<String> exampleJp = GeneratedColumn<String>(
    'example_jp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _exampleViMeta = const VerificationMeta(
    'exampleVi',
  );
  @override
  late final GeneratedColumn<String> exampleVi = GeneratedColumn<String>(
    'example_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    word,
    reading,
    meaning,
    partOfSpeech,
    exampleJp,
    exampleVi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vocab_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<VocabItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('word')) {
      context.handle(
        _wordMeta,
        word.isAcceptableOrUnknown(data['word']!, _wordMeta),
      );
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    } else if (isInserting) {
      context.missing(_readingMeta);
    }
    if (data.containsKey('meaning')) {
      context.handle(
        _meaningMeta,
        meaning.isAcceptableOrUnknown(data['meaning']!, _meaningMeta),
      );
    } else if (isInserting) {
      context.missing(_meaningMeta);
    }
    if (data.containsKey('part_of_speech')) {
      context.handle(
        _partOfSpeechMeta,
        partOfSpeech.isAcceptableOrUnknown(
          data['part_of_speech']!,
          _partOfSpeechMeta,
        ),
      );
    }
    if (data.containsKey('example_jp')) {
      context.handle(
        _exampleJpMeta,
        exampleJp.isAcceptableOrUnknown(data['example_jp']!, _exampleJpMeta),
      );
    }
    if (data.containsKey('example_vi')) {
      context.handle(
        _exampleViMeta,
        exampleVi.isAcceptableOrUnknown(data['example_vi']!, _exampleViMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VocabItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VocabItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      word: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      meaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning'],
      )!,
      partOfSpeech: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}part_of_speech'],
      )!,
      exampleJp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_jp'],
      )!,
      exampleVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_vi'],
      )!,
    );
  }

  @override
  $VocabItemsTable createAlias(String alias) {
    return $VocabItemsTable(attachedDatabase, alias);
  }
}

class VocabItem extends DataClass implements Insertable<VocabItem> {
  final String id;
  final String lessonId;
  final String word;
  final String reading;
  final String meaning;
  final String partOfSpeech;
  final String exampleJp;
  final String exampleVi;
  const VocabItem({
    required this.id,
    required this.lessonId,
    required this.word,
    required this.reading,
    required this.meaning,
    required this.partOfSpeech,
    required this.exampleJp,
    required this.exampleVi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['word'] = Variable<String>(word);
    map['reading'] = Variable<String>(reading);
    map['meaning'] = Variable<String>(meaning);
    map['part_of_speech'] = Variable<String>(partOfSpeech);
    map['example_jp'] = Variable<String>(exampleJp);
    map['example_vi'] = Variable<String>(exampleVi);
    return map;
  }

  VocabItemsCompanion toCompanion(bool nullToAbsent) {
    return VocabItemsCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      word: Value(word),
      reading: Value(reading),
      meaning: Value(meaning),
      partOfSpeech: Value(partOfSpeech),
      exampleJp: Value(exampleJp),
      exampleVi: Value(exampleVi),
    );
  }

  factory VocabItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VocabItem(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      word: serializer.fromJson<String>(json['word']),
      reading: serializer.fromJson<String>(json['reading']),
      meaning: serializer.fromJson<String>(json['meaning']),
      partOfSpeech: serializer.fromJson<String>(json['partOfSpeech']),
      exampleJp: serializer.fromJson<String>(json['exampleJp']),
      exampleVi: serializer.fromJson<String>(json['exampleVi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'word': serializer.toJson<String>(word),
      'reading': serializer.toJson<String>(reading),
      'meaning': serializer.toJson<String>(meaning),
      'partOfSpeech': serializer.toJson<String>(partOfSpeech),
      'exampleJp': serializer.toJson<String>(exampleJp),
      'exampleVi': serializer.toJson<String>(exampleVi),
    };
  }

  VocabItem copyWith({
    String? id,
    String? lessonId,
    String? word,
    String? reading,
    String? meaning,
    String? partOfSpeech,
    String? exampleJp,
    String? exampleVi,
  }) => VocabItem(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    word: word ?? this.word,
    reading: reading ?? this.reading,
    meaning: meaning ?? this.meaning,
    partOfSpeech: partOfSpeech ?? this.partOfSpeech,
    exampleJp: exampleJp ?? this.exampleJp,
    exampleVi: exampleVi ?? this.exampleVi,
  );
  VocabItem copyWithCompanion(VocabItemsCompanion data) {
    return VocabItem(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      word: data.word.present ? data.word.value : this.word,
      reading: data.reading.present ? data.reading.value : this.reading,
      meaning: data.meaning.present ? data.meaning.value : this.meaning,
      partOfSpeech: data.partOfSpeech.present
          ? data.partOfSpeech.value
          : this.partOfSpeech,
      exampleJp: data.exampleJp.present ? data.exampleJp.value : this.exampleJp,
      exampleVi: data.exampleVi.present ? data.exampleVi.value : this.exampleVi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VocabItem(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('word: $word, ')
          ..write('reading: $reading, ')
          ..write('meaning: $meaning, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('exampleJp: $exampleJp, ')
          ..write('exampleVi: $exampleVi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    lessonId,
    word,
    reading,
    meaning,
    partOfSpeech,
    exampleJp,
    exampleVi,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VocabItem &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.word == this.word &&
          other.reading == this.reading &&
          other.meaning == this.meaning &&
          other.partOfSpeech == this.partOfSpeech &&
          other.exampleJp == this.exampleJp &&
          other.exampleVi == this.exampleVi);
}

class VocabItemsCompanion extends UpdateCompanion<VocabItem> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String> word;
  final Value<String> reading;
  final Value<String> meaning;
  final Value<String> partOfSpeech;
  final Value<String> exampleJp;
  final Value<String> exampleVi;
  final Value<int> rowid;
  const VocabItemsCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.word = const Value.absent(),
    this.reading = const Value.absent(),
    this.meaning = const Value.absent(),
    this.partOfSpeech = const Value.absent(),
    this.exampleJp = const Value.absent(),
    this.exampleVi = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VocabItemsCompanion.insert({
    required String id,
    required String lessonId,
    required String word,
    required String reading,
    required String meaning,
    this.partOfSpeech = const Value.absent(),
    this.exampleJp = const Value.absent(),
    this.exampleVi = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       word = Value(word),
       reading = Value(reading),
       meaning = Value(meaning);
  static Insertable<VocabItem> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? word,
    Expression<String>? reading,
    Expression<String>? meaning,
    Expression<String>? partOfSpeech,
    Expression<String>? exampleJp,
    Expression<String>? exampleVi,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (word != null) 'word': word,
      if (reading != null) 'reading': reading,
      if (meaning != null) 'meaning': meaning,
      if (partOfSpeech != null) 'part_of_speech': partOfSpeech,
      if (exampleJp != null) 'example_jp': exampleJp,
      if (exampleVi != null) 'example_vi': exampleVi,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VocabItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String>? word,
    Value<String>? reading,
    Value<String>? meaning,
    Value<String>? partOfSpeech,
    Value<String>? exampleJp,
    Value<String>? exampleVi,
    Value<int>? rowid,
  }) {
    return VocabItemsCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      word: word ?? this.word,
      reading: reading ?? this.reading,
      meaning: meaning ?? this.meaning,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      exampleJp: exampleJp ?? this.exampleJp,
      exampleVi: exampleVi ?? this.exampleVi,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (meaning.present) {
      map['meaning'] = Variable<String>(meaning.value);
    }
    if (partOfSpeech.present) {
      map['part_of_speech'] = Variable<String>(partOfSpeech.value);
    }
    if (exampleJp.present) {
      map['example_jp'] = Variable<String>(exampleJp.value);
    }
    if (exampleVi.present) {
      map['example_vi'] = Variable<String>(exampleVi.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VocabItemsCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('word: $word, ')
          ..write('reading: $reading, ')
          ..write('meaning: $meaning, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('exampleJp: $exampleJp, ')
          ..write('exampleVi: $exampleVi, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GrammarPointsTable extends GrammarPoints
    with TableInfo<$GrammarPointsTable, GrammarPoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GrammarPointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exampleJpMeta = const VerificationMeta(
    'exampleJp',
  );
  @override
  late final GeneratedColumn<String> exampleJp = GeneratedColumn<String>(
    'example_jp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _exampleViMeta = const VerificationMeta(
    'exampleVi',
  );
  @override
  late final GeneratedColumn<String> exampleVi = GeneratedColumn<String>(
    'example_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    pattern,
    explanation,
    exampleJp,
    exampleVi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grammar_points';
  @override
  VerificationContext validateIntegrity(
    Insertable<GrammarPoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_explanationMeta);
    }
    if (data.containsKey('example_jp')) {
      context.handle(
        _exampleJpMeta,
        exampleJp.isAcceptableOrUnknown(data['example_jp']!, _exampleJpMeta),
      );
    }
    if (data.containsKey('example_vi')) {
      context.handle(
        _exampleViMeta,
        exampleVi.isAcceptableOrUnknown(data['example_vi']!, _exampleViMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GrammarPoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrammarPoint(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      )!,
      exampleJp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_jp'],
      )!,
      exampleVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_vi'],
      )!,
    );
  }

  @override
  $GrammarPointsTable createAlias(String alias) {
    return $GrammarPointsTable(attachedDatabase, alias);
  }
}

class GrammarPoint extends DataClass implements Insertable<GrammarPoint> {
  final String id;
  final String lessonId;
  final String pattern;
  final String explanation;
  final String exampleJp;
  final String exampleVi;
  const GrammarPoint({
    required this.id,
    required this.lessonId,
    required this.pattern,
    required this.explanation,
    required this.exampleJp,
    required this.exampleVi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['pattern'] = Variable<String>(pattern);
    map['explanation'] = Variable<String>(explanation);
    map['example_jp'] = Variable<String>(exampleJp);
    map['example_vi'] = Variable<String>(exampleVi);
    return map;
  }

  GrammarPointsCompanion toCompanion(bool nullToAbsent) {
    return GrammarPointsCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      pattern: Value(pattern),
      explanation: Value(explanation),
      exampleJp: Value(exampleJp),
      exampleVi: Value(exampleVi),
    );
  }

  factory GrammarPoint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrammarPoint(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      pattern: serializer.fromJson<String>(json['pattern']),
      explanation: serializer.fromJson<String>(json['explanation']),
      exampleJp: serializer.fromJson<String>(json['exampleJp']),
      exampleVi: serializer.fromJson<String>(json['exampleVi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'pattern': serializer.toJson<String>(pattern),
      'explanation': serializer.toJson<String>(explanation),
      'exampleJp': serializer.toJson<String>(exampleJp),
      'exampleVi': serializer.toJson<String>(exampleVi),
    };
  }

  GrammarPoint copyWith({
    String? id,
    String? lessonId,
    String? pattern,
    String? explanation,
    String? exampleJp,
    String? exampleVi,
  }) => GrammarPoint(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    pattern: pattern ?? this.pattern,
    explanation: explanation ?? this.explanation,
    exampleJp: exampleJp ?? this.exampleJp,
    exampleVi: exampleVi ?? this.exampleVi,
  );
  GrammarPoint copyWithCompanion(GrammarPointsCompanion data) {
    return GrammarPoint(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      exampleJp: data.exampleJp.present ? data.exampleJp.value : this.exampleJp,
      exampleVi: data.exampleVi.present ? data.exampleVi.value : this.exampleVi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrammarPoint(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('pattern: $pattern, ')
          ..write('explanation: $explanation, ')
          ..write('exampleJp: $exampleJp, ')
          ..write('exampleVi: $exampleVi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, lessonId, pattern, explanation, exampleJp, exampleVi);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrammarPoint &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.pattern == this.pattern &&
          other.explanation == this.explanation &&
          other.exampleJp == this.exampleJp &&
          other.exampleVi == this.exampleVi);
}

class GrammarPointsCompanion extends UpdateCompanion<GrammarPoint> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String> pattern;
  final Value<String> explanation;
  final Value<String> exampleJp;
  final Value<String> exampleVi;
  final Value<int> rowid;
  const GrammarPointsCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.pattern = const Value.absent(),
    this.explanation = const Value.absent(),
    this.exampleJp = const Value.absent(),
    this.exampleVi = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GrammarPointsCompanion.insert({
    required String id,
    required String lessonId,
    required String pattern,
    required String explanation,
    this.exampleJp = const Value.absent(),
    this.exampleVi = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       pattern = Value(pattern),
       explanation = Value(explanation);
  static Insertable<GrammarPoint> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? pattern,
    Expression<String>? explanation,
    Expression<String>? exampleJp,
    Expression<String>? exampleVi,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (pattern != null) 'pattern': pattern,
      if (explanation != null) 'explanation': explanation,
      if (exampleJp != null) 'example_jp': exampleJp,
      if (exampleVi != null) 'example_vi': exampleVi,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GrammarPointsCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String>? pattern,
    Value<String>? explanation,
    Value<String>? exampleJp,
    Value<String>? exampleVi,
    Value<int>? rowid,
  }) {
    return GrammarPointsCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      pattern: pattern ?? this.pattern,
      explanation: explanation ?? this.explanation,
      exampleJp: exampleJp ?? this.exampleJp,
      exampleVi: exampleVi ?? this.exampleVi,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (exampleJp.present) {
      map['example_jp'] = Variable<String>(exampleJp.value);
    }
    if (exampleVi.present) {
      map['example_vi'] = Variable<String>(exampleVi.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GrammarPointsCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('pattern: $pattern, ')
          ..write('explanation: $explanation, ')
          ..write('exampleJp: $exampleJp, ')
          ..write('exampleVi: $exampleVi, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KanjiItemsTable extends KanjiItems
    with TableInfo<$KanjiItemsTable, KanjiItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KanjiItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _characterMeta = const VerificationMeta(
    'character',
  );
  @override
  late final GeneratedColumn<String> character = GeneratedColumn<String>(
    'character',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _onyomiMeta = const VerificationMeta('onyomi');
  @override
  late final GeneratedColumn<String> onyomi = GeneratedColumn<String>(
    'onyomi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kunyomiMeta = const VerificationMeta(
    'kunyomi',
  );
  @override
  late final GeneratedColumn<String> kunyomi = GeneratedColumn<String>(
    'kunyomi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _meaningMeta = const VerificationMeta(
    'meaning',
  );
  @override
  late final GeneratedColumn<String> meaning = GeneratedColumn<String>(
    'meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _strokesMeta = const VerificationMeta(
    'strokes',
  );
  @override
  late final GeneratedColumn<int> strokes = GeneratedColumn<int>(
    'strokes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    character,
    onyomi,
    kunyomi,
    meaning,
    strokes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kanji_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<KanjiItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('character')) {
      context.handle(
        _characterMeta,
        character.isAcceptableOrUnknown(data['character']!, _characterMeta),
      );
    } else if (isInserting) {
      context.missing(_characterMeta);
    }
    if (data.containsKey('onyomi')) {
      context.handle(
        _onyomiMeta,
        onyomi.isAcceptableOrUnknown(data['onyomi']!, _onyomiMeta),
      );
    }
    if (data.containsKey('kunyomi')) {
      context.handle(
        _kunyomiMeta,
        kunyomi.isAcceptableOrUnknown(data['kunyomi']!, _kunyomiMeta),
      );
    }
    if (data.containsKey('meaning')) {
      context.handle(
        _meaningMeta,
        meaning.isAcceptableOrUnknown(data['meaning']!, _meaningMeta),
      );
    } else if (isInserting) {
      context.missing(_meaningMeta);
    }
    if (data.containsKey('strokes')) {
      context.handle(
        _strokesMeta,
        strokes.isAcceptableOrUnknown(data['strokes']!, _strokesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KanjiItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KanjiItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      character: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}character'],
      )!,
      onyomi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}onyomi'],
      )!,
      kunyomi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kunyomi'],
      )!,
      meaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning'],
      )!,
      strokes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}strokes'],
      )!,
    );
  }

  @override
  $KanjiItemsTable createAlias(String alias) {
    return $KanjiItemsTable(attachedDatabase, alias);
  }
}

class KanjiItem extends DataClass implements Insertable<KanjiItem> {
  final String id;
  final String lessonId;
  final String character;
  final String onyomi;
  final String kunyomi;
  final String meaning;
  final int strokes;
  const KanjiItem({
    required this.id,
    required this.lessonId,
    required this.character,
    required this.onyomi,
    required this.kunyomi,
    required this.meaning,
    required this.strokes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['character'] = Variable<String>(character);
    map['onyomi'] = Variable<String>(onyomi);
    map['kunyomi'] = Variable<String>(kunyomi);
    map['meaning'] = Variable<String>(meaning);
    map['strokes'] = Variable<int>(strokes);
    return map;
  }

  KanjiItemsCompanion toCompanion(bool nullToAbsent) {
    return KanjiItemsCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      character: Value(character),
      onyomi: Value(onyomi),
      kunyomi: Value(kunyomi),
      meaning: Value(meaning),
      strokes: Value(strokes),
    );
  }

  factory KanjiItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KanjiItem(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      character: serializer.fromJson<String>(json['character']),
      onyomi: serializer.fromJson<String>(json['onyomi']),
      kunyomi: serializer.fromJson<String>(json['kunyomi']),
      meaning: serializer.fromJson<String>(json['meaning']),
      strokes: serializer.fromJson<int>(json['strokes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'character': serializer.toJson<String>(character),
      'onyomi': serializer.toJson<String>(onyomi),
      'kunyomi': serializer.toJson<String>(kunyomi),
      'meaning': serializer.toJson<String>(meaning),
      'strokes': serializer.toJson<int>(strokes),
    };
  }

  KanjiItem copyWith({
    String? id,
    String? lessonId,
    String? character,
    String? onyomi,
    String? kunyomi,
    String? meaning,
    int? strokes,
  }) => KanjiItem(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    character: character ?? this.character,
    onyomi: onyomi ?? this.onyomi,
    kunyomi: kunyomi ?? this.kunyomi,
    meaning: meaning ?? this.meaning,
    strokes: strokes ?? this.strokes,
  );
  KanjiItem copyWithCompanion(KanjiItemsCompanion data) {
    return KanjiItem(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      character: data.character.present ? data.character.value : this.character,
      onyomi: data.onyomi.present ? data.onyomi.value : this.onyomi,
      kunyomi: data.kunyomi.present ? data.kunyomi.value : this.kunyomi,
      meaning: data.meaning.present ? data.meaning.value : this.meaning,
      strokes: data.strokes.present ? data.strokes.value : this.strokes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KanjiItem(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('character: $character, ')
          ..write('onyomi: $onyomi, ')
          ..write('kunyomi: $kunyomi, ')
          ..write('meaning: $meaning, ')
          ..write('strokes: $strokes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, lessonId, character, onyomi, kunyomi, meaning, strokes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KanjiItem &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.character == this.character &&
          other.onyomi == this.onyomi &&
          other.kunyomi == this.kunyomi &&
          other.meaning == this.meaning &&
          other.strokes == this.strokes);
}

class KanjiItemsCompanion extends UpdateCompanion<KanjiItem> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String> character;
  final Value<String> onyomi;
  final Value<String> kunyomi;
  final Value<String> meaning;
  final Value<int> strokes;
  final Value<int> rowid;
  const KanjiItemsCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.character = const Value.absent(),
    this.onyomi = const Value.absent(),
    this.kunyomi = const Value.absent(),
    this.meaning = const Value.absent(),
    this.strokes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KanjiItemsCompanion.insert({
    required String id,
    required String lessonId,
    required String character,
    this.onyomi = const Value.absent(),
    this.kunyomi = const Value.absent(),
    required String meaning,
    this.strokes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       character = Value(character),
       meaning = Value(meaning);
  static Insertable<KanjiItem> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? character,
    Expression<String>? onyomi,
    Expression<String>? kunyomi,
    Expression<String>? meaning,
    Expression<int>? strokes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (character != null) 'character': character,
      if (onyomi != null) 'onyomi': onyomi,
      if (kunyomi != null) 'kunyomi': kunyomi,
      if (meaning != null) 'meaning': meaning,
      if (strokes != null) 'strokes': strokes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KanjiItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String>? character,
    Value<String>? onyomi,
    Value<String>? kunyomi,
    Value<String>? meaning,
    Value<int>? strokes,
    Value<int>? rowid,
  }) {
    return KanjiItemsCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      character: character ?? this.character,
      onyomi: onyomi ?? this.onyomi,
      kunyomi: kunyomi ?? this.kunyomi,
      meaning: meaning ?? this.meaning,
      strokes: strokes ?? this.strokes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (character.present) {
      map['character'] = Variable<String>(character.value);
    }
    if (onyomi.present) {
      map['onyomi'] = Variable<String>(onyomi.value);
    }
    if (kunyomi.present) {
      map['kunyomi'] = Variable<String>(kunyomi.value);
    }
    if (meaning.present) {
      map['meaning'] = Variable<String>(meaning.value);
    }
    if (strokes.present) {
      map['strokes'] = Variable<int>(strokes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KanjiItemsCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('character: $character, ')
          ..write('onyomi: $onyomi, ')
          ..write('kunyomi: $kunyomi, ')
          ..write('meaning: $meaning, ')
          ..write('strokes: $strokes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KaiwaLinesTable extends KaiwaLines
    with TableInfo<$KaiwaLinesTable, KaiwaLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KaiwaLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _lineOrderMeta = const VerificationMeta(
    'lineOrder',
  );
  @override
  late final GeneratedColumn<int> lineOrder = GeneratedColumn<int>(
    'line_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speakerNameMeta = const VerificationMeta(
    'speakerName',
  );
  @override
  late final GeneratedColumn<String> speakerName = GeneratedColumn<String>(
    'speaker_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speakerGenderMeta = const VerificationMeta(
    'speakerGender',
  );
  @override
  late final GeneratedColumn<String> speakerGender = GeneratedColumn<String>(
    'speaker_gender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textJpMeta = const VerificationMeta('textJp');
  @override
  late final GeneratedColumn<String> textJp = GeneratedColumn<String>(
    'text_jp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _meaningViMeta = const VerificationMeta(
    'meaningVi',
  );
  @override
  late final GeneratedColumn<String> meaningVi = GeneratedColumn<String>(
    'meaning_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    lineOrder,
    speakerName,
    speakerGender,
    textJp,
    reading,
    meaningVi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kaiwa_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<KaiwaLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('line_order')) {
      context.handle(
        _lineOrderMeta,
        lineOrder.isAcceptableOrUnknown(data['line_order']!, _lineOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_lineOrderMeta);
    }
    if (data.containsKey('speaker_name')) {
      context.handle(
        _speakerNameMeta,
        speakerName.isAcceptableOrUnknown(
          data['speaker_name']!,
          _speakerNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_speakerNameMeta);
    }
    if (data.containsKey('speaker_gender')) {
      context.handle(
        _speakerGenderMeta,
        speakerGender.isAcceptableOrUnknown(
          data['speaker_gender']!,
          _speakerGenderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_speakerGenderMeta);
    }
    if (data.containsKey('text_jp')) {
      context.handle(
        _textJpMeta,
        textJp.isAcceptableOrUnknown(data['text_jp']!, _textJpMeta),
      );
    } else if (isInserting) {
      context.missing(_textJpMeta);
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    }
    if (data.containsKey('meaning_vi')) {
      context.handle(
        _meaningViMeta,
        meaningVi.isAcceptableOrUnknown(data['meaning_vi']!, _meaningViMeta),
      );
    } else if (isInserting) {
      context.missing(_meaningViMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KaiwaLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KaiwaLine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      lineOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_order'],
      )!,
      speakerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speaker_name'],
      )!,
      speakerGender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speaker_gender'],
      )!,
      textJp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_jp'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      meaningVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning_vi'],
      )!,
    );
  }

  @override
  $KaiwaLinesTable createAlias(String alias) {
    return $KaiwaLinesTable(attachedDatabase, alias);
  }
}

class KaiwaLine extends DataClass implements Insertable<KaiwaLine> {
  final String id;
  final String lessonId;
  final int lineOrder;
  final String speakerName;
  final String speakerGender;
  final String textJp;
  final String reading;
  final String meaningVi;
  const KaiwaLine({
    required this.id,
    required this.lessonId,
    required this.lineOrder,
    required this.speakerName,
    required this.speakerGender,
    required this.textJp,
    required this.reading,
    required this.meaningVi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['line_order'] = Variable<int>(lineOrder);
    map['speaker_name'] = Variable<String>(speakerName);
    map['speaker_gender'] = Variable<String>(speakerGender);
    map['text_jp'] = Variable<String>(textJp);
    map['reading'] = Variable<String>(reading);
    map['meaning_vi'] = Variable<String>(meaningVi);
    return map;
  }

  KaiwaLinesCompanion toCompanion(bool nullToAbsent) {
    return KaiwaLinesCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      lineOrder: Value(lineOrder),
      speakerName: Value(speakerName),
      speakerGender: Value(speakerGender),
      textJp: Value(textJp),
      reading: Value(reading),
      meaningVi: Value(meaningVi),
    );
  }

  factory KaiwaLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KaiwaLine(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      lineOrder: serializer.fromJson<int>(json['lineOrder']),
      speakerName: serializer.fromJson<String>(json['speakerName']),
      speakerGender: serializer.fromJson<String>(json['speakerGender']),
      textJp: serializer.fromJson<String>(json['textJp']),
      reading: serializer.fromJson<String>(json['reading']),
      meaningVi: serializer.fromJson<String>(json['meaningVi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'lineOrder': serializer.toJson<int>(lineOrder),
      'speakerName': serializer.toJson<String>(speakerName),
      'speakerGender': serializer.toJson<String>(speakerGender),
      'textJp': serializer.toJson<String>(textJp),
      'reading': serializer.toJson<String>(reading),
      'meaningVi': serializer.toJson<String>(meaningVi),
    };
  }

  KaiwaLine copyWith({
    String? id,
    String? lessonId,
    int? lineOrder,
    String? speakerName,
    String? speakerGender,
    String? textJp,
    String? reading,
    String? meaningVi,
  }) => KaiwaLine(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    lineOrder: lineOrder ?? this.lineOrder,
    speakerName: speakerName ?? this.speakerName,
    speakerGender: speakerGender ?? this.speakerGender,
    textJp: textJp ?? this.textJp,
    reading: reading ?? this.reading,
    meaningVi: meaningVi ?? this.meaningVi,
  );
  KaiwaLine copyWithCompanion(KaiwaLinesCompanion data) {
    return KaiwaLine(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      lineOrder: data.lineOrder.present ? data.lineOrder.value : this.lineOrder,
      speakerName: data.speakerName.present
          ? data.speakerName.value
          : this.speakerName,
      speakerGender: data.speakerGender.present
          ? data.speakerGender.value
          : this.speakerGender,
      textJp: data.textJp.present ? data.textJp.value : this.textJp,
      reading: data.reading.present ? data.reading.value : this.reading,
      meaningVi: data.meaningVi.present ? data.meaningVi.value : this.meaningVi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KaiwaLine(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('lineOrder: $lineOrder, ')
          ..write('speakerName: $speakerName, ')
          ..write('speakerGender: $speakerGender, ')
          ..write('textJp: $textJp, ')
          ..write('reading: $reading, ')
          ..write('meaningVi: $meaningVi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    lessonId,
    lineOrder,
    speakerName,
    speakerGender,
    textJp,
    reading,
    meaningVi,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KaiwaLine &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.lineOrder == this.lineOrder &&
          other.speakerName == this.speakerName &&
          other.speakerGender == this.speakerGender &&
          other.textJp == this.textJp &&
          other.reading == this.reading &&
          other.meaningVi == this.meaningVi);
}

class KaiwaLinesCompanion extends UpdateCompanion<KaiwaLine> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<int> lineOrder;
  final Value<String> speakerName;
  final Value<String> speakerGender;
  final Value<String> textJp;
  final Value<String> reading;
  final Value<String> meaningVi;
  final Value<int> rowid;
  const KaiwaLinesCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.lineOrder = const Value.absent(),
    this.speakerName = const Value.absent(),
    this.speakerGender = const Value.absent(),
    this.textJp = const Value.absent(),
    this.reading = const Value.absent(),
    this.meaningVi = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KaiwaLinesCompanion.insert({
    required String id,
    required String lessonId,
    required int lineOrder,
    required String speakerName,
    required String speakerGender,
    required String textJp,
    this.reading = const Value.absent(),
    required String meaningVi,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       lineOrder = Value(lineOrder),
       speakerName = Value(speakerName),
       speakerGender = Value(speakerGender),
       textJp = Value(textJp),
       meaningVi = Value(meaningVi);
  static Insertable<KaiwaLine> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<int>? lineOrder,
    Expression<String>? speakerName,
    Expression<String>? speakerGender,
    Expression<String>? textJp,
    Expression<String>? reading,
    Expression<String>? meaningVi,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (lineOrder != null) 'line_order': lineOrder,
      if (speakerName != null) 'speaker_name': speakerName,
      if (speakerGender != null) 'speaker_gender': speakerGender,
      if (textJp != null) 'text_jp': textJp,
      if (reading != null) 'reading': reading,
      if (meaningVi != null) 'meaning_vi': meaningVi,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KaiwaLinesCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<int>? lineOrder,
    Value<String>? speakerName,
    Value<String>? speakerGender,
    Value<String>? textJp,
    Value<String>? reading,
    Value<String>? meaningVi,
    Value<int>? rowid,
  }) {
    return KaiwaLinesCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      lineOrder: lineOrder ?? this.lineOrder,
      speakerName: speakerName ?? this.speakerName,
      speakerGender: speakerGender ?? this.speakerGender,
      textJp: textJp ?? this.textJp,
      reading: reading ?? this.reading,
      meaningVi: meaningVi ?? this.meaningVi,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (lineOrder.present) {
      map['line_order'] = Variable<int>(lineOrder.value);
    }
    if (speakerName.present) {
      map['speaker_name'] = Variable<String>(speakerName.value);
    }
    if (speakerGender.present) {
      map['speaker_gender'] = Variable<String>(speakerGender.value);
    }
    if (textJp.present) {
      map['text_jp'] = Variable<String>(textJp.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (meaningVi.present) {
      map['meaning_vi'] = Variable<String>(meaningVi.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KaiwaLinesCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('lineOrder: $lineOrder, ')
          ..write('speakerName: $speakerName, ')
          ..write('speakerGender: $speakerGender, ')
          ..write('textJp: $textJp, ')
          ..write('reading: $reading, ')
          ..write('meaningVi: $meaningVi, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingPassagesTable extends ReadingPassages
    with TableInfo<$ReadingPassagesTable, ReadingPassage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingPassagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _translationViMeta = const VerificationMeta(
    'translationVi',
  );
  @override
  late final GeneratedColumn<String> translationVi = GeneratedColumn<String>(
    'translation_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    title,
    content,
    translationVi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_passages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingPassage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('translation_vi')) {
      context.handle(
        _translationViMeta,
        translationVi.isAcceptableOrUnknown(
          data['translation_vi']!,
          _translationViMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingPassage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingPassage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      translationVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_vi'],
      )!,
    );
  }

  @override
  $ReadingPassagesTable createAlias(String alias) {
    return $ReadingPassagesTable(attachedDatabase, alias);
  }
}

class ReadingPassage extends DataClass implements Insertable<ReadingPassage> {
  final String id;
  final String lessonId;
  final String title;
  final String content;
  final String translationVi;
  const ReadingPassage({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.content,
    required this.translationVi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['title'] = Variable<String>(title);
    map['content'] = Variable<String>(content);
    map['translation_vi'] = Variable<String>(translationVi);
    return map;
  }

  ReadingPassagesCompanion toCompanion(bool nullToAbsent) {
    return ReadingPassagesCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      title: Value(title),
      content: Value(content),
      translationVi: Value(translationVi),
    );
  }

  factory ReadingPassage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingPassage(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      title: serializer.fromJson<String>(json['title']),
      content: serializer.fromJson<String>(json['content']),
      translationVi: serializer.fromJson<String>(json['translationVi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'title': serializer.toJson<String>(title),
      'content': serializer.toJson<String>(content),
      'translationVi': serializer.toJson<String>(translationVi),
    };
  }

  ReadingPassage copyWith({
    String? id,
    String? lessonId,
    String? title,
    String? content,
    String? translationVi,
  }) => ReadingPassage(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    title: title ?? this.title,
    content: content ?? this.content,
    translationVi: translationVi ?? this.translationVi,
  );
  ReadingPassage copyWithCompanion(ReadingPassagesCompanion data) {
    return ReadingPassage(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      title: data.title.present ? data.title.value : this.title,
      content: data.content.present ? data.content.value : this.content,
      translationVi: data.translationVi.present
          ? data.translationVi.value
          : this.translationVi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPassage(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('translationVi: $translationVi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, lessonId, title, content, translationVi);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingPassage &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.title == this.title &&
          other.content == this.content &&
          other.translationVi == this.translationVi);
}

class ReadingPassagesCompanion extends UpdateCompanion<ReadingPassage> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String> title;
  final Value<String> content;
  final Value<String> translationVi;
  final Value<int> rowid;
  const ReadingPassagesCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.translationVi = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingPassagesCompanion.insert({
    required String id,
    required String lessonId,
    required String title,
    required String content,
    this.translationVi = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       title = Value(title),
       content = Value(content);
  static Insertable<ReadingPassage> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? title,
    Expression<String>? content,
    Expression<String>? translationVi,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (title != null) 'title': title,
      if (content != null) 'content': content,
      if (translationVi != null) 'translation_vi': translationVi,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingPassagesCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String>? title,
    Value<String>? content,
    Value<String>? translationVi,
    Value<int>? rowid,
  }) {
    return ReadingPassagesCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      title: title ?? this.title,
      content: content ?? this.content,
      translationVi: translationVi ?? this.translationVi,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (translationVi.present) {
      map['translation_vi'] = Variable<String>(translationVi.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPassagesCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('translationVi: $translationVi, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingQuestionsTable extends ReadingQuestions
    with TableInfo<$ReadingQuestionsTable, ReadingQuestion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingQuestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passageIdMeta = const VerificationMeta(
    'passageId',
  );
  @override
  late final GeneratedColumn<String> passageId = GeneratedColumn<String>(
    'passage_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reading_passages (id)',
    ),
  );
  static const VerificationMeta _questionOrderMeta = const VerificationMeta(
    'questionOrder',
  );
  @override
  late final GeneratedColumn<int> questionOrder = GeneratedColumn<int>(
    'question_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctIndexMeta = const VerificationMeta(
    'correctIndex',
  );
  @override
  late final GeneratedColumn<int> correctIndex = GeneratedColumn<int>(
    'correct_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explanationViMeta = const VerificationMeta(
    'explanationVi',
  );
  @override
  late final GeneratedColumn<String> explanationVi = GeneratedColumn<String>(
    'explanation_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageId,
    questionOrder,
    question,
    optionsJson,
    correctIndex,
    explanationVi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_questions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingQuestion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('passage_id')) {
      context.handle(
        _passageIdMeta,
        passageId.isAcceptableOrUnknown(data['passage_id']!, _passageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_passageIdMeta);
    }
    if (data.containsKey('question_order')) {
      context.handle(
        _questionOrderMeta,
        questionOrder.isAcceptableOrUnknown(
          data['question_order']!,
          _questionOrderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_questionOrderMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_optionsJsonMeta);
    }
    if (data.containsKey('correct_index')) {
      context.handle(
        _correctIndexMeta,
        correctIndex.isAcceptableOrUnknown(
          data['correct_index']!,
          _correctIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_correctIndexMeta);
    }
    if (data.containsKey('explanation_vi')) {
      context.handle(
        _explanationViMeta,
        explanationVi.isAcceptableOrUnknown(
          data['explanation_vi']!,
          _explanationViMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingQuestion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingQuestion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      passageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_id'],
      )!,
      questionOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}question_order'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
      correctIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}correct_index'],
      )!,
      explanationVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation_vi'],
      )!,
    );
  }

  @override
  $ReadingQuestionsTable createAlias(String alias) {
    return $ReadingQuestionsTable(attachedDatabase, alias);
  }
}

class ReadingQuestion extends DataClass implements Insertable<ReadingQuestion> {
  final String id;
  final String passageId;
  final int questionOrder;
  final String question;
  final String optionsJson;
  final int correctIndex;
  final String explanationVi;
  const ReadingQuestion({
    required this.id,
    required this.passageId,
    required this.questionOrder,
    required this.question,
    required this.optionsJson,
    required this.correctIndex,
    required this.explanationVi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['passage_id'] = Variable<String>(passageId);
    map['question_order'] = Variable<int>(questionOrder);
    map['question'] = Variable<String>(question);
    map['options_json'] = Variable<String>(optionsJson);
    map['correct_index'] = Variable<int>(correctIndex);
    map['explanation_vi'] = Variable<String>(explanationVi);
    return map;
  }

  ReadingQuestionsCompanion toCompanion(bool nullToAbsent) {
    return ReadingQuestionsCompanion(
      id: Value(id),
      passageId: Value(passageId),
      questionOrder: Value(questionOrder),
      question: Value(question),
      optionsJson: Value(optionsJson),
      correctIndex: Value(correctIndex),
      explanationVi: Value(explanationVi),
    );
  }

  factory ReadingQuestion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingQuestion(
      id: serializer.fromJson<String>(json['id']),
      passageId: serializer.fromJson<String>(json['passageId']),
      questionOrder: serializer.fromJson<int>(json['questionOrder']),
      question: serializer.fromJson<String>(json['question']),
      optionsJson: serializer.fromJson<String>(json['optionsJson']),
      correctIndex: serializer.fromJson<int>(json['correctIndex']),
      explanationVi: serializer.fromJson<String>(json['explanationVi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'passageId': serializer.toJson<String>(passageId),
      'questionOrder': serializer.toJson<int>(questionOrder),
      'question': serializer.toJson<String>(question),
      'optionsJson': serializer.toJson<String>(optionsJson),
      'correctIndex': serializer.toJson<int>(correctIndex),
      'explanationVi': serializer.toJson<String>(explanationVi),
    };
  }

  ReadingQuestion copyWith({
    String? id,
    String? passageId,
    int? questionOrder,
    String? question,
    String? optionsJson,
    int? correctIndex,
    String? explanationVi,
  }) => ReadingQuestion(
    id: id ?? this.id,
    passageId: passageId ?? this.passageId,
    questionOrder: questionOrder ?? this.questionOrder,
    question: question ?? this.question,
    optionsJson: optionsJson ?? this.optionsJson,
    correctIndex: correctIndex ?? this.correctIndex,
    explanationVi: explanationVi ?? this.explanationVi,
  );
  ReadingQuestion copyWithCompanion(ReadingQuestionsCompanion data) {
    return ReadingQuestion(
      id: data.id.present ? data.id.value : this.id,
      passageId: data.passageId.present ? data.passageId.value : this.passageId,
      questionOrder: data.questionOrder.present
          ? data.questionOrder.value
          : this.questionOrder,
      question: data.question.present ? data.question.value : this.question,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      correctIndex: data.correctIndex.present
          ? data.correctIndex.value
          : this.correctIndex,
      explanationVi: data.explanationVi.present
          ? data.explanationVi.value
          : this.explanationVi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingQuestion(')
          ..write('id: $id, ')
          ..write('passageId: $passageId, ')
          ..write('questionOrder: $questionOrder, ')
          ..write('question: $question, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('correctIndex: $correctIndex, ')
          ..write('explanationVi: $explanationVi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    passageId,
    questionOrder,
    question,
    optionsJson,
    correctIndex,
    explanationVi,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingQuestion &&
          other.id == this.id &&
          other.passageId == this.passageId &&
          other.questionOrder == this.questionOrder &&
          other.question == this.question &&
          other.optionsJson == this.optionsJson &&
          other.correctIndex == this.correctIndex &&
          other.explanationVi == this.explanationVi);
}

class ReadingQuestionsCompanion extends UpdateCompanion<ReadingQuestion> {
  final Value<String> id;
  final Value<String> passageId;
  final Value<int> questionOrder;
  final Value<String> question;
  final Value<String> optionsJson;
  final Value<int> correctIndex;
  final Value<String> explanationVi;
  final Value<int> rowid;
  const ReadingQuestionsCompanion({
    this.id = const Value.absent(),
    this.passageId = const Value.absent(),
    this.questionOrder = const Value.absent(),
    this.question = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.correctIndex = const Value.absent(),
    this.explanationVi = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingQuestionsCompanion.insert({
    required String id,
    required String passageId,
    required int questionOrder,
    required String question,
    required String optionsJson,
    required int correctIndex,
    this.explanationVi = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       passageId = Value(passageId),
       questionOrder = Value(questionOrder),
       question = Value(question),
       optionsJson = Value(optionsJson),
       correctIndex = Value(correctIndex);
  static Insertable<ReadingQuestion> custom({
    Expression<String>? id,
    Expression<String>? passageId,
    Expression<int>? questionOrder,
    Expression<String>? question,
    Expression<String>? optionsJson,
    Expression<int>? correctIndex,
    Expression<String>? explanationVi,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageId != null) 'passage_id': passageId,
      if (questionOrder != null) 'question_order': questionOrder,
      if (question != null) 'question': question,
      if (optionsJson != null) 'options_json': optionsJson,
      if (correctIndex != null) 'correct_index': correctIndex,
      if (explanationVi != null) 'explanation_vi': explanationVi,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingQuestionsCompanion copyWith({
    Value<String>? id,
    Value<String>? passageId,
    Value<int>? questionOrder,
    Value<String>? question,
    Value<String>? optionsJson,
    Value<int>? correctIndex,
    Value<String>? explanationVi,
    Value<int>? rowid,
  }) {
    return ReadingQuestionsCompanion(
      id: id ?? this.id,
      passageId: passageId ?? this.passageId,
      questionOrder: questionOrder ?? this.questionOrder,
      question: question ?? this.question,
      optionsJson: optionsJson ?? this.optionsJson,
      correctIndex: correctIndex ?? this.correctIndex,
      explanationVi: explanationVi ?? this.explanationVi,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (passageId.present) {
      map['passage_id'] = Variable<String>(passageId.value);
    }
    if (questionOrder.present) {
      map['question_order'] = Variable<int>(questionOrder.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (correctIndex.present) {
      map['correct_index'] = Variable<int>(correctIndex.value);
    }
    if (explanationVi.present) {
      map['explanation_vi'] = Variable<String>(explanationVi.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingQuestionsCompanion(')
          ..write('id: $id, ')
          ..write('passageId: $passageId, ')
          ..write('questionOrder: $questionOrder, ')
          ..write('question: $question, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('correctIndex: $correctIndex, ')
          ..write('explanationVi: $explanationVi, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LessonProgressTable extends LessonProgress
    with TableInfo<$LessonProgressTable, LessonProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LessonProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id)',
    ),
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('not_started'),
  );
  static const VerificationMeta _quizScoreMeta = const VerificationMeta(
    'quizScore',
  );
  @override
  late final GeneratedColumn<int> quizScore = GeneratedColumn<int>(
    'quiz_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kaiwaDoneMeta = const VerificationMeta(
    'kaiwaDone',
  );
  @override
  late final GeneratedColumn<bool> kaiwaDone = GeneratedColumn<bool>(
    'kaiwa_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("kaiwa_done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _readingDoneMeta = const VerificationMeta(
    'readingDone',
  );
  @override
  late final GeneratedColumn<bool> readingDone = GeneratedColumn<bool>(
    'reading_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reading_done" IN (0, 1))',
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
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    lessonId,
    status,
    quizScore,
    kaiwaDone,
    readingDone,
    updatedAt,
    isDirty,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lesson_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<LessonProgressData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('quiz_score')) {
      context.handle(
        _quizScoreMeta,
        quizScore.isAcceptableOrUnknown(data['quiz_score']!, _quizScoreMeta),
      );
    }
    if (data.containsKey('kaiwa_done')) {
      context.handle(
        _kaiwaDoneMeta,
        kaiwaDone.isAcceptableOrUnknown(data['kaiwa_done']!, _kaiwaDoneMeta),
      );
    }
    if (data.containsKey('reading_done')) {
      context.handle(
        _readingDoneMeta,
        readingDone.isAcceptableOrUnknown(
          data['reading_done']!,
          _readingDoneMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, lessonId},
  ];
  @override
  LessonProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LessonProgressData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      quizScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quiz_score'],
      ),
      kaiwaDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}kaiwa_done'],
      )!,
      readingDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reading_done'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $LessonProgressTable createAlias(String alias) {
    return $LessonProgressTable(attachedDatabase, alias);
  }
}

class LessonProgressData extends DataClass
    implements Insertable<LessonProgressData> {
  final String id;
  final String userId;
  final String lessonId;
  final String status;
  final int? quizScore;
  final bool kaiwaDone;
  final bool readingDone;
  final DateTime updatedAt;
  final bool isDirty;
  final DateTime? deletedAt;
  const LessonProgressData({
    required this.id,
    required this.userId,
    required this.lessonId,
    required this.status,
    this.quizScore,
    required this.kaiwaDone,
    required this.readingDone,
    required this.updatedAt,
    required this.isDirty,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['lesson_id'] = Variable<String>(lessonId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || quizScore != null) {
      map['quiz_score'] = Variable<int>(quizScore);
    }
    map['kaiwa_done'] = Variable<bool>(kaiwaDone);
    map['reading_done'] = Variable<bool>(readingDone);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  LessonProgressCompanion toCompanion(bool nullToAbsent) {
    return LessonProgressCompanion(
      id: Value(id),
      userId: Value(userId),
      lessonId: Value(lessonId),
      status: Value(status),
      quizScore: quizScore == null && nullToAbsent
          ? const Value.absent()
          : Value(quizScore),
      kaiwaDone: Value(kaiwaDone),
      readingDone: Value(readingDone),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory LessonProgressData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LessonProgressData(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      status: serializer.fromJson<String>(json['status']),
      quizScore: serializer.fromJson<int?>(json['quizScore']),
      kaiwaDone: serializer.fromJson<bool>(json['kaiwaDone']),
      readingDone: serializer.fromJson<bool>(json['readingDone']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'lessonId': serializer.toJson<String>(lessonId),
      'status': serializer.toJson<String>(status),
      'quizScore': serializer.toJson<int?>(quizScore),
      'kaiwaDone': serializer.toJson<bool>(kaiwaDone),
      'readingDone': serializer.toJson<bool>(readingDone),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  LessonProgressData copyWith({
    String? id,
    String? userId,
    String? lessonId,
    String? status,
    Value<int?> quizScore = const Value.absent(),
    bool? kaiwaDone,
    bool? readingDone,
    DateTime? updatedAt,
    bool? isDirty,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => LessonProgressData(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    lessonId: lessonId ?? this.lessonId,
    status: status ?? this.status,
    quizScore: quizScore.present ? quizScore.value : this.quizScore,
    kaiwaDone: kaiwaDone ?? this.kaiwaDone,
    readingDone: readingDone ?? this.readingDone,
    updatedAt: updatedAt ?? this.updatedAt,
    isDirty: isDirty ?? this.isDirty,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  LessonProgressData copyWithCompanion(LessonProgressCompanion data) {
    return LessonProgressData(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      status: data.status.present ? data.status.value : this.status,
      quizScore: data.quizScore.present ? data.quizScore.value : this.quizScore,
      kaiwaDone: data.kaiwaDone.present ? data.kaiwaDone.value : this.kaiwaDone,
      readingDone: data.readingDone.present
          ? data.readingDone.value
          : this.readingDone,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LessonProgressData(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('lessonId: $lessonId, ')
          ..write('status: $status, ')
          ..write('quizScore: $quizScore, ')
          ..write('kaiwaDone: $kaiwaDone, ')
          ..write('readingDone: $readingDone, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    lessonId,
    status,
    quizScore,
    kaiwaDone,
    readingDone,
    updatedAt,
    isDirty,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LessonProgressData &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.lessonId == this.lessonId &&
          other.status == this.status &&
          other.quizScore == this.quizScore &&
          other.kaiwaDone == this.kaiwaDone &&
          other.readingDone == this.readingDone &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty &&
          other.deletedAt == this.deletedAt);
}

class LessonProgressCompanion extends UpdateCompanion<LessonProgressData> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> lessonId;
  final Value<String> status;
  final Value<int?> quizScore;
  final Value<bool> kaiwaDone;
  final Value<bool> readingDone;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const LessonProgressCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.status = const Value.absent(),
    this.quizScore = const Value.absent(),
    this.kaiwaDone = const Value.absent(),
    this.readingDone = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LessonProgressCompanion.insert({
    required String id,
    required String userId,
    required String lessonId,
    this.status = const Value.absent(),
    this.quizScore = const Value.absent(),
    this.kaiwaDone = const Value.absent(),
    this.readingDone = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       lessonId = Value(lessonId);
  static Insertable<LessonProgressData> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? lessonId,
    Expression<String>? status,
    Expression<int>? quizScore,
    Expression<bool>? kaiwaDone,
    Expression<bool>? readingDone,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (status != null) 'status': status,
      if (quizScore != null) 'quiz_score': quizScore,
      if (kaiwaDone != null) 'kaiwa_done': kaiwaDone,
      if (readingDone != null) 'reading_done': readingDone,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LessonProgressCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? lessonId,
    Value<String>? status,
    Value<int?>? quizScore,
    Value<bool>? kaiwaDone,
    Value<bool>? readingDone,
    Value<DateTime>? updatedAt,
    Value<bool>? isDirty,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return LessonProgressCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      lessonId: lessonId ?? this.lessonId,
      status: status ?? this.status,
      quizScore: quizScore ?? this.quizScore,
      kaiwaDone: kaiwaDone ?? this.kaiwaDone,
      readingDone: readingDone ?? this.readingDone,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (quizScore.present) {
      map['quiz_score'] = Variable<int>(quizScore.value);
    }
    if (kaiwaDone.present) {
      map['kaiwa_done'] = Variable<bool>(kaiwaDone.value);
    }
    if (readingDone.present) {
      map['reading_done'] = Variable<bool>(readingDone.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LessonProgressCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('lessonId: $lessonId, ')
          ..write('status: $status, ')
          ..write('quizScore: $quizScore, ')
          ..write('kaiwaDone: $kaiwaDone, ')
          ..write('readingDone: $readingDone, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SrsCardsTable extends SrsCards with TableInfo<$SrsCardsTable, SrsCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SrsCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id)',
    ),
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _easeFactorMeta = const VerificationMeta(
    'easeFactor',
  );
  @override
  late final GeneratedColumn<double> easeFactor = GeneratedColumn<double>(
    'ease_factor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(2.5),
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _repetitionsMeta = const VerificationMeta(
    'repetitions',
  );
  @override
  late final GeneratedColumn<int> repetitions = GeneratedColumn<int>(
    'repetitions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextReviewAtMeta = const VerificationMeta(
    'nextReviewAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextReviewAt = GeneratedColumn<DateTime>(
    'next_review_at',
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
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    itemType,
    itemId,
    easeFactor,
    intervalDays,
    repetitions,
    nextReviewAt,
    updatedAt,
    isDirty,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'srs_cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<SrsCard> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('ease_factor')) {
      context.handle(
        _easeFactorMeta,
        easeFactor.isAcceptableOrUnknown(data['ease_factor']!, _easeFactorMeta),
      );
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('repetitions')) {
      context.handle(
        _repetitionsMeta,
        repetitions.isAcceptableOrUnknown(
          data['repetitions']!,
          _repetitionsMeta,
        ),
      );
    }
    if (data.containsKey('next_review_at')) {
      context.handle(
        _nextReviewAtMeta,
        nextReviewAt.isAcceptableOrUnknown(
          data['next_review_at']!,
          _nextReviewAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextReviewAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, itemType, itemId},
  ];
  @override
  SrsCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SrsCard(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      easeFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ease_factor'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      repetitions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repetitions'],
      )!,
      nextReviewAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_review_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $SrsCardsTable createAlias(String alias) {
    return $SrsCardsTable(attachedDatabase, alias);
  }
}

class SrsCard extends DataClass implements Insertable<SrsCard> {
  final String id;
  final String userId;
  final String itemType;
  final String itemId;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime nextReviewAt;
  final DateTime updatedAt;
  final bool isDirty;
  final DateTime? deletedAt;
  const SrsCard({
    required this.id,
    required this.userId,
    required this.itemType,
    required this.itemId,
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.nextReviewAt,
    required this.updatedAt,
    required this.isDirty,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['ease_factor'] = Variable<double>(easeFactor);
    map['interval_days'] = Variable<int>(intervalDays);
    map['repetitions'] = Variable<int>(repetitions);
    map['next_review_at'] = Variable<DateTime>(nextReviewAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  SrsCardsCompanion toCompanion(bool nullToAbsent) {
    return SrsCardsCompanion(
      id: Value(id),
      userId: Value(userId),
      itemType: Value(itemType),
      itemId: Value(itemId),
      easeFactor: Value(easeFactor),
      intervalDays: Value(intervalDays),
      repetitions: Value(repetitions),
      nextReviewAt: Value(nextReviewAt),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory SrsCard.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SrsCard(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      easeFactor: serializer.fromJson<double>(json['easeFactor']),
      intervalDays: serializer.fromJson<int>(json['intervalDays']),
      repetitions: serializer.fromJson<int>(json['repetitions']),
      nextReviewAt: serializer.fromJson<DateTime>(json['nextReviewAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'easeFactor': serializer.toJson<double>(easeFactor),
      'intervalDays': serializer.toJson<int>(intervalDays),
      'repetitions': serializer.toJson<int>(repetitions),
      'nextReviewAt': serializer.toJson<DateTime>(nextReviewAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  SrsCard copyWith({
    String? id,
    String? userId,
    String? itemType,
    String? itemId,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    DateTime? nextReviewAt,
    DateTime? updatedAt,
    bool? isDirty,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => SrsCard(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    easeFactor: easeFactor ?? this.easeFactor,
    intervalDays: intervalDays ?? this.intervalDays,
    repetitions: repetitions ?? this.repetitions,
    nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isDirty: isDirty ?? this.isDirty,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  SrsCard copyWithCompanion(SrsCardsCompanion data) {
    return SrsCard(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      easeFactor: data.easeFactor.present
          ? data.easeFactor.value
          : this.easeFactor,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      repetitions: data.repetitions.present
          ? data.repetitions.value
          : this.repetitions,
      nextReviewAt: data.nextReviewAt.present
          ? data.nextReviewAt.value
          : this.nextReviewAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SrsCard(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('easeFactor: $easeFactor, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('repetitions: $repetitions, ')
          ..write('nextReviewAt: $nextReviewAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    itemType,
    itemId,
    easeFactor,
    intervalDays,
    repetitions,
    nextReviewAt,
    updatedAt,
    isDirty,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SrsCard &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.easeFactor == this.easeFactor &&
          other.intervalDays == this.intervalDays &&
          other.repetitions == this.repetitions &&
          other.nextReviewAt == this.nextReviewAt &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty &&
          other.deletedAt == this.deletedAt);
}

class SrsCardsCompanion extends UpdateCompanion<SrsCard> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<double> easeFactor;
  final Value<int> intervalDays;
  final Value<int> repetitions;
  final Value<DateTime> nextReviewAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const SrsCardsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.easeFactor = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.repetitions = const Value.absent(),
    this.nextReviewAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SrsCardsCompanion.insert({
    required String id,
    required String userId,
    required String itemType,
    required String itemId,
    this.easeFactor = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.repetitions = const Value.absent(),
    required DateTime nextReviewAt,
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       itemType = Value(itemType),
       itemId = Value(itemId),
       nextReviewAt = Value(nextReviewAt);
  static Insertable<SrsCard> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<double>? easeFactor,
    Expression<int>? intervalDays,
    Expression<int>? repetitions,
    Expression<DateTime>? nextReviewAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (easeFactor != null) 'ease_factor': easeFactor,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (repetitions != null) 'repetitions': repetitions,
      if (nextReviewAt != null) 'next_review_at': nextReviewAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SrsCardsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? itemType,
    Value<String>? itemId,
    Value<double>? easeFactor,
    Value<int>? intervalDays,
    Value<int>? repetitions,
    Value<DateTime>? nextReviewAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isDirty,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return SrsCardsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (easeFactor.present) {
      map['ease_factor'] = Variable<double>(easeFactor.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (repetitions.present) {
      map['repetitions'] = Variable<int>(repetitions.value);
    }
    if (nextReviewAt.present) {
      map['next_review_at'] = Variable<DateTime>(nextReviewAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SrsCardsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('easeFactor: $easeFactor, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('repetitions: $repetitions, ')
          ..write('nextReviewAt: $nextReviewAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppMetadataTable extends AppMetadata
    with TableInfo<$AppMetadataTable, AppMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppMetadataTable(this.attachedDatabase, [this._alias]);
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
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppMetadataData> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppMetadataData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppMetadataTable createAlias(String alias) {
    return $AppMetadataTable(attachedDatabase, alias);
  }
}

class AppMetadataData extends DataClass implements Insertable<AppMetadataData> {
  final String key;
  final String value;
  const AppMetadataData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppMetadataCompanion toCompanion(bool nullToAbsent) {
    return AppMetadataCompanion(key: Value(key), value: Value(value));
  }

  factory AppMetadataData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppMetadataData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppMetadataData copyWith({String? key, String? value}) =>
      AppMetadataData(key: key ?? this.key, value: value ?? this.value);
  AppMetadataData copyWithCompanion(AppMetadataCompanion data) {
    return AppMetadataData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppMetadataData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppMetadataData &&
          other.key == this.key &&
          other.value == this.value);
}

class AppMetadataCompanion extends UpdateCompanion<AppMetadataData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppMetadataCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppMetadataCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppMetadataData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppMetadataCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppMetadataCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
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
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppMetadataCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ItemMasteryTable extends ItemMastery
    with TableInfo<$ItemMasteryTable, ItemMasteryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemMasteryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id)',
    ),
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDoneMeta = const VerificationMeta('isDone');
  @override
  late final GeneratedColumn<bool> isDone = GeneratedColumn<bool>(
    'is_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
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
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    itemType,
    itemId,
    isDone,
    isFavorite,
    updatedAt,
    isDirty,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_mastery';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemMasteryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('is_done')) {
      context.handle(
        _isDoneMeta,
        isDone.isAcceptableOrUnknown(data['is_done']!, _isDoneMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, itemType, itemId},
  ];
  @override
  ItemMasteryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemMasteryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      isDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_done'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ItemMasteryTable createAlias(String alias) {
    return $ItemMasteryTable(attachedDatabase, alias);
  }
}

class ItemMasteryData extends DataClass implements Insertable<ItemMasteryData> {
  final String id;
  final String userId;
  final String itemType;
  final String itemId;
  final bool isDone;
  final bool isFavorite;
  final DateTime updatedAt;
  final bool isDirty;
  final DateTime? deletedAt;
  const ItemMasteryData({
    required this.id,
    required this.userId,
    required this.itemType,
    required this.itemId,
    required this.isDone,
    required this.isFavorite,
    required this.updatedAt,
    required this.isDirty,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['is_done'] = Variable<bool>(isDone);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ItemMasteryCompanion toCompanion(bool nullToAbsent) {
    return ItemMasteryCompanion(
      id: Value(id),
      userId: Value(userId),
      itemType: Value(itemType),
      itemId: Value(itemId),
      isDone: Value(isDone),
      isFavorite: Value(isFavorite),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ItemMasteryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemMasteryData(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      isDone: serializer.fromJson<bool>(json['isDone']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'isDone': serializer.toJson<bool>(isDone),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ItemMasteryData copyWith({
    String? id,
    String? userId,
    String? itemType,
    String? itemId,
    bool? isDone,
    bool? isFavorite,
    DateTime? updatedAt,
    bool? isDirty,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ItemMasteryData(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    isDone: isDone ?? this.isDone,
    isFavorite: isFavorite ?? this.isFavorite,
    updatedAt: updatedAt ?? this.updatedAt,
    isDirty: isDirty ?? this.isDirty,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ItemMasteryData copyWithCompanion(ItemMasteryCompanion data) {
    return ItemMasteryData(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      isDone: data.isDone.present ? data.isDone.value : this.isDone,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemMasteryData(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('isDone: $isDone, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    itemType,
    itemId,
    isDone,
    isFavorite,
    updatedAt,
    isDirty,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemMasteryData &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.isDone == this.isDone &&
          other.isFavorite == this.isFavorite &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty &&
          other.deletedAt == this.deletedAt);
}

class ItemMasteryCompanion extends UpdateCompanion<ItemMasteryData> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<bool> isDone;
  final Value<bool> isFavorite;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ItemMasteryCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.isDone = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemMasteryCompanion.insert({
    required String id,
    required String userId,
    required String itemType,
    required String itemId,
    this.isDone = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       itemType = Value(itemType),
       itemId = Value(itemId);
  static Insertable<ItemMasteryData> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<bool>? isDone,
    Expression<bool>? isFavorite,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (isDone != null) 'is_done': isDone,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemMasteryCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? itemType,
    Value<String>? itemId,
    Value<bool>? isDone,
    Value<bool>? isFavorite,
    Value<DateTime>? updatedAt,
    Value<bool>? isDirty,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ItemMasteryCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      isDone: isDone ?? this.isDone,
      isFavorite: isFavorite ?? this.isFavorite,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (isDone.present) {
      map['is_done'] = Variable<bool>(isDone.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemMasteryCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('isDone: $isDone, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserGameStatsTable extends UserGameStats
    with TableInfo<$UserGameStatsTable, UserGameStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserGameStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id)',
    ),
  );
  static const VerificationMeta _xpMeta = const VerificationMeta('xp');
  @override
  late final GeneratedColumn<int> xp = GeneratedColumn<int>(
    'xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentStreakMeta = const VerificationMeta(
    'currentStreak',
  );
  @override
  late final GeneratedColumn<int> currentStreak = GeneratedColumn<int>(
    'current_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _longestStreakMeta = const VerificationMeta(
    'longestStreak',
  );
  @override
  late final GeneratedColumn<int> longestStreak = GeneratedColumn<int>(
    'longest_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastPlayedDateMeta = const VerificationMeta(
    'lastPlayedDate',
  );
  @override
  late final GeneratedColumn<String> lastPlayedDate = GeneratedColumn<String>(
    'last_played_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyQuestDateMeta = const VerificationMeta(
    'dailyQuestDate',
  );
  @override
  late final GeneratedColumn<String> dailyQuestDate = GeneratedColumn<String>(
    'daily_quest_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    xp,
    currentStreak,
    longestStreak,
    lastPlayedDate,
    dailyQuestDate,
    updatedAt,
    isDirty,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_game_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserGameStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('xp')) {
      context.handle(_xpMeta, xp.isAcceptableOrUnknown(data['xp']!, _xpMeta));
    }
    if (data.containsKey('current_streak')) {
      context.handle(
        _currentStreakMeta,
        currentStreak.isAcceptableOrUnknown(
          data['current_streak']!,
          _currentStreakMeta,
        ),
      );
    }
    if (data.containsKey('longest_streak')) {
      context.handle(
        _longestStreakMeta,
        longestStreak.isAcceptableOrUnknown(
          data['longest_streak']!,
          _longestStreakMeta,
        ),
      );
    }
    if (data.containsKey('last_played_date')) {
      context.handle(
        _lastPlayedDateMeta,
        lastPlayedDate.isAcceptableOrUnknown(
          data['last_played_date']!,
          _lastPlayedDateMeta,
        ),
      );
    }
    if (data.containsKey('daily_quest_date')) {
      context.handle(
        _dailyQuestDateMeta,
        dailyQuestDate.isAcceptableOrUnknown(
          data['daily_quest_date']!,
          _dailyQuestDateMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('is_dirty')) {
      context.handle(
        _isDirtyMeta,
        isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId},
  ];
  @override
  UserGameStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserGameStat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      xp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}xp'],
      )!,
      currentStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_streak'],
      )!,
      longestStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}longest_streak'],
      )!,
      lastPlayedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_played_date'],
      ),
      dailyQuestDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}daily_quest_date'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dirty'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserGameStatsTable createAlias(String alias) {
    return $UserGameStatsTable(attachedDatabase, alias);
  }
}

class UserGameStat extends DataClass implements Insertable<UserGameStat> {
  final String id;
  final String userId;
  final int xp;
  final int currentStreak;
  final int longestStreak;
  final String? lastPlayedDate;
  final String? dailyQuestDate;
  final DateTime updatedAt;
  final bool isDirty;
  final DateTime? deletedAt;
  const UserGameStat({
    required this.id,
    required this.userId,
    required this.xp,
    required this.currentStreak,
    required this.longestStreak,
    this.lastPlayedDate,
    this.dailyQuestDate,
    required this.updatedAt,
    required this.isDirty,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['xp'] = Variable<int>(xp);
    map['current_streak'] = Variable<int>(currentStreak);
    map['longest_streak'] = Variable<int>(longestStreak);
    if (!nullToAbsent || lastPlayedDate != null) {
      map['last_played_date'] = Variable<String>(lastPlayedDate);
    }
    if (!nullToAbsent || dailyQuestDate != null) {
      map['daily_quest_date'] = Variable<String>(dailyQuestDate);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  UserGameStatsCompanion toCompanion(bool nullToAbsent) {
    return UserGameStatsCompanion(
      id: Value(id),
      userId: Value(userId),
      xp: Value(xp),
      currentStreak: Value(currentStreak),
      longestStreak: Value(longestStreak),
      lastPlayedDate: lastPlayedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedDate),
      dailyQuestDate: dailyQuestDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyQuestDate),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserGameStat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserGameStat(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      xp: serializer.fromJson<int>(json['xp']),
      currentStreak: serializer.fromJson<int>(json['currentStreak']),
      longestStreak: serializer.fromJson<int>(json['longestStreak']),
      lastPlayedDate: serializer.fromJson<String?>(json['lastPlayedDate']),
      dailyQuestDate: serializer.fromJson<String?>(json['dailyQuestDate']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'xp': serializer.toJson<int>(xp),
      'currentStreak': serializer.toJson<int>(currentStreak),
      'longestStreak': serializer.toJson<int>(longestStreak),
      'lastPlayedDate': serializer.toJson<String?>(lastPlayedDate),
      'dailyQuestDate': serializer.toJson<String?>(dailyQuestDate),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  UserGameStat copyWith({
    String? id,
    String? userId,
    int? xp,
    int? currentStreak,
    int? longestStreak,
    Value<String?> lastPlayedDate = const Value.absent(),
    Value<String?> dailyQuestDate = const Value.absent(),
    DateTime? updatedAt,
    bool? isDirty,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => UserGameStat(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    xp: xp ?? this.xp,
    currentStreak: currentStreak ?? this.currentStreak,
    longestStreak: longestStreak ?? this.longestStreak,
    lastPlayedDate: lastPlayedDate.present
        ? lastPlayedDate.value
        : this.lastPlayedDate,
    dailyQuestDate: dailyQuestDate.present
        ? dailyQuestDate.value
        : this.dailyQuestDate,
    updatedAt: updatedAt ?? this.updatedAt,
    isDirty: isDirty ?? this.isDirty,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserGameStat copyWithCompanion(UserGameStatsCompanion data) {
    return UserGameStat(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      xp: data.xp.present ? data.xp.value : this.xp,
      currentStreak: data.currentStreak.present
          ? data.currentStreak.value
          : this.currentStreak,
      longestStreak: data.longestStreak.present
          ? data.longestStreak.value
          : this.longestStreak,
      lastPlayedDate: data.lastPlayedDate.present
          ? data.lastPlayedDate.value
          : this.lastPlayedDate,
      dailyQuestDate: data.dailyQuestDate.present
          ? data.dailyQuestDate.value
          : this.dailyQuestDate,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserGameStat(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('xp: $xp, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('lastPlayedDate: $lastPlayedDate, ')
          ..write('dailyQuestDate: $dailyQuestDate, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    xp,
    currentStreak,
    longestStreak,
    lastPlayedDate,
    dailyQuestDate,
    updatedAt,
    isDirty,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserGameStat &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.xp == this.xp &&
          other.currentStreak == this.currentStreak &&
          other.longestStreak == this.longestStreak &&
          other.lastPlayedDate == this.lastPlayedDate &&
          other.dailyQuestDate == this.dailyQuestDate &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty &&
          other.deletedAt == this.deletedAt);
}

class UserGameStatsCompanion extends UpdateCompanion<UserGameStat> {
  final Value<String> id;
  final Value<String> userId;
  final Value<int> xp;
  final Value<int> currentStreak;
  final Value<int> longestStreak;
  final Value<String?> lastPlayedDate;
  final Value<String?> dailyQuestDate;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const UserGameStatsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.xp = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.lastPlayedDate = const Value.absent(),
    this.dailyQuestDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserGameStatsCompanion.insert({
    required String id,
    required String userId,
    this.xp = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.lastPlayedDate = const Value.absent(),
    this.dailyQuestDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId);
  static Insertable<UserGameStat> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<int>? xp,
    Expression<int>? currentStreak,
    Expression<int>? longestStreak,
    Expression<String>? lastPlayedDate,
    Expression<String>? dailyQuestDate,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (xp != null) 'xp': xp,
      if (currentStreak != null) 'current_streak': currentStreak,
      if (longestStreak != null) 'longest_streak': longestStreak,
      if (lastPlayedDate != null) 'last_played_date': lastPlayedDate,
      if (dailyQuestDate != null) 'daily_quest_date': dailyQuestDate,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserGameStatsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<int>? xp,
    Value<int>? currentStreak,
    Value<int>? longestStreak,
    Value<String?>? lastPlayedDate,
    Value<String?>? dailyQuestDate,
    Value<DateTime>? updatedAt,
    Value<bool>? isDirty,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserGameStatsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      xp: xp ?? this.xp,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
      dailyQuestDate: dailyQuestDate ?? this.dailyQuestDate,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (xp.present) {
      map['xp'] = Variable<int>(xp.value);
    }
    if (currentStreak.present) {
      map['current_streak'] = Variable<int>(currentStreak.value);
    }
    if (longestStreak.present) {
      map['longest_streak'] = Variable<int>(longestStreak.value);
    }
    if (lastPlayedDate.present) {
      map['last_played_date'] = Variable<String>(lastPlayedDate.value);
    }
    if (dailyQuestDate.present) {
      map['daily_quest_date'] = Variable<String>(dailyQuestDate.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserGameStatsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('xp: $xp, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('lastPlayedDate: $lastPlayedDate, ')
          ..write('dailyQuestDate: $dailyQuestDate, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TutorSessionsTable extends TutorSessions
    with TableInfo<$TutorSessionsTable, TutorSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TutorSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id)',
    ),
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id)',
    ),
  );
  static const VerificationMeta _learnerSpeakerMeta = const VerificationMeta(
    'learnerSpeaker',
  );
  @override
  late final GeneratedColumn<String> learnerSpeaker = GeneratedColumn<String>(
    'learner_speaker',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scenarioCursorMeta = const VerificationMeta(
    'scenarioCursor',
  );
  @override
  late final GeneratedColumn<int> scenarioCursor = GeneratedColumn<int>(
    'scenario_cursor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    lessonId,
    learnerSpeaker,
    scenarioCursor,
    summary,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tutor_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TutorSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('learner_speaker')) {
      context.handle(
        _learnerSpeakerMeta,
        learnerSpeaker.isAcceptableOrUnknown(
          data['learner_speaker']!,
          _learnerSpeakerMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_learnerSpeakerMeta);
    }
    if (data.containsKey('scenario_cursor')) {
      context.handle(
        _scenarioCursorMeta,
        scenarioCursor.isAcceptableOrUnknown(
          data['scenario_cursor']!,
          _scenarioCursorMeta,
        ),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, lessonId},
  ];
  @override
  TutorSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TutorSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      learnerSpeaker: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}learner_speaker'],
      )!,
      scenarioCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scenario_cursor'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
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
  $TutorSessionsTable createAlias(String alias) {
    return $TutorSessionsTable(attachedDatabase, alias);
  }
}

class TutorSession extends DataClass implements Insertable<TutorSession> {
  final String id;
  final String userId;
  final String lessonId;
  final String learnerSpeaker;
  final int scenarioCursor;
  final String summary;
  final DateTime createdAt;
  final DateTime updatedAt;
  const TutorSession({
    required this.id,
    required this.userId,
    required this.lessonId,
    required this.learnerSpeaker,
    required this.scenarioCursor,
    required this.summary,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['lesson_id'] = Variable<String>(lessonId);
    map['learner_speaker'] = Variable<String>(learnerSpeaker);
    map['scenario_cursor'] = Variable<int>(scenarioCursor);
    map['summary'] = Variable<String>(summary);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TutorSessionsCompanion toCompanion(bool nullToAbsent) {
    return TutorSessionsCompanion(
      id: Value(id),
      userId: Value(userId),
      lessonId: Value(lessonId),
      learnerSpeaker: Value(learnerSpeaker),
      scenarioCursor: Value(scenarioCursor),
      summary: Value(summary),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TutorSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TutorSession(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      learnerSpeaker: serializer.fromJson<String>(json['learnerSpeaker']),
      scenarioCursor: serializer.fromJson<int>(json['scenarioCursor']),
      summary: serializer.fromJson<String>(json['summary']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'lessonId': serializer.toJson<String>(lessonId),
      'learnerSpeaker': serializer.toJson<String>(learnerSpeaker),
      'scenarioCursor': serializer.toJson<int>(scenarioCursor),
      'summary': serializer.toJson<String>(summary),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TutorSession copyWith({
    String? id,
    String? userId,
    String? lessonId,
    String? learnerSpeaker,
    int? scenarioCursor,
    String? summary,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => TutorSession(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    lessonId: lessonId ?? this.lessonId,
    learnerSpeaker: learnerSpeaker ?? this.learnerSpeaker,
    scenarioCursor: scenarioCursor ?? this.scenarioCursor,
    summary: summary ?? this.summary,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TutorSession copyWithCompanion(TutorSessionsCompanion data) {
    return TutorSession(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      learnerSpeaker: data.learnerSpeaker.present
          ? data.learnerSpeaker.value
          : this.learnerSpeaker,
      scenarioCursor: data.scenarioCursor.present
          ? data.scenarioCursor.value
          : this.scenarioCursor,
      summary: data.summary.present ? data.summary.value : this.summary,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TutorSession(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('lessonId: $lessonId, ')
          ..write('learnerSpeaker: $learnerSpeaker, ')
          ..write('scenarioCursor: $scenarioCursor, ')
          ..write('summary: $summary, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    lessonId,
    learnerSpeaker,
    scenarioCursor,
    summary,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TutorSession &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.lessonId == this.lessonId &&
          other.learnerSpeaker == this.learnerSpeaker &&
          other.scenarioCursor == this.scenarioCursor &&
          other.summary == this.summary &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TutorSessionsCompanion extends UpdateCompanion<TutorSession> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> lessonId;
  final Value<String> learnerSpeaker;
  final Value<int> scenarioCursor;
  final Value<String> summary;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TutorSessionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.learnerSpeaker = const Value.absent(),
    this.scenarioCursor = const Value.absent(),
    this.summary = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TutorSessionsCompanion.insert({
    required String id,
    required String userId,
    required String lessonId,
    required String learnerSpeaker,
    this.scenarioCursor = const Value.absent(),
    this.summary = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       lessonId = Value(lessonId),
       learnerSpeaker = Value(learnerSpeaker);
  static Insertable<TutorSession> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? lessonId,
    Expression<String>? learnerSpeaker,
    Expression<int>? scenarioCursor,
    Expression<String>? summary,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (learnerSpeaker != null) 'learner_speaker': learnerSpeaker,
      if (scenarioCursor != null) 'scenario_cursor': scenarioCursor,
      if (summary != null) 'summary': summary,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TutorSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? lessonId,
    Value<String>? learnerSpeaker,
    Value<int>? scenarioCursor,
    Value<String>? summary,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return TutorSessionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      lessonId: lessonId ?? this.lessonId,
      learnerSpeaker: learnerSpeaker ?? this.learnerSpeaker,
      scenarioCursor: scenarioCursor ?? this.scenarioCursor,
      summary: summary ?? this.summary,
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
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (learnerSpeaker.present) {
      map['learner_speaker'] = Variable<String>(learnerSpeaker.value);
    }
    if (scenarioCursor.present) {
      map['scenario_cursor'] = Variable<int>(scenarioCursor.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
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
    return (StringBuffer('TutorSessionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('lessonId: $lessonId, ')
          ..write('learnerSpeaker: $learnerSpeaker, ')
          ..write('scenarioCursor: $scenarioCursor, ')
          ..write('summary: $summary, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TutorTurnsTable extends TutorTurns
    with TableInfo<$TutorTurnsTable, TutorTurn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TutorTurnsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tutor_sessions (id)',
    ),
  );
  static const VerificationMeta _turnIndexMeta = const VerificationMeta(
    'turnIndex',
  );
  @override
  late final GeneratedColumn<int> turnIndex = GeneratedColumn<int>(
    'turn_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textJpMeta = const VerificationMeta('textJp');
  @override
  late final GeneratedColumn<String> textJp = GeneratedColumn<String>(
    'text_jp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _translationViMeta = const VerificationMeta(
    'translationVi',
  );
  @override
  late final GeneratedColumn<String> translationVi = GeneratedColumn<String>(
    'translation_vi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _correctionsJsonMeta = const VerificationMeta(
    'correctionsJson',
  );
  @override
  late final GeneratedColumn<String> correctionsJson = GeneratedColumn<String>(
    'corrections_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _inputTokensMeta = const VerificationMeta(
    'inputTokens',
  );
  @override
  late final GeneratedColumn<int> inputTokens = GeneratedColumn<int>(
    'input_tokens',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outputTokensMeta = const VerificationMeta(
    'outputTokens',
  );
  @override
  late final GeneratedColumn<int> outputTokens = GeneratedColumn<int>(
    'output_tokens',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    turnIndex,
    role,
    source,
    textJp,
    reading,
    translationVi,
    correctionsJson,
    inputTokens,
    outputTokens,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tutor_turns';
  @override
  VerificationContext validateIntegrity(
    Insertable<TutorTurn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('turn_index')) {
      context.handle(
        _turnIndexMeta,
        turnIndex.isAcceptableOrUnknown(data['turn_index']!, _turnIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_turnIndexMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('text_jp')) {
      context.handle(
        _textJpMeta,
        textJp.isAcceptableOrUnknown(data['text_jp']!, _textJpMeta),
      );
    } else if (isInserting) {
      context.missing(_textJpMeta);
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    }
    if (data.containsKey('translation_vi')) {
      context.handle(
        _translationViMeta,
        translationVi.isAcceptableOrUnknown(
          data['translation_vi']!,
          _translationViMeta,
        ),
      );
    }
    if (data.containsKey('corrections_json')) {
      context.handle(
        _correctionsJsonMeta,
        correctionsJson.isAcceptableOrUnknown(
          data['corrections_json']!,
          _correctionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('input_tokens')) {
      context.handle(
        _inputTokensMeta,
        inputTokens.isAcceptableOrUnknown(
          data['input_tokens']!,
          _inputTokensMeta,
        ),
      );
    }
    if (data.containsKey('output_tokens')) {
      context.handle(
        _outputTokensMeta,
        outputTokens.isAcceptableOrUnknown(
          data['output_tokens']!,
          _outputTokensMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionId, turnIndex},
  ];
  @override
  TutorTurn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TutorTurn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      turnIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}turn_index'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      textJp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_jp'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      translationVi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation_vi'],
      )!,
      correctionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrections_json'],
      )!,
      inputTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}input_tokens'],
      ),
      outputTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}output_tokens'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TutorTurnsTable createAlias(String alias) {
    return $TutorTurnsTable(attachedDatabase, alias);
  }
}

class TutorTurn extends DataClass implements Insertable<TutorTurn> {
  final String id;
  final String sessionId;
  final int turnIndex;
  final String role;
  final String source;
  final String textJp;
  final String reading;
  final String translationVi;
  final String correctionsJson;
  final int? inputTokens;
  final int? outputTokens;
  final DateTime createdAt;
  const TutorTurn({
    required this.id,
    required this.sessionId,
    required this.turnIndex,
    required this.role,
    required this.source,
    required this.textJp,
    required this.reading,
    required this.translationVi,
    required this.correctionsJson,
    this.inputTokens,
    this.outputTokens,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['turn_index'] = Variable<int>(turnIndex);
    map['role'] = Variable<String>(role);
    map['source'] = Variable<String>(source);
    map['text_jp'] = Variable<String>(textJp);
    map['reading'] = Variable<String>(reading);
    map['translation_vi'] = Variable<String>(translationVi);
    map['corrections_json'] = Variable<String>(correctionsJson);
    if (!nullToAbsent || inputTokens != null) {
      map['input_tokens'] = Variable<int>(inputTokens);
    }
    if (!nullToAbsent || outputTokens != null) {
      map['output_tokens'] = Variable<int>(outputTokens);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TutorTurnsCompanion toCompanion(bool nullToAbsent) {
    return TutorTurnsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      turnIndex: Value(turnIndex),
      role: Value(role),
      source: Value(source),
      textJp: Value(textJp),
      reading: Value(reading),
      translationVi: Value(translationVi),
      correctionsJson: Value(correctionsJson),
      inputTokens: inputTokens == null && nullToAbsent
          ? const Value.absent()
          : Value(inputTokens),
      outputTokens: outputTokens == null && nullToAbsent
          ? const Value.absent()
          : Value(outputTokens),
      createdAt: Value(createdAt),
    );
  }

  factory TutorTurn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TutorTurn(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      turnIndex: serializer.fromJson<int>(json['turnIndex']),
      role: serializer.fromJson<String>(json['role']),
      source: serializer.fromJson<String>(json['source']),
      textJp: serializer.fromJson<String>(json['textJp']),
      reading: serializer.fromJson<String>(json['reading']),
      translationVi: serializer.fromJson<String>(json['translationVi']),
      correctionsJson: serializer.fromJson<String>(json['correctionsJson']),
      inputTokens: serializer.fromJson<int?>(json['inputTokens']),
      outputTokens: serializer.fromJson<int?>(json['outputTokens']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'turnIndex': serializer.toJson<int>(turnIndex),
      'role': serializer.toJson<String>(role),
      'source': serializer.toJson<String>(source),
      'textJp': serializer.toJson<String>(textJp),
      'reading': serializer.toJson<String>(reading),
      'translationVi': serializer.toJson<String>(translationVi),
      'correctionsJson': serializer.toJson<String>(correctionsJson),
      'inputTokens': serializer.toJson<int?>(inputTokens),
      'outputTokens': serializer.toJson<int?>(outputTokens),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TutorTurn copyWith({
    String? id,
    String? sessionId,
    int? turnIndex,
    String? role,
    String? source,
    String? textJp,
    String? reading,
    String? translationVi,
    String? correctionsJson,
    Value<int?> inputTokens = const Value.absent(),
    Value<int?> outputTokens = const Value.absent(),
    DateTime? createdAt,
  }) => TutorTurn(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    turnIndex: turnIndex ?? this.turnIndex,
    role: role ?? this.role,
    source: source ?? this.source,
    textJp: textJp ?? this.textJp,
    reading: reading ?? this.reading,
    translationVi: translationVi ?? this.translationVi,
    correctionsJson: correctionsJson ?? this.correctionsJson,
    inputTokens: inputTokens.present ? inputTokens.value : this.inputTokens,
    outputTokens: outputTokens.present ? outputTokens.value : this.outputTokens,
    createdAt: createdAt ?? this.createdAt,
  );
  TutorTurn copyWithCompanion(TutorTurnsCompanion data) {
    return TutorTurn(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      turnIndex: data.turnIndex.present ? data.turnIndex.value : this.turnIndex,
      role: data.role.present ? data.role.value : this.role,
      source: data.source.present ? data.source.value : this.source,
      textJp: data.textJp.present ? data.textJp.value : this.textJp,
      reading: data.reading.present ? data.reading.value : this.reading,
      translationVi: data.translationVi.present
          ? data.translationVi.value
          : this.translationVi,
      correctionsJson: data.correctionsJson.present
          ? data.correctionsJson.value
          : this.correctionsJson,
      inputTokens: data.inputTokens.present
          ? data.inputTokens.value
          : this.inputTokens,
      outputTokens: data.outputTokens.present
          ? data.outputTokens.value
          : this.outputTokens,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TutorTurn(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('turnIndex: $turnIndex, ')
          ..write('role: $role, ')
          ..write('source: $source, ')
          ..write('textJp: $textJp, ')
          ..write('reading: $reading, ')
          ..write('translationVi: $translationVi, ')
          ..write('correctionsJson: $correctionsJson, ')
          ..write('inputTokens: $inputTokens, ')
          ..write('outputTokens: $outputTokens, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    turnIndex,
    role,
    source,
    textJp,
    reading,
    translationVi,
    correctionsJson,
    inputTokens,
    outputTokens,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TutorTurn &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.turnIndex == this.turnIndex &&
          other.role == this.role &&
          other.source == this.source &&
          other.textJp == this.textJp &&
          other.reading == this.reading &&
          other.translationVi == this.translationVi &&
          other.correctionsJson == this.correctionsJson &&
          other.inputTokens == this.inputTokens &&
          other.outputTokens == this.outputTokens &&
          other.createdAt == this.createdAt);
}

class TutorTurnsCompanion extends UpdateCompanion<TutorTurn> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<int> turnIndex;
  final Value<String> role;
  final Value<String> source;
  final Value<String> textJp;
  final Value<String> reading;
  final Value<String> translationVi;
  final Value<String> correctionsJson;
  final Value<int?> inputTokens;
  final Value<int?> outputTokens;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TutorTurnsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.turnIndex = const Value.absent(),
    this.role = const Value.absent(),
    this.source = const Value.absent(),
    this.textJp = const Value.absent(),
    this.reading = const Value.absent(),
    this.translationVi = const Value.absent(),
    this.correctionsJson = const Value.absent(),
    this.inputTokens = const Value.absent(),
    this.outputTokens = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TutorTurnsCompanion.insert({
    required String id,
    required String sessionId,
    required int turnIndex,
    required String role,
    required String source,
    required String textJp,
    this.reading = const Value.absent(),
    this.translationVi = const Value.absent(),
    this.correctionsJson = const Value.absent(),
    this.inputTokens = const Value.absent(),
    this.outputTokens = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       turnIndex = Value(turnIndex),
       role = Value(role),
       source = Value(source),
       textJp = Value(textJp);
  static Insertable<TutorTurn> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<int>? turnIndex,
    Expression<String>? role,
    Expression<String>? source,
    Expression<String>? textJp,
    Expression<String>? reading,
    Expression<String>? translationVi,
    Expression<String>? correctionsJson,
    Expression<int>? inputTokens,
    Expression<int>? outputTokens,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (turnIndex != null) 'turn_index': turnIndex,
      if (role != null) 'role': role,
      if (source != null) 'source': source,
      if (textJp != null) 'text_jp': textJp,
      if (reading != null) 'reading': reading,
      if (translationVi != null) 'translation_vi': translationVi,
      if (correctionsJson != null) 'corrections_json': correctionsJson,
      if (inputTokens != null) 'input_tokens': inputTokens,
      if (outputTokens != null) 'output_tokens': outputTokens,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TutorTurnsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<int>? turnIndex,
    Value<String>? role,
    Value<String>? source,
    Value<String>? textJp,
    Value<String>? reading,
    Value<String>? translationVi,
    Value<String>? correctionsJson,
    Value<int?>? inputTokens,
    Value<int?>? outputTokens,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return TutorTurnsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      turnIndex: turnIndex ?? this.turnIndex,
      role: role ?? this.role,
      source: source ?? this.source,
      textJp: textJp ?? this.textJp,
      reading: reading ?? this.reading,
      translationVi: translationVi ?? this.translationVi,
      correctionsJson: correctionsJson ?? this.correctionsJson,
      inputTokens: inputTokens ?? this.inputTokens,
      outputTokens: outputTokens ?? this.outputTokens,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (turnIndex.present) {
      map['turn_index'] = Variable<int>(turnIndex.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (textJp.present) {
      map['text_jp'] = Variable<String>(textJp.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (translationVi.present) {
      map['translation_vi'] = Variable<String>(translationVi.value);
    }
    if (correctionsJson.present) {
      map['corrections_json'] = Variable<String>(correctionsJson.value);
    }
    if (inputTokens.present) {
      map['input_tokens'] = Variable<int>(inputTokens.value);
    }
    if (outputTokens.present) {
      map['output_tokens'] = Variable<int>(outputTokens.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TutorTurnsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('turnIndex: $turnIndex, ')
          ..write('role: $role, ')
          ..write('source: $source, ')
          ..write('textJp: $textJp, ')
          ..write('reading: $reading, ')
          ..write('translationVi: $translationVi, ')
          ..write('correctionsJson: $correctionsJson, ')
          ..write('inputTokens: $inputTokens, ')
          ..write('outputTokens: $outputTokens, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTable users = $UsersTable(this);
  late final $LessonsTable lessons = $LessonsTable(this);
  late final $VocabItemsTable vocabItems = $VocabItemsTable(this);
  late final $GrammarPointsTable grammarPoints = $GrammarPointsTable(this);
  late final $KanjiItemsTable kanjiItems = $KanjiItemsTable(this);
  late final $KaiwaLinesTable kaiwaLines = $KaiwaLinesTable(this);
  late final $ReadingPassagesTable readingPassages = $ReadingPassagesTable(
    this,
  );
  late final $ReadingQuestionsTable readingQuestions = $ReadingQuestionsTable(
    this,
  );
  late final $LessonProgressTable lessonProgress = $LessonProgressTable(this);
  late final $SrsCardsTable srsCards = $SrsCardsTable(this);
  late final $AppMetadataTable appMetadata = $AppMetadataTable(this);
  late final $ItemMasteryTable itemMastery = $ItemMasteryTable(this);
  late final $UserGameStatsTable userGameStats = $UserGameStatsTable(this);
  late final $TutorSessionsTable tutorSessions = $TutorSessionsTable(this);
  late final $TutorTurnsTable tutorTurns = $TutorTurnsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    users,
    lessons,
    vocabItems,
    grammarPoints,
    kanjiItems,
    kaiwaLines,
    readingPassages,
    readingQuestions,
    lessonProgress,
    srsCards,
    appMetadata,
    itemMastery,
    userGameStats,
    tutorSessions,
    tutorTurns,
  ];
}

typedef $$UsersTableCreateCompanionBuilder = UsersCompanion Function({
  required String id,
  required String email,
  required String displayName,
  Value<String> targetLevel,
  Value<bool> needsOnboarding,
  Value<String> themeMode,
  Value<bool> showReading,
  Value<bool> showMeaningVi,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$UsersTableUpdateCompanionBuilder = UsersCompanion Function({
  Value<String> id,
  Value<String> email,
  Value<String> displayName,
  Value<String> targetLevel,
  Value<bool> needsOnboarding,
  Value<String> themeMode,
  Value<bool> showReading,
  Value<bool> showMeaningVi,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$UsersTableReferences
    extends BaseReferences<_$AppDatabase, $UsersTable, User> {
  $$UsersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LessonProgressTable, List<LessonProgressData>>
  _lessonProgressRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.lessonProgress,
    aliasName: 'users__id__lesson_progress__user_id',
  );

  $$LessonProgressTableProcessedTableManager get lessonProgressRefs {
    final manager = $$LessonProgressTableTableManager(
      $_db,
      $_db.lessonProgress,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_lessonProgressRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SrsCardsTable, List<SrsCard>> _srsCardsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.srsCards,
    aliasName: 'users__id__srs_cards__user_id',
  );

  $$SrsCardsTableProcessedTableManager get srsCardsRefs {
    final manager = $$SrsCardsTableTableManager(
      $_db,
      $_db.srsCards,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_srsCardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ItemMasteryTable, List<ItemMasteryData>>
  _itemMasteryRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.itemMastery,
    aliasName: 'users__id__item_mastery__user_id',
  );

  $$ItemMasteryTableProcessedTableManager get itemMasteryRefs {
    final manager = $$ItemMasteryTableTableManager(
      $_db,
      $_db.itemMastery,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemMasteryRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$UserGameStatsTable, List<UserGameStat>>
  _userGameStatsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userGameStats,
    aliasName: 'users__id__user_game_stats__user_id',
  );

  $$UserGameStatsTableProcessedTableManager get userGameStatsRefs {
    final manager = $$UserGameStatsTableTableManager(
      $_db,
      $_db.userGameStats,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_userGameStatsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TutorSessionsTable, List<TutorSession>>
  _tutorSessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.tutorSessions,
    aliasName: 'users__id__tutor_sessions__user_id',
  );

  $$TutorSessionsTableProcessedTableManager get tutorSessionsRefs {
    final manager = $$TutorSessionsTableTableManager(
      $_db,
      $_db.tutorSessions,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tutorSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$UsersTableFilterComposer extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableFilterComposer({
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

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsOnboarding => $composableBuilder(
    column: $table.needsOnboarding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showReading => $composableBuilder(
    column: $table.showReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showMeaningVi => $composableBuilder(
    column: $table.showMeaningVi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> lessonProgressRefs(
    Expression<bool> Function($$LessonProgressTableFilterComposer f) f,
  ) {
    final $$LessonProgressTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lessonProgress,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonProgressTableFilterComposer(
            $db: $db,
            $table: $db.lessonProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> srsCardsRefs(
    Expression<bool> Function($$SrsCardsTableFilterComposer f) f,
  ) {
    final $$SrsCardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.srsCards,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SrsCardsTableFilterComposer(
            $db: $db,
            $table: $db.srsCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> itemMasteryRefs(
    Expression<bool> Function($$ItemMasteryTableFilterComposer f) f,
  ) {
    final $$ItemMasteryTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemMastery,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemMasteryTableFilterComposer(
            $db: $db,
            $table: $db.itemMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userGameStatsRefs(
    Expression<bool> Function($$UserGameStatsTableFilterComposer f) f,
  ) {
    final $$UserGameStatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userGameStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserGameStatsTableFilterComposer(
            $db: $db,
            $table: $db.userGameStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tutorSessionsRefs(
    Expression<bool> Function($$TutorSessionsTableFilterComposer f) f,
  ) {
    final $$TutorSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableFilterComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsersTableOrderingComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableOrderingComposer({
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

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsOnboarding => $composableBuilder(
    column: $table.needsOnboarding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showReading => $composableBuilder(
    column: $table.showReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showMeaningVi => $composableBuilder(
    column: $table.showMeaningVi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UsersTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetLevel => $composableBuilder(
    column: $table.targetLevel,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get needsOnboarding => $composableBuilder(
    column: $table.needsOnboarding,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<bool> get showReading => $composableBuilder(
    column: $table.showReading,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showMeaningVi => $composableBuilder(
    column: $table.showMeaningVi,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> lessonProgressRefs<T extends Object>(
    Expression<T> Function($$LessonProgressTableAnnotationComposer a) f,
  ) {
    final $$LessonProgressTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lessonProgress,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonProgressTableAnnotationComposer(
            $db: $db,
            $table: $db.lessonProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> srsCardsRefs<T extends Object>(
    Expression<T> Function($$SrsCardsTableAnnotationComposer a) f,
  ) {
    final $$SrsCardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.srsCards,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SrsCardsTableAnnotationComposer(
            $db: $db,
            $table: $db.srsCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> itemMasteryRefs<T extends Object>(
    Expression<T> Function($$ItemMasteryTableAnnotationComposer a) f,
  ) {
    final $$ItemMasteryTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemMastery,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemMasteryTableAnnotationComposer(
            $db: $db,
            $table: $db.itemMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userGameStatsRefs<T extends Object>(
    Expression<T> Function($$UserGameStatsTableAnnotationComposer a) f,
  ) {
    final $$UserGameStatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userGameStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserGameStatsTableAnnotationComposer(
            $db: $db,
            $table: $db.userGameStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tutorSessionsRefs<T extends Object>(
    Expression<T> Function($$TutorSessionsTableAnnotationComposer a) f,
  ) {
    final $$TutorSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsersTable,
          User,
          $$UsersTableFilterComposer,
          $$UsersTableOrderingComposer,
          $$UsersTableAnnotationComposer,
          $$UsersTableCreateCompanionBuilder,
          $$UsersTableUpdateCompanionBuilder,
          (User, $$UsersTableReferences),
          User,
          PrefetchHooks Function({
            bool lessonProgressRefs,
            bool srsCardsRefs,
            bool itemMasteryRefs,
            bool userGameStatsRefs,
            bool tutorSessionsRefs,
          })
        > {
  $$UsersTableTableManager(_$AppDatabase db, $UsersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> targetLevel = const Value.absent(),
                Value<bool> needsOnboarding = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<bool> showReading = const Value.absent(),
                Value<bool> showMeaningVi = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion(
                id: id,
                email: email,
                displayName: displayName,
                targetLevel: targetLevel,
                needsOnboarding: needsOnboarding,
                themeMode: themeMode,
                showReading: showReading,
                showMeaningVi: showMeaningVi,
                updatedAt: updatedAt,
                isDirty: isDirty,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String email,
                required String displayName,
                Value<String> targetLevel = const Value.absent(),
                Value<bool> needsOnboarding = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<bool> showReading = const Value.absent(),
                Value<bool> showMeaningVi = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion.insert(
                id: id,
                email: email,
                displayName: displayName,
                targetLevel: targetLevel,
                needsOnboarding: needsOnboarding,
                themeMode: themeMode,
                showReading: showReading,
                showMeaningVi: showMeaningVi,
                updatedAt: updatedAt,
                isDirty: isDirty,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UsersTable, User>(table),
                  $$UsersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                lessonProgressRefs = false,
                srsCardsRefs = false,
                itemMasteryRefs = false,
                userGameStatsRefs = false,
                tutorSessionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (lessonProgressRefs) db.lessonProgress,
                    if (srsCardsRefs) db.srsCards,
                    if (itemMasteryRefs) db.itemMastery,
                    if (userGameStatsRefs) db.userGameStats,
                    if (tutorSessionsRefs) db.tutorSessions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (lessonProgressRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          LessonProgressData,
                          $LessonProgressTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._lessonProgressRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).lessonProgressRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (srsCardsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          SrsCard,
                          $SrsCardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._srsCardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).srsCardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (itemMasteryRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          ItemMasteryData,
                          $ItemMasteryTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._itemMasteryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).itemMasteryRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (userGameStatsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          UserGameStat,
                          $UserGameStatsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._userGameStatsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).userGameStatsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (tutorSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          TutorSession,
                          $TutorSessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._tutorSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).tutorSessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$UsersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsersTable,
      User,
      $$UsersTableFilterComposer,
      $$UsersTableOrderingComposer,
      $$UsersTableAnnotationComposer,
      $$UsersTableCreateCompanionBuilder,
      $$UsersTableUpdateCompanionBuilder,
      (User, $$UsersTableReferences),
      User,
      PrefetchHooks Function({
        bool lessonProgressRefs,
        bool srsCardsRefs,
        bool itemMasteryRefs,
        bool userGameStatsRefs,
        bool tutorSessionsRefs,
      })
    >;
typedef $$LessonsTableCreateCompanionBuilder = LessonsCompanion Function({
  required String id,
  Value<String> language,
  required String level,
  required int lessonNumber,
  required String title,
  Value<String> description,
  Value<int> rowid,
});
typedef $$LessonsTableUpdateCompanionBuilder = LessonsCompanion Function({
  Value<String> id,
  Value<String> language,
  Value<String> level,
  Value<int> lessonNumber,
  Value<String> title,
  Value<String> description,
  Value<int> rowid,
});

final class $$LessonsTableReferences
    extends BaseReferences<_$AppDatabase, $LessonsTable, Lesson> {
  $$LessonsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VocabItemsTable, List<VocabItem>>
  _vocabItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.vocabItems,
    aliasName: 'lessons__id__vocab_items__lesson_id',
  );

  $$VocabItemsTableProcessedTableManager get vocabItemsRefs {
    final manager = $$VocabItemsTableTableManager(
      $_db,
      $_db.vocabItems,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_vocabItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GrammarPointsTable, List<GrammarPoint>>
  _grammarPointsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.grammarPoints,
    aliasName: 'lessons__id__grammar_points__lesson_id',
  );

  $$GrammarPointsTableProcessedTableManager get grammarPointsRefs {
    final manager = $$GrammarPointsTableTableManager(
      $_db,
      $_db.grammarPoints,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_grammarPointsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$KanjiItemsTable, List<KanjiItem>>
  _kanjiItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.kanjiItems,
    aliasName: 'lessons__id__kanji_items__lesson_id',
  );

  $$KanjiItemsTableProcessedTableManager get kanjiItemsRefs {
    final manager = $$KanjiItemsTableTableManager(
      $_db,
      $_db.kanjiItems,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_kanjiItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$KaiwaLinesTable, List<KaiwaLine>>
  _kaiwaLinesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.kaiwaLines,
    aliasName: 'lessons__id__kaiwa_lines__lesson_id',
  );

  $$KaiwaLinesTableProcessedTableManager get kaiwaLinesRefs {
    final manager = $$KaiwaLinesTableTableManager(
      $_db,
      $_db.kaiwaLines,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_kaiwaLinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReadingPassagesTable, List<ReadingPassage>>
  _readingPassagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.readingPassages,
    aliasName: 'lessons__id__reading_passages__lesson_id',
  );

  $$ReadingPassagesTableProcessedTableManager get readingPassagesRefs {
    final manager = $$ReadingPassagesTableTableManager(
      $_db,
      $_db.readingPassages,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _readingPassagesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LessonProgressTable, List<LessonProgressData>>
  _lessonProgressRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.lessonProgress,
    aliasName: 'lessons__id__lesson_progress__lesson_id',
  );

  $$LessonProgressTableProcessedTableManager get lessonProgressRefs {
    final manager = $$LessonProgressTableTableManager(
      $_db,
      $_db.lessonProgress,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_lessonProgressRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TutorSessionsTable, List<TutorSession>>
  _tutorSessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.tutorSessions,
    aliasName: 'lessons__id__tutor_sessions__lesson_id',
  );

  $$TutorSessionsTableProcessedTableManager get tutorSessionsRefs {
    final manager = $$TutorSessionsTableTableManager(
      $_db,
      $_db.tutorSessions,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tutorSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LessonsTableFilterComposer
    extends Composer<_$AppDatabase, $LessonsTable> {
  $$LessonsTableFilterComposer({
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

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lessonNumber => $composableBuilder(
    column: $table.lessonNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> vocabItemsRefs(
    Expression<bool> Function($$VocabItemsTableFilterComposer f) f,
  ) {
    final $$VocabItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vocabItems,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VocabItemsTableFilterComposer(
            $db: $db,
            $table: $db.vocabItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> grammarPointsRefs(
    Expression<bool> Function($$GrammarPointsTableFilterComposer f) f,
  ) {
    final $$GrammarPointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.grammarPoints,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrammarPointsTableFilterComposer(
            $db: $db,
            $table: $db.grammarPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> kanjiItemsRefs(
    Expression<bool> Function($$KanjiItemsTableFilterComposer f) f,
  ) {
    final $$KanjiItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kanjiItems,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KanjiItemsTableFilterComposer(
            $db: $db,
            $table: $db.kanjiItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> kaiwaLinesRefs(
    Expression<bool> Function($$KaiwaLinesTableFilterComposer f) f,
  ) {
    final $$KaiwaLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kaiwaLines,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KaiwaLinesTableFilterComposer(
            $db: $db,
            $table: $db.kaiwaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> readingPassagesRefs(
    Expression<bool> Function($$ReadingPassagesTableFilterComposer f) f,
  ) {
    final $$ReadingPassagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingPassages,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingPassagesTableFilterComposer(
            $db: $db,
            $table: $db.readingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> lessonProgressRefs(
    Expression<bool> Function($$LessonProgressTableFilterComposer f) f,
  ) {
    final $$LessonProgressTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lessonProgress,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonProgressTableFilterComposer(
            $db: $db,
            $table: $db.lessonProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tutorSessionsRefs(
    Expression<bool> Function($$TutorSessionsTableFilterComposer f) f,
  ) {
    final $$TutorSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableFilterComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LessonsTableOrderingComposer
    extends Composer<_$AppDatabase, $LessonsTable> {
  $$LessonsTableOrderingComposer({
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

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lessonNumber => $composableBuilder(
    column: $table.lessonNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LessonsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LessonsTable> {
  $$LessonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get lessonNumber => $composableBuilder(
    column: $table.lessonNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  Expression<T> vocabItemsRefs<T extends Object>(
    Expression<T> Function($$VocabItemsTableAnnotationComposer a) f,
  ) {
    final $$VocabItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vocabItems,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VocabItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.vocabItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> grammarPointsRefs<T extends Object>(
    Expression<T> Function($$GrammarPointsTableAnnotationComposer a) f,
  ) {
    final $$GrammarPointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.grammarPoints,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrammarPointsTableAnnotationComposer(
            $db: $db,
            $table: $db.grammarPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> kanjiItemsRefs<T extends Object>(
    Expression<T> Function($$KanjiItemsTableAnnotationComposer a) f,
  ) {
    final $$KanjiItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kanjiItems,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KanjiItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.kanjiItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> kaiwaLinesRefs<T extends Object>(
    Expression<T> Function($$KaiwaLinesTableAnnotationComposer a) f,
  ) {
    final $$KaiwaLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kaiwaLines,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KaiwaLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.kaiwaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> readingPassagesRefs<T extends Object>(
    Expression<T> Function($$ReadingPassagesTableAnnotationComposer a) f,
  ) {
    final $$ReadingPassagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingPassages,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingPassagesTableAnnotationComposer(
            $db: $db,
            $table: $db.readingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> lessonProgressRefs<T extends Object>(
    Expression<T> Function($$LessonProgressTableAnnotationComposer a) f,
  ) {
    final $$LessonProgressTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lessonProgress,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonProgressTableAnnotationComposer(
            $db: $db,
            $table: $db.lessonProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tutorSessionsRefs<T extends Object>(
    Expression<T> Function($$TutorSessionsTableAnnotationComposer a) f,
  ) {
    final $$TutorSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LessonsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LessonsTable,
          Lesson,
          $$LessonsTableFilterComposer,
          $$LessonsTableOrderingComposer,
          $$LessonsTableAnnotationComposer,
          $$LessonsTableCreateCompanionBuilder,
          $$LessonsTableUpdateCompanionBuilder,
          (Lesson, $$LessonsTableReferences),
          Lesson,
          PrefetchHooks Function({
            bool vocabItemsRefs,
            bool grammarPointsRefs,
            bool kanjiItemsRefs,
            bool kaiwaLinesRefs,
            bool readingPassagesRefs,
            bool lessonProgressRefs,
            bool tutorSessionsRefs,
          })
        > {
  $$LessonsTableTableManager(_$AppDatabase db, $LessonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LessonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LessonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LessonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<int> lessonNumber = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonsCompanion(
                id: id,
                language: language,
                level: level,
                lessonNumber: lessonNumber,
                title: title,
                description: description,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> language = const Value.absent(),
                required String level,
                required int lessonNumber,
                required String title,
                Value<String> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonsCompanion.insert(
                id: id,
                language: language,
                level: level,
                lessonNumber: lessonNumber,
                title: title,
                description: description,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LessonsTable, Lesson>(table),
                  $$LessonsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                vocabItemsRefs = false,
                grammarPointsRefs = false,
                kanjiItemsRefs = false,
                kaiwaLinesRefs = false,
                readingPassagesRefs = false,
                lessonProgressRefs = false,
                tutorSessionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (vocabItemsRefs) db.vocabItems,
                    if (grammarPointsRefs) db.grammarPoints,
                    if (kanjiItemsRefs) db.kanjiItems,
                    if (kaiwaLinesRefs) db.kaiwaLines,
                    if (readingPassagesRefs) db.readingPassages,
                    if (lessonProgressRefs) db.lessonProgress,
                    if (tutorSessionsRefs) db.tutorSessions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (vocabItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          VocabItem,
                          $VocabItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._vocabItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).vocabItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (grammarPointsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          GrammarPoint,
                          $GrammarPointsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._grammarPointsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).grammarPointsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (kanjiItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          KanjiItem,
                          $KanjiItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._kanjiItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).kanjiItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (kaiwaLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          KaiwaLine,
                          $KaiwaLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._kaiwaLinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).kaiwaLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (readingPassagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          ReadingPassage,
                          $ReadingPassagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._readingPassagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).readingPassagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (lessonProgressRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          LessonProgressData,
                          $LessonProgressTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._lessonProgressRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).lessonProgressRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (tutorSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          TutorSession,
                          $TutorSessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._tutorSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).tutorSessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LessonsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LessonsTable,
      Lesson,
      $$LessonsTableFilterComposer,
      $$LessonsTableOrderingComposer,
      $$LessonsTableAnnotationComposer,
      $$LessonsTableCreateCompanionBuilder,
      $$LessonsTableUpdateCompanionBuilder,
      (Lesson, $$LessonsTableReferences),
      Lesson,
      PrefetchHooks Function({
        bool vocabItemsRefs,
        bool grammarPointsRefs,
        bool kanjiItemsRefs,
        bool kaiwaLinesRefs,
        bool readingPassagesRefs,
        bool lessonProgressRefs,
        bool tutorSessionsRefs,
      })
    >;
typedef $$VocabItemsTableCreateCompanionBuilder = VocabItemsCompanion Function({
  required String id,
  required String lessonId,
  required String word,
  required String reading,
  required String meaning,
  Value<String> partOfSpeech,
  Value<String> exampleJp,
  Value<String> exampleVi,
  Value<int> rowid,
});
typedef $$VocabItemsTableUpdateCompanionBuilder = VocabItemsCompanion Function({
  Value<String> id,
  Value<String> lessonId,
  Value<String> word,
  Value<String> reading,
  Value<String> meaning,
  Value<String> partOfSpeech,
  Value<String> exampleJp,
  Value<String> exampleVi,
  Value<int> rowid,
});

final class $$VocabItemsTableReferences
    extends BaseReferences<_$AppDatabase, $VocabItemsTable, VocabItem> {
  $$VocabItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('vocab_items__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$VocabItemsTableFilterComposer
    extends Composer<_$AppDatabase, $VocabItemsTable> {
  $$VocabItemsTableFilterComposer({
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

  ColumnFilters<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partOfSpeech => $composableBuilder(
    column: $table.partOfSpeech,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleJp => $composableBuilder(
    column: $table.exampleJp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleVi => $composableBuilder(
    column: $table.exampleVi,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VocabItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $VocabItemsTable> {
  $$VocabItemsTableOrderingComposer({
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

  ColumnOrderings<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partOfSpeech => $composableBuilder(
    column: $table.partOfSpeech,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleJp => $composableBuilder(
    column: $table.exampleJp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleVi => $composableBuilder(
    column: $table.exampleVi,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VocabItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VocabItemsTable> {
  $$VocabItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get meaning =>
      $composableBuilder(column: $table.meaning, builder: (column) => column);

  GeneratedColumn<String> get partOfSpeech => $composableBuilder(
    column: $table.partOfSpeech,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exampleJp =>
      $composableBuilder(column: $table.exampleJp, builder: (column) => column);

  GeneratedColumn<String> get exampleVi =>
      $composableBuilder(column: $table.exampleVi, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VocabItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VocabItemsTable,
          VocabItem,
          $$VocabItemsTableFilterComposer,
          $$VocabItemsTableOrderingComposer,
          $$VocabItemsTableAnnotationComposer,
          $$VocabItemsTableCreateCompanionBuilder,
          $$VocabItemsTableUpdateCompanionBuilder,
          (VocabItem, $$VocabItemsTableReferences),
          VocabItem,
          PrefetchHooks Function({bool lessonId})
        > {
  $$VocabItemsTableTableManager(_$AppDatabase db, $VocabItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VocabItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VocabItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VocabItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> word = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> meaning = const Value.absent(),
                Value<String> partOfSpeech = const Value.absent(),
                Value<String> exampleJp = const Value.absent(),
                Value<String> exampleVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VocabItemsCompanion(
                id: id,
                lessonId: lessonId,
                word: word,
                reading: reading,
                meaning: meaning,
                partOfSpeech: partOfSpeech,
                exampleJp: exampleJp,
                exampleVi: exampleVi,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required String word,
                required String reading,
                required String meaning,
                Value<String> partOfSpeech = const Value.absent(),
                Value<String> exampleJp = const Value.absent(),
                Value<String> exampleVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VocabItemsCompanion.insert(
                id: id,
                lessonId: lessonId,
                word: word,
                reading: reading,
                meaning: meaning,
                partOfSpeech: partOfSpeech,
                exampleJp: exampleJp,
                exampleVi: exampleVi,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VocabItemsTable, VocabItem>(table),
                  $$VocabItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $$VocabItemsTableReferences
                            ._lessonIdTable(db),
                        referencedColumn: $$VocabItemsTableReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$VocabItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VocabItemsTable,
      VocabItem,
      $$VocabItemsTableFilterComposer,
      $$VocabItemsTableOrderingComposer,
      $$VocabItemsTableAnnotationComposer,
      $$VocabItemsTableCreateCompanionBuilder,
      $$VocabItemsTableUpdateCompanionBuilder,
      (VocabItem, $$VocabItemsTableReferences),
      VocabItem,
      PrefetchHooks Function({bool lessonId})
    >;
typedef $$GrammarPointsTableCreateCompanionBuilder =
    GrammarPointsCompanion Function({
      required String id,
      required String lessonId,
      required String pattern,
      required String explanation,
      Value<String> exampleJp,
      Value<String> exampleVi,
      Value<int> rowid,
    });
typedef $$GrammarPointsTableUpdateCompanionBuilder =
    GrammarPointsCompanion Function({
      Value<String> id,
      Value<String> lessonId,
      Value<String> pattern,
      Value<String> explanation,
      Value<String> exampleJp,
      Value<String> exampleVi,
      Value<int> rowid,
    });

final class $$GrammarPointsTableReferences
    extends BaseReferences<_$AppDatabase, $GrammarPointsTable, GrammarPoint> {
  $$GrammarPointsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('grammar_points__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GrammarPointsTableFilterComposer
    extends Composer<_$AppDatabase, $GrammarPointsTable> {
  $$GrammarPointsTableFilterComposer({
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

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleJp => $composableBuilder(
    column: $table.exampleJp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleVi => $composableBuilder(
    column: $table.exampleVi,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarPointsTableOrderingComposer
    extends Composer<_$AppDatabase, $GrammarPointsTable> {
  $$GrammarPointsTableOrderingComposer({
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

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleJp => $composableBuilder(
    column: $table.exampleJp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleVi => $composableBuilder(
    column: $table.exampleVi,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarPointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GrammarPointsTable> {
  $$GrammarPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exampleJp =>
      $composableBuilder(column: $table.exampleJp, builder: (column) => column);

  GeneratedColumn<String> get exampleVi =>
      $composableBuilder(column: $table.exampleVi, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarPointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GrammarPointsTable,
          GrammarPoint,
          $$GrammarPointsTableFilterComposer,
          $$GrammarPointsTableOrderingComposer,
          $$GrammarPointsTableAnnotationComposer,
          $$GrammarPointsTableCreateCompanionBuilder,
          $$GrammarPointsTableUpdateCompanionBuilder,
          (GrammarPoint, $$GrammarPointsTableReferences),
          GrammarPoint,
          PrefetchHooks Function({bool lessonId})
        > {
  $$GrammarPointsTableTableManager(_$AppDatabase db, $GrammarPointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GrammarPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GrammarPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GrammarPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<String> explanation = const Value.absent(),
                Value<String> exampleJp = const Value.absent(),
                Value<String> exampleVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GrammarPointsCompanion(
                id: id,
                lessonId: lessonId,
                pattern: pattern,
                explanation: explanation,
                exampleJp: exampleJp,
                exampleVi: exampleVi,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required String pattern,
                required String explanation,
                Value<String> exampleJp = const Value.absent(),
                Value<String> exampleVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GrammarPointsCompanion.insert(
                id: id,
                lessonId: lessonId,
                pattern: pattern,
                explanation: explanation,
                exampleJp: exampleJp,
                exampleVi: exampleVi,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GrammarPointsTable, GrammarPoint>(table),
                  $$GrammarPointsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $$GrammarPointsTableReferences
                            ._lessonIdTable(db),
                        referencedColumn: $$GrammarPointsTableReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GrammarPointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GrammarPointsTable,
      GrammarPoint,
      $$GrammarPointsTableFilterComposer,
      $$GrammarPointsTableOrderingComposer,
      $$GrammarPointsTableAnnotationComposer,
      $$GrammarPointsTableCreateCompanionBuilder,
      $$GrammarPointsTableUpdateCompanionBuilder,
      (GrammarPoint, $$GrammarPointsTableReferences),
      GrammarPoint,
      PrefetchHooks Function({bool lessonId})
    >;
typedef $$KanjiItemsTableCreateCompanionBuilder = KanjiItemsCompanion Function({
  required String id,
  required String lessonId,
  required String character,
  Value<String> onyomi,
  Value<String> kunyomi,
  required String meaning,
  Value<int> strokes,
  Value<int> rowid,
});
typedef $$KanjiItemsTableUpdateCompanionBuilder = KanjiItemsCompanion Function({
  Value<String> id,
  Value<String> lessonId,
  Value<String> character,
  Value<String> onyomi,
  Value<String> kunyomi,
  Value<String> meaning,
  Value<int> strokes,
  Value<int> rowid,
});

final class $$KanjiItemsTableReferences
    extends BaseReferences<_$AppDatabase, $KanjiItemsTable, KanjiItem> {
  $$KanjiItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('kanji_items__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$KanjiItemsTableFilterComposer
    extends Composer<_$AppDatabase, $KanjiItemsTable> {
  $$KanjiItemsTableFilterComposer({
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

  ColumnFilters<String> get character => $composableBuilder(
    column: $table.character,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get onyomi => $composableBuilder(
    column: $table.onyomi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kunyomi => $composableBuilder(
    column: $table.kunyomi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get strokes => $composableBuilder(
    column: $table.strokes,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KanjiItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $KanjiItemsTable> {
  $$KanjiItemsTableOrderingComposer({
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

  ColumnOrderings<String> get character => $composableBuilder(
    column: $table.character,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get onyomi => $composableBuilder(
    column: $table.onyomi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kunyomi => $composableBuilder(
    column: $table.kunyomi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get strokes => $composableBuilder(
    column: $table.strokes,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KanjiItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KanjiItemsTable> {
  $$KanjiItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get character =>
      $composableBuilder(column: $table.character, builder: (column) => column);

  GeneratedColumn<String> get onyomi =>
      $composableBuilder(column: $table.onyomi, builder: (column) => column);

  GeneratedColumn<String> get kunyomi =>
      $composableBuilder(column: $table.kunyomi, builder: (column) => column);

  GeneratedColumn<String> get meaning =>
      $composableBuilder(column: $table.meaning, builder: (column) => column);

  GeneratedColumn<int> get strokes =>
      $composableBuilder(column: $table.strokes, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KanjiItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KanjiItemsTable,
          KanjiItem,
          $$KanjiItemsTableFilterComposer,
          $$KanjiItemsTableOrderingComposer,
          $$KanjiItemsTableAnnotationComposer,
          $$KanjiItemsTableCreateCompanionBuilder,
          $$KanjiItemsTableUpdateCompanionBuilder,
          (KanjiItem, $$KanjiItemsTableReferences),
          KanjiItem,
          PrefetchHooks Function({bool lessonId})
        > {
  $$KanjiItemsTableTableManager(_$AppDatabase db, $KanjiItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KanjiItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KanjiItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KanjiItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> character = const Value.absent(),
                Value<String> onyomi = const Value.absent(),
                Value<String> kunyomi = const Value.absent(),
                Value<String> meaning = const Value.absent(),
                Value<int> strokes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KanjiItemsCompanion(
                id: id,
                lessonId: lessonId,
                character: character,
                onyomi: onyomi,
                kunyomi: kunyomi,
                meaning: meaning,
                strokes: strokes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required String character,
                Value<String> onyomi = const Value.absent(),
                Value<String> kunyomi = const Value.absent(),
                required String meaning,
                Value<int> strokes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KanjiItemsCompanion.insert(
                id: id,
                lessonId: lessonId,
                character: character,
                onyomi: onyomi,
                kunyomi: kunyomi,
                meaning: meaning,
                strokes: strokes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KanjiItemsTable, KanjiItem>(table),
                  $$KanjiItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $$KanjiItemsTableReferences
                            ._lessonIdTable(db),
                        referencedColumn: $$KanjiItemsTableReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$KanjiItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KanjiItemsTable,
      KanjiItem,
      $$KanjiItemsTableFilterComposer,
      $$KanjiItemsTableOrderingComposer,
      $$KanjiItemsTableAnnotationComposer,
      $$KanjiItemsTableCreateCompanionBuilder,
      $$KanjiItemsTableUpdateCompanionBuilder,
      (KanjiItem, $$KanjiItemsTableReferences),
      KanjiItem,
      PrefetchHooks Function({bool lessonId})
    >;
typedef $$KaiwaLinesTableCreateCompanionBuilder = KaiwaLinesCompanion Function({
  required String id,
  required String lessonId,
  required int lineOrder,
  required String speakerName,
  required String speakerGender,
  required String textJp,
  Value<String> reading,
  required String meaningVi,
  Value<int> rowid,
});
typedef $$KaiwaLinesTableUpdateCompanionBuilder = KaiwaLinesCompanion Function({
  Value<String> id,
  Value<String> lessonId,
  Value<int> lineOrder,
  Value<String> speakerName,
  Value<String> speakerGender,
  Value<String> textJp,
  Value<String> reading,
  Value<String> meaningVi,
  Value<int> rowid,
});

final class $$KaiwaLinesTableReferences
    extends BaseReferences<_$AppDatabase, $KaiwaLinesTable, KaiwaLine> {
  $$KaiwaLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('kaiwa_lines__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$KaiwaLinesTableFilterComposer
    extends Composer<_$AppDatabase, $KaiwaLinesTable> {
  $$KaiwaLinesTableFilterComposer({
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

  ColumnFilters<int> get lineOrder => $composableBuilder(
    column: $table.lineOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speakerName => $composableBuilder(
    column: $table.speakerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speakerGender => $composableBuilder(
    column: $table.speakerGender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textJp => $composableBuilder(
    column: $table.textJp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaningVi => $composableBuilder(
    column: $table.meaningVi,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KaiwaLinesTableOrderingComposer
    extends Composer<_$AppDatabase, $KaiwaLinesTable> {
  $$KaiwaLinesTableOrderingComposer({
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

  ColumnOrderings<int> get lineOrder => $composableBuilder(
    column: $table.lineOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speakerName => $composableBuilder(
    column: $table.speakerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speakerGender => $composableBuilder(
    column: $table.speakerGender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textJp => $composableBuilder(
    column: $table.textJp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaningVi => $composableBuilder(
    column: $table.meaningVi,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KaiwaLinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $KaiwaLinesTable> {
  $$KaiwaLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get lineOrder =>
      $composableBuilder(column: $table.lineOrder, builder: (column) => column);

  GeneratedColumn<String> get speakerName => $composableBuilder(
    column: $table.speakerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get speakerGender => $composableBuilder(
    column: $table.speakerGender,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textJp =>
      $composableBuilder(column: $table.textJp, builder: (column) => column);

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get meaningVi =>
      $composableBuilder(column: $table.meaningVi, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KaiwaLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KaiwaLinesTable,
          KaiwaLine,
          $$KaiwaLinesTableFilterComposer,
          $$KaiwaLinesTableOrderingComposer,
          $$KaiwaLinesTableAnnotationComposer,
          $$KaiwaLinesTableCreateCompanionBuilder,
          $$KaiwaLinesTableUpdateCompanionBuilder,
          (KaiwaLine, $$KaiwaLinesTableReferences),
          KaiwaLine,
          PrefetchHooks Function({bool lessonId})
        > {
  $$KaiwaLinesTableTableManager(_$AppDatabase db, $KaiwaLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KaiwaLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KaiwaLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KaiwaLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<int> lineOrder = const Value.absent(),
                Value<String> speakerName = const Value.absent(),
                Value<String> speakerGender = const Value.absent(),
                Value<String> textJp = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> meaningVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KaiwaLinesCompanion(
                id: id,
                lessonId: lessonId,
                lineOrder: lineOrder,
                speakerName: speakerName,
                speakerGender: speakerGender,
                textJp: textJp,
                reading: reading,
                meaningVi: meaningVi,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required int lineOrder,
                required String speakerName,
                required String speakerGender,
                required String textJp,
                Value<String> reading = const Value.absent(),
                required String meaningVi,
                Value<int> rowid = const Value.absent(),
              }) => KaiwaLinesCompanion.insert(
                id: id,
                lessonId: lessonId,
                lineOrder: lineOrder,
                speakerName: speakerName,
                speakerGender: speakerGender,
                textJp: textJp,
                reading: reading,
                meaningVi: meaningVi,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KaiwaLinesTable, KaiwaLine>(table),
                  $$KaiwaLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $$KaiwaLinesTableReferences
                            ._lessonIdTable(db),
                        referencedColumn: $$KaiwaLinesTableReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$KaiwaLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KaiwaLinesTable,
      KaiwaLine,
      $$KaiwaLinesTableFilterComposer,
      $$KaiwaLinesTableOrderingComposer,
      $$KaiwaLinesTableAnnotationComposer,
      $$KaiwaLinesTableCreateCompanionBuilder,
      $$KaiwaLinesTableUpdateCompanionBuilder,
      (KaiwaLine, $$KaiwaLinesTableReferences),
      KaiwaLine,
      PrefetchHooks Function({bool lessonId})
    >;
typedef $$ReadingPassagesTableCreateCompanionBuilder =
    ReadingPassagesCompanion Function({
      required String id,
      required String lessonId,
      required String title,
      required String content,
      Value<String> translationVi,
      Value<int> rowid,
    });
typedef $$ReadingPassagesTableUpdateCompanionBuilder =
    ReadingPassagesCompanion Function({
      Value<String> id,
      Value<String> lessonId,
      Value<String> title,
      Value<String> content,
      Value<String> translationVi,
      Value<int> rowid,
    });

final class $$ReadingPassagesTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReadingPassagesTable, ReadingPassage> {
  $$ReadingPassagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('reading_passages__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReadingQuestionsTable, List<ReadingQuestion>>
  _readingQuestionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.readingQuestions,
    aliasName: 'reading_passages__id__reading_questions__passage_id',
  );

  $$ReadingQuestionsTableProcessedTableManager get readingQuestionsRefs {
    final manager = $$ReadingQuestionsTableTableManager(
      $_db,
      $_db.readingQuestions,
    ).filter((f) => f.passageId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _readingQuestionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ReadingPassagesTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingPassagesTable> {
  $$ReadingPassagesTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> readingQuestionsRefs(
    Expression<bool> Function($$ReadingQuestionsTableFilterComposer f) f,
  ) {
    final $$ReadingQuestionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingQuestions,
      getReferencedColumn: (t) => t.passageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingQuestionsTableFilterComposer(
            $db: $db,
            $table: $db.readingQuestions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReadingPassagesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingPassagesTable> {
  $$ReadingPassagesTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingPassagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingPassagesTable> {
  $$ReadingPassagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => column,
  );

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> readingQuestionsRefs<T extends Object>(
    Expression<T> Function($$ReadingQuestionsTableAnnotationComposer a) f,
  ) {
    final $$ReadingQuestionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingQuestions,
      getReferencedColumn: (t) => t.passageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingQuestionsTableAnnotationComposer(
            $db: $db,
            $table: $db.readingQuestions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReadingPassagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingPassagesTable,
          ReadingPassage,
          $$ReadingPassagesTableFilterComposer,
          $$ReadingPassagesTableOrderingComposer,
          $$ReadingPassagesTableAnnotationComposer,
          $$ReadingPassagesTableCreateCompanionBuilder,
          $$ReadingPassagesTableUpdateCompanionBuilder,
          (ReadingPassage, $$ReadingPassagesTableReferences),
          ReadingPassage,
          PrefetchHooks Function({bool lessonId, bool readingQuestionsRefs})
        > {
  $$ReadingPassagesTableTableManager(
    _$AppDatabase db,
    $ReadingPassagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingPassagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingPassagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingPassagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> translationVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPassagesCompanion(
                id: id,
                lessonId: lessonId,
                title: title,
                content: content,
                translationVi: translationVi,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required String title,
                required String content,
                Value<String> translationVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPassagesCompanion.insert(
                id: id,
                lessonId: lessonId,
                title: title,
                content: content,
                translationVi: translationVi,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingPassagesTable, ReadingPassage>(table),
                  $$ReadingPassagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({lessonId = false, readingQuestionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (readingQuestionsRefs) db.readingQuestions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (lessonId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.lessonId,
                            referencedTable: $$ReadingPassagesTableReferences
                                ._lessonIdTable(db),
                            referencedColumn: $$ReadingPassagesTableReferences
                                ._lessonIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (readingQuestionsRefs)
                        await $_getPrefetchedDataByColumns<
                          ReadingPassage,
                          $ReadingPassagesTable,
                          ReadingQuestion,
                          $ReadingQuestionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ReadingPassagesTableReferences
                              ._readingQuestionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReadingPassagesTableReferences(
                                db,
                                table,
                                p0,
                              ).readingQuestionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'passage_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ReadingPassagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingPassagesTable,
      ReadingPassage,
      $$ReadingPassagesTableFilterComposer,
      $$ReadingPassagesTableOrderingComposer,
      $$ReadingPassagesTableAnnotationComposer,
      $$ReadingPassagesTableCreateCompanionBuilder,
      $$ReadingPassagesTableUpdateCompanionBuilder,
      (ReadingPassage, $$ReadingPassagesTableReferences),
      ReadingPassage,
      PrefetchHooks Function({bool lessonId, bool readingQuestionsRefs})
    >;
typedef $$ReadingQuestionsTableCreateCompanionBuilder =
    ReadingQuestionsCompanion Function({
      required String id,
      required String passageId,
      required int questionOrder,
      required String question,
      required String optionsJson,
      required int correctIndex,
      Value<String> explanationVi,
      Value<int> rowid,
    });
typedef $$ReadingQuestionsTableUpdateCompanionBuilder =
    ReadingQuestionsCompanion Function({
      Value<String> id,
      Value<String> passageId,
      Value<int> questionOrder,
      Value<String> question,
      Value<String> optionsJson,
      Value<int> correctIndex,
      Value<String> explanationVi,
      Value<int> rowid,
    });

final class $$ReadingQuestionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReadingQuestionsTable, ReadingQuestion> {
  $$ReadingQuestionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReadingPassagesTable _passageIdTable(_$AppDatabase db) => db
      .readingPassages
      .createAlias('reading_questions__passage_id__reading_passages__id');

  $$ReadingPassagesTableProcessedTableManager get passageId {
    final $_column = $_itemColumn<String>('passage_id')!;

    final manager = $$ReadingPassagesTableTableManager(
      $_db,
      $_db.readingPassages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_passageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReadingQuestionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingQuestionsTable> {
  $$ReadingQuestionsTableFilterComposer({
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

  ColumnFilters<int> get questionOrder => $composableBuilder(
    column: $table.questionOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get correctIndex => $composableBuilder(
    column: $table.correctIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanationVi => $composableBuilder(
    column: $table.explanationVi,
    builder: (column) => ColumnFilters(column),
  );

  $$ReadingPassagesTableFilterComposer get passageId {
    final $$ReadingPassagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.readingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingPassagesTableFilterComposer(
            $db: $db,
            $table: $db.readingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingQuestionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingQuestionsTable> {
  $$ReadingQuestionsTableOrderingComposer({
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

  ColumnOrderings<int> get questionOrder => $composableBuilder(
    column: $table.questionOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get correctIndex => $composableBuilder(
    column: $table.correctIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanationVi => $composableBuilder(
    column: $table.explanationVi,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReadingPassagesTableOrderingComposer get passageId {
    final $$ReadingPassagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.readingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingPassagesTableOrderingComposer(
            $db: $db,
            $table: $db.readingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingQuestionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingQuestionsTable> {
  $$ReadingQuestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get questionOrder => $composableBuilder(
    column: $table.questionOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get correctIndex => $composableBuilder(
    column: $table.correctIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get explanationVi => $composableBuilder(
    column: $table.explanationVi,
    builder: (column) => column,
  );

  $$ReadingPassagesTableAnnotationComposer get passageId {
    final $$ReadingPassagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.readingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingPassagesTableAnnotationComposer(
            $db: $db,
            $table: $db.readingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingQuestionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingQuestionsTable,
          ReadingQuestion,
          $$ReadingQuestionsTableFilterComposer,
          $$ReadingQuestionsTableOrderingComposer,
          $$ReadingQuestionsTableAnnotationComposer,
          $$ReadingQuestionsTableCreateCompanionBuilder,
          $$ReadingQuestionsTableUpdateCompanionBuilder,
          (ReadingQuestion, $$ReadingQuestionsTableReferences),
          ReadingQuestion,
          PrefetchHooks Function({bool passageId})
        > {
  $$ReadingQuestionsTableTableManager(
    _$AppDatabase db,
    $ReadingQuestionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingQuestionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingQuestionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingQuestionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> passageId = const Value.absent(),
                Value<int> questionOrder = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<int> correctIndex = const Value.absent(),
                Value<String> explanationVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingQuestionsCompanion(
                id: id,
                passageId: passageId,
                questionOrder: questionOrder,
                question: question,
                optionsJson: optionsJson,
                correctIndex: correctIndex,
                explanationVi: explanationVi,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String passageId,
                required int questionOrder,
                required String question,
                required String optionsJson,
                required int correctIndex,
                Value<String> explanationVi = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingQuestionsCompanion.insert(
                id: id,
                passageId: passageId,
                questionOrder: questionOrder,
                question: question,
                optionsJson: optionsJson,
                correctIndex: correctIndex,
                explanationVi: explanationVi,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingQuestionsTable, ReadingQuestion>(table),
                  $$ReadingQuestionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({passageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (passageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.passageId,
                        referencedTable: $$ReadingQuestionsTableReferences
                            ._passageIdTable(db),
                        referencedColumn: $$ReadingQuestionsTableReferences
                            ._passageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReadingQuestionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingQuestionsTable,
      ReadingQuestion,
      $$ReadingQuestionsTableFilterComposer,
      $$ReadingQuestionsTableOrderingComposer,
      $$ReadingQuestionsTableAnnotationComposer,
      $$ReadingQuestionsTableCreateCompanionBuilder,
      $$ReadingQuestionsTableUpdateCompanionBuilder,
      (ReadingQuestion, $$ReadingQuestionsTableReferences),
      ReadingQuestion,
      PrefetchHooks Function({bool passageId})
    >;
typedef $$LessonProgressTableCreateCompanionBuilder =
    LessonProgressCompanion Function({
      required String id,
      required String userId,
      required String lessonId,
      Value<String> status,
      Value<int?> quizScore,
      Value<bool> kaiwaDone,
      Value<bool> readingDone,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$LessonProgressTableUpdateCompanionBuilder =
    LessonProgressCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> lessonId,
      Value<String> status,
      Value<int?> quizScore,
      Value<bool> kaiwaDone,
      Value<bool> readingDone,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$LessonProgressTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $LessonProgressTable,
          LessonProgressData
        > {
  $$LessonProgressTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('lesson_progress__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('lesson_progress__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LessonProgressTableFilterComposer
    extends Composer<_$AppDatabase, $LessonProgressTable> {
  $$LessonProgressTableFilterComposer({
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

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quizScore => $composableBuilder(
    column: $table.quizScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get kaiwaDone => $composableBuilder(
    column: $table.kaiwaDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get readingDone => $composableBuilder(
    column: $table.readingDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LessonProgressTableOrderingComposer
    extends Composer<_$AppDatabase, $LessonProgressTable> {
  $$LessonProgressTableOrderingComposer({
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

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quizScore => $composableBuilder(
    column: $table.quizScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get kaiwaDone => $composableBuilder(
    column: $table.kaiwaDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get readingDone => $composableBuilder(
    column: $table.readingDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LessonProgressTableAnnotationComposer
    extends Composer<_$AppDatabase, $LessonProgressTable> {
  $$LessonProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get quizScore =>
      $composableBuilder(column: $table.quizScore, builder: (column) => column);

  GeneratedColumn<bool> get kaiwaDone =>
      $composableBuilder(column: $table.kaiwaDone, builder: (column) => column);

  GeneratedColumn<bool> get readingDone => $composableBuilder(
    column: $table.readingDone,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LessonProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LessonProgressTable,
          LessonProgressData,
          $$LessonProgressTableFilterComposer,
          $$LessonProgressTableOrderingComposer,
          $$LessonProgressTableAnnotationComposer,
          $$LessonProgressTableCreateCompanionBuilder,
          $$LessonProgressTableUpdateCompanionBuilder,
          (LessonProgressData, $$LessonProgressTableReferences),
          LessonProgressData,
          PrefetchHooks Function({bool userId, bool lessonId})
        > {
  $$LessonProgressTableTableManager(
    _$AppDatabase db,
    $LessonProgressTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LessonProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LessonProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LessonProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> quizScore = const Value.absent(),
                Value<bool> kaiwaDone = const Value.absent(),
                Value<bool> readingDone = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonProgressCompanion(
                id: id,
                userId: userId,
                lessonId: lessonId,
                status: status,
                quizScore: quizScore,
                kaiwaDone: kaiwaDone,
                readingDone: readingDone,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String lessonId,
                Value<String> status = const Value.absent(),
                Value<int?> quizScore = const Value.absent(),
                Value<bool> kaiwaDone = const Value.absent(),
                Value<bool> readingDone = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonProgressCompanion.insert(
                id: id,
                userId: userId,
                lessonId: lessonId,
                status: status,
                quizScore: quizScore,
                kaiwaDone: kaiwaDone,
                readingDone: readingDone,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LessonProgressTable, LessonProgressData>(table),
                  $$LessonProgressTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false, lessonId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$LessonProgressTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$LessonProgressTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $$LessonProgressTableReferences
                            ._lessonIdTable(db),
                        referencedColumn: $$LessonProgressTableReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LessonProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LessonProgressTable,
      LessonProgressData,
      $$LessonProgressTableFilterComposer,
      $$LessonProgressTableOrderingComposer,
      $$LessonProgressTableAnnotationComposer,
      $$LessonProgressTableCreateCompanionBuilder,
      $$LessonProgressTableUpdateCompanionBuilder,
      (LessonProgressData, $$LessonProgressTableReferences),
      LessonProgressData,
      PrefetchHooks Function({bool userId, bool lessonId})
    >;
typedef $$SrsCardsTableCreateCompanionBuilder = SrsCardsCompanion Function({
  required String id,
  required String userId,
  required String itemType,
  required String itemId,
  Value<double> easeFactor,
  Value<int> intervalDays,
  Value<int> repetitions,
  required DateTime nextReviewAt,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});
typedef $$SrsCardsTableUpdateCompanionBuilder = SrsCardsCompanion Function({
  Value<String> id,
  Value<String> userId,
  Value<String> itemType,
  Value<String> itemId,
  Value<double> easeFactor,
  Value<int> intervalDays,
  Value<int> repetitions,
  Value<DateTime> nextReviewAt,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});

final class $$SrsCardsTableReferences
    extends BaseReferences<_$AppDatabase, $SrsCardsTable, SrsCard> {
  $$SrsCardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('srs_cards__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SrsCardsTableFilterComposer
    extends Composer<_$AppDatabase, $SrsCardsTable> {
  $$SrsCardsTableFilterComposer({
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

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get easeFactor => $composableBuilder(
    column: $table.easeFactor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SrsCardsTableOrderingComposer
    extends Composer<_$AppDatabase, $SrsCardsTable> {
  $$SrsCardsTableOrderingComposer({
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

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get easeFactor => $composableBuilder(
    column: $table.easeFactor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SrsCardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SrsCardsTable> {
  $$SrsCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<double> get easeFactor => $composableBuilder(
    column: $table.easeFactor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SrsCardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SrsCardsTable,
          SrsCard,
          $$SrsCardsTableFilterComposer,
          $$SrsCardsTableOrderingComposer,
          $$SrsCardsTableAnnotationComposer,
          $$SrsCardsTableCreateCompanionBuilder,
          $$SrsCardsTableUpdateCompanionBuilder,
          (SrsCard, $$SrsCardsTableReferences),
          SrsCard,
          PrefetchHooks Function({bool userId})
        > {
  $$SrsCardsTableTableManager(_$AppDatabase db, $SrsCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SrsCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SrsCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SrsCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<double> easeFactor = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<int> repetitions = const Value.absent(),
                Value<DateTime> nextReviewAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SrsCardsCompanion(
                id: id,
                userId: userId,
                itemType: itemType,
                itemId: itemId,
                easeFactor: easeFactor,
                intervalDays: intervalDays,
                repetitions: repetitions,
                nextReviewAt: nextReviewAt,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String itemType,
                required String itemId,
                Value<double> easeFactor = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<int> repetitions = const Value.absent(),
                required DateTime nextReviewAt,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SrsCardsCompanion.insert(
                id: id,
                userId: userId,
                itemType: itemType,
                itemId: itemId,
                easeFactor: easeFactor,
                intervalDays: intervalDays,
                repetitions: repetitions,
                nextReviewAt: nextReviewAt,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SrsCardsTable, SrsCard>(table),
                  $$SrsCardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$SrsCardsTableReferences._userIdTable(
                          db,
                        ),
                        referencedColumn: $$SrsCardsTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SrsCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SrsCardsTable,
      SrsCard,
      $$SrsCardsTableFilterComposer,
      $$SrsCardsTableOrderingComposer,
      $$SrsCardsTableAnnotationComposer,
      $$SrsCardsTableCreateCompanionBuilder,
      $$SrsCardsTableUpdateCompanionBuilder,
      (SrsCard, $$SrsCardsTableReferences),
      SrsCard,
      PrefetchHooks Function({bool userId})
    >;
typedef $$AppMetadataTableCreateCompanionBuilder =
    AppMetadataCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppMetadataTableUpdateCompanionBuilder =
    AppMetadataCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppMetadataTableFilterComposer
    extends Composer<_$AppDatabase, $AppMetadataTable> {
  $$AppMetadataTableFilterComposer({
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
}

class $$AppMetadataTableOrderingComposer
    extends Composer<_$AppDatabase, $AppMetadataTable> {
  $$AppMetadataTableOrderingComposer({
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
}

class $$AppMetadataTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppMetadataTable> {
  $$AppMetadataTableAnnotationComposer({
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
}

class $$AppMetadataTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppMetadataTable,
          AppMetadataData,
          $$AppMetadataTableFilterComposer,
          $$AppMetadataTableOrderingComposer,
          $$AppMetadataTableAnnotationComposer,
          $$AppMetadataTableCreateCompanionBuilder,
          $$AppMetadataTableUpdateCompanionBuilder,
          (
            AppMetadataData,
            BaseReferences<_$AppDatabase, $AppMetadataTable, AppMetadataData>,
          ),
          AppMetadataData,
          PrefetchHooks Function()
        > {
  $$AppMetadataTableTableManager(_$AppDatabase db, $AppMetadataTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppMetadataTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppMetadataTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppMetadataTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppMetadataCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppMetadataCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppMetadataTable, AppMetadataData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppMetadataTable,
                    AppMetadataData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppMetadataTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppMetadataTable,
      AppMetadataData,
      $$AppMetadataTableFilterComposer,
      $$AppMetadataTableOrderingComposer,
      $$AppMetadataTableAnnotationComposer,
      $$AppMetadataTableCreateCompanionBuilder,
      $$AppMetadataTableUpdateCompanionBuilder,
      (
        AppMetadataData,
        BaseReferences<_$AppDatabase, $AppMetadataTable, AppMetadataData>,
      ),
      AppMetadataData,
      PrefetchHooks Function()
    >;
typedef $$ItemMasteryTableCreateCompanionBuilder =
    ItemMasteryCompanion Function({
      required String id,
      required String userId,
      required String itemType,
      required String itemId,
      Value<bool> isDone,
      Value<bool> isFavorite,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ItemMasteryTableUpdateCompanionBuilder =
    ItemMasteryCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> itemType,
      Value<String> itemId,
      Value<bool> isDone,
      Value<bool> isFavorite,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$ItemMasteryTableReferences
    extends BaseReferences<_$AppDatabase, $ItemMasteryTable, ItemMasteryData> {
  $$ItemMasteryTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('item_mastery__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ItemMasteryTableFilterComposer
    extends Composer<_$AppDatabase, $ItemMasteryTable> {
  $$ItemMasteryTableFilterComposer({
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

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDone => $composableBuilder(
    column: $table.isDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemMasteryTableOrderingComposer
    extends Composer<_$AppDatabase, $ItemMasteryTable> {
  $$ItemMasteryTableOrderingComposer({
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

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDone => $composableBuilder(
    column: $table.isDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemMasteryTableAnnotationComposer
    extends Composer<_$AppDatabase, $ItemMasteryTable> {
  $$ItemMasteryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<bool> get isDone =>
      $composableBuilder(column: $table.isDone, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemMasteryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ItemMasteryTable,
          ItemMasteryData,
          $$ItemMasteryTableFilterComposer,
          $$ItemMasteryTableOrderingComposer,
          $$ItemMasteryTableAnnotationComposer,
          $$ItemMasteryTableCreateCompanionBuilder,
          $$ItemMasteryTableUpdateCompanionBuilder,
          (ItemMasteryData, $$ItemMasteryTableReferences),
          ItemMasteryData,
          PrefetchHooks Function({bool userId})
        > {
  $$ItemMasteryTableTableManager(_$AppDatabase db, $ItemMasteryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItemMasteryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItemMasteryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItemMasteryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<bool> isDone = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItemMasteryCompanion(
                id: id,
                userId: userId,
                itemType: itemType,
                itemId: itemId,
                isDone: isDone,
                isFavorite: isFavorite,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String itemType,
                required String itemId,
                Value<bool> isDone = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItemMasteryCompanion.insert(
                id: id,
                userId: userId,
                itemType: itemType,
                itemId: itemId,
                isDone: isDone,
                isFavorite: isFavorite,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ItemMasteryTable, ItemMasteryData>(table),
                  $$ItemMasteryTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$ItemMasteryTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$ItemMasteryTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ItemMasteryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ItemMasteryTable,
      ItemMasteryData,
      $$ItemMasteryTableFilterComposer,
      $$ItemMasteryTableOrderingComposer,
      $$ItemMasteryTableAnnotationComposer,
      $$ItemMasteryTableCreateCompanionBuilder,
      $$ItemMasteryTableUpdateCompanionBuilder,
      (ItemMasteryData, $$ItemMasteryTableReferences),
      ItemMasteryData,
      PrefetchHooks Function({bool userId})
    >;
typedef $$UserGameStatsTableCreateCompanionBuilder =
    UserGameStatsCompanion Function({
      required String id,
      required String userId,
      Value<int> xp,
      Value<int> currentStreak,
      Value<int> longestStreak,
      Value<String?> lastPlayedDate,
      Value<String?> dailyQuestDate,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$UserGameStatsTableUpdateCompanionBuilder =
    UserGameStatsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<int> xp,
      Value<int> currentStreak,
      Value<int> longestStreak,
      Value<String?> lastPlayedDate,
      Value<String?> dailyQuestDate,
      Value<DateTime> updatedAt,
      Value<bool> isDirty,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$UserGameStatsTableReferences
    extends BaseReferences<_$AppDatabase, $UserGameStatsTable, UserGameStat> {
  $$UserGameStatsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('user_game_stats__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserGameStatsTableFilterComposer
    extends Composer<_$AppDatabase, $UserGameStatsTable> {
  $$UserGameStatsTableFilterComposer({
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

  ColumnFilters<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPlayedDate => $composableBuilder(
    column: $table.lastPlayedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dailyQuestDate => $composableBuilder(
    column: $table.dailyQuestDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserGameStatsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserGameStatsTable> {
  $$UserGameStatsTableOrderingComposer({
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

  ColumnOrderings<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPlayedDate => $composableBuilder(
    column: $table.lastPlayedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dailyQuestDate => $composableBuilder(
    column: $table.dailyQuestDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirty => $composableBuilder(
    column: $table.isDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserGameStatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserGameStatsTable> {
  $$UserGameStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get xp =>
      $composableBuilder(column: $table.xp, builder: (column) => column);

  GeneratedColumn<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => column,
  );

  GeneratedColumn<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastPlayedDate => $composableBuilder(
    column: $table.lastPlayedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dailyQuestDate => $composableBuilder(
    column: $table.dailyQuestDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserGameStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserGameStatsTable,
          UserGameStat,
          $$UserGameStatsTableFilterComposer,
          $$UserGameStatsTableOrderingComposer,
          $$UserGameStatsTableAnnotationComposer,
          $$UserGameStatsTableCreateCompanionBuilder,
          $$UserGameStatsTableUpdateCompanionBuilder,
          (UserGameStat, $$UserGameStatsTableReferences),
          UserGameStat,
          PrefetchHooks Function({bool userId})
        > {
  $$UserGameStatsTableTableManager(_$AppDatabase db, $UserGameStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserGameStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserGameStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserGameStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> xp = const Value.absent(),
                Value<int> currentStreak = const Value.absent(),
                Value<int> longestStreak = const Value.absent(),
                Value<String?> lastPlayedDate = const Value.absent(),
                Value<String?> dailyQuestDate = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserGameStatsCompanion(
                id: id,
                userId: userId,
                xp: xp,
                currentStreak: currentStreak,
                longestStreak: longestStreak,
                lastPlayedDate: lastPlayedDate,
                dailyQuestDate: dailyQuestDate,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<int> xp = const Value.absent(),
                Value<int> currentStreak = const Value.absent(),
                Value<int> longestStreak = const Value.absent(),
                Value<String?> lastPlayedDate = const Value.absent(),
                Value<String?> dailyQuestDate = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDirty = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserGameStatsCompanion.insert(
                id: id,
                userId: userId,
                xp: xp,
                currentStreak: currentStreak,
                longestStreak: longestStreak,
                lastPlayedDate: lastPlayedDate,
                dailyQuestDate: dailyQuestDate,
                updatedAt: updatedAt,
                isDirty: isDirty,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserGameStatsTable, UserGameStat>(table),
                  $$UserGameStatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$UserGameStatsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$UserGameStatsTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UserGameStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserGameStatsTable,
      UserGameStat,
      $$UserGameStatsTableFilterComposer,
      $$UserGameStatsTableOrderingComposer,
      $$UserGameStatsTableAnnotationComposer,
      $$UserGameStatsTableCreateCompanionBuilder,
      $$UserGameStatsTableUpdateCompanionBuilder,
      (UserGameStat, $$UserGameStatsTableReferences),
      UserGameStat,
      PrefetchHooks Function({bool userId})
    >;
typedef $$TutorSessionsTableCreateCompanionBuilder =
    TutorSessionsCompanion Function({
      required String id,
      required String userId,
      required String lessonId,
      required String learnerSpeaker,
      Value<int> scenarioCursor,
      Value<String> summary,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$TutorSessionsTableUpdateCompanionBuilder =
    TutorSessionsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> lessonId,
      Value<String> learnerSpeaker,
      Value<int> scenarioCursor,
      Value<String> summary,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$TutorSessionsTableReferences
    extends BaseReferences<_$AppDatabase, $TutorSessionsTable, TutorSession> {
  $$TutorSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('tutor_sessions__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LessonsTable _lessonIdTable(_$AppDatabase db) =>
      db.lessons.createAlias('tutor_sessions__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TutorTurnsTable, List<TutorTurn>>
  _tutorTurnsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.tutorTurns,
    aliasName: 'tutor_sessions__id__tutor_turns__session_id',
  );

  $$TutorTurnsTableProcessedTableManager get tutorTurnsRefs {
    final manager = $$TutorTurnsTableTableManager(
      $_db,
      $_db.tutorTurns,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tutorTurnsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TutorSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $TutorSessionsTable> {
  $$TutorSessionsTableFilterComposer({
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

  ColumnFilters<String> get learnerSpeaker => $composableBuilder(
    column: $table.learnerSpeaker,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scenarioCursor => $composableBuilder(
    column: $table.scenarioCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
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

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> tutorTurnsRefs(
    Expression<bool> Function($$TutorTurnsTableFilterComposer f) f,
  ) {
    final $$TutorTurnsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorTurns,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorTurnsTableFilterComposer(
            $db: $db,
            $table: $db.tutorTurns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TutorSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TutorSessionsTable> {
  $$TutorSessionsTableOrderingComposer({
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

  ColumnOrderings<String> get learnerSpeaker => $composableBuilder(
    column: $table.learnerSpeaker,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scenarioCursor => $composableBuilder(
    column: $table.scenarioCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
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

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TutorSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TutorSessionsTable> {
  $$TutorSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get learnerSpeaker => $composableBuilder(
    column: $table.learnerSpeaker,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scenarioCursor => $composableBuilder(
    column: $table.scenarioCursor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> tutorTurnsRefs<T extends Object>(
    Expression<T> Function($$TutorTurnsTableAnnotationComposer a) f,
  ) {
    final $$TutorTurnsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tutorTurns,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorTurnsTableAnnotationComposer(
            $db: $db,
            $table: $db.tutorTurns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TutorSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TutorSessionsTable,
          TutorSession,
          $$TutorSessionsTableFilterComposer,
          $$TutorSessionsTableOrderingComposer,
          $$TutorSessionsTableAnnotationComposer,
          $$TutorSessionsTableCreateCompanionBuilder,
          $$TutorSessionsTableUpdateCompanionBuilder,
          (TutorSession, $$TutorSessionsTableReferences),
          TutorSession,
          PrefetchHooks Function({
            bool userId,
            bool lessonId,
            bool tutorTurnsRefs,
          })
        > {
  $$TutorSessionsTableTableManager(_$AppDatabase db, $TutorSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TutorSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TutorSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TutorSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> learnerSpeaker = const Value.absent(),
                Value<int> scenarioCursor = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TutorSessionsCompanion(
                id: id,
                userId: userId,
                lessonId: lessonId,
                learnerSpeaker: learnerSpeaker,
                scenarioCursor: scenarioCursor,
                summary: summary,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String lessonId,
                required String learnerSpeaker,
                Value<int> scenarioCursor = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TutorSessionsCompanion.insert(
                id: id,
                userId: userId,
                lessonId: lessonId,
                learnerSpeaker: learnerSpeaker,
                scenarioCursor: scenarioCursor,
                summary: summary,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TutorSessionsTable, TutorSession>(table),
                  $$TutorSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({userId = false, lessonId = false, tutorTurnsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (tutorTurnsRefs) db.tutorTurns],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (userId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.userId,
                            referencedTable: $$TutorSessionsTableReferences
                                ._userIdTable(db),
                            referencedColumn: $$TutorSessionsTableReferences
                                ._userIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (lessonId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.lessonId,
                            referencedTable: $$TutorSessionsTableReferences
                                ._lessonIdTable(db),
                            referencedColumn: $$TutorSessionsTableReferences
                                ._lessonIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (tutorTurnsRefs)
                        await $_getPrefetchedDataByColumns<
                          TutorSession,
                          $TutorSessionsTable,
                          TutorTurn,
                          $TutorTurnsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TutorSessionsTableReferences
                              ._tutorTurnsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TutorSessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).tutorTurnsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TutorSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TutorSessionsTable,
      TutorSession,
      $$TutorSessionsTableFilterComposer,
      $$TutorSessionsTableOrderingComposer,
      $$TutorSessionsTableAnnotationComposer,
      $$TutorSessionsTableCreateCompanionBuilder,
      $$TutorSessionsTableUpdateCompanionBuilder,
      (TutorSession, $$TutorSessionsTableReferences),
      TutorSession,
      PrefetchHooks Function({bool userId, bool lessonId, bool tutorTurnsRefs})
    >;
typedef $$TutorTurnsTableCreateCompanionBuilder = TutorTurnsCompanion Function({
  required String id,
  required String sessionId,
  required int turnIndex,
  required String role,
  required String source,
  required String textJp,
  Value<String> reading,
  Value<String> translationVi,
  Value<String> correctionsJson,
  Value<int?> inputTokens,
  Value<int?> outputTokens,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$TutorTurnsTableUpdateCompanionBuilder = TutorTurnsCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<int> turnIndex,
  Value<String> role,
  Value<String> source,
  Value<String> textJp,
  Value<String> reading,
  Value<String> translationVi,
  Value<String> correctionsJson,
  Value<int?> inputTokens,
  Value<int?> outputTokens,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$TutorTurnsTableReferences
    extends BaseReferences<_$AppDatabase, $TutorTurnsTable, TutorTurn> {
  $$TutorTurnsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TutorSessionsTable _sessionIdTable(_$AppDatabase db) => db
      .tutorSessions
      .createAlias('tutor_turns__session_id__tutor_sessions__id');

  $$TutorSessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$TutorSessionsTableTableManager(
      $_db,
      $_db.tutorSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TutorTurnsTableFilterComposer
    extends Composer<_$AppDatabase, $TutorTurnsTable> {
  $$TutorTurnsTableFilterComposer({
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

  ColumnFilters<int> get turnIndex => $composableBuilder(
    column: $table.turnIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textJp => $composableBuilder(
    column: $table.textJp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correctionsJson => $composableBuilder(
    column: $table.correctionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TutorSessionsTableFilterComposer get sessionId {
    final $$TutorSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableFilterComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TutorTurnsTableOrderingComposer
    extends Composer<_$AppDatabase, $TutorTurnsTable> {
  $$TutorTurnsTableOrderingComposer({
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

  ColumnOrderings<int> get turnIndex => $composableBuilder(
    column: $table.turnIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textJp => $composableBuilder(
    column: $table.textJp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correctionsJson => $composableBuilder(
    column: $table.correctionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TutorSessionsTableOrderingComposer get sessionId {
    final $$TutorSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TutorTurnsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TutorTurnsTable> {
  $$TutorTurnsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get turnIndex =>
      $composableBuilder(column: $table.turnIndex, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get textJp =>
      $composableBuilder(column: $table.textJp, builder: (column) => column);

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get translationVi => $composableBuilder(
    column: $table.translationVi,
    builder: (column) => column,
  );

  GeneratedColumn<String> get correctionsJson => $composableBuilder(
    column: $table.correctionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => column,
  );

  GeneratedColumn<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TutorSessionsTableAnnotationComposer get sessionId {
    final $$TutorSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.tutorSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TutorSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.tutorSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TutorTurnsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TutorTurnsTable,
          TutorTurn,
          $$TutorTurnsTableFilterComposer,
          $$TutorTurnsTableOrderingComposer,
          $$TutorTurnsTableAnnotationComposer,
          $$TutorTurnsTableCreateCompanionBuilder,
          $$TutorTurnsTableUpdateCompanionBuilder,
          (TutorTurn, $$TutorTurnsTableReferences),
          TutorTurn,
          PrefetchHooks Function({bool sessionId})
        > {
  $$TutorTurnsTableTableManager(_$AppDatabase db, $TutorTurnsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TutorTurnsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TutorTurnsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TutorTurnsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> turnIndex = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> textJp = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> translationVi = const Value.absent(),
                Value<String> correctionsJson = const Value.absent(),
                Value<int?> inputTokens = const Value.absent(),
                Value<int?> outputTokens = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TutorTurnsCompanion(
                id: id,
                sessionId: sessionId,
                turnIndex: turnIndex,
                role: role,
                source: source,
                textJp: textJp,
                reading: reading,
                translationVi: translationVi,
                correctionsJson: correctionsJson,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required int turnIndex,
                required String role,
                required String source,
                required String textJp,
                Value<String> reading = const Value.absent(),
                Value<String> translationVi = const Value.absent(),
                Value<String> correctionsJson = const Value.absent(),
                Value<int?> inputTokens = const Value.absent(),
                Value<int?> outputTokens = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TutorTurnsCompanion.insert(
                id: id,
                sessionId: sessionId,
                turnIndex: turnIndex,
                role: role,
                source: source,
                textJp: textJp,
                reading: reading,
                translationVi: translationVi,
                correctionsJson: correctionsJson,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TutorTurnsTable, TutorTurn>(table),
                  $$TutorTurnsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$TutorTurnsTableReferences
                            ._sessionIdTable(db),
                        referencedColumn: $$TutorTurnsTableReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TutorTurnsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TutorTurnsTable,
      TutorTurn,
      $$TutorTurnsTableFilterComposer,
      $$TutorTurnsTableOrderingComposer,
      $$TutorTurnsTableAnnotationComposer,
      $$TutorTurnsTableCreateCompanionBuilder,
      $$TutorTurnsTableUpdateCompanionBuilder,
      (TutorTurn, $$TutorTurnsTableReferences),
      TutorTurn,
      PrefetchHooks Function({bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db, _db.users);
  $$LessonsTableTableManager get lessons =>
      $$LessonsTableTableManager(_db, _db.lessons);
  $$VocabItemsTableTableManager get vocabItems =>
      $$VocabItemsTableTableManager(_db, _db.vocabItems);
  $$GrammarPointsTableTableManager get grammarPoints =>
      $$GrammarPointsTableTableManager(_db, _db.grammarPoints);
  $$KanjiItemsTableTableManager get kanjiItems =>
      $$KanjiItemsTableTableManager(_db, _db.kanjiItems);
  $$KaiwaLinesTableTableManager get kaiwaLines =>
      $$KaiwaLinesTableTableManager(_db, _db.kaiwaLines);
  $$ReadingPassagesTableTableManager get readingPassages =>
      $$ReadingPassagesTableTableManager(_db, _db.readingPassages);
  $$ReadingQuestionsTableTableManager get readingQuestions =>
      $$ReadingQuestionsTableTableManager(_db, _db.readingQuestions);
  $$LessonProgressTableTableManager get lessonProgress =>
      $$LessonProgressTableTableManager(_db, _db.lessonProgress);
  $$SrsCardsTableTableManager get srsCards =>
      $$SrsCardsTableTableManager(_db, _db.srsCards);
  $$AppMetadataTableTableManager get appMetadata =>
      $$AppMetadataTableTableManager(_db, _db.appMetadata);
  $$ItemMasteryTableTableManager get itemMastery =>
      $$ItemMasteryTableTableManager(_db, _db.itemMastery);
  $$UserGameStatsTableTableManager get userGameStats =>
      $$UserGameStatsTableTableManager(_db, _db.userGameStats);
  $$TutorSessionsTableTableManager get tutorSessions =>
      $$TutorSessionsTableTableManager(_db, _db.tutorSessions);
  $$TutorTurnsTableTableManager get tutorTurns =>
      $$TutorTurnsTableTableManager(_db, _db.tutorTurns);
}
