# The build's symbols: an address pncheck's profiles give (+ $10000: bank 7's $C000-) to the
# function it is in (tools/slow.py, tools/over.py)
import re


def load(sym_path):
    syms = {}
    for line in open(sym_path):
        m = re.match(r'([A-Za-z_][\w]*): EQU 0x([0-9A-F]+)', line)
        if m:
            syms[m.group(1)] = int(m.group(2), 16)
    ring, ring_end = syms['ln_ring'], syms['ln_ring_end']
    rows_at = syms['pp_rows']
    spr_at, spr_end = syms['spr_draw'], syms['spr_draw_end']
    bank7 = ('pl_', 'shapes', 'ln_', 'pp_rows', 'pn_wfont', 'rl_dots')   # (not code labels)
    code = sorted((a, n) for n, a in syms.items()
                  if 0x4000 <= a < 0x10000 and not n.isupper() and not n.startswith(bank7))

    def name(i):
        if i >= 0x10000:
            a = i - 0x10000
            return 'spr_draw' if spr_at <= a < spr_end else 'bank 7 $%04X' % a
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
    return name
