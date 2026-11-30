; The .nex holds one 16K bank (9: pages 18, 19, mapped at $C000 by the NEX loader, the entry
; bank; not 7 or 8, NextZXOS's working memory, which load_rom's remount needs): this unpacker
; and pages 4, 5, 6, 7, 12, 13 packed (48K, packed by the Lua below while assembling). It unpacks them into slots 0-5 ($0000-$BFFF), puts the loader's map back (ROM,
; bank 5, pages 4 and 5) and jumps to `entry`; `start` maps pages 0 and 1 at $C000 as the
; loader would have. Pages 18 and 19 are Layer 2's afterwards.
;
; The format: lz_pack.lua (the Lua packer, included below). Ends when the output reaches $C000.

	includelua "lz_pack.lua"

	mmu 6 7,18
	org $C000
unpack:
	ld a,i				; (the interrupts as the loader left them: none while
	push af				; slot 0 is not the ROM)
	di
	nextreg $07,3			; (28 MHz: start sets it again)
	nextreg $50,4
	nextreg $51,5
	nextreg $52,6
	nextreg $53,7
	nextreg $54,12
	nextreg $55,13
	ld hl,packed
	ld de,0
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
.next	ld a,d
	cp $C0
	jr nz,.token
	nextreg $50,$FF			; the loader's map: the ROM, bank 5, pages 4, 5
	nextreg $51,$FF
	nextreg $52,10
	nextreg $53,11
	nextreg $54,4
	nextreg $55,5
	pop af
	jp po,entry
	ei
	jp entry

; Carry: the next bit (B: the bits left, a set bit past them)
.bit	sla b
	ret nz
	ld b,(hl)
	inc hl
	scf
	rl b
	ret

packed:
	mmu 0,4				; what is packed, where it is unpacked
	mmu 1,5
	mmu 2,6
	mmu 3,7
	mmu 4,12
	mmu 5,13
	savebin "build/nex_pages.bin",$0000,$C000	; (for nxcheck -nex)
	lua pass3 ; luamc-ok
	local out = lz_pack(0, 0xC000)
	local at = sj.current_address
	for k = 1, #out do sj.add_byte(out[k]) end
	print(string.format("> packed: 48K into %d bytes, $%04X-$%04X", #out, at, at + #out))
	if at + #out > 0xFF00 then sj.error("the packed pages reach the stack") end
	endlua
