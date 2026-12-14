#!/usr/bin/env python3
# pncheck's PNOVER files with every picture (PNOVLO=1 PNOVHI=100000): a picture's ticks by
# function against its sprites by kind (least squares): what one more sprite of a kind costs a
# cycle (a picture, its 2 game frames), in all and in each function; the pictures with the
# plane only (the game going).
# Usage: tools/kinds.py [build/test.sym] over.txt...
import collections
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import symmap

args = sys.argv[1:]
sym = args.pop(0) if args and args[0].endswith('.sym') else 'build/test.sym'
name = symmap.load(sym)
cache = {}
# (pncheck's kinds: 0 explosions, 1 the jet, 2-5 helicopters, 6 the balloon, 7 the ship, 8 the
# bridge, 9 the fuel depot, 10 the plane, 11 the bullet, 12 the tank, 13 the missile, 14 the shell)
groups = [('explosion', [0]), ('jet', [1]), ('helicopter', [2, 3, 4, 5]), ('balloon', [6]),
          ('ship', [7]), ('bridge', [8]), ('fuel', [9]), ('bullet', [11]), ('tank', [12]),
          ('missile', [13]), ('shell', [14])]
counts, ticks = [], []
for path in args:
    cur = None
    for line in open(path):
        w = line.split()
        if w[0] == 'picture':
            cur = collections.Counter()
            ticks.append(cur)
            counts.append(list(map(int, w[3:19])))
        else:
            a = int(w[0], 16)
            if a not in cache:
                cache[a] = name(a)
            cur[cache[a]] += int(w[1])
            cur['(all)'] += int(w[1])
X = np.array(counts, float)
keep = X[:, 10] > 0
G = np.stack([X[keep][:, idx].sum(1) for g, idx in groups], 1)
A = np.hstack([np.ones((G.shape[0], 1)), G])
T = [t for t, k in zip(ticks, keep) if k]
print('pictures %d; sprites on average: %s' % (len(T), ', '.join('%s %.2f' % (g, G[:, i].mean()) for i, (g, _) in enumerate(groups))))
funcs = collections.Counter()
for t in T:
    funcs.update(t)
rows = []
for f, total in funcs.items():
    y = np.array([t.get(f, 0) for t in T], float)
    if f != '(all)' and y.mean() < 150:
        continue
    c = np.linalg.lstsq(A, y, rcond=None)[0]
    r2 = 1 - ((y - A @ c) ** 2).sum() / max(((y - y.mean()) ** 2).sum(), 1)
    rows.append((f != '(all)', -abs(c[1:]).sum(), f, c, r2))
rows.sort()
print('%-18s %6s %7s ' % ('', 'R2', 'base') + ' '.join('%10s' % g for g, _ in groups))
for _, _, f, c, r2 in rows[:30]:
    print('%-18s %6.2f %7.0f ' % (f[:18], r2, c[0]) + ' '.join('%10.0f' % v for v in c[1:]))
