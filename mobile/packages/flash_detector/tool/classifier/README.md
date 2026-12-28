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
- the videos, by set (`fresh/F`, `new/N`, ...), downloadable by hash.

When labelling, judge the moment the detector flags, not a thumbnail of the
video: a fast stage strobe is easy to miss in small frames. A per-frame
luminance trace of the busiest part of the picture settles doubtful cases.

The set holds 311 videos that flash light and 469 that do not. The first 235
were labelled by hand. The other 545 are posts the detector flags without a
classifier: posts tagged as stop-motion, animation, art or effects, archived
posts tagged with strobes or negative images, and a random sample of recent
posts.
One labeller judged each from its asked seconds and luminance trace. A
second labeller decided each video the first marked unclear, called a
changing picture while the shipped networks scored it above 0.3, or called
flashing light while they scored it below 0.5.

The seconds the classifier learns from are the ones the app asks it about.
`record.dart` decodes each video into the box `FlashCheckService` decodes
into, runs `FlashDetector` with a classifier that records what it is shown
and dismisses it, and writes every second the detector asks about with the
score each needs. A confirmed ask ends the app's check and changes nothing
before it, so these recordings replay the app for any network: `train.py`
judges a video flagged when one of its first 12 asks scores above what it
needs, or a flicker too fast for the classifier flags it. Replaying the
shipped networks this way agrees with `FlashDetector` on every recorded
video. Only the scenes synthetic flashes and cuts are drawn on come from
ffmpeg's frames (`decode.py`).

Training on every second that crosses a threshold, not only the asked ones,
did not help: out of fold on the first 235 videos, variant `b` found 84 of 95
flashes and flagged 25 of 140 changing pictures, against 86 and 26 with the
asked seconds.

## Steps

```bash
python -m venv .venv && .venv/bin/pip install torch numpy
export FLASH_VIDEOS=/path/to/videos   # one folder per set of .mp4 files
export FLASH_CACHE=/path/to/cache     # decode.py writes here
export FLASH_RECORDINGS=/path/to/rec  # record.dart writes here
export FLASH_DATA=/path/to/labels     # all_labels.tsv

# The seconds the app asks about (needs ffmpeg).
find "$FLASH_VIDEOS" -name '*.mp4' | xargs dart run record.dart --out "$FLASH_RECORDINGS"
.venv/bin/python decode.py                       # scenes: 32x32 frames at 30 fps
for v in a b; do for f in 0 1 2 3 4; do         # out-of-fold check
  FLASH_VARIANT=$v .venv/bin/python train.py --fold $f --steps 4000 --out cv_$v &
done; done; wait
.venv/bin/python oof.py cv_a cv_b                # the app's verdicts, variants averaged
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
frames above a threshold, a run starting after half a second below them, and
each must score above 0.7. Within a run it asks about one frame again once
all the changes behind the crossing came after the last frame it asked
about, and that second must score above 0.9; at most 12 times a video.
`train.py` and `oof.py` replay this rule on the recorded seconds.

The limits were chosen on out-of-fold scores of every crossing of the 780
labelled videos, scored with a copy of `FlashDetector` that reports each
crossing. Each pair trades flashes found against changing pictures flagged:

| first asks need | re-judge needs | flashing light flagged | changing pictures flagged |
|---|---|---|---|
| 0.5 | 0.7 | 276 of 311 | 73 of 469 |
| 0.6 | 0.9 | 264 | 52 |
| 0.7 | 0.9 (shipped) | 257 | 45 |
| 0.8 | 0.95 | 244 | 37 |
| 0.7 | no re-judge | 231 | 25 |

On the videos the previous networks never saw (see below), 0.7 and 0.9 find
more flashes than they did with their limits of 0.5 and 0.7 and flag a third
fewer changing pictures. 0.8 and 0.95 would find as many flashes as before
(171 of 216) and flag 29 of 329 changing pictures.

## Results of the shipped networks

Out of fold, the two variants averaged as the app averages them, on videos
the detector flags without a classifier (311 that flash light, 469 that do
not, of which 437 cross a threshold with motion compensation):

| | flashing light flagged | changing pictures flagged |
|---|---|---|
| WCAG thresholds alone | 311 | 437 |
| with the classifier | 257 | 45 |

On the 545 videos added in December 2026, which the previous networks never
saw, those found 170 of 216 flashes and flagged 53 of 329 changing pictures;
these find 178 and flag 35. Of 2,181 random recent posts they flag 7 that do
not flash (the previous networks 12), of 1,346 archived stop-motion and
animation posts 10 (19), and of 2,835 recent posts tagged as stop-motion,
art or effects 15 (15), while finding as many of the flashes in them (34,
the previous networks 34).

Earlier tables in this file measured frames from a separate Python decode
and are not comparable: replaying the app exactly, the previous pipeline found
81 of 95 flashes and flagged 22 of the 111 changing pictures that cross a
threshold, out of fold on the first 235 videos.

Doubling the recorded false alarms in each training batch moved the networks
along the same trade-off rather than past it, like a higher limit.

## Cost

The classifier is plain Dart arithmetic, about 47 million multiply-adds per
network and second judged, four at a time in `Float32x4`s. The detector asks
only whether a second scores above the limit, so the second network is left out
once the first one scores too low for the average to get there: in 71 % of the
seconds the app asks about in the recorded videos.

In a release build on an Apple M5 Pro one judged second takes 12 ms on average,
against 146 ms before both of these changes, with the same verdict on all
1,231 recorded videos. The rest of the check, the thresholds and shrinking each
frame, takes about 0.1 s for a 6 s video there.

On a Galaxy S26 with battery saver on, one judged second takes 10 ms instead of
127 ms. The whole check of a 6 s video takes 0.09 to 0.29 s, against 0.22 to
1.9 s before.

The last measurements on slow phones are from before them: 0.87 s a judged
second on a moto g(9) play (Snapdragon 662) and 2.3 s on a Galaxy A10.
