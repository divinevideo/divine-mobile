"""Trains the flash classifier. K-fold training with hard negatives: the seconds the app's detector asks
about in unlabelled videos and in labelled false alarms, recorded by record.dart."""
import os, sys, json, time, argparse, copy, numpy as np, torch, torch.nn.functional as F
from data import *
from model import FlashNet
ap = argparse.ArgumentParser()
ap.add_argument('--fold', type=int, default=-1); ap.add_argument('--folds', type=int, default=5)
ap.add_argument('--steps', type=int, default=2500); ap.add_argument('--out', default='oof')
ap.add_argument('--seed', type=int, default=0)
args = ap.parse_args()
torch.manual_seed(args.seed); rng = np.random.default_rng(args.seed)
dev = 'mps' if torch.backends.mps.is_available() else 'cuda' if torch.cuda.is_available() else 'cpu'
idx = dict(index()); lab = labels()
rec = {k: recording(k) for k in recorded()}
labelled = sorted(k for k, (c, n) in lab.items() if c in ('real', 'fp') and k in rec)
fold_of = {}
for c in ('real', 'fp'):
    ks = sorted((k for k in labelled if lab[k][0] == c), key=lambda k: int(k, 16) * 2654435761 % 1000003)
    for i, k in enumerate(ks): fold_of[k] = i % args.folds
test = [k for k in labelled if fold_of[k] == args.fold] if args.fold >= 0 else []
# Sets whose unlabelled videos are no negatives: creator-labelled flashes, synthetic clips, effect-tagged posts.
EXCLUDE_SETS = set(os.environ.get('FLASH_EXCLUDE_SETS', 'held/A,older,synth,new/E').split(','))
# Random scenes for synthetic flashes and cuts come from decode.py's frames of unlabelled videos.
scenes = [k for k, s in idx.items() if k not in lab and s not in EXCLUDE_SETS]
pool = [k for k in rec if k not in lab and k in idx and idx[k] not in EXCLUDE_SETS]
train_lab = [k for k in labelled if k not in test]
arrays = {k: load(k) for k in scenes}
weights = {k: (busy_scores(arrays[k]) >= 4).astype(np.float64) * 8 + 1 for k in scenes}
hard_neg = [(k, i) for k in pool + [k for k in train_lab if lab[k][0] == 'fp'] for i in range(len(rec[k][0]))]
real_pos = [(k, i) for k in train_lab if lab[k][0] == 'real' for i in range(len(rec[k][0]))]
print(f'fold {args.fold}: scenes {len(scenes)}, hard negative seconds {len(hard_neg)} from {len({k for k, _ in hard_neg})} videos, '
      f'real positive seconds {len(real_pos)} from {len({k for k, _ in real_pos})} videos, test {len(test)}', flush=True)
def aug(win):
    if rng.random() < 0.5: win = win[:, :, ::-1]
    if rng.random() < 0.3: win = np.clip(win * rng.uniform(0.7, 1.3), 0, 1)
    return win
def hard_window(k, i):
    return rec[k][0][i].astype(np.float32) / 255
def rand_window():
    k = scenes[rng.integers(len(scenes))]; w = weights[k]
    s = rng.choice(len(w), p=w / w.sum())
    return arrays[k][s:s + T].astype(np.float32) / 255
def batch():
    xs, ys = [], []
    for _ in range(10):
        k, i = hard_neg[rng.integers(len(hard_neg))]; xs.append(hard_window(k, i)); ys.append(0)
    for _ in range(10):
        k, i = hard_neg[rng.integers(len(hard_neg))]; xs.append(add_flash(hard_window(k, i), rng)); ys.append(1)
    for _ in range(6):
        xs.append(rand_window()); ys.append(0)
    for _ in range(6):
        xs.append(add_flash(rand_window(), rng)); ys.append(1)
    for _ in range(8):
        xs.append(fake_content_change(rand_window, rng)); ys.append(0)
    for _ in range(8):
        xs.append(add_flash(fake_content_change(rand_window, rng), rng)); ys.append(1)
    for _ in range(4 if VARIANT == 'b' else 0):
        xs.append(make_toggle(rand_window, rng)); ys.append(1)
    for _ in range(8 if real_pos else 0):
        k, i = real_pos[rng.integers(len(real_pos))]; xs.append(hard_window(k, i)); ys.append(1)
    return torch.tensor(np.stack([to_input(aug(x)) for x in xs])), torch.tensor(ys, dtype=torch.float32)
m = FlashNet().to(dev); ema = copy.deepcopy(m)
opt = torch.optim.AdamW(m.parameters(), 1.5e-3, weight_decay=3e-4)
sched = torch.optim.lr_scheduler.OneCycleLR(opt, 1.5e-3, total_steps=args.steps)
t0 = time.time(); losses = []
for step in range(1, args.steps + 1):
    x, y = batch()
    loss = F.binary_cross_entropy_with_logits(m(x.to(dev)), y.to(dev))
    opt.zero_grad(); loss.backward(); opt.step(); sched.step(); losses.append(loss.item())
    with torch.no_grad():
        for pe, pm in zip(ema.parameters(), m.parameters()): pe.mul_(0.995).add_(pm, alpha=0.005)
    if step % 500 == 0: print(f'  step {step} loss {np.mean(losses[-500:]):.3f} {time.time()-t0:.0f}s', flush=True)
# Every recorded second of each test video is scored; whether the app flags the video replays its
# asking rule on them (see "When the detector asks" in the README).
ema.eval(); res = {}
with torch.no_grad():
    for k in test:
        w, needs, too_fast = rec[k]
        s = torch.sigmoid(ema(torch.tensor(np.stack([to_input(x.astype(np.float32) / 255) for x in w])).to(dev))).cpu().tolist() if len(w) else []
        res[k] = {'scores': s, 'flags': app_flags(s, needs, too_fast)}
json.dump(res, open(f'{args.out}_fold{args.fold}.json', 'w'))
torch.save(ema.state_dict(), f'{args.out}_fold{args.fold}.pt')
r = [v['flags'] for k, v in res.items() if lab[k][0] == 'real']; f = [v['flags'] for k, v in res.items() if lab[k][0] == 'fp']
print(f'fold {args.fold} done: app flags real {sum(r)}/{len(r)}  fp {sum(f)}/{len(f)}', flush=True)
