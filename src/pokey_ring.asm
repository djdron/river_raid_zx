; POKEY on a ring of samples, made a frame at a time, without the zxnDMA (the General Sound's
; program, src/tsconf/gs/gs_pokey.asm, and TS-Conf's Covox build, src/tsconf/sound_covox.asm):
; the Next's pokey_frame (src/next/sound_frame.asm) without its AY, the 17-bit counter made
; at the start (poly_make), the tables (tables_make). The includer sets SND_RING
; (1K-aligned), POLY17 (16K: $0000 or $C000), SND_RP (the INT's next sample: 2 bytes),
; SND_LEAD, SND_CAP, SND_SKIP (0: none skipped), SND_FRAME, SND_DMA (1: the ring filled by
; the includer's snd_dma_fill, not waited for: SND_WHILE meanwhile; the samples made an even
; number at a time), the CH_* fields and the variables.

	include "pokey_make.asm"	; (poly_make, tables_make, snd_tables_init)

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
	jp z,.none
	if SND_DMA			; an even number: snd_w even, for the DMA's words
	res 0,l
	ld a,h
	or l
	jp z,.none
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
	if SND_DMA			; the DMA clearing them: the includer's SND_WHILE meanwhile,
	call SND_WHILE			; then the channels into the ring once it is done
	call dma_wait
	endif
	ld ix,snd_ch			; the channels
	ld iy,pokey_audf
	ld b,4
.ch	push bc
	ld a,(iy+4)			; (a pure tone: the AYs')
	and $F0
	cp $A0
	jr z,.next
	cp $E0
	jr z,.next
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
	ld hl,(snd_w)			; the next frame's from past them
	ld de,(snd_n)
	add hl,de
	ld a,h
	and 3
	or high SND_RING
	ld h,a
	ld (snd_w),hl
	ret
	if SND_DMA			; no samples this frame: SND_WHILE all the same
.none	jp SND_WHILE
	else
.none	ret
	endif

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

	include "snd_sum.asm"
	include "sound_pulses.asm"
	include "sound_handlers.asm"
