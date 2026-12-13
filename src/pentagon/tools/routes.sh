#!/bin/sh
# The slow pictures over many routes: bridges 1-10 (8600 frames, the plane a ghost), the bot's
# seeds 1 to N (27), two at a time; per seed its game's pictures longer than two frames (their
# frame and ticks over), then their count, sum and worst. One route alone shows one route's
# slow pictures: measure a change's gain over all of them.
#   tools/routes.sh [N] [the rom]
cd "$(dirname "$0")/.."
N=${1:-27}; ROM=${2:-../../rom/River_Raid.rom}; T=${TMPDIR:-/tmp}/routes.$$
mkdir -p $T
s=1
while [ $s -le $N ]; do
	PNOVER=$T/$s.txt PNBRIDGE=1 PNGHOST=1 NXGAME=1 build/tools/pncheck $ROM build 8600 -bot $s > $T/$s.log 2>&1 &
	[ $((s % 2)) = 0 ] && wait
	s=$((s + 1))
done
wait
python3 - $T $N <<'P'
import sys
t, n = sys.argv[1], int(sys.argv[2])
count = total = worst = bad = 0
for s in range(1, n + 1):
    if "the lines' code: right" not in open('%s/%d.log' % (t, s)).read():
        bad += 1
    pics = []
    for line in open('%s/%d.txt' % (t, s)):
        w = line.split()
        if not w:
            continue
        if w[0] == 'picture':
            pics.append([int(w[1]), 0])
        else:
            pics[-1][1] += int(w[1])
    slow = [(f, k - 143360) for f, k in pics if f > 20]   # (the first ones: before the game)
    count += len(slow)
    total += sum(o for f, o in slow)
    worst = max([worst] + [o for f, o in slow])
    print('seed %2d: %s' % (s, ' '.join('%d(+%d)' % p for p in slow) or '-'))
print('slow pictures: %d, over by %d in all, the worst by %d; runs with errors: %d' % (count, total, worst, bad))
P
rm -rf $T
