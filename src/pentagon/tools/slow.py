#!/usr/bin/env python3
# pncheck's PNSLOW file by function: a picture's ticks on average (the pictures shown 2
# frames after the last, those later), from the build's symbols.
# Usage: tools/slow.py slow.txt [build/test.sym] [rows]
import re
import sys

path = sys.argv[1]
sym_path = sys.argv[2] if len(sys.argv) > 2 else 'build/test.sym'
rows = int(sys.argv[3]) if len(sys.argv) > 3 else 40

syms = {}
for line in open(sym_path):
    m = re.match(r'([A-Za-z_][\w]*): EQU 0x([0-9A-F]+)', line)
    if m:
        syms[m.group(1)] = int(m.group(2), 16)
ring, ring_end = syms['ln_ring'], syms['ln_ring_end']
rows_at = syms['pp_rows']
spr_at, spr_end = syms['spr_draw'], syms['spr_draw_end']
bank7 = ('pl_', 'shapes', 'ln_', 'pp_rows')   # (bank 7's pictures, the ring: not code labels)
code = sorted((a, n) for n, a in syms.items() if 0x4000 <= a < 0x10000 and not n.isupper() and not n.startswith(bank7))


def name(i):
    if i >= 0x10000:
        a = i - 0x10000
        if spr_at <= a < spr_end:
            return 'spr_draw'
        return 'bank 7 $%04X' % a
    if ring <= i < ring_end:
        return "(the lines' code)"
    if rows_at <= i < rows_at + 8 * 159:
        return '(pic_draw blocks)'
    if i < 0x4000:
        return '(ROM)'
    best = None
    for a, n in code:
        if a > i:
            break
        if i >= 0xC000 and spr_at <= a < spr_end:
            continue
        best = n
    return best or '$%04X' % i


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
