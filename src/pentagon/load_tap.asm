; The cartridge from the tape (the tape's build, -DTAPE: tools/mktap.py's .tap), at
; $A000: the next data block (flag $FF) 8192 bytes long, the ROM's LD-BYTES (the 48 BASIC's ROM
; in, as RANDOMIZE USR leaves it). A header before it (a CODE file's, as a tape tool adds it)
; or a block of another length (its parity wrong) is passed over: the next one tried, until the
; cartridge's. Meanwhile a message as the disk's (lr_msg: blue, no key waited for), the border
; blue between the loading's stripes (BORDCR); loaded, the border black at once (start: the
; screen black too). BREAK: back to BASIC (its report, nothing of ours run yet)
LD_BYTES	equ $0556
BORDCR		equ $5C48		; (BASIC's: the border's colour, bits 3-5; LD-BYTES's)
	define LR_NO_KEYS

load_rom:
	ld hl,lr_text
	call lr_msg
	ld a,1 << 3
	ld (BORDCR),a
1:	ld ix,$A000
	ld de,$2000
	ld a,$FF
	scf
	call LD_BYTES
	jr nc,1B
	xor a
	out ($FE),a
	ld (BORDCR),a
	ret

lr_text:	db 9,"Insert the cassette",0
	db 11,"with the cartridge",0
	db 13,"River_Raid.rom",0
	db $FF

; The message's lines at HL (lr_msg.asm): the ULA's screen shown, the border blue (its cyan
; and blue the Atari's)
lr_msg:	push hl
	ld a,1
	out ($FE),a
	include "lr_msg.asm"
