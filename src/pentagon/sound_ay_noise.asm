; ------------------------------------------------------------------------------------------
; POKEY's noise (AUDC bits 7-4 1000: the 17-bit counter, a new bit every pulse, 1-4 kHz: a
; rumble) on the AY, while snd_mode is on (S: off and on): the AY's noise (its slowest,
; period 31: ~3.5 kHz) through a low tone, 16 (AUDF + 1) (both on in the mixer: the noise only
; while the tone is high). POKEY's 1 on A (the engine, a crash, out of fuel); on B 2's (an
; explosion), else its 4-bit counter's (0100: the helicopter's missile, a buzz: the tone a
; 15-pulse period's, ~27 (AUDF + 1), the noise too), else 4's (the shell's burst; not while 2
; is a tone there)

ay_noise:
	ifndef TEST			; (the checks: the noise on, as the game starts)
	ld a,$FD			; S (when pressed): the noise off, on
	in a,($FE)
	cpl
	and 2
	ld b,a
	ld hl,snd_keys
	ld a,(hl)
	ld (hl),b
	cpl
	and b
	jr z,1F
	ld a,(snd_mode)
	xor 1
	ld (snd_mode),a
1:
	endif
	ld a,(snd_mode)
	or a
	jp z,ay_out
	ld a,(pokey_audc)		; POKEY's 1 on A
	ld c,a
	and $F0
	cp $80
	call z,.a
	ld a,(pokey_audc + 1)		; 2 on B: its noise
	ld c,a
	and $F0
	cp $80
	jr z,.b2
	cp $40				; (its 4-bit counter's: the missile)
	jr z,.m
	ld a,(ay_mask)			; else 4's (not while 2 is a tone there)
	and 2
	jp nz,ay_out
	ld a,(pokey_audc + 3)
	ld c,a
	and $F0
	cp $80
	jp nz,ay_out
	ld a,(pokey_audf + 3)
	jr .b
.b2	ld a,(pokey_audf + 1)
.b	ld e,a				; E: AUDF
	call .bvol
	ld l,e				; through a low tone: 16 (AUDF + 1)
	ld h,0
	inc hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld (AY_P2),hl
	jp ay_out
.m	ld a,(pokey_audf + 1)		; the missile: 27 (AUDF + 1)
	ld e,a
	call .bvol
	ld l,e
	ld h,0
	inc hl
	ld d,h
	ld e,l
	add hl,hl			; (2)
	ld b,h
	ld c,l
	add hl,hl
	add hl,hl
	add hl,hl			; (16)
	add hl,de
	ex de,hl			; (DE 17, HL 1)
	add hl,hl
	add hl,hl
	add hl,hl			; (8)
	add hl,de
	add hl,bc			; (27)
	ld (AY_P2),hl
	jp ay_out
; B's volume from AUDC (C), its noise and tone on; Z: none (out already)
.bvol	ld a,c
	and $0F
	jr z,.q
	add a,low ay_vol
	ld l,a
	ld h,high ay_vol
	ld a,(hl)
	ld (AY_V2),a
	ld a,(AY_X1)
	and $ED
	ld (AY_X1),a
	or 1				; (NZ)
	ret
.q	pop hl				; (not back: out)
	jp ay_out
.a	ld a,c				; (C: AUDC)
	and $0F
	ret z
	add a,low ay_vol
	ld l,a
	ld h,high ay_vol
	ld a,(hl)
	ld (AY_V1),a
	ld hl,AY_X1			; the noise and the tone on
	ld a,(hl)
	and $F6
	ld (hl),a
	ld a,(pokey_audf)		; through a low tone: 16 (AUDF + 1)
	ld l,a
	ld h,0
	inc hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld (AY_P1),hl
	ret
	assert high ay_vol == high (ay_vol + 15)
