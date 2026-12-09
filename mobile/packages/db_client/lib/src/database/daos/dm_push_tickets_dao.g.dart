// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dm_push_tickets_dao.dart';

// ignore_for_file: type=lint
mixin _$DmPushTicketsDaoMixin on DatabaseAccessor<AppDatabase> {
  $DmPushTicketEntriesTable get dmPushTicketEntries =>
      attachedDatabase.dmPushTicketEntries;
  $DmPushTicketRevocationsTable get dmPushTicketRevocations =>
      attachedDatabase.dmPushTicketRevocations;
  $DmPushTicketHandoffsTable get dmPushTicketHandoffs =>
      attachedDatabase.dmPushTicketHandoffs;
  DmPushTicketsDaoManager get managers => DmPushTicketsDaoManager(this);
}

class DmPushTicketsDaoManager {
  final _$DmPushTicketsDaoMixin _db;
  DmPushTicketsDaoManager(this._db);
  $$DmPushTicketEntriesTableTableManager get dmPushTicketEntries =>
      $$DmPushTicketEntriesTableTableManager(
        _db.attachedDatabase,
        _db.dmPushTicketEntries,
      );
  $$DmPushTicketRevocationsTableTableManager get dmPushTicketRevocations =>
      $$DmPushTicketRevocationsTableTableManager(
        _db.attachedDatabase,
        _db.dmPushTicketRevocations,
      );
  $$DmPushTicketHandoffsTableTableManager get dmPushTicketHandoffs =>
      $$DmPushTicketHandoffsTableTableManager(
        _db.attachedDatabase,
        _db.dmPushTicketHandoffs,
      );
}
