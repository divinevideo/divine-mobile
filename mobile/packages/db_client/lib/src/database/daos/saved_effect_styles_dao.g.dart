// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_effect_styles_dao.dart';

// ignore_for_file: type=lint
mixin _$SavedEffectStylesDaoMixin on DatabaseAccessor<AppDatabase> {
  $SavedEffectStylesTable get savedEffectStyles =>
      attachedDatabase.savedEffectStyles;
  SavedEffectStylesDaoManager get managers => SavedEffectStylesDaoManager(this);
}

class SavedEffectStylesDaoManager {
  final _$SavedEffectStylesDaoMixin _db;
  SavedEffectStylesDaoManager(this._db);
  $$SavedEffectStylesTableTableManager get savedEffectStyles =>
      $$SavedEffectStylesTableTableManager(
        _db.attachedDatabase,
        _db.savedEffectStyles,
      );
}
