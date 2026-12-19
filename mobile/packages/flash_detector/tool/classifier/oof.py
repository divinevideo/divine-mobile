"""Out-of-fold verdicts of the two variants averaged, as the app averages them.

Usage: python oof.py cv_a cv_b   (the --out of train.py's fold runs of each variant)
"""
import glob, json, sys
import numpy as np
from data import labels, recording, app_flags

lab = labels()
runs = sys.argv[1:]
counts = {'real': [0, 0], 'fp': [0, 0]}
for path in sorted(glob.glob(f'{runs[0]}_fold*.json')):
    fold = path[len(runs[0]) + 5:-5]
    if fold == '-1': continue
    results = [json.load(open(f'{run}_fold{fold}.json')) for run in runs]
    for k in results[0]:
        _, needs, too_fast = recording(k)
        scores = np.mean([r[k]['scores'] for r in results], 0) if len(needs) else []
        counts[lab[k][0]][0] += app_flags(scores, needs, too_fast)
        counts[lab[k][0]][1] += 1
print(f"app flags real {counts['real'][0]}/{counts['real'][1]}  fp {counts['fp'][0]}/{counts['fp'][1]}")
