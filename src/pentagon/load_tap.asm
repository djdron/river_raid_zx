; The cartridge from the tape (the ZX Spectrum 128K's build, -DZX128: tools/mktap.py's .tap), at
; $A000: the next data block (flag $FF) 8192 bytes long, the ROM's LD-BYTES (the 48 BASIC's ROM
; in, as RANDOMIZE USR leaves it). A header before it (a CODE file's, as a tape tool adds it)
; or a block of another length (its parity wrong) is passed over: the next one tried, until the
; cartridge's. BREAK: back to BASIC (its report, nothing of ours run yet)
LD_BYTES	equ $0556

load_rom:
	ld ix,$A000
	ld de,$2000
	ld a,$FF
	scf
	call LD_BYTES
	jr nc,load_rom
	ret
