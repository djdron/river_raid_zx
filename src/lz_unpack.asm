; The unpacker the three ports share (the streams lz_pack.lua packs while assembling: a flag
; bit each, a literal byte or a match, its length - 1 by Elias gamma, its offset - 1 in 1 or 2
; bytes)
; One stream packed by lz_pack.lua from HL into DE up to BC (past its last byte; 0: to
; $FFFF), HL past it (A, BC, IX spent; the end in its own code: in RAM)
lz_stream:	ld a,c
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
