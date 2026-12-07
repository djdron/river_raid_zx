# The build's symbols: an address pncheck's profiles give (+ $10000 n: bank n's $C000-) to the
# function it is in (tools/slow.py, tools/over.py)
import re

# labels of data, not code (the lines' blocks, pp_rows, named apart)
DATA = {'o1', 'o2', 'o4', 'pl', 'pl_missile', 'pl_trim', 'sm_map1', 'sm_map2', 'sm_map4',
        'pn_wfont', 'pn_font', 'ln_ring', 'ln_ring_end', 'ln_lo', 'ln_hi', 'pp_rows', 'rl_dots'}


def load(sym_path):
    syms = {}
    for line in open(sym_path):
        m = re.match(r'([A-Za-z_][\w]*): EQU 0x([0-9A-F]+)', line)
        if m:
            syms[m.group(1)] = int(m.group(2), 16)
    ring_bank = syms.get('RING_BANK', -1)
    rows_at = syms['pp_rows']
    code = sorted((a, n) for n, a in syms.items()
                  if 0x4000 <= a < 0x10000 and not n.isupper() and n not in DATA)

    def name(i):
        if i >= 0x10000:
            b, a = i >> 16, i & 0xFFFF
            return "(the lines' code)" if b == ring_bank else 'bank %d $%04X' % (b, a)
        if rows_at <= i < rows_at + 8 * 159:
            return '(pic_draw blocks)'
        if i < 0x4000:
            return '(ROM)'
        best = None
        for a, n in code:
            if a > i:
                break
            best = n
        return best or '$%04X' % i
    return name
