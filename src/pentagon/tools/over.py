#!/usr/bin/env python3
# pncheck's PNOVER file by function: each picture later than 2 frames (its game frames, the
# picture's ticks), the first ones on their own, then all of them on average.
# Usage: tools/over.py over.txt [build/test.sym] [pictures] [rows]
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import symmap

path = sys.argv[1]
name = symmap.load(sys.argv[2] if len(sys.argv) > 2 else 'build/test.sym')
shown = int(sys.argv[3]) if len(sys.argv) > 3 else 5
rows = int(sys.argv[4]) if len(sys.argv) > 4 else 15

pictures = []
for line in open(path):
    w = line.split()
    if w[0] == 'picture':
        pictures.append((int(w[1]), int(w[2]), {}))
    else:
        by = pictures[-1][2]
        k = name(int(w[0], 16))
        by[k] = by.get(k, 0) + int(w[1])


def table(by, n=1):
    tot = sum(by.values()) / n
    print('  %-26s %8.0f' % ('(all)', tot))
    for k, v in sorted(by.items(), key=lambda x: -x[1])[:rows]:
        print('  %-26s %8.0f' % (k, v / n))


print('%d pictures later than 2 frames' % len(pictures))
for frame, k, by in pictures[:shown]:
    print('frame %d: %d frames' % (frame, k))
    table(by)
if pictures:
    all_by = {}
    for _, _, by in pictures:
        for k, v in by.items():
            all_by[k] = all_by.get(k, 0) + v
    print('all of them, on average:')
    table(all_by, len(pictures))
