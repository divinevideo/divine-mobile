// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_visits_dao.dart';

// ignore_for_file: type=lint
mixin _$ProfileVisitsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ProfileVisitsTable get profileVisits => attachedDatabase.profileVisits;
  $AuthorVideoWatchesTable get authorVideoWatches =>
      attachedDatabase.authorVideoWatches;
  ProfileVisitsDaoManager get managers => ProfileVisitsDaoManager(this);
}

class ProfileVisitsDaoManager {
  final _$ProfileVisitsDaoMixin _db;
  ProfileVisitsDaoManager(this._db);
  $$ProfileVisitsTableTableManager get profileVisits =>
      $$ProfileVisitsTableTableManager(_db.attachedDatabase, _db.profileVisits);
  $$AuthorVideoWatchesTableTableManager get authorVideoWatches =>
      $$AuthorVideoWatchesTableTableManager(
        _db.attachedDatabase,
        _db.authorVideoWatches,
      );
}
