# The build's symbols: an address pncheck's profiles give (+ $10000 n: bank n's $C000-) to the
# function it is in (tools/slow.py, tools/over.py)
import os
import re

# labels of data, not code (the lines' blocks, pp_rows, named apart)
DATA = {'o1', 'o2', 'o4', 'pl', 'pl_missile', 'pl_trim', 'sm_map1', 'sm_map2', 'sm_map4',
        'pn_wfont', 'pn_wofont', 'pn_font', 'ln_ring', 'ln_ring_end', 'ln_lo', 'ln_hi', 'pp_rows', 'rl_dots',
        # the images assembled past the program's place (bank 4's), not where they run
        'b4_image', 'ca_image', 'ca_end', 'sd_image', 'an_image', 'an_end', 'lt_image', 'lt_end',
        'b4_end'}


def load(sym_path):
    syms = {}
    for line in open(sym_path):
        m = re.match(r'([A-Za-z_][\w]*): EQU 0x([0-9A-F]+)', line)
        if m:
            syms[m.group(1)] = int(m.group(2), 16)
    ring_bank = syms.get('RING_BANK', -1)
    rows_at = syms['pp_rows']
    # the start's code under the late code (render_late.asm's, copied over it): its labels dropped
    late_from, late_to = syms.get('resident_end', 0), syms.get('lt_late_end', 0)
    late = set()
    try:
        here = os.path.dirname(os.path.abspath(sym_path))
        for line in open(os.path.join(here, '..', 'render_late.asm')):
            m = re.match(r'([A-Za-z_]\w*):?(\s|$)', line)
            if m:
                late.add(m.group(1))
    except OSError:
        pass
    # bank 4's code (colour.asm, at B4_AT: pncheck's bank 4 addresses), apart from bank 0's
    # there (bank 0's code past B4_AT: its tables first)
    b4 = set()
    try:
        for line in open(os.path.join(here, '..', 'colour.asm')):
            m = re.match(r'([A-Za-z_]\w*):?(\s|$)', line)
            if m:
                b4.add(m.group(1))
    except OSError:
        pass
    b4_at = syms.get('B4_AT', 0x10000)
    code = sorted((a, n) for n, a in syms.items()
                  if 0x4000 <= a < 0x10000 and not n.isupper() and n not in DATA
                  and not (late and late_from <= a < late_to and n not in late)
                  and not (n in b4 and a >= b4_at))
    code4 = sorted((a, n) for n, a in syms.items()
                   if n in b4 and b4_at <= a < 0x10000 and not n.isupper())

    def name(i):
        if i >= 0x10000:
            b, a = i >> 16, i & 0xFFFF
            if b == ring_bank:
                if rows_at <= a < rows_at + 8 * 160:
                    return '(pic_draw blocks)'
                return "(the lines' code)"
            if b == 4 and a >= b4_at:
                best = None
                for c, n in code4:
                    if c > a:
                        break
                    best = n
                if best:
                    return best
            return 'bank %d $%04X' % (b, a)
        if rows_at < 0xC000 and rows_at <= i < rows_at + 8 * 160:   # (pp_rows once in bank 5)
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
