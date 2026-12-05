; The sound with no General Sound (covox_init at the start, cv_on): POKEY's noises, explosions
; and the helicopter's missile as samples on the Covox (port $FB), its pure tones on the AYs
; (sound_ay.asm), as the Next plays them with its DAC. At 14 MHz or 7; at 3.5 (CAPS + 3) no
; samples, only the tones (the samples' INT alone would take ~60% of the frame).
;
; The line INT (every line: 320 a frame, 16 000 a second) puts the ring's next sample out
; (line_int); a DDA steps the ring 253 times in 256 (15 812 a second: POKEY's PAL rate is
; 15 834). snd_frame makes each frame's samples from POKEY's registers (pokey_ring.asm, as
; the General Sound's program does), SND_LEAD ahead of where the INT is, with the 17-bit
; counter's page at $0000 meanwhile. The ring is in page 6 ($F800, under the stack), the
; INT's code here: neither is ever mapped out.

SND_RING	equ $F800		; 1024 bytes (line_int wraps it with AND $FB)
	define DIV_TABLE		; (pk_channel: its quotients from a table)
DIV_PAGE	equ 48			; pk_channel's quotients (div_make): pages 48-52, by window 1
DIV_D0		equ 1008		; (the dividends DIV_D0 to DIV_D0 + 319: page (D - DIV_D0) / 64,
DIV_DN		equ 320			; row (D - DIV_D0) & 63, the period's byte; periods 6-255)
POLY_PAGE	equ 4			; POKEY's 17-bit counter (poly_make), at $0000 in
POLY17		equ $0000		; pokey_frame (the unpacker's page before)
SND_RP		equ line_int.p + 1	; where the INT is (its LD A's operand)
SND_LEAD	equ 640			; samples ahead of the INT: 2 frames (as the General Sound's:
					; made at the same moment, apply's end)
SND_CAP		equ 700			; samples a frame at most
	assert 4 * SND_CAP < 4096	; (pk_channel's division: 12 bits)
SND_SKIP	equ 480			; more than this a frame (a frame late): SND_FRAME made, the
SND_FRAME	equ 320			; last level before them (pokey_frame)
SND_DMA		equ 1			; the ring filled by the DMA (snd_dma_fill)
SND_WHILE	equ ay_frame		; meanwhile
DDA_STEP	equ 253			; the ring's steps in 256 INTs
CVX_PORT	equ $FB			; the Covox

CH_D		equ 0			; a channel's state: samples to its next pulse,
CH_F		equ 1			; the ticks past them (x 64),
CH_OUT		equ 2			; its output (0, 1),
CH_P31		equ 3			; where the 5-bit counter is, the 4-bit one,
CH_P15		equ 4
CH_Q		equ 5			; and the 17-bit one: its byte (2) and bit (a mask)
CH_QM		equ 7
CH_SIZE		equ 8

; The line INT: the next sample to the Covox (~140 ticks). The sample's address is the LD's
; operand: its low byte steps, the high one a time in 256 (wrapped to the ring by AND)
	assert SND_RING == $F800
line_int:
	push af
.p	ld a,(SND_RING)
	out (CVX_PORT),a
.f	ld a,0				; the DDA's fraction: its carry steps the address (none: this
	add a,DDA_STEP			; sample again; no jump, the carry almost always comes)
	ld (.f + 1),a
	ld a,(.p + 1)
	adc a,0
	ld (.p + 1),a
	jr c,.hi			; (past $FF: the next page)
	pop af
	ei
	ret
.hi	ld a,(.p + 2)			; the next page: $F8-$FB
	inc a
	and $FB
	ld (.p + 2),a
	pop af
	ei
	ret

; the frame's samples (snd_frame, on the Covox, right after apply: a frame's INT just come);
; at 3.5 MHz none (the line INT off), the AYs' tones still
cvx_frame:
	ld a,(cpu_spd)
	or a
	jr nz,.on
	ld a,(cv_live)
	or a
	jp z,ay_frame
	xor a
	ld (cv_live),a
	inc a				; the frame INT only
	ld bc,INTMASK
	out (c),a
	jp ay_frame
.on	ld a,(cv_live)			; back from 3.5 MHz: from the start again
	or a
	call z,cvx_start
	ld bc,PAGE0			; (the AYs' tones while the DMA clears the ring: SND_WHILE)
	ld a,POLY_PAGE
	out (c),a
	call pokey_frame
	ld bc,PAGE0
	ld a,ATARI_PAGE
	out (c),a
	ret


; The samples' line INT on, from a frame's INT on: the ring and the DDA from their start
; (restart, cvx_frame), so its samples stand to the frames the same way
cvx_start:
	ld hl,SND_RING
	ld (snd_w),hl
	ld (SND_RP),hl
	xor a
	ld (line_int.f + 1),a
	inc a
	ld (cv_live),a
	ld a,3
	ld bc,INTMASK
	out (c),a
	ret

; pk_channel's quotients D / P for the dividends DIV_D0 to DIV_D0 + 319 and the periods 6-255
; (DIV_PAGE: those a frame's channels divide by; 7 to 256 x 4 ticks to the frame's end), into
; window 1 page by page (WORK_PAGE back after): for each period its first quotient and rest
; by subtraction, then down the rows, the quotient one more every period's rows (B: the rows
; to it), a page's end by H's sign
div_make:
	ld e,6				; E: the period
.p	ld hl,DIV_D0			; C: DIV_D0 / P, B: P less the rest
	ld d,0
	ld c,d
.q	or a
	sbc hl,de
	jr c,.r
	inc c
	jr .q
.r	add hl,de
	ld a,e
	sub l
	ld b,a
	ld l,e				; HL: the period's byte in the first row
	ld d,DIV_PAGE			; D: the page
	call .pg
.row	ld (hl),c
	inc h
	jp m,.next
.nx	djnz .row
	ld b,e
	inc c
	jp .row
.next	inc d				; the page's end: the next, or the period done
	ld a,d
	cp DIV_PAGE + DIV_DN / 64
	jr nc,.pend
	call .pg
	jp .nx
.pend	inc e
	jr nz,.p
	ld a,WORK_PAGE
	ld d,a
.pg	push bc				; page D at window 1, H its first row
	ld bc,PAGE1
	out (c),d
	pop bc
	ld h,$40
	ret
	assert DIV_DN % 64 == 0

; At the start: the 17-bit counter (page 4 at $0000 meanwhile), the tables, the ring and the
; channels quiet
covox_init:
	ld bc,PAGE0
	ld a,POLY_PAGE
	out (c),a
	call poly_make
	call tables_make
	call div_make
	ld hl,SND_RING
	ld de,SND_RING + 1
	ld bc,1023
	ld (hl),0
	ldir
	ld hl,cv_vars
	ld de,cv_vars + 1
	ld bc,CV_VARS - 1
	ld (hl),0
	ldir
	ld hl,SND_RING
	ld (snd_w),hl
	ld (SND_RP),hl
	ld a,1
	ld (cv_on),a
	ret

; DE bytes of A from HL (even) on in the ring, by the DMA's fill (pokey_ring.asm's fill_ring):
; their words (DE odd: a byte more, ahead, made again before it is played; 256 words at most:
; SND_SKIP), in one burst, or two over the ring's end; still filling when it returns (the
; second burst after the first), HL past them
	assert SND_SKIP + 2 <= 512
snd_dma_fill:
	ld (cv_word),a
	ld (cv_word + 1),a
	inc de				; E: the words
	srl d
	rr e
	xor a				; BC: the words to the ring's end (1-512)
	sub l
	ld c,a
	ld a,high (SND_RING + $400)
	sbc a,h
	ld b,a
	srl b
	rr c
	ld a,c
	sub e
	ld a,b
	sbc a,0
	ld a,e
	jr nc,.go			; all before it
	sub c				; over it: those to it, then the rest from its start
	push af
	ld a,c
	call .go
	pop af
.go	ld e,a				; E words from HL: the source (cv_word), one burst
	call dma_wait
	ld bc,DMASADDRX
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (cv_word - $C000)
	out (c),a
	dec b
	ld a,low cv_word
	out (c),a
	ld bc,DMANUM
	xor a
	out (c),a
.dest	ld bc,DMADADDRX			; to HL (page 6 at $C000)
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,h
	sub $C0
	out (c),a
	dec b
	out (c),l
	ld bc,DMALEN
	ld a,e
	dec a
	out (c),a
	ld bc,DMACTRL			; the fill
	ld a,$04
	out (c),a
	ld d,0				; HL past them, in the ring
	add hl,de
	add hl,de
	ld a,h
	and $FB
	ld h,a
	ret				; (the DMA still filling: dma_wait before the ring is written)

	align 2
cv_word:	dw 0			; the fill's word (its value twice)
	assert cv_word >= $C000 && SND_RING >= $C000

	include "pokey_ring.asm"
