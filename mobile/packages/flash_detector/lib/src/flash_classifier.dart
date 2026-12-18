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
  double score(List<Uint8List> frames);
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
  double score(List<Uint8List> frames) {
    if (frames.length != FlashClassifier.frameCount) {
      throw ArgumentError(
        'Expected ${FlashClassifier.frameCount} frames, got ${frames.length}',
      );
    }
    final input = _input(frames);
    var sum = 0.0;
    for (final network in _networks) {
      sum += network.score(input);
    }
    return sum / _networks.length;
  }

  /// The networks' input: per channel, then frame, row and column, the
  /// frames' red, green and blue from 0 to 1, followed by each channel's
  /// change from the previous frame, 0 for the first.
  static Float32List _input(List<Uint8List> frames) {
    const size = FlashClassifier.frameSize;
    const count = FlashClassifier.frameCount;
    const plane = size * size;
    final input = Float32List(6 * count * plane);
    for (final (t, frame) in frames.indexed) {
      if (frame.length != plane * 3) {
        throw ArgumentError(
          'Frame $t carries ${frame.length} bytes, not ${plane * 3}',
        );
      }
      for (var p = 0; p < plane; p++) {
        for (var c = 0; c < 3; c++) {
          final value = frame[p * 3 + c] / 255;
          final at = (c * count + t) * plane + p;
          input[at] = value;
          if (t > 0) {
            input[at + 3 * count * plane] = value - input[at - plane];
          }
        }
      }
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

  final List<_Convolution> _layers;
  final Float32List _head;
  final double _headBias;

  double score(Float32List input) {
    var data = input;
    var frames = FlashClassifier.frameCount;
    var size = FlashClassifier.frameSize;
    for (final layer in _layers) {
      data = layer.apply(data, frames: frames, size: size);
      frames = (frames - 1) ~/ layer.timeStride + 1;
      size = (size - 1) ~/ 2 + 1;
    }
    final channels = _head.length ~/ 2;
    final perChannel = data.length ~/ channels;
    var logit = _headBias;
    for (var c = 0; c < channels; c++) {
      var sum = 0.0;
      var max = double.negativeInfinity;
      for (var i = c * perChannel; i < (c + 1) * perChannel; i++) {
        sum += data[i];
        if (data[i] > max) max = data[i];
      }
      logit += _head[c] * sum / perChannel + _head[channels + c] * max;
    }
    return 1 / (1 + math.exp(-logit));
  }
}

/// A 3D convolution with a 3 × 3 × 3 kernel, padding 1, stride
/// [timeStride] over time and 2 over rows and columns, followed by ReLU.
class _Convolution {
  _Convolution({
    required this.inputs,
    required this.outputs,
    required this.timeStride,
    required this.weights,
    required this.bias,
  });

  final int inputs;
  final int outputs;
  final int timeStride;
  final Float32List weights;
  final Float32List bias;

  /// Convolves [data], [inputs] channels of [frames] × [size] × [size].
  Float32List apply(
    Float32List data, {
    required int frames,
    required int size,
  }) {
    final outFrames = (frames - 1) ~/ timeStride + 1;
    final outSize = (size - 1) ~/ 2 + 1;
    final outPlane = outSize * outSize;
    final inPlane = size * size;
    final out = Float32List(outputs * outFrames * outPlane);
    for (var o = 0; o < outputs; o++) {
      out.fillRange(
        o * outFrames * outPlane,
        (o + 1) * outFrames * outPlane,
        bias[o],
      );
      for (var c = 0; c < inputs; c++) {
        for (var kt = 0; kt < 3; kt++) {
          final (t0, t1) = _valid(kt, timeStride, frames, outFrames);
          for (var ky = 0; ky < 3; ky++) {
            final (y0, y1) = _valid(ky, 2, size, outSize);
            for (var kx = 0; kx < 3; kx++) {
              final (x0, x1) = _valid(kx, 2, size, outSize);
              final w =
                  weights[(((o * inputs + c) * 3 + kt) * 3 + ky) * 3 + kx];
              for (var t = t0; t <= t1; t++) {
                final inFrame =
                    (c * frames + t * timeStride + kt - 1) * inPlane;
                final outFrame = (o * outFrames + t) * outPlane;
                for (var y = y0; y <= y1; y++) {
                  final inRow = inFrame + (y * 2 + ky - 1) * size + kx - 1;
                  final outRow = outFrame + y * outSize;
                  for (var x = x0; x <= x1; x++) {
                    out[outRow + x] += w * data[inRow + x * 2];
                  }
                }
              }
            }
          }
        }
      }
    }
    for (var i = 0; i < out.length; i++) {
      if (out[i] < 0) out[i] = 0;
    }
    return out;
  }

  /// The first and the last output position whose input, at kernel offset
  /// [k] with [stride], lies within the [length] input positions.
  static (int, int) _valid(int k, int stride, int length, int outputs) =>
      (k == 0 ? 1 : 0, math.min(outputs - 1, (length - k) ~/ stride));
}

/// The value of the IEEE 754 half float [bits].
double _halfToDouble(int bits) {
  final sign = bits & 0x8000 == 0 ? 1.0 : -1.0;
  final exponent = (bits >> 10) & 0x1f;
  final mantissa = bits & 0x3ff;
  if (exponent == 0) return sign * mantissa * math.pow(2, -24);
  return sign * (1 + mantissa / 1024) * math.pow(2, exponent - 15);
}
