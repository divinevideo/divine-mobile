"""Trains the flash classifier. K-fold training with hard negatives: detector hazard windows from unlabelled videos and from my labelled false alarms."""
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
idx = dict(index()); lab = labels(); ft = flag_times()
def epi(fn):
    out = {}
    for l in open(os.path.join(FLASH, fn)):
        p = l.split()
        if len(p) > 2: out[p[1]] = [float(x) for x in p[2:]]
    return out
hz = {}
for fn in sorted(f for f in os.listdir(FLASH) if f.endswith('.epi')):
    hz.update(epi(fn))
pool_real = set()
if os.path.exists(os.path.join(FLASH, 'pool_labels.tsv')):
    for l in open(os.path.join(FLASH, 'pool_labels.tsv')):
        k, c = l.split()[:2]
        if c in ('real', 'unclear'): pool_real.add(k)
        if c == 'real': lab[k] = ('real', 'pool')
labelled = sorted(k for k, (c, n) in lab.items() if c in ('real', 'fp') and os.path.exists(os.path.join(CACHE, k + '.npy')))
fold_of = {}
for c in ('real', 'fp'):
    ks = sorted((k for k in labelled if lab[k][0] == c), key=lambda k: int(k, 16) * 2654435761 % 1000003)
    for i, k in enumerate(ks): fold_of[k] = i % args.folds
test = [k for k in labelled if fold_of[k] == args.fold] if args.fold >= 0 else []
# Sets whose unlabelled videos are no negatives: creator-labelled flashes, synthetic clips.
EXCLUDE_SETS = set(os.environ.get('FLASH_EXCLUDE_SETS', 'held/A,older,synth').split(','))
pool = [k for k, s in idx.items() if k not in lab and s not in EXCLUDE_SETS and k not in pool_real]
train_lab = [k for k in labelled if k not in test]
arrays = {k: load(k) for k in set(pool) | set(train_lab) | set(test)}
weights = {k: (busy_scores(arrays[k]) >= 4).astype(np.float64) * 8 + 1 for k in pool}
hard_neg = [(k, t) for k in pool + [k for k in train_lab if lab[k][0] == 'fp'] for t in hz.get(k, [])]
real_pos = [(k, t) for k in train_lab if lab[k][0] == 'real' for t in hz.get(k, [])]
print(f'fold {args.fold}: pool {len(pool)}, hard negative windows {len(hard_neg)} from {len({k for k, _ in hard_neg})} videos, '
      f'real positive windows {len(real_pos)} from {len({k for k, _ in real_pos})} videos, test {len(test)}', flush=True)
def aug(win):
    if rng.random() < 0.5: win = win[:, :, ::-1]
    if rng.random() < 0.3: win = np.clip(win * rng.uniform(0.7, 1.3), 0, 1)
    return win
def hard_window(k, t):
    return window_at(arrays[k], t + rng.integers(-3, 4) / 30).astype(np.float32) / 255
def rand_window():
    k = pool[rng.integers(len(pool))]; w = weights[k]
    s = rng.choice(len(w), p=w / w.sum())
    return arrays[k][s:s + T].astype(np.float32) / 255
def batch_old():
    xs, ys = [], []
    for _ in range(12):
        k, t = hard_neg[rng.integers(len(hard_neg))]; xs.append(hard_window(k, t)); ys.append(0)
    for _ in range(12):
        k, t = hard_neg[rng.integers(len(hard_neg))]; xs.append(add_flash(hard_window(k, t), rng)); ys.append(1)
    for _ in range(8):
        xs.append(rand_window()); ys.append(0)
    for _ in range(8):
        xs.append(add_flash(rand_window(), rng)); ys.append(1)
    for _ in range(8 if real_pos else 0):
        k, t = real_pos[rng.integers(len(real_pos))]; xs.append(hard_window(k, t)); ys.append(1)
    return torch.tensor(np.stack([to_input(aug(x)) for x in xs])), torch.tensor(ys, dtype=torch.float32)
def batch():
    xs, ys = [], []
    for _ in range(10):
        k, t = hard_neg[rng.integers(len(hard_neg))]; xs.append(hard_window(k, t)); ys.append(0)
    for _ in range(10):
        k, t = hard_neg[rng.integers(len(hard_neg))]; xs.append(add_flash(hard_window(k, t), rng)); ys.append(1)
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
        k, t = real_pos[rng.integers(len(real_pos))]; xs.append(hard_window(k, t)); ys.append(1)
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
# A quick check over the first eight crossings; the app asks differently,
# see "When the detector asks" in the README.
ema.eval(); res = {}
with torch.no_grad():
    for k in test:
        ts = hz.get(k, [])[:8] or ([ft[k]] if ft.get(k) is not None else [])
        if not ts: continue
        x = torch.tensor(np.stack([to_input(window_at(arrays[k], t).astype(np.float32) / 255) for t in ts]))
        res[k] = float(torch.sigmoid(ema(x.to(dev))).max())
json.dump(res, open(f'{args.out}_fold{args.fold}.json', 'w'))
torch.save(ema.state_dict(), f'{args.out}_fold{args.fold}.pt')
r = [v for k, v in res.items() if lab[k][0] == 'real']; f = [v for k, v in res.items() if lab[k][0] == 'fp']
print(f'fold {args.fold} done: real>.5 {sum(v > .5 for v in r)}/{len(r)}  fp>.5 {sum(v > .5 for v in f)}/{len(f)}', flush=True)
