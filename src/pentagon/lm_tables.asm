; (render.asm's line builder's tables; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
	align 64
cr_masks:				; cr_body's: a word's dots before b (E; D at + 32)
	assert low cr_masks == 0		; (cr_body's: L the dot itself, + 32 by SET 5: from a
					; page's start, not just in one)
	db $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF
	ds 15
	db $00, $00, $00, $00, $00, $00, $00, $00, $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF
; The shores' pieces (cq_body): for the patterns (drot's 0 and 2, 1, 3), the bank on
; the left then on the right, the edge's first dot o in its word: its word's code (o 0-10;
; LD DE,nn and PUSH DE), or its next word's then its word's (o 11-15)
	align 256
cq_pieces:
	lua allpass ; luamc-ok
	local sets = {{0xFF, 0xAA, 0x00}, {0xDD, 0x55, 0x00}, {0x77, 0x55, 0x00}}
	local function word(a, e, b, o, base)
		local lo, hi = 0, 0
		for k = 0, 15 do
			local f = base + k
			local p = (f < o) and a or ((f < o + 6) and e or b)
			local bit = (p >> (7 - k % 8)) & 1
			if k < 8 then lo = lo | (bit << (7 - k)) else hi = hi | (bit << (15 - k)) end
		end
		return lo, hi
	end
	for s = 1, 3 do
		local bank, edge, water = sets[s][1], sets[s][2], sets[s][3]
		for side = 0, 1 do
			local a, b = bank, water
			if side == 1 then a, b = water, bank end
			for o = 0, 15 do
				local code
				if o <= 10 then
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo, hi, 0xD5, 0, 0, 0, 0}
				else
					local lo1, hi1 = word(a, edge, b, o, 16)
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo1, hi1, 0xD5, 0x11, lo, hi, 0xD5}
				end
				for _, v in ipairs(code) do sj.add_byte(v) end
			end
		end
	end
	endlua
