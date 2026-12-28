// ABOUTME: Loads current TikTok controls and an eligible source together.
// ABOUTME: Local saves store only text scoped to owner, event and account.

import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef TikTokReviewState = ({
  TikTokReview? review,
  String? draft,
  bool failed,
});

class TikTokReviewCubit extends Cubit<TikTokReviewState> {
  TikTokReviewCubit(
    this._repository,
    this._eventId,
    this._connection,
    String owner,
  ) : _key =
          'crosspost.caption.${jsonEncode([
            owner,
            _eventId,
            'tiktok',
            _connection.id,
            _connection.externalAccountId,
          ])}',
      super((review: null, draft: null, failed: false));

  final CrosspostingRepository _repository;
  final String _eventId;
  final CrosspostingConnection _connection;
  final String _key;

  Future<void> load() async {
    emit((review: null, draft: null, failed: false));
    try {
      final review = await _repository.reviewTikTok(_eventId, _connection.id);
      if (isClosed) return;
      final storage = await SharedPreferences.getInstance();
      if (!isClosed) {
        emit((review: review, draft: storage.getString(_key), failed: false));
      }
    } on Exception {
      if (!isClosed) emit((review: null, draft: null, failed: true));
    }
  }

  Future<bool> save(String? caption) async {
    try {
      final storage = await SharedPreferences.getInstance();
      if (isClosed) return false;
      return caption == null
          ? await storage.remove(_key)
          : await storage.setString(_key, caption);
    } on Exception {
      return false;
    }
  }
}
