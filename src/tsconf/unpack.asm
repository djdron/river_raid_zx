; The .spg's main block (page 4, which the SPG header maps at $C000 and starts in): this
; unpacker and $7C00-$FFFF of pages 5 (the font), 2 (the code; $A000-$BFFF the cartridge's
; place, zeros) and 6 packed (by lz_pack.lua, the Next's, while assembling). It maps page 4
; at $0000 too and goes on there, puts pages 5, 2, 6 in windows 1-3, unpacks into
; $7C00-$FFFF and jumps to `start` (which maps the windows as it needs). Page 3, the start's
; work, is a block of its own, not packed. The format: lz_pack.lua; ends when the output
; reaches $FFFF.

	includelua "lz_pack.lua"

	mmu 0,4
	org $0000
unpack:
	di				; (still at $C000: nothing but this jump depends on where)
	ld bc,MEMCONFIG			; window 0: RAM, page 4 (this one again)
	ld a,$0E
	out (c),a
	ld bc,PAGE0
	ld a,4
	out (c),a
	jp .go
.go	ld sp,$4000			; (the stack at page 4's end)
	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	inc b
	ld a,CODE_PAGE
	out (c),a
	inc b
	ld a,HIGH_PAGE
	out (c),a
	ld hl,packed
	ld de,$7C00
	ld bc,0
	call lz_stream
	jp start

	include "lz_unpack.asm"

packed:
	mmu 1,WORK_PAGE			; what is packed, where it is unpacked
	mmu 2,CODE_PAGE
	mmu 3,HIGH_PAGE
	savebin "build/spg_pages.bin",$7C00,$8400	; (for tscheck -spg, TSPAGES)
	lua pass3 ; luamc-ok
	local out = lz_pack(0x7C00, 0x10000)
	local at = sj.current_address
	for k = 1, #out do sj.add_byte(out[k]) end
	print(string.format("> packed: $7C00-$FFFF into %d bytes, $%04X-$%04X", #out, at, at + #out))
	if at + #out > 0x3F00 then sj.error("the packed pages reach the stack") end
	endlua
	savebin "build/spg_page4.bin",$0000,$4000	; (tools/mkspg.py: its zeros at the end dropped)
