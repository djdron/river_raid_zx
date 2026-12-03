; POKEY on a ring of samples, made a frame at a time, without the zxnDMA (the General Sound's
; program, src/tsconf/gs/gs_pokey.asm, and TS-Conf's Covox build, src/tsconf/sound_covox.asm):
; the Next's pokey_frame (src/next/sound_frame.asm) without its AY and time limit, the 17-bit
; counter made at the start (poly_make), the tables (tables_make). The includer sets
; SND_RING (1K-aligned), POLY17 (16K: $0000 or $C000), SND_RP (the INT's next sample: 2
; bytes), SND_LEAD, SND_CAP, SND_SKIP (0: none skipped), SND_FRAME, SND_HOLD, SND_HOLD_PAST,
; SND_DMA (1: the ring filled by the includer's snd_dma_fill, the samples made an even number
; at a time), SND_NOTONE (1: the pure tones left out, AUDC bits 7-4 1010 or 1110: the AY's), the CH_* fields and the variables.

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

; ------------------------------------------------------------------------------------------
; This frame's samples: from snd_w up to SND_LEAD past where the INT is, SND_CAP at most (the
; Next's pokey_frame). The ring gets each channel's changes first (+ or - its volume at the
; sample where its output turns on or off), then a running sum from the frame's first level
; makes them the levels.
pokey_frame:
	ld hl,(snd_frames)
	inc hl
	ld (snd_frames),hl
	ld de,(SND_RP)			; where the INT is
	ld (pk_dma),de
	ld hl,(snd_w)			; how far ahead the samples are
	or a
	sbc hl,de
	ld a,h
	and 3
	ld h,a
	push hl				; more than the lead ever is: the INT has passed them
	ld bc,SND_LEAD + 1
	sbc hl,bc
	pop hl
	jr c,.ahead
	ld hl,(snd_passed)
	inc hl
	ld (snd_passed),hl
	if SND_DMA
	res 0,e				; (even: SND_DMA)
	endif
	ld (snd_w),de			; from where the INT is
	ld hl,0
.ahead	ex de,hl			; DE: ahead
	ld hl,SND_LEAD			; the samples it wants
	or a
	sbc hl,de
	ret z
	if SND_DMA			; an even number: snd_w even, for the DMA's words
	res 0,l
	ld a,h
	or l
	ret z
	endif
	if SND_SKIP			; far more than a frame's (a frame late): a frame's at the
	ld de,SND_SKIP + 1		; end, the last level up to them (making them all would
	push hl				; take as long again: late again)
	sbc hl,de
	pop hl
	jr c,.n
	ld de,-SND_FRAME
	add hl,de
	ex de,hl			; DE: the ones skipped
	ld hl,(snd_w)
	dec hl
	ld a,h
	and 3
	or high SND_RING
	ld h,a
	ld a,(hl)			; the last level
	ld hl,(snd_w)
	call fill_ring			; (past them: HL)
	ld (snd_w),hl
	ld hl,SND_FRAME
	jr .n
	endif
	ld de,SND_CAP + 1
	push hl
	sbc hl,de
	pop hl
	jr c,.n
	ld hl,SND_CAP
.n	ld (snd_n),hl
	add hl,hl			; and its ticks
	add hl,hl
	ld (snd_ticks),hl
	xor a				; no changes yet (and one more sample: where the part of a
	ld (snd_level),a		; turn past the end goes; the next frame starts from the
	ld hl,(snd_w)			; channels' outputs, the turn whole)
	ld de,(snd_n)
	inc de
	call fill_ring
	ld ix,snd_ch			; the channels
	ld iy,pokey_audf
	ld b,4
.ch	push bc
	if SND_NOTONE
	ld a,(iy+4)			; (a pure tone: the AY's)
	and $F0
	cp $A0
	jr z,.next
	cp $E0
	jr z,.next
	endif
	ld a,(iy+4)			; AUDC
	and $0F
	jr z,.next			; volume 0: nothing to hear
	add a,a				; (x 2: half the level, pk_channel x 4)
	ld c,a
	bit 4,(iy+4)
	jr nz,.full			; volume only: the volume all the time
	ld a,(iy+0)
	cp 5
	jr nc,.pulses
	ld a,c				; 5 ticks or less: too high to sample, half the volume
	jr .level
.full	ld a,c
	add a,a
.level	ld hl,snd_level
	add a,(hl)
	ld (hl),a
	jr .next
.pulses	push iy
	call pk_channel
	pop iy
.next	ld de,CH_SIZE
	add ix,de
	inc iy
	pop bc
	djnz .ch
	ld a,(snd_level)		; the levels
	ld c,a
	ld hl,(snd_w)
	ld de,(snd_n)
	call snd_sum
	ld a,c				; the last level
	ld hl,(snd_w)
	ld de,(snd_n)
	add hl,de
	ld b,a
	ld a,h
	and 3
	or high SND_RING
	ld h,a
	ld (snd_w),hl
	push bc				; past them, up to SND_HOLD, the last level held: if the
	ld de,(pk_dma)			; INT gets there before the next frame's samples it plays
	or a				; that, not what the ring had a round ago
	sbc hl,de
	ld a,h
	and 3
	ld h,a
	ex de,hl
	ld hl,SND_HOLD_PAST		; far enough ahead: none (the next frame's come first)
	sbc hl,de
	pop bc
	ret c
	ld hl,1024 - 8
	or a
	sbc hl,de
	ret c
	ld de,SND_HOLD
	push hl
	sbc hl,de
	pop hl
	jr c,.hold
	ex de,hl
.hold	ld a,h
	or l
	ret z
	ex de,hl
	ld hl,(snd_w)
	ld a,b
	jp fill_ring

; DE bytes (1-1023) of A from HL on in the ring (HL past them); fill_ring: this, or the
; includer's by the DMA (SND_DMA: snd_dma_fill, the same with DE even or one byte more)
	if SND_DMA
fill_ring	equ snd_dma_fill
	else
fill_ring	equ snd_fill
	endif
snd_fill:
	ld c,a
.l	ld (hl),c
	inc l
	jr nz,.n
	inc h
	res 2,h
.n	dec de
	ld a,d
	or e
	jr nz,.l
	ret

; The running sum over DE samples (1-1023) from HL, from C: each page's stretch 8 a round,
; the first round the rest
snd_sum:
	ld a,l				; B: to the page's end, or the rest (0: 256)
	neg
	ld b,a
	ld a,d
	or a
	jr nz,.b
	ld a,b
	or a
	jr z,.rest
	ld a,e
	cp b
	jr nc,.b
.rest	ld b,e
.b	ld a,b				; DE -= B
	or a
	jr nz,.sub
	dec d
	jr .seg
.sub	ld a,e
	sub b
	ld e,a
	jr nc,.seg
	dec d
.seg	ld a,b				; into the 8 (3 bytes each)
	and 7
	neg
	and 7
	push bc
	ld b,a
	add a,a
	add a,b
	pop bc
	add a,low .add
	ld (.jp + 1),a
	ld a,high .add
	adc a,0
	ld (.jp + 2),a
	ld a,b				; (B + 7) / 8 rounds
	add a,7
	rra
	rrca
	rrca
	and $3F
	jr nz,.rounds
	ld a,32
.rounds	ld b,a
	ld a,c
.jp	jp .add
.add	rept 8
	add a,(hl)
	ld (hl),a
	inc l
	endr
	djnz .add
	ld c,a
	ld a,l				; past the page: the next one in the ring
	or a
	jr nz,.left
	inc h
	ld a,h
	and 3
	or high SND_RING
	ld h,a
.left	ld a,d
	or e
	jr nz,snd_sum
	ret

	include "sound_pulses.asm"
	include "sound_handlers.asm"
