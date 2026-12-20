; RIVERRAI.C (tools/mktrd.py), loaded at UNPACK_AT by RIVERRAI.B and started there: this
; unpacker (copied to UNPACKER first, in the Atari's RAM's place, free yet) and two streams
; packed (by lz_pack.lua, the Next's and TS-Conf's, while assembling): bank 0 ($C000-$FFFF,
; at $C000 from BASIC) first, then the program ($8000 to code_end, its end; the rest of the
; page unused until the ring and the cartridge's place), each into its place: the file from
; $2500 bytes before the program's end, the program's stream from past it (the bank's read
; before the program's output reaches it); then the program's start. The format:
; lz_pack.lua; a stream ends when the output reaches its end.

	includelua "lz_pack.lua"

	ifdef PN_48K
; The 48K's (-DBUILD_48K -DTAPE: tools/mktap.py's river_raid48.tap): loaded at UNPACK_AT (the
; Atari's RAM's place, past BASIC's CLEAR 24575) and started there: bank 0's stream unpacked
; (at $C000: no paging), the cartridge loaded (load_tap.asm's load_rom, bank 0's: at $A000-$BFFF;
; its 6502 code at $A000-$B48C not used: the program's over it), then the program's stream
; ($8000 to code_end: below $8000 in the file, its own output never reaching it); then the start
UNPACK_AT	equ ATARI

	lua pass3 ; luamc-ok
	PN_RANGES = {{0xC000, 0x10000}, {0x8000, _c("code_end")}}
	PN_OUT, PN_BYTES = {}, {}
	for i, r in ipairs(PN_RANGES) do
		PN_OUT[i] = lz_pack(r[1], r[2])
		for a = r[1], r[2] - 1 do PN_BYTES[a] = sj.get_byte(a) end
	end
	endlua

	org UNPACK_AT
unpack:
	ld hl,(packed)			; bank 0's
	ld de,$C000
	ld bc,0
	call lz_stream
	call load_rom			; the cartridge
	ld hl,packed + 2		; the program's
	ld de,$8000
	ld bc,code_end
	call lz_stream
	jp start
	include "lz_unpack.asm"
	assert code_end <= $B48D

packed:					; (the bank's stream's place, the program's stream, the bank's)
	lua pass3 ; luamc-ok
	local at = sj.current_address
	local prog, bank = PN_OUT[2], PN_OUT[1]
	sj.add_word(at + 2 + #prog)
	for k = 1, #prog do sj.add_byte(prog[k]) end
	for k = 1, #bank do sj.add_byte(bank[k]) end
	local n = 2 + #prog + #bank
	if at + 2 + #prog > 0x8000 then sj.error("river_raid48: the program's stream reaches $8000 (its own output)") end
	if at + n > 0xC000 then sj.error("river_raid48: the file reaches $C000 (bank 0's output)") end
	print(string.format("> packed (48K): $8000-$%04X into %d bytes, bank 0 into %d, the file $%04X-$%04X", _c("code_end"), #prog, #bank, _c("UNPACK_AT"), at + n))
	sj.parse_line(string.format('\tsavebin "build/pn_packed.bin",$%04X,%d', _c("UNPACK_AT"), at + n - _c("UNPACK_AT")))
	endlua
	else

UNPACK_AT	equ code_end - $2500	; (river_raid.asm: the program's end; the program's stream from past it: packed)
UNPACKER	equ ATARI

	lua pass3 ; luamc-ok
	-- the streams (and the bytes they are of) packed before this file is put over them
	PN_RANGES = {{0xC000, 0x10000}, {0x8000, _c("code_end")}, {_c("b4_image"), _c("b4_end")}}
	if sj.get_define("PN_SPR_PLAIN") ~= nil then PN_RANGES[#PN_RANGES + 1] = {_c("sp_image"), _c("sp_end")} end
	if sj.get_define("PN_RING_8000") ~= nil then
		PN_RANGES[#PN_RANGES + 1] = {_c("p3_image"), _c("p3_end")}
		PN_RANGES[#PN_RANGES + 1] = {_c("lm_image"), _c("lm_end")}
	end
	PN_OUT, PN_BYTES = {}, {}
	for i, r in ipairs(PN_RANGES) do
		PN_OUT[i] = lz_pack(r[1], r[2])
		for a = r[1], r[2] - 1 do PN_BYTES[a] = sj.get_byte(a) end
	end
	endlua

	org UNPACK_AT
unpack:
	ld hl,up_copy
	ld de,UNPACKER
	ld bc,up_copied - up_copy
	ldir
	jp UNPACKER
up_copy
	disp UNPACKER
	ld hl,packed
	ld de,$C000
	ld bc,0
	call lz_stream
	ld de,$8000
	ld bc,code_end
	call lz_stream
	push hl				; bank 4's (colour.asm), then bank 0 back
	ld a,B4_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	pop hl
	ld de,B4_AT
	ld bc,B4_AT + b4_end - b4_image
	call lz_stream
	ifdef PN_SPR_PLAIN
	push hl				; (PN_SPR_PLAIN) bank 7's: spr_draw (spr_plain.asm)
	ld a,SPR_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	pop hl
	ld de,SPR_DRAW_AT
	ld bc,SPR_DRAW_AT + sp_end - sp_image
	call lz_stream
	endif
	ifdef PN_RING_8000
	push hl				; (PN_RING_8000) bank 3's: the panel's code (panel_put.asm)
	ld a,PL_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	pop hl
	ld de,P3_AT
	ld bc,P3_AT + p3_end - p3_image
	call lz_stream
	push hl				; bank 4's line builder (lm_image)
	ld a,B4_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	pop hl
	ld de,LM_AT
	ld bc,LM_AT + lm_end - lm_image
	call lz_stream
	endif
	ld a,GAME_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	jp start
	include "lz_unpack.asm"
	ent
up_copied

packed:
	lua pass3 ; luamc-ok
	local at = sj.current_address
	local n = 0
	for i, r in ipairs(PN_RANGES) do
		if r[1] == 0x8000 and at + n < _c("code_end") then sj.error("RIVERRAI.C: the program's stream before its end") end
		local out = PN_OUT[i]
		-- (unpacked again here, as .stream does: the same bytes, or an error)
		local p, q, bits, nb = 1, r[1], 0, 0
		local function bit()
			if nb == 0 then bits = out[p] p = p + 1 nb = 8 end
			nb = nb - 1
			return (bits >> nb) & 1
		end
		local got = {}
		while q < r[2] do
			if bit() == 0 then
				got[q] = out[p] p = p + 1 q = q + 1
			else
				local z = 0
				while bit() == 0 do z = z + 1 end
				local len = 1
				for _ = 1, z do len = len * 2 + bit() end
				len = len + 1
				local o = out[p] p = p + 1
				if o >= 0x80 then o = ((o & 0x7F) << 8 | out[p]) + 128 p = p + 1 end
				for _ = 1, len do got[q] = got[q - o - 1] q = q + 1 end
			end
		end
		for a = r[1], r[2] - 1 do
			if got[a] ~= PN_BYTES[a] then sj.error(string.format("lz_pack: $%04X unpacks wrong", a)) break end
		end
		for k = 1, #out do sj.add_byte(out[k]) end
		n = n + #out
	end
	print(string.format("> packed: $8000-$%04X and $C000-$FFFF into %d bytes, RIVERRAI.C $%04X-$%04X", _c("code_end"), n, _c("UNPACK_AT"), at + n))
	if at + n > 0xC000 then sj.error("RIVERRAI.C reaches $C000 (bank 0's output)") end
	sj.parse_line(string.format('\tsavebin "build/pn_packed.bin",$%04X,%d', _c("UNPACK_AT"), at + n - _c("UNPACK_AT")))
	endlua
	endif
