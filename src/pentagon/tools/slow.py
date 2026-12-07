#!/usr/bin/env python3
# pncheck's PNSLOW file by function: a picture's ticks on average (the pictures shown 2
# frames after the last, those later), from the build's symbols.
# Usage: tools/slow.py slow.txt [build/test.sym] [rows]
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

path = sys.argv[1]
sym_path = sys.argv[2] if len(sys.argv) > 2 else 'build/test.sym'
rows = int(sys.argv[3]) if len(sys.argv) > 3 else 40

import symmap
name = symmap.load(sym_path)


f = open(path)
n_ok, n_slow = map(int, f.readline().split()[1:])
by = {}
for line in f:
    a, ok, slow = line.split()
    k = name(int(a, 16))
    o, s = by.get(k, (0, 0))
    by[k] = (o + int(ok), s + int(slow))
print('pictures: %d in 2 frames, %d later' % (n_ok, n_slow))
tot_ok = sum(o for o, s in by.values()) / max(n_ok, 1)
tot_slow = sum(s for o, s in by.values()) / max(n_slow, 1)
print('%-28s %9s %9s %9s' % ('', 'in 2', 'later', 'more'))
print('%-28s %9.0f %9.0f %9.0f' % ('(all)', tot_ok, tot_slow, tot_slow - tot_ok))
for k, (o, s) in sorted(by.items(), key=lambda x: -x[1][1] / max(n_slow, 1))[:rows]:
    o /= max(n_ok, 1)
    s /= max(n_slow, 1)
    print('%-28s %9.0f %9.0f %9.0f' % (k, o, s, s - o))
