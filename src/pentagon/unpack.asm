; RIVERRAI.C (tools/mktrd.py), loaded at UNPACK_AT by RIVERRAI.B and started there: this
; unpacker and two streams packed (by lz_pack.lua, the Next's and TS-Conf's, while assembling):
; the program ($8000 to UNPACK_AT, its end; the rest of the page unused until the ring and the
; cartridge's place) and bank 0 ($C000-$FFFF, at $C000 from BASIC), each into its place,
; neither reaching this file; then the program's start. The format: lz_pack.lua; a stream ends
; when the output reaches its end.

	includelua "lz_pack.lua"

UNPACK_AT	equ code_end		; (river_raid.asm: the program's end)

	org UNPACK_AT
unpack:
	ld hl,packed
	ld de,$8000
	ld bc,UNPACK_AT
	call .stream
	ld de,$C000
	ld bc,0
	call .stream
	jp start
; one stream from HL into DE, up to BC
.stream	ld a,c
	ld (.endl + 1),a
	ld a,b
	ld (.end + 1),a
	ld b,$80			; B: the flag bits (a set bit past them)
.token	call .bit
	jr c,.match
	ld a,(hl)			; a literal
	inc hl
	ld (de),a
	inc de
	jr .next
.match	ld c,0				; its length - 1: Elias gamma into IX (C the zeros)
.zero	call .bit
	jr c,.one
	inc c
	jr .zero
.one	ld ix,1
.gbit	ld a,c
	or a
	jr z,.glen
	dec c
	add ix,ix
	call .bit
	jr nc,.gbit
	inc ix
	jr .gbit
.glen	inc ix				; IX: the length
	ld a,(hl)			; C, A: the offset - 1
	inc hl
	cp $80
	jr c,.off
	and $7F
	ld c,a
	ld a,(hl)
	inc hl
	add a,$80
	jr nc,.off
	inc c
.off	push hl
	ld l,a				; HL = DE - offset
	ld a,e
	sub l
	ld l,a
	ld a,d
	sbc a,c
	ld h,a
	dec hl
	push bc
	push ix
	pop bc
	ldir
	pop bc
	pop hl
.next	ld a,e
.endl	cp 0
	jr nz,.token
	ld a,d
.end	cp 0
	jr nz,.token
	ret

; Carry: the next bit (B: the bits left, a set bit past them)
.bit	sla b
	ret nz
	ld b,(hl)
	inc hl
	scf
	rl b
	ret

packed:
	lua pass3 ; luamc-ok
	local at = sj.current_address
	local n = 0
	for _, r in ipairs({{0x8000, _c("UNPACK_AT")}, {0xC000, 0x10000}}) do
		local out = lz_pack(r[1], r[2])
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
			if got[a] ~= sj.get_byte(a) then sj.error(string.format("lz_pack: $%04X unpacks wrong", a)) break end
		end
		for k = 1, #out do sj.add_byte(out[k]) end
		n = n + #out
	end
	print(string.format("> packed: $8000-$%04X and $C000-$FFFF into %d bytes, RIVERRAI.C $%04X-$%04X", _c("UNPACK_AT"), n, _c("UNPACK_AT"), at + n))
	if at + n > 0xC000 then sj.error("RIVERRAI.C reaches $C000 (bank 0's output)") end
	sj.parse_line(string.format('\tsavebin "build/pn_packed.bin",$%04X,%d', _c("UNPACK_AT"), at + n - _c("UNPACK_AT")))
	endlua
