"""The loader's speed test (mktrd.py's, mktap.py's): a CODE file at DETECT_AT that BASIC calls with
USR: HALT (the frame's start), then counts until the ROM's INT moves FRAMES (23672): BC its
count, 35 ticks a count (INC BC, LD A,(nn), CP E, JR Z). A frame's 69888-71680 ticks: ~2000 at
3.5 MHz, ~4000 at 7, ~8000 at 14; TURBO_COUNT or more: the turbo build. At $8000: not the
128K's slowed memory nor the Scorpion's turbo's slow $4000-$7FFF.
"""
DETECT_AT = 32768
TURBO_COUNT = 3000
DETECT = bytes([
    0xFB,                    # ei
    0x76,                    # halt
    0x3A, 0x78, 0x5C,        # ld a,(23672)
    0x5F,                    # ld e,a
    0x01, 0x00, 0x00,        # ld bc,0
    0x03,                    # 1: inc bc
    0x3A, 0x78, 0x5C,        # ld a,(23672)
    0xBB,                    # cp e
    0x28, 0xF9,              # jr z,1B
    0xC9,                    # ret
])
assert DETECT[15] == (256 - (16 - 9)) & 0xFF   # (jr z: back to inc bc)
