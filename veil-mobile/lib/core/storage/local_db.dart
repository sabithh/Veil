// Veil Local Database — Drift Schema
//
// Stores friend configs locally. Messages are intentionally NOT persisted —
// both online and radio messages are kept only in ChatBloc's in-memory list
// and disappear on app restart. The LocalMessages table is reserved for a
// future opt-in chat history feature; nothing reads or writes it today.

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_db.g.dart';

// ─── TABLE: Friend Configs ─────────────────────────────────────────────────────

class FriendConfigs extends Table {
  TextColumn get id            => text()();
  TextColumn get friendId      => text()();
  TextColumn get friendUsername => text()();
  TextColumn get friendPublicKey => text()();
  TextColumn get sharedEncryptionKey => text()(); // base64 AES-256 key
  RealColumn get primaryFrequency => real()();
  TextColumn get backupFrequencies => text()(); // JSON array
  TextColumn get beaconPattern => text()();
  IntColumn  get beaconIntervalSeconds => integer().withDefault(const Constant(30))();
  IntColumn  get protocolVersion => integer().withDefault(const Constant(1))();
  DateTimeColumn get pairedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── TABLE: Local Messages ─────────────────────────────────────────────────────

class LocalMessages extends Table {
  TextColumn  get id        => text()();
  TextColumn  get friendId  => text().references(FriendConfigs, #friendId)();
  TextColumn  get encryptedContent => text()(); // AES-256 encrypted
  BoolColumn  get isSent    => boolean()();     // true = outgoing, false = incoming
  IntColumn   get status    => integer().withDefault(const Constant(0))();
  // 0=PENDING, 1=SENT, 2=DELIVERED, 3=READ, 4=FAILED
  IntColumn   get channel   => integer().withDefault(const Constant(0))();
  // 0=ONLINE, 1=RADIO
  DateTimeColumn get timestamp => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── TABLE: Radio State ────────────────────────────────────────────────────────

class RadioStates extends Table {
  TextColumn get friendId         => text().references(FriendConfigs, #friendId)();
  RealColumn get activeFrequency  => real()();
  RealColumn get signalStrength   => real().withDefault(const Constant(-999.0))();
  RealColumn get quality          => real().withDefault(const Constant(0.0))();
  IntColumn  get hopCount         => integer().withDefault(const Constant(0))();
  BoolColumn get isConnected      => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastBeaconAt => dateTime().nullable()();
  DateTimeColumn get connectedAt  => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {friendId};
}

// ─── TABLE: Spectrum Observations ─────────────────────────────────────────────

/// Stores spectrum quality observations for the AI model to train on.
class SpectrumObservations extends Table {
  IntColumn  get id           => integer().autoIncrement()();
  RealColumn get frequency    => real()();
  RealColumn get noiseLevelDbm => real()();
  IntColumn  get hourOfDay    => integer()();
  IntColumn  get dayOfWeek    => integer()();
  RealColumn get qualityScore => real()();
  BoolColumn get wasSelected  => boolean().withDefault(const Constant(false))();
  DateTimeColumn get observedAt => dateTime().withDefault(currentDateAndTime)();
}

// ─── DATABASE CLASS ────────────────────────────────────────────────────────────

@DriftDatabase(tables: [FriendConfigs, LocalMessages, RadioStates, SpectrumObservations])
class VeilLocalDatabase extends _$VeilLocalDatabase {
  VeilLocalDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Future migrations here
    },
  );

  // ─── Friend Config DAO ─────────────────────────────────────────────────────

  Future<List<FriendConfig>> getAllFriends() => select(friendConfigs).get();

  Future<FriendConfig?> getFriend(String friendId) =>
      (select(friendConfigs)..where((t) => t.friendId.equals(friendId)))
          .getSingleOrNull();

  Future<void> upsertFriend(FriendConfigsCompanion companion) async {
    await into(friendConfigs).insertOnConflictUpdate(companion);
  }

  Future<void> deleteFriend(String friendId) async {
    await (delete(friendConfigs)..where((t) => t.friendId.equals(friendId))).go();
  }

  // ─── Message DAO ──────────────────────────────────────────────────────────

  Stream<List<LocalMessage>> watchMessages(String friendId) {
    return (select(localMessages)
      ..where((t) => t.friendId.equals(friendId))
      ..orderBy([(t) => OrderingTerm.asc(t.timestamp)])
    ).watch();
  }

  Future<void> insertMessage(LocalMessagesCompanion companion) async {
    await into(localMessages).insertOnConflictUpdate(companion);
  }

  Future<void> updateMessageStatus(String messageId, int status) async {
    await (update(localMessages)..where((t) => t.id.equals(messageId)))
        .write(LocalMessagesCompanion(status: Value(status)));
  }

  Future<void> deleteMessagesOlderThan(String friendId, DateTime cutoff) async {
    await (delete(localMessages)
      ..where((t) => t.friendId.equals(friendId) & t.timestamp.isSmallerThan(Variable(cutoff)))
    ).go();
  }

  // ─── Radio State DAO ──────────────────────────────────────────────────────

  Future<RadioState?> getRadioState(String friendId) =>
      (select(radioStates)..where((t) => t.friendId.equals(friendId))).getSingleOrNull();

  Future<void> upsertRadioState(RadioStatesCompanion companion) async {
    await into(radioStates).insertOnConflictUpdate(companion);
  }

  Stream<RadioState?> watchRadioState(String friendId) {
    return (select(radioStates)..where((t) => t.friendId.equals(friendId)))
        .watchSingleOrNull();
  }

  // ─── Spectrum Observations DAO ────────────────────────────────────────────

  Future<void> addObservation(SpectrumObservationsCompanion companion) async {
    await into(spectrumObservations).insert(companion);
  }

  Future<List<SpectrumObservation>> getRecentObservations({
    required double frequency,
    int hours = 24,
  }) {
    final cutoff = DateTime.now().subtract(Duration(hours: hours));
    return (select(spectrumObservations)
      ..where((t) => t.frequency.equals(frequency) & t.observedAt.isBiggerThan(Variable(cutoff)))
      ..orderBy([(t) => OrderingTerm.desc(t.observedAt)])
      ..limit(100)
    ).get();
  }
}

// ─── DB Connection ────────────────────────────────────────────────────────────

QueryExecutor _openConnection() {
  return driftDatabase(name: 'veil_local');
}
