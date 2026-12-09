#!/usr/bin/env python3
# Two builds' PNCYC files (pncheck: each cycle's frames and work's ticks, the same game): the
# work's change, over all the cycles and over those the first took more than 2 frames for.
import sys
a = [l.split() for l in open(sys.argv[1])]
b = [l.split() for l in open(sys.argv[2])]
n = min(len(a), len(b))
d = [int(b[i][2]) - int(a[i][2]) for i in range(n)]
heavy = [i for i in range(n) if int(a[i][1]) > 2]
print('cycles %d: work %+.0f ticks a cycle' % (n, sum(d) / n))
if heavy: print('the first one\'s slow ones (%d): %+.0f a cycle' % (len(heavy), sum(d[i] for i in heavy) / len(heavy)))
print('slow cycles: %d -> %d' % (sum(1 for i in range(n) if int(a[i][1]) > 2), sum(1 for i in range(n) if int(b[i][1]) > 2)))
