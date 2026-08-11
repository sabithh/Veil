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

@DataClassName('StoredFriend')
class FriendConfigs extends Table {
  TextColumn get id            => text()();
  TextColumn get friendId      => text()();
  TextColumn get friendUsername => text()();
  TextColumn get friendPublicKey => text()();
  RealColumn get primaryFrequency => real()();
  TextColumn get backupFrequencies => text()(); // JSON array
  TextColumn get beaconPattern => text()();
  IntColumn  get beaconIntervalSeconds => integer().withDefault(const Constant(30))();
  IntColumn  get protocolVersion => integer().withDefault(const Constant(1))();
  DateTimeColumn get pairedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  // Prevent duplicate pairings with the same friend.
  @override
  List<Set<Column>> get uniqueKeys => [{friendId}];
}

// ─── TABLE: Local Messages ─────────────────────────────────────────────────────
// RESERVED: This table is defined for a future opt-in chat history feature.
// Nothing reads or writes it today. Do NOT remove — it is part of the DB schema
// and removing it would require a migration. Tracked for future implementation.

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

// ─── TABLE: Mesh Outbox (Store-and-Forward) ────────────────────────────────────

/// Persists undelivered relay packets across app restarts.
/// When a relay friend comes back online (beacon received), the MeshRouter
/// drains any packets in this outbox targeting that friend.
/// Packets expire after 24 hours to prevent infinite queuing.
class MeshOutbox extends Table {
  TextColumn     get packetId  => text()(); // PK
  TextColumn     get toId      => text()(); // final destination friend ID
  TextColumn     get relayId   => text()(); // relay node friend ID
  TextColumn     get payload   => text()(); // encrypted RadioPacket JSON
  IntColumn      get attempts  => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get expiresAt => dateTime()();

  @override
  Set<Column> get primaryKey => {packetId};
}

// ─── DATABASE CLASS ────────────────────────────────────────────────────────────

@DriftDatabase(tables: [FriendConfigs, LocalMessages, RadioStates, SpectrumObservations, MeshOutbox])
class VeilLocalDatabase extends _$VeilLocalDatabase {
  VeilLocalDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from <= 1) {
        // v1 → v2: shared_encryption_key removed from friend_configs.
        await customStatement('ALTER TABLE friend_configs RENAME TO _friend_configs_old');
        await m.createTable(friendConfigs);
        await customStatement('''
          INSERT INTO friend_configs (
            id, friend_id, friend_username, friend_public_key,
            primary_frequency, backup_frequencies, beacon_pattern,
            beacon_interval_seconds, protocol_version, paired_at, updated_at
          )
          SELECT
            id, friend_id, friend_username, friend_public_key,
            primary_frequency, backup_frequencies, beacon_pattern,
            beacon_interval_seconds, protocol_version, paired_at, updated_at
          FROM _friend_configs_old
        ''');
        await customStatement('DROP TABLE _friend_configs_old');
      }
      if (from <= 2) {
        // v2 → v3: add mesh_outbox table for store-and-forward routing.
        await m.createTable(meshOutbox);
      }
      if (from <= 3) {
        // v3 → v4: add unique index on friend_configs.friend_id to prevent
        // duplicate pairings when the pairing flow is triggered more than once.
        // SQLite does not support ADD CONSTRAINT, so we recreate the table.
        // Drift will enforce the uniqueKeys constraint on new inserts going forward;
        // for existing data we do nothing (duplicates will be caught on next insert).
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_friend_configs_friend_id '
          'ON friend_configs (friend_id)',
        );
      }
    },
  );

  // ─── Friend Config DAO ─────────────────────────────────────────────────────

  Future<List<StoredFriend>> getAllFriends() => select(friendConfigs).get();

  Future<StoredFriend?> getFriend(String friendId) =>
      (select(friendConfigs)..where((t) => t.friendId.equals(friendId)))
          .getSingleOrNull();

  Future<void> upsertFriend(FriendConfigsCompanion companion) async {
    await into(friendConfigs).insertOnConflictUpdate(companion);
  }

  Future<void> deleteFriend(String friendId) async {
    await (delete(friendConfigs)..where((t) => t.friendId.equals(friendId))).go();
  }

  /// Deletes all friend configs and associated local data (radio states, messages, outbox).
  Future<void> clearAllFriends() async {
    await delete(meshOutbox).go();
    await delete(radioStates).go();
    await delete(localMessages).go();
    await delete(spectrumObservations).go();
    await delete(friendConfigs).go();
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

  // ─── Mesh Outbox DAO ──────────────────────────────────────────────────────

  /// Queue a packet for store-and-forward delivery via [relayId].
  Future<void> enqueueOutbox(MeshOutboxCompanion companion) async {
    await into(meshOutbox).insertOnConflictUpdate(companion);
  }

  /// Return all queued packets whose relay is [relayId] and haven't expired.
  Future<List<MeshOutboxData>> getPendingForRelay(String relayId) {
    final now = DateTime.now();
    return (select(meshOutbox)
      ..where((t) => t.relayId.equals(relayId) & t.expiresAt.isBiggerThan(Variable(now)))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
    ).get();
  }

  /// Delete a delivered or permanently-failed outbox entry.
  Future<void> removeOutboxEntry(String packetId) async {
    await (delete(meshOutbox)..where((t) => t.packetId.equals(packetId))).go();
  }

  /// Sweep expired packets (older than TTL). Call once on app startup.
  Future<void> sweepExpiredOutbox() async {
    final now = DateTime.now();
    await (delete(meshOutbox)..where((t) => t.expiresAt.isSmallerOrEqualValue(now))).go();
  }

  /// Increment the attempt counter for a given packet.
  Future<void> incrementOutboxAttempts(String packetId) async {
    await customUpdate(
      'UPDATE mesh_outbox SET attempts = attempts + 1 WHERE packet_id = ?',
      variables: [Variable.withString(packetId)],
      updates: {meshOutbox},
    );
  }
}

// ─── DB Connection ────────────────────────────────────────────────────────────

QueryExecutor _openConnection() {
  return driftDatabase(name: 'veil_local');
}
