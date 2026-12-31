import 'loop_alignment_models.dart';

abstract interface class LoopAlignmentClient {
  /// What [analyze] can still find, from the pictures at the start of the video
  /// and those the loop could end on, without decoding the rest.
  ///
  /// Anything but [LoopRepairOutlook.possible] is certain. A video whose start
  /// or end could not be read completely counts as possible.
  Future<LoopRepairOutlook> outlook(
    LoopRepairInput input,
    LoopAlignmentLimits limits,
    String taskId,
  );
  Future<LoopAnalysis> analyze(
    LoopRepairInput input,
    LoopAlignmentLimits limits,
    String taskId,
    void Function(double) onProgress,
  );
  Future<LoopRenderedOutput> render(
    LoopRepairInput input,
    LoopAlignmentPlan plan,
    String taskId,
    void Function(double) onProgress,
  );
  Future<LoopInspection> inspect(
    LoopRepairInput input,
    LoopAlignmentPlan plan,
    LoopRenderedOutput output,
    String taskId,
  );
  Future<void> cancel(String taskId);
  Future<void> discard(LoopRenderedOutput output);

  /// Releases operation bookkeeping after every terminal path.
  Future<void> finish(String taskId);
}
