; (pokey_ring.asm's and the Next's sound_ay.asm's) POKEY's counter and tables made at the
; start; the includer sets POLY17 ($0000 or $C000) and the tables' places

; POKEY's 17-bit counter at the ticks (the Next's poly_make, sound_ay.asm), at POLY17: bit k is bit k
; mod 8 of byte k / 8; its recurrence q(k) = q(k - 9) ^ q(k - 11) ^ q(k - 12) ^ q(k - 17)
; makes 8 at a time from the 3 bytes before (B, C, D)
poly_make:
	ld bc,$CF << 8 | $37		; its first 24
	ld d,$33
	ld ix,POLY17
	ld (ix+0),b
	ld (ix+1),c
	ld (ix+2),d
	ld ix,POLY17 + 3
.byte	ld h,d				; q(k - 9), q(k - 11), q(k - 12): from C, D
	ld l,c
	add hl,hl
	ld a,h
	add hl,hl
	add hl,hl
	xor h
	add hl,hl
	xor h
	ld e,a
	ld a,b				; q(k - 17): from B, C
	rla
	ld a,c
	rla
	xor e
	ld (ix+0),a
	ld b,c
	ld c,d
	ld d,a
	inc ix
	ld a,ixh
	if POLY17 == $C000
	or a
	else
	cp high (POLY17 + $4000)
	endif
	jr nz,.byte
	ret

; The tables (as the Next's sound_init7): POKEY's 4-bit and 5-bit counters, the masks, the
; steps of a pulse, pk_g4's
tables_make:
	ld hl,snd_tables_init
	ld de,snd_tables
	ld bc,$88
	ldir
	ld hl,snd_mod15			; (AUDF + 1) mod 15 and mod 31 by AUDF
	ld bc,15 << 8 | 31
	ld de,1 << 8 | 1
.mod	ld (hl),d
	inc h
	ld (hl),e
	dec h
	inc d
	ld a,d
	cp b
	jr c,.m15
	ld d,0
.m15	inc e
	ld a,e
	cp c
	jr c,.m31
	ld e,0
.m31	inc l
	jr nz,.mod
	ld hl,g4_tab			; pk_g4's table: B the 5-bit counter, C the 4-bit
	ld bc,0
.g4	ld a,b
	ld (.p5 + 1),a
.p5	ld a,(snd_tables)
	or a
	ld a,$FF
	jr z,.g4s
	ld a,c
	add a,$40
	ld (.p4 + 1),a
.p4	ld a,(snd_tables + $40)
	or a
	jr z,.g4s
	ld a,1
.g4s	ld (hl),a
	push hl
	ld de,465
	add hl,de
	ld (hl),a
	pop hl
	inc hl
	inc b
	ld a,b
	cp 31
	jr c,.g45
	ld b,0
.g45	inc c
	ld a,c
	cp 15
	jr c,.g44
	ld c,0
.g44	ld de,-(g4_tab + 465)
	push hl
	add hl,de
	pop hl
	jr nc,.g4
	ret

snd_tables_init:
	include "poly.inc"
	db 1,2,4,8,16,32,64,128
