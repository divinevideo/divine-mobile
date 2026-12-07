// ABOUTME: Owns loading, private rendering and explicit publishing for a recap.

import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:unified_logger/unified_logger.dart';

enum YearInReviewOperation { idle, loading, rendering, publishing }

enum YearInReviewFailure { load, render, publish }

class YearInReviewState {
  const YearInReviewState({
    this.recap,
    this.file,
    this.published,
    this.operation = YearInReviewOperation.idle,
    this.failure,
  });

  final YearInReviewRecap? recap;
  final File? file;
  final Uri? published;
  final YearInReviewOperation operation;
  final YearInReviewFailure? failure;

  bool get isBusy => operation != YearInReviewOperation.idle;
}

class YearInReviewCubit extends Cubit<YearInReviewState>
    with CloseGuardedEmit<YearInReviewState> {
  YearInReviewCubit({
    required this.owner,
    required YearInReviewRepository repository,
    required Future<File> Function(YearInReviewRenderRequest) render,
    required Future<void> Function() cancelRender,
    required Future<Uri> Function(File, String, String, YearInReviewRecap)
    publish,
  }) : _repository = repository,
       _render = render,
       _cancelRender = cancelRender,
       _publish = publish,
       super(const YearInReviewState());

  static const year = 2026;

  final String owner;
  final YearInReviewRepository _repository;
  final Future<File> Function(YearInReviewRenderRequest) _render;
  final Future<void> Function() _cancelRender;
  final Future<Uri> Function(File, String, String, YearInReviewRecap) _publish;
  bool _closing = false;

  Future<void> load() async {
    if (_closing || state.isBusy) return;
    emit(const YearInReviewState(operation: YearInReviewOperation.loading));
    try {
      final recap = await _repository.load(owner: owner, year: year);
      if (!_closing) emitIfOpen(YearInReviewState(recap: recap));
    } catch (error, stackTrace) {
      if (_closing) return;
      _logFailure(YearInReviewFailure.load, error, stackTrace);
      emitIfOpen(const YearInReviewState(failure: YearInReviewFailure.load));
    }
  }

  Future<void> render(YearInReviewRenderRequest request) async {
    final recap = state.recap;
    if (_closing || recap == null || state.isBusy || state.file != null) return;
    emit(
      YearInReviewState(
        recap: recap,
        operation: YearInReviewOperation.rendering,
      ),
    );
    try {
      final file = await _render(request);
      if (_closing) {
        await _remove(file);
        return;
      }
      emitIfOpen(YearInReviewState(recap: recap, file: file));
    } catch (error, stackTrace) {
      if (_closing) return;
      _logFailure(YearInReviewFailure.render, error, stackTrace);
      emitIfOpen(
        YearInReviewState(recap: recap, failure: YearInReviewFailure.render),
      );
    }
  }

  Future<void> publish({required String title, required String caption}) async {
    final recap = state.recap;
    final file = state.file;
    if (_closing ||
        recap == null ||
        file == null ||
        state.isBusy ||
        state.published != null) {
      return;
    }
    emit(
      YearInReviewState(
        recap: recap,
        file: file,
        operation: YearInReviewOperation.publishing,
      ),
    );
    try {
      final published = await _publish(file, title, caption, recap);
      if (_closing) return;
      emitIfOpen(
        YearInReviewState(recap: recap, file: file, published: published),
      );
    } catch (error, stackTrace) {
      if (_closing) return;
      if (error is VideoPublishIdentityException) {
        addError(error, stackTrace);
      } else {
        _logFailure(YearInReviewFailure.publish, error, stackTrace);
      }
      emitIfOpen(
        YearInReviewState(
          recap: recap,
          file: file,
          failure: YearInReviewFailure.publish,
        ),
      );
    } finally {
      if (_closing) await _remove(file);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    final file = state.file;
    try {
      await _cancelRender();
    } catch (error, stackTrace) {
      _logFailure(YearInReviewFailure.render, error, stackTrace);
    }
    if (file != null && state.operation != YearInReviewOperation.publishing) {
      await _remove(file);
    }
    await super.close();
  }

  static Future<void> _remove(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (error, stackTrace) {
      _logFailure(YearInReviewFailure.render, error, stackTrace);
    }
  }

  static void _logFailure(
    YearInReviewFailure failure,
    Object error,
    StackTrace stackTrace,
  ) {
    Log.warning(
      'Year in review ${failure.name} failed',
      name: 'YearInReviewCubit',
      category: LogCategory.video,
      // Errors from rendering or signing can contain local file paths and
      // transport URLs. Record the failure type without those values.
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}
