; (page 7, at $6000 only while it runs: the start)
	ifndef TEST
; River_Raid.rom (the cartridge image, 8192 bytes) from the program's folder into $A000,
; through esxDOS (page 7 at $6000 meanwhile: start); where long names are not seen, by its short name. Without it:
; a message in the middle of the ULA screen (lr_msg) until a key is pressed, then a soft
; reset (NR $02): back in NextZXOS's menu, where the card can be remounted (what it read of it
; is kept: a file put there meanwhile is not seen from here) and the .nex run again.
F_OPEN		equ $9A
F_CLOSE		equ $9B
F_READ		equ $9D
FA_READ		equ $01

load_rom:
	ld ix,rom_name
	call .open
	jr nc,.opened
	ld ix,rom_short_name
	call .open
	jr c,.fail
.opened
	ld (rom_handle),a
	ld ix,$A000
	ld bc,$2000
	rst $08
	db F_READ
	push af
	push bc
	ld a,(rom_handle)
	rst $08
	db F_CLOSE
	pop bc
	pop af
	jr c,.fail
	ld a,b				; all 8192 bytes
	cp $20
	jr nz,.fail
	ld a,c
	or a
	jr nz,.fail
	ld hl,($BFFA)			; the cartridge starts at $A000
	ld de,$A000
	or a
	sbc hl,de
	ret z
.fail	ld hl,lr_next
	call lr_msg
	nextreg $02,1			; (a soft reset)
.open	ld a,'*'
	ld b,FA_READ
	rst $08
	db F_OPEN
	ret

lr_next:	db 9,"Put the cartridge file",0
	db 11,"River_Raid.rom",0
	db 13,"into the folder with the .nex",0
	db 16,"Press any key to exit,",0
	db 17,"remount the SD card",0
	db 18,"and run the .nex again",0
	db $FF

; The lines at HL (each its row, then its text, 0; $FF the end) in the middle of the ULA
; screen (bank 5 at $4000: the loader's map), as the Atari's text screen shows it: its OS
; font (font.inc, here in page 7), light blue ($9A) on blue ($94), the border black; the ULA
; alone shown. Then until a key is pressed (all of them up first).
lr_msg:	push hl
	ld bc,$123B			; Layer 2 off, the ULA on, nothing over it
	xor a
	out (c),a
	nextreg $68,0
	nextreg $6B,0
	nextreg $15,0
	out ($FE),a			; the border black
	nextreg $43,0			; the ULA's first palette: ink 5, paper 1 (17) the Atari's
	nextreg $40,5			; colours (palette: page 4)
	ld a,(palette + $9A)
	nextreg $41,a
	nextreg $40,17
	ld a,(palette + $94)
	nextreg $41,a
	ld hl,$4000			; the screen: paper, its attributes ink 5 on paper 1
	ld de,$4001
	ld bc,$1800
	ld (hl),l
	ldir
	ld bc,$02FF
	ld (hl),$0D
	ldir
	pop hl
.line	ld a,(hl)			; its row (0-23), then its text, centred
	cp $FF
	jr z,.keys
	inc hl
	ld b,a
	push hl
	ld c,-1
.len	inc c
	ld a,(hl)
	inc hl
	or a
	jr nz,.len
	ld a,32
	sub c
	srl a
	ld c,a				; C: its column
	ld a,b				; DE: the row's first byte: $4000 + (row & $18) << 8 +
	and $18				; (row & 7) << 5 + the column
	or $40
	ld d,a
	ld a,b
	and 7
	rrca
	rrca
	rrca
	or c
	ld e,a
	pop hl
.char	ld a,(hl)
	inc hl
	or a
	jr z,.line
	push hl
	ld l,a				; the character's 8 bytes (ATASCII 32-127: font_e000,
	ld h,0				; font_e100, font_e300, 32 a page)
	add hl,hl
	add hl,hl
	add hl,hl
	ld bc,font_e000 - 32 * 8
	cp 64
	jr c,1F
	ld bc,font_e100 - 64 * 8
	cp 96
	jr c,1F
	ld bc,font_e300 - 96 * 8
1:	add hl,bc
	push de
	ld b,8
2:	ld a,(hl)
	ld (de),a
	inc hl
	inc d
	djnz 2B
	pop de
	inc e
	pop hl
	jr .char
.keys	xor a				; all up, then one down
	in a,($FE)
	cpl
	and $1F
	jr nz,.keys
1:	xor a
	in a,($FE)
	cpl
	and $1F
	jr z,1B
	ret

rom_name:	db "River_Raid.rom",0
rom_short_name:	db "RIVER_~1.ROM",0
	endif
