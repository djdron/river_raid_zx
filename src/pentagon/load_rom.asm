; The cartridge from the TR-DOS disk the program came from, at $A000: the first file of the
; catalog whose name starts with "river" (in any case) and that is 8192 bytes long (any type:
; make trd-rom puts River_Raid.rom there as riverrai.C). Called from BASIC (RANDOMIZE USR):
; TR-DOS's way in, #3D13, with C the function (5: read B sectors from track D, sector E, to
; HL), IY and the system variables as BASIC keeps them. None there: the border red, stopped.

LR_CAT		equ ATARI		; the catalog (8 sectors) read where the Atari's RAM will be
TRDOS		equ $3D13

load_rom:
	ld hl,LR_CAT			; the catalog: track 0, sectors 0-7
	ld de,0
	ld bc,$0805
	call TRDOS
	ld hl,LR_CAT
	ld b,128
.entry	ld a,(hl)
	or a				; (0: the catalog's end)
	jr z,.none
	push bc
	push hl
	ld de,.name
	ld b,5
1:	ld a,(hl)
	or $20				; (lower case)
	ex de,hl
	cp (hl)
	ex de,hl
	jr nz,.next
	inc hl
	inc de
	djnz 1B
	pop hl
	push hl
	ld de,11			; 8192 bytes long
	add hl,de
	ld a,(hl)
	or a
	jr nz,.next
	inc hl
	ld a,(hl)
	cp $20
	jr nz,.next
	inc hl				; its sector and track
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	pop hl
	pop bc
	ld hl,$A000			; 32 sectors to $A000
	ld bc,$2005
	jp TRDOS
.next	pop hl
	pop bc
	ld de,16
	add hl,de
	djnz .entry
.none	di
	ld a,2
	out ($FE),a
	halt
.name	db "river"
