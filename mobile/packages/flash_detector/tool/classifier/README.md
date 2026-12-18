# Flash classifier training

`TrainedFlashClassifier` decides, for the seconds crossing a WCAG 2.3.1
threshold that the detector asks about (see "When the detector asks" below),
whether the flashing is light (a strobe, lightning, an edit that inserts white
or negative frames) or a picture that changes (stop-motion, a photo walk, a
camera swinging past a window, a shadow on paper). These scripts train it and
write its weights into `lib/src/flash_classifier_weights.dart`.

## The network

`model.py`: four 3D convolutions with 3 × 3 × 3 kernels over 31 frames of
32 × 32 pixels (one second at 30 fps and the frame before it), six input
channels (red, green, blue and each one's change from the previous frame), then
the mean and the maximum of each last channel and a linear output: 61,513
weights. The app averages two such networks, one per training variant (see
below), stored as half floats.

## Data

The labelled set is not in this repository: it lists posts by their media
hashes. Ask the package owner for it. It holds:

- `all_labels.tsv`: `id12<TAB>real|fp|unclear<TAB>set/file.mp4<TAB>note`, one
  line per video the detector flags without a classifier. `real` means the
  video flashes light, `fp` that only the picture changes, `unclear` is left
  out of training.
- `*.epi`: `EPI <id12> <t1> <t2> ...`, the times at which the detector without
  a classifier crosses a threshold, for every labelled video and for a pool of
  unlabelled ones. Unlabelled videos with crossings serve as negatives.
- `all_labels_m10.txt`: the first crossing of each labelled video.

When labelling, judge the moment the detector flags, not a thumbnail of the
video: a fast stage strobe is easy to miss in small frames. A per-frame
luminance trace of the busiest part of the picture settles doubtful cases.

Two differences between training and the app are known. Training windows
are cut from frames resampled by ffmpeg, the app squeezes its own 128-wide
frames; judging the same frames, the two reach the same decision on 231 of
235 labelled videos. And a window that starts before the first frame wraps
to the end of the video in training, while the app, which does not know the
end yet, repeats the first frame.

## Steps

```bash
python -m venv .venv && .venv/bin/pip install torch numpy
export FLASH_VIDEOS=/path/to/videos   # one folder per set of .mp4 files
export FLASH_CACHE=/path/to/cache     # decode.py writes here
export FLASH_DATA=/path/to/labels     # all_labels.tsv, *.epi, all_labels_m10.txt

.venv/bin/python decode.py                       # 32x32 frames at 30 fps
for f in 0 1 2 3 4; do                           # out-of-fold check
  FLASH_VARIANT=b .venv/bin/python train.py --fold $f --steps 4000 --out cv &
done; wait
FLASH_VARIANT=a .venv/bin/python train.py --fold -1 --steps 4000 --out final_a
FLASH_VARIANT=b .venv/bin/python train.py --fold -1 --steps 4000 --out final_b
.venv/bin/python export.py ../../lib/src/flash_classifier_weights.dart \
  final_a_fold-1.pt final_b_fold-1.pt
```

`export.py` prints the scores of three synthetic test seconds; copy them into
`test/src/flash_classifier_test.dart`, which checks that the Dart network gives
the same. Raise `ClipFlashCheck.currentVersion` in the app when the weights
change, so drafts are measured again.

Variant `a` lets synthetic cuts return to an earlier picture and adds no frame
inserts; variant `b` keeps every synthetic cut new, inserts white, black and
negative frames, and adds pictures swapped back and forth as flashes.

## When the detector asks

`FlashDetector` asks the classifier about the first two frames of each run of
frames above a threshold, a run starting after half a second below them.
Within a run it asks about one frame again once all the changes behind the
crossing came after the last frame it asked about, and that second must
score above 0.7; at most 12 times a video. The rule was chosen by simulating
it on out-of-fold scores of every crossing in the labelled set: asking again
at 0.5 flagged 19 changing pictures instead of 12 without finding a flash
more, at 0.7 it flags 10. `train.py` reports a quick check over the first
eight crossings instead.

## Results of the shipped networks

Out of fold, on videos the detector flags without a classifier (95 that flash
light, 140 that do not, of which 111 cross a threshold with motion
compensation):

| | flashing light flagged | changing pictures flagged |
|---|---|---|
| WCAG thresholds alone | 95 | 139 |
| with the classifier | 84 | 10 |

On 587 stop-motion posts, 8 are still flagged; on 310 random posts, 1
(measured with the first eight frames asked).
