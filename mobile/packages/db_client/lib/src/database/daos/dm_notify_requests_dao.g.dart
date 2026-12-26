// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dm_notify_requests_dao.dart';

// ignore_for_file: type=lint
mixin _$DmNotifyRequestsDaoMixin on DatabaseAccessor<AppDatabase> {
  $DmNotifyRequestsTable get dmNotifyRequests =>
      attachedDatabase.dmNotifyRequests;
  DmNotifyRequestsDaoManager get managers => DmNotifyRequestsDaoManager(this);
}

class DmNotifyRequestsDaoManager {
  final _$DmNotifyRequestsDaoMixin _db;
  DmNotifyRequestsDaoManager(this._db);
  $$DmNotifyRequestsTableTableManager get dmNotifyRequests =>
      $$DmNotifyRequestsTableTableManager(
        _db.attachedDatabase,
        _db.dmNotifyRequests,
      );
}
