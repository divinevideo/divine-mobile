"""Recorded seconds, the app's asking rule, and synthetic flashes for the flash/no-flash classifier."""
import json, os, numpy as np
CACHE = os.environ.get('FLASH_CACHE', 'cache')  # decode.py's 32x32 frames, one .npy per video
FLASH = os.environ.get('FLASH_DATA', 'data')  # all_labels.tsv
RECORDINGS = os.environ.get('FLASH_RECORDINGS', 'recordings')  # record.dart's output, one .json (and .npy) per video
# Variant "a" lets synthetic cuts return to an earlier picture and adds no
# frame inserts; "b" is the newer one. The shipped classifier averages one of each.
VARIANT = os.environ.get('FLASH_VARIANT', 'b')
T = 31  # frames per window: one second at 30 fps plus the frame before it

def srgb_to_lin(x):
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)

def luma_lin(x):  # x float [0,1] (..., 3)
    l = srgb_to_lin(x)
    return l[..., 0] * 0.2126 + l[..., 1] * 0.7152 + l[..., 2] * 0.0722

def load(k):
    return np.load(os.path.join(CACHE, k + '.npy'))

def index():
    return [l.split('\t') for l in open(os.path.join(CACHE, 'index.tsv')).read().split('\n') if l]

def labels():
    out = {}
    for l in open(os.path.join(FLASH, 'all_labels.tsv')):
        k, c, p, n = l.rstrip('\n').split('\t'); out[k] = (c, n)
    return out

def recorded():
    """The videos record.dart has recorded."""
    return sorted(f[:-5] for f in os.listdir(RECORDINGS) if f.endswith('.json'))

def recording(k):
    """What record.dart wrote for video k: the seconds the app's detector asks about, as uint8
    (asks, 31, 32, 32, 3) in the order it asks, the score each needs, and the time a flicker too
    fast for the classifier flags the video, or None."""
    d = json.load(open(os.path.join(RECORDINGS, k + '.json')))
    p = os.path.join(RECORDINGS, k + '.npy')
    w = np.load(p) if os.path.exists(p) else np.zeros((0, T, 32, 32, 3), np.uint8)
    return w, np.array([a['needs'] for a in d['asks']], np.float32), d['too_fast_at_us']

def app_flags(scores, needs, too_fast, max_asks=12):
    """Whether the app flags a video whose asks score `scores`: it asks them in order, up to
    `max_asks` (FlashDetector.maxClassifications), until one scores above what it needs; with
    none, only a flicker too fast for the classifier flags it."""
    s, n = np.asarray(scores)[:max_asks], np.asarray(needs)[:max_asks]
    return bool((s > n).any()) or too_fast is not None

def busy_scores(a):
    """Per window start: how many frame pairs change >10 % luminance over >25 % of the centre."""
    x = a.astype(np.float32) / 255
    y = luma_lin(x)[:, 4:28, 4:28]
    d = np.abs(np.diff(y, axis=0)) > 0.1
    frac = d.mean(axis=(1, 2)) > 0.25
    c = np.concatenate([[0], np.cumsum(frac)])
    starts = np.arange(0, len(a) - T + 1)
    return c[starts + T - 1] - c[starts]

COLOURS = np.array([[1, 1, 1], [1, 0, 0], [0, 0, 1], [1, 0, 1], [0, 1, 1], [1, 1, 0], [0, 1, 0], [1, .5, 0]], np.float32)

def pattern(rng):
    """On/off per frame with at least four on-off cycles in the second."""
    while True:
        kind = rng.random()
        if kind < 0.6:
            period = rng.uniform(2, 8.5)
            duty = rng.uniform(0.2, 0.8)
            phase = rng.uniform(0, period)
            m = (((np.arange(T) + phase) % period) < period * duty)
        else:  # irregular bursts
            m = np.zeros(T, bool); i = int(rng.integers(0, 4))
            while i < T:
                on = int(rng.integers(1, 4)); m[i:i + on] = True
                i += on + int(rng.integers(1, 6))
        if rng.random() < 0.15:  # flashes only in part of the second
            cut = int(rng.integers(0, 10)); m[:cut] = False
        flips = np.count_nonzero(m[1:] != m[:-1])
        if flips >= 7 and m.any() and not m.all():
            return m

def region(rng, h=32, w=32):
    r = rng.random()
    if r < 0.6:
        return np.ones((h, w, 1), np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    if r < 0.85:  # rectangle covering 30-80 %
        area = rng.uniform(0.3, 0.8)
        rh = int(np.clip(rng.uniform(0.4, 1.0) * h, 8, h)); rw = int(np.clip(area * h * w / rh, 8, w))
        y0 = int(rng.integers(0, h - rh + 1)); x0 = int(rng.integers(0, w - rw + 1))
        m = ((yy >= y0) & (yy < y0 + rh) & (xx >= x0) & (xx < x0 + rw)).astype(np.float32)
    else:  # soft light blob
        cy, cx = rng.uniform(4, 28, 2); s = rng.uniform(7, 16)
        m = np.exp(-((yy - cy) ** 2 + (xx - cx) ** 2) / (2 * s * s)).astype(np.float32)
        m = np.clip(m * 1.6, 0, 1)
    return m[..., None]

def add_flash(win, rng):
    """win float (T,32,32,3) in [0,1]; returns the window with a synthetic flash."""
    x = win.copy()
    m = pattern(rng).astype(np.float32)
    if VARIANT == 'b' and rng.random() < 0.2:  # an edit inserts whole frames: white, black or the negative
        ins = rng.choice(['white', 'black', 'negative'], p=[.45, .25, .3]); amp = rng.uniform(0.6, 1.0)
        for t in range(T):
            if m[t]:
                f = x[t]
                x[t] = (f + amp * (1 - f)) if ins == 'white' else (f * (1 - amp)) if ins == 'black' else (1 - f)
        return np.clip(x, 0, 1)
    if rng.random() < 0.5:  # cameras smear a flash over neighbouring frames
        k = np.array([rng.uniform(0, .5), 1, rng.uniform(0, .5)], np.float32)
        m = np.clip(np.convolve(m, k, mode='same'), 0, 1)
    reg = region(rng)
    kind = rng.choice(['bright', 'dark', 'invert', 'colour', 'darkscene', 'hue'], p=[.25, .2, .15, .2, .12, .08])
    if kind == 'darkscene':
        x = x * rng.uniform(0.05, 0.4)
    amp = {'bright': rng.uniform(0.3, 1.0), 'darkscene': rng.uniform(0.4, 1.0), 'dark': rng.uniform(0.35, 0.95),
           'colour': rng.uniform(0.35, 1.0)}.get(kind, 1.0)
    jitter = rng.uniform(0, 0.25)
    c = COLOURS[rng.integers(0, len(COLOURS))]
    additive = rng.random() < 0.5
    for t in range(T):
        s = m[t]
        if s <= 0:
            continue
        a = amp * s * (1 - jitter * rng.random())
        f = x[t]
        if kind in ('bright', 'darkscene'):
            g = f + a * (1 - f)
        elif kind == 'dark':
            g = f * (1 - a)
        elif kind == 'invert':
            g = f * (1 - s) + (1 - f) * s
        elif kind == 'colour':
            g = np.clip(f + a * c, 0, 1) if additive else np.clip(f * (1 - a) + a * c, 0, 1)
        else:
            h = f[..., ::-1] if c[0] > .5 else 1 - f[..., [1, 2, 0]]
            g = f * (1 - s) + h * s
        if rng.random() < 0.2:  # rolling shutter: the flash starts part-way down the frame
            ramp = np.clip((np.arange(32) - rng.uniform(0, 32)) / rng.uniform(2, 10), 0, 1)[:, None, None].astype(np.float32)
            g = f * (1 - ramp) + g * ramp
        x[t] = f * (1 - reg) + g * reg
    if rng.random() < 0.3:
        x = x + rng.normal(0, rng.uniform(0.005, 0.03), x.shape).astype(np.float32)
    return np.clip(x, 0, 1)

def to_input(win):
    """(T,32,32,3) float -> (6,T,32,32): colour plus change from the previous frame."""
    x = np.transpose(win, (3, 0, 1, 2)).astype(np.float32)
    d = np.concatenate([np.zeros_like(x[:, :1]), np.diff(x, axis=1)], axis=1)
    return np.concatenate([x, d], axis=0)

def _shift(f, dy, dx, zoom):
    """Translate and zoom one 32x32 frame with edge clamping (nearest)."""
    yy, xx = np.mgrid[0:32, 0:32].astype(np.float32)
    sy = np.clip(((yy - 16) / zoom + 16 + dy).round().astype(int), 0, 31)
    sx = np.clip(((xx - 16) / zoom + 16 + dx).round().astype(int), 0, 31)
    return f[sy, sx]

def fake_content_change(get_window, rng):
    """A window whose brightness changes come from content, not light: cuts, whips, shadows, exposure jumps."""
    kind = rng.choice(['cuts', 'whip', 'shadow', 'exposure'], p=[.35, .3, .2, .15])
    if kind == 'cuts':  # stop-motion or photo walk: in variant b every cut shows a new picture, never an earlier one again
        out = np.empty((T, 32, 32, 3), np.float32); t = 0
        if VARIANT == 'a':  # a few pictures in any order, returning ones included
            base = [get_window() for _ in range(int(rng.integers(2, 6)))]
            while t < T:
                n = int(rng.integers(1, 5)); w = base[rng.integers(len(base))]
                s = int(rng.integers(0, T)); out[t:t + n] = w[s:s + 1].repeat(min(n, T - t), 0)[: T - t]
                t += n
        elif rng.random() < 0.5:  # one scene that moves on between shots (stop-motion, time-lapse)
            w = get_window(); s = int(rng.integers(0, 4))
            while t < T:
                n = int(rng.integers(1, 5)); out[t:t + n] = w[min(s, T - 1)]; t += n; s += int(rng.integers(1, 4))
        else:  # a new place every few frames (photo walk, fast edit)
            while t < T:
                n = int(rng.integers(2, 6)); w = get_window(); out[t:t + n] = w[int(rng.integers(0, T))]; t += n
        x = out[:T]
    elif kind == 'whip':  # the camera swings, the picture slides and blurs
        w = get_window(); x = np.empty_like(w)
        path = np.cumsum(rng.normal(0, rng.uniform(1, 6), (T, 2)), axis=0)
        zoom = np.exp(np.cumsum(rng.normal(0, 0.03, T)))
        for t in range(T):
            f = _shift(w[t], path[t, 0], path[t, 1], zoom[t])
            if t and rng.random() < .6: f = (f + x[t - 1]) / 2
            x[t] = f
    elif kind == 'shadow':  # a hand's shadow slides over the scene and away again
        x = get_window().copy(); yy, xx = np.mgrid[0:32, 0:32]
        s = rng.uniform(6, 14); depth = rng.uniform(0.3, 0.7)
        pos = np.array([rng.uniform(-10, 42), rng.uniform(-10, 42)])
        for t in range(T):
            if rng.random() < 0.35: pos = np.array([rng.uniform(-10, 42), rng.uniform(-10, 42)])
            pos = pos + rng.normal(0, 3, 2)
            b = np.exp(-((yy - pos[0]) ** 2 + (xx - pos[1]) ** 2) / (2 * s * s))[..., None]
            x[t] = x[t] * (1 - depth * np.clip(b * 1.5, 0, 1))
    else:  # stop-motion with the camera's exposure jumping at irregular times
        x = fake_content_change(get_window, rng) if rng.random() < .5 else get_window().copy()
        g = 1.0
        for t in range(T):
            if rng.random() < 0.25: g = np.exp(rng.normal(0, 0.35))
            x[t] = x[t] * g
    return np.clip(x, 0, 1).astype(np.float32)

def make_toggle(get_window, rng):
    """Two pictures swapped back and forth: the edit flashes between them."""
    a, b = get_window(), get_window()
    m = pattern(rng); x = a.copy()
    fb = b[int(rng.integers(0, T))]
    for t in range(T):
        if m[t]: x[t] = fb
    return np.clip(x, 0, 1).astype(np.float32)
