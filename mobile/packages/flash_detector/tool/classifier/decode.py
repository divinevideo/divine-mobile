"""Decode every collected video to 32x32 RGB at 30 fps as uint8 npy (T,32,32,3), the scenes that synthetic
flashes and cuts are drawn on."""
import os, subprocess, sys, numpy as np
from concurrent.futures import ThreadPoolExecutor
FLASH = os.environ.get('FLASH_VIDEOS', 'videos')  # one folder per set of downloaded .mp4 files, such as new/N
OUT = os.environ.get('FLASH_CACHE', 'cache')
SETS = sorted(os.path.relpath(d, FLASH) for d, _, files in os.walk(FLASH) if any(f.endswith('.mp4') for f in files))
S = 32
os.makedirs(OUT, exist_ok=True)
def job(path):
    k = os.path.basename(path)[:12]
    out = os.path.join(OUT, k + '.npy')
    if os.path.exists(out): return k, 'cached'
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-vf', f'fps=30,scale={S}:{S}:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True)
    n = len(r.stdout) // (S * S * 3)
    if n < 31: return k, f'short {n}'
    a = np.frombuffer(r.stdout[: n * S * S * 3], np.uint8).reshape(n, S, S, 3)
    np.save(out, a)
    return k, n
paths = []
seen = set()
index = []
for s in SETS:
    d = os.path.join(FLASH, s)
    if not os.path.isdir(d): continue
    for f in sorted(os.listdir(d)):
        if not f.endswith('.mp4'): continue
        k = f[:12]
        if k in seen: continue
        seen.add(k); paths.append(os.path.join(d, f)); index.append((k, s))
with ThreadPoolExecutor(10) as ex:
    res = list(ex.map(job, paths))
bad = [r for r in res if isinstance(r[1], str) and r[1] != 'cached']
open(os.path.join(OUT, 'index.tsv'), 'w').write(''.join(f'{k}\t{s}\n' for k, s in index if os.path.exists(os.path.join(OUT, k + '.npy'))))
print(len(res), 'videos;', len(bad), 'skipped', bad[:5])
