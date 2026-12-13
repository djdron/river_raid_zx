# The build's symbols: an address pncheck's profiles give (+ $10000 n: bank n's $C000-) to the
# function it is in (tools/slow.py, tools/over.py)
import os
import re

# labels of data, not code (the lines' blocks, pp_rows, named apart)
DATA = {'o1', 'o2', 'o4', 'pl', 'pl_missile', 'pl_trim', 'sm_map1', 'sm_map2', 'sm_map4',
        'pn_wfont', 'pn_font', 'ln_ring', 'ln_ring_end', 'ln_lo', 'ln_hi', 'pp_rows', 'rl_dots',
        # the images assembled past the program's place (bank 4's), not where they run
        'b4_image', 'sd_image', 'p6_image', 'p6_end', 'b4_end'}


def load(sym_path):
    syms = {}
    for line in open(sym_path):
        m = re.match(r'([A-Za-z_][\w]*): EQU 0x([0-9A-F]+)', line)
        if m:
            syms[m.group(1)] = int(m.group(2), 16)
    ring_bank = syms.get('RING_BANK', -1)
    rows_at = syms['pp_rows']
    ring_from, ring_to = syms.get('ln_ring', 0), syms.get('ln_ring_end', 0)
    # the lines' factory's labels (in RING_BANK at $C000: render_fac.asm, render_late.asm,
    # colour_a.asm), apart from bank 0's at the same places
    fac = set()
    here = os.path.dirname(os.path.abspath(sym_path))
    for f in ('render_fac.asm', 'render_late.asm', 'colour_a.asm'):
        try:
            for line in open(os.path.join(here, '..', f)):
                m = re.match(r'([A-Za-z_]\w*):', line)
                if m:
                    fac.add(m.group(1))
        except OSError:
            pass
    fac_code = sorted((a, n) for n, a in syms.items() if n in fac)
    code = sorted((a, n) for n, a in syms.items()
                  if 0x4000 <= a < 0x10000 and not n.isupper() and n not in DATA and n not in fac
                  and not (ring_from <= a < ring_to))

    def look(lst, i):
        best = None
        for a, n in lst:
            if a > i:
                break
            best = n
        return best

    def name(i):
        if i >= 0x10000:
            b, a = i >> 16, i & 0xFFFF
            if b == ring_bank:
                return look(fac_code, a) or 'bank %d $%04X' % (b, a)
            return 'bank %d $%04X' % (b, a)
        if ring_from <= i < ring_to:
            return "(the lines' code)"
        if rows_at <= i < rows_at + 8 * 159:
            return '(pic_draw blocks)'
        if i < 0x4000:
            return '(ROM)'
        return look(code, i) or '$%04X' % i
    return name
