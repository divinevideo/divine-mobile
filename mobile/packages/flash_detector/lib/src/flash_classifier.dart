import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flash_detector/src/flash_classifier_weights.dart';
import 'package:flash_detector/src/flash_detector.dart';

/// Judges whether a second of video that crosses a flash threshold shows
/// light that flashes, or a picture that changes.
///
/// The thresholds only measure brightness, so they cannot tell a strobe from
/// stop-motion, a fast edit or a camera swinging past a window: each makes
/// large areas brighter and darker several times a second. [FlashDetector]
/// asks a classifier about seconds that cross a threshold, at the moments it
/// describes, and flags the video only when the classifier confirms the
/// flashing or the flashing is too fast for the classifier's frames to show.
abstract interface class FlashClassifier {
  /// How many frames [score] looks at: one second at [framesPerSecond], and
  /// the frame before it.
  static const frameCount = 31;

  /// The rate [score]'s frames follow each other at.
  static const framesPerSecond = 30;

  /// The width and the height of [score]'s frames, in pixels.
  static const frameSize = 32;

  /// How likely, from 0 to 1, [frames] show flashing light rather than a
  /// changing picture.
  ///
  /// [frames] holds [frameCount] frames, oldest first and the frame that
  /// crossed the threshold last, each [frameSize] × [frameSize] pixels of
  /// three bytes, gamma-encoded like sRGB, the whole picture squeezed into
  /// the square.
  ///
  /// A caller that only needs to know whether the score exceeds a limit passes
  /// it as [above]. A classifier may then stop as soon as the score can no
  /// longer exceed it, and return any value that does not either.
  double score(List<Uint8List> frames, {double above = 0});
}

/// A [FlashClassifier] trained on Divine videos that cross the WCAG 2.3.1
/// thresholds: strobes, flashing edits and lightning on one side, and
/// stop-motion, photo walks, camera moves and shadows on the other.
///
/// Two small 3D convolutional networks each look at the colors of the frames
/// and at how they change from one frame to the next; their scores are
/// averaged. The training code and how to train them again live in the
/// package's `tool/classifier` folder.
class TrainedFlashClassifier implements FlashClassifier {
  /// Creates a [TrainedFlashClassifier]; the networks are read from the
  /// package on first use.
  TrainedFlashClassifier() : _networks = _trainedNetworks;

  static final List<_Network> _trainedNetworks = [
    for (final weights in flashClassifierWeights)
      _Network.fromHalfFloats(base64.decode(weights)),
  ];

  final List<_Network> _networks;

  @override
  double score(List<Uint8List> frames, {double above = 0}) {
    if (frames.length != FlashClassifier.frameCount) {
      throw ArgumentError(
        'Expected ${FlashClassifier.frameCount} frames, got ${frames.length}',
      );
    }
    final input = _input(frames);
    var sum = 0.0;
    for (final (i, network) in _networks.indexed) {
      sum += network.score(input);
      // No network scores above 1.
      final highest = (sum + _networks.length - 1 - i) / _networks.length;
      if (highest <= above) return highest;
    }
    return sum / _networks.length;
  }

  /// The networks' input: the frames' red, green and blue from 0 to 1,
  /// followed by each one's change from the previous frame, 0 for the first,
  /// and two channels left at 0.
  static _Volume _input(List<Uint8List> frames) {
    const size = FlashClassifier.frameSize;
    const bytes = size * size * 3;
    final input = _Volume(
      frames: FlashClassifier.frameCount,
      size: size,
      channels: _Network.inputChannels,
    );
    var previous = frames.first;
    for (final (t, frame) in frames.indexed) {
      if (frame.length != bytes) {
        throw ArgumentError(
          'Frame $t carries ${frame.length} bytes, not $bytes',
        );
      }
      for (var y = 0, i = 0; y < size; y++) {
        var at = input.indexOf(t, y, 0);
        for (var x = 0; x < size; x++, i += 3) {
          final r = frame[i] / 255;
          final g = frame[i + 1] / 255;
          final b = frame[i + 2] / 255;
          input.data[at++] = Float32x4(r, g, b, r - previous[i] / 255);
          input.data[at++] = Float32x4(
            g - previous[i + 1] / 255,
            b - previous[i + 2] / 255,
            0,
            0,
          );
        }
      }
      previous = frame;
    }
    return input;
  }
}

/// One network: four 3D convolutions with 3 × 3 × 3 kernels and ReLU, the
/// mean and the maximum of each last channel, and a linear output.
class _Network {
  _Network(this._layers, this._head, this._headBias);

  /// Reads the weights in PyTorch's order, as little-endian half floats.
  factory _Network.fromHalfFloats(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    var offset = 0;
    Float32List take(int count) {
      final values = Float32List(count);
      for (var i = 0; i < count; i++, offset += 2) {
        values[i] = _halfToDouble(data.getUint16(offset, Endian.little));
      }
      return values;
    }

    final layers = [
      for (final (inputs, outputs, timeStride) in _shape)
        _Convolution(
          inputs: inputs,
          outputs: outputs,
          timeStride: timeStride,
          weights: take(outputs * inputs * 27),
          bias: take(outputs),
        ),
    ];
    final head = take(_shape.last.$2 * 2);
    final headBias = take(1)[0];
    assert(offset == bytes.length, 'Classifier weights do not fit the network');
    return _Network(layers, head, headBias);
  }

  /// Input channels, output channels and the stride over time of each
  /// convolution; each halves the width and the height.
  static const _shape = [(6, 16, 1), (16, 24, 1), (24, 32, 2), (32, 32, 2)];

  /// The channels of the first convolution's input, filled up to whole
  /// [Float32x4]s.
  static const inputChannels = 8;

  final List<_Convolution> _layers;
  final Float32List _head;
  final double _headBias;

  double score(_Volume input) {
    var volume = input;
    for (final layer in _layers) {
      volume = layer.apply(volume);
    }
    final blocks = volume.blocks;
    final sums = Float32x4List(blocks);
    // ReLU leaves nothing below 0.
    final highest = Float32x4List(blocks);
    for (var t = 0; t < volume.frames; t++) {
      for (var y = 0; y < volume.size; y++) {
        var at = volume.indexOf(t, y, 0);
        for (var x = 0; x < volume.size; x++) {
          for (var b = 0; b < blocks; b++) {
            final value = volume.data[at++];
            sums[b] += value;
            highest[b] = highest[b].max(value);
          }
        }
      }
    }
    final channels = blocks * 4;
    final positions = volume.frames * volume.size * volume.size;
    final sumOf = Float32List.sublistView(sums);
    final highestOf = Float32List.sublistView(highest);
    var logit = _headBias;
    for (var c = 0; c < channels; c++) {
      logit += _head[c] * sumOf[c] / positions;
      logit += _head[channels + c] * highestOf[c];
    }
    return 1 / (1 + math.exp(-logit));
  }
}

/// [frames] × [size] × [size] positions with a border of zeros one position
/// wide on every side, so a convolution reads past the edges without asking.
/// A position's channels lie next to each other, four to a [Float32x4].
class _Volume {
  _Volume({required this.frames, required this.size, required int channels})
    : assert(channels % 4 == 0, 'Channels do not fill whole Float32x4s'),
      blocks = channels ~/ 4,
      rowStride = (size + 2) * (channels ~/ 4),
      frameStride = (size + 2) * (size + 2) * (channels ~/ 4),
      data = Float32x4List(
        (frames + 2) * (size + 2) * (size + 2) * (channels ~/ 4),
      );

  final int frames;
  final int size;

  /// The [Float32x4]s of one position.
  final int blocks;

  /// How far apart the same position of two neighbouring rows is in [data].
  final int rowStride;

  /// How far apart the same position of two neighbouring frames is in [data].
  final int frameStride;

  final Float32x4List data;

  /// Where in [data] the channels at frame [t], row [y] and column [x] start,
  /// each -1 for the border before the first.
  int indexOf(int t, int y, int x) =>
      (t + 1) * frameStride + (y + 1) * rowStride + (x + 1) * blocks;
}

/// A 3D convolution with a 3 × 3 × 3 kernel, padding 1, stride
/// [timeStride] over time and 2 over rows and columns, followed by ReLU.
class _Convolution {
  /// Takes [weights] in PyTorch's order: per output, then input, frame, row
  /// and column of the kernel.
  _Convolution({
    required int inputs,
    required this.outputs,
    required this.timeStride,
    required Float32List weights,
    required Float32List bias,
  }) : assert(outputs % 4 == 0, 'Outputs do not fill whole Float32x4s'),
       _inputBlocks = (inputs + 3) ~/ 4,
       _weights = _arrange(weights, inputs: inputs, outputs: outputs),
       _bias = Float32x4List.sublistView(bias);

  final int outputs;
  final int timeStride;
  final int _inputBlocks;
  final Float32x4List _weights;
  final Float32x4List _bias;

  /// [weights] in the order [apply] reads them: per four outputs, then
  /// frame, row and column of the kernel and four inputs, those inputs'
  /// weights for each of the four outputs.
  static Float32x4List _arrange(
    Float32List weights, {
    required int inputs,
    required int outputs,
  }) {
    final blocks = (inputs + 3) ~/ 4;
    final arranged = Float32x4List(outputs * 27 * blocks);
    final values = Float32List.sublistView(arranged);
    for (var o = 0; o < outputs; o++) {
      for (var c = 0; c < inputs; c++) {
        for (var k = 0; k < 27; k++) {
          final vector = ((o ~/ 4) * 27 + k) * blocks + c ~/ 4;
          values[(vector * 4 + o % 4) * 4 + c % 4] =
              weights[(o * inputs + c) * 27 + k];
        }
      }
    }
    return arranged;
  }

  /// Convolves [input].
  _Volume apply(_Volume input) {
    final output = _Volume(
      frames: (input.frames - 1) ~/ timeStride + 1,
      size: (input.size - 1) ~/ 2 + 1,
      channels: outputs,
    );
    final data = input.data;
    final weights = _weights;
    final kernelRow = 3 * _inputBlocks;
    final zero = Float32x4.zero();
    for (var t = 0; t < output.frames; t++) {
      for (var y = 0; y < output.size; y++) {
        var out = output.indexOf(t, y, 0);
        for (var x = 0; x < output.size; x++) {
          final corner = input.indexOf(
            t * timeStride - 1,
            y * 2 - 1,
            x * 2 - 1,
          );
          var w = 0;
          for (var block = 0; block < _bias.length; block++) {
            // One running sum per output, each of four partial sums.
            var sum0 = zero;
            var sum1 = zero;
            var sum2 = zero;
            var sum3 = zero;
            for (var kt = 0; kt < 3; kt++) {
              for (var ky = 0; ky < 3; ky++) {
                final row =
                    corner + kt * input.frameStride + ky * input.rowStride;
                for (var i = row; i < row + kernelRow; i++, w += 4) {
                  final value = data[i];
                  sum0 += value * weights[w];
                  sum1 += value * weights[w + 1];
                  sum2 += value * weights[w + 2];
                  sum3 += value * weights[w + 3];
                }
              }
            }
            // Adds up each output's partial sums, the outputs side by side.
            final pairs01 =
                sum0.shuffleMix(sum1, Float32x4.xyxy) +
                sum0.shuffleMix(sum1, Float32x4.zwzw);
            final pairs23 =
                sum2.shuffleMix(sum3, Float32x4.xyxy) +
                sum2.shuffleMix(sum3, Float32x4.zwzw);
            final sums =
                pairs01.shuffleMix(pairs23, Float32x4.xzxz) +
                pairs01.shuffleMix(pairs23, Float32x4.ywyw);
            output.data[out++] = (sums + _bias[block]).max(zero);
          }
        }
      }
    }
    return output;
  }
}

/// The value of the IEEE 754 half float [bits].
double _halfToDouble(int bits) {
  final sign = bits & 0x8000 == 0 ? 1.0 : -1.0;
  final exponent = (bits >> 10) & 0x1f;
  final mantissa = bits & 0x3ff;
  if (exponent == 0) return sign * mantissa * math.pow(2, -24);
  return sign * (1 + mantissa / 1024) * math.pow(2, exponent - 15);
}
