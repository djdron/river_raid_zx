; ------------------------------------------------------------------------------------------
; POKEY's noise (AUDC bits 7-4 1000: the 17-bit counter, a new bit every pulse, 1-4 kHz: a
; rumble) on the AY by snd_mode (S: the next one): 0 none (the tones only), 1 the noise
; through a low tone (both on in the mixer: the noise only while the tone is high), 2 as 1 but
; the explosions' (channel B's) by the envelope's one decay, 3 the noise alone. The AY's
; noise at its slowest (period 31: ~3.5 kHz). POKEY's 1 on A (the engine, a crash, out of
; fuel), 4 then 2 on B (the shell's burst, an explosion: 2's over 4's; 4's not while 2 is a
; tone there)
SND_MODES	equ 4

ay_noise:
	ld a,$FD			; S (when pressed): the next mode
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
	inc a
	cp SND_MODES
	jr c,2F
	xor a
2:	ld (snd_mode),a
1:	ld a,(snd_mode)
	or a
	jp z,ay_out
	ld e,a				; E: the mode
	ld a,(pokey_audc)		; POKEY's 1 on A
	ld c,a
	and $F0
	cp $80
	call z,.a
	ld a,(pokey_audc + 1)		; 2 on B, else 4 (not while 2 is a tone there)
	ld c,a
	and $F0
	cp $80
	jr z,.b2
	xor a
	ld (ay_bvol),a
	ld a,(ay_mask)
	and 2
	jp nz,ay_out
	ld a,(pokey_audc + 3)
	ld c,a
	and $F0
	cp $80
	jp nz,ay_out
	ld hl,120			; (the envelope's period, mode 2)
	ld a,(pokey_audf + 3)
	jr .b
.b2	ld hl,180
	ld a,(pokey_audf + 1)
.b	ld d,a				; D: AUDF
	ld a,c
	and $0F
	jp z,ay_out
	add a,low ay_vol
	ld c,a
	ld b,high ay_vol
	ld a,(bc)
	ld c,a				; C: the volume
	ld a,(AY_X1)			; the noise on, the tone off
	and $EF
	or $02
	ld (AY_X1),a
	ld a,e
	cp 3
	jr z,.bv
	cp 2
	jr z,.env
	ld a,(AY_X1)			; through a low tone
	and $FD
	ld (AY_X1),a
	ld l,d
	ld h,0
	inc hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld (AY_P2),hl
.bv	ld a,c
	ld (AY_V2),a
	jp ay_out
.env	ld a,(ay_bvol)			; louder than last frame (begun): the envelope's decay
	cp c
	ld a,c
	ld (ay_bvol),a
	ld a,$10			; (the volume by the envelope)
	ld (AY_V2),a
	jp nc,ay_out
	ld (AY_E),hl
	xor a				; (\___)
	ld (ay_shape),a
	jp ay_out
.a	ld a,c				; (C: AUDC, E: the mode)
	and $0F
	ret z
	add a,low ay_vol
	ld l,a
	ld h,high ay_vol
	ld a,(hl)
	ld (AY_V1),a
	ld hl,AY_X1			; the noise on (the tone: off, as AY_MIXERS left it)
	res 3,(hl)
	ld a,e
	cp 3
	ret z
	res 0,(hl)			; through a low tone: 16 (AUDF + 1)
	ld a,(pokey_audf)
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
