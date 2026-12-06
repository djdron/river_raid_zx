; The cartridge from a TR-DOS disk, drive A's or else B's, at $A000: the file RIVERRAI.D (its
; name and type in any case) 8192 bytes long (make trd-rom puts River_Raid.rom there so).
; Called from BASIC (RANDOMIZE USR): TR-DOS's way in, #3D13, with C the function (1: drive
; A, $18: its disk, 5: read B sectors from track D, sector E, to HL), IY and the system
; variables as BASIC keeps them (bank 0 at $C000: font.inc); a disk error (an empty drive)
; comes back by BASIC's error report through ERR_SP (lr_drive). None: a message as the
; Next's and TS-Conf's (lr_msg), then the drives again.

LR_CAT		equ ATARI		; the catalog (8 sectors) read where the Atari's RAM will be
TRDOS		equ $3D13
ERR_SP		equ $5C3D		; (BASIC's: where an error report goes back to)
TR_HOOK		equ $5CC2		; (TR-DOS's: its way to BASIC's routines, a RET)

load_rom:
	xor a				; drive A, then B
	call lr_drive
	ret nc
	ld a,1
	call lr_drive
	ret nc
	ld hl,lr_text
	call lr_msg
	jp load_rom
; From drive A (0: A): the cartridge (NC), or none there or an error (C). A disk error (no
; disk, one not formatted) comes back here without TR-DOS's report: meanwhile its way to
; BASIC's routines (TR_HOOK: a RET it jumps to with the routine's address on the stack, BASIC's
; ROM in from there) is a JP to lr_hook, which lets through those a read uses (BREAK-KEY,
; TEST-ROOM, MAKE-ROOM, RECLAIM) and takes the first of a report's (CLS, PRINT-A, KEY-SCAN:
; "Disc Error ... Retry, Abort, Ignore?") as the error; BASIC's error report (an empty drive
; for TR-DOS 5.04T) comes back through ERR_SP. Both to lr_derr.
lr_drive:
	ld b,a
	ld hl,(ERR_SP)			; an error report: to lr_derr (BASIC's SET-STK returns there)
	push hl
	ld hl,lr_derr
	push hl
	ld (ERR_SP),sp
	ld (lr_sp),sp
	ld hl,(TR_HOOK + 1)		; (the 2 bytes after it TR-DOS's: kept)
	ld (lr_hsave),hl
	ld a,$C3			; JP lr_hook
	ld (TR_HOOK),a
	ld hl,lr_hook
	ld (TR_HOOK + 1),hl
	ld a,b
	call lr_find
	call lr_unhook
	pop hl
	pop hl
	ld (ERR_SP),hl
	ret
lr_derr:
	call lr_unhook
	pop hl				; (ERR_SP as it was)
	ld (ERR_SP),hl
	ld (iy + 0),$FF			; (ERR_NR: no error)
	ei
	scf
	ret
; TR_HOOK as it was (flags kept)
lr_unhook:
	ld hl,(lr_hsave)
	ld (TR_HOOK + 1),hl
	ld hl,TR_HOOK
	ld (hl),$C9
	ret
; TR-DOS's way to BASIC's routine at the stack's top: a report's (CLS, PRINT-A, KEY-SCAN): the
; error (the stack as lr_drive left it); else on to it
lr_hook:
	ex (sp),hl
	push af
	ld a,h
	or a
	jr nz,.on
	ld a,l
	cp $10				; PRINT-A
	jr z,.err
	ld a,h
.on	cp $02				; KEY-SCAN ($028E)
	jr nz,1F
	ld a,l
	cp $8E
	jr z,.err
	jr .go
1:	cp $0D				; CLS ($0D6B)
	jr nz,.go
	ld a,l
	cp $6B
	jr z,.err
.go	pop af
	ex (sp),hl
	ret
.err	ld sp,(lr_sp)			; (lr_derr's address: past it)
	inc sp
	inc sp
	jp lr_derr

lr_find:
	ld c,1				; the drive, its disk
	call TRDOS
	ld c,$18
	call TRDOS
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
	ld de,load_rom.name
	ld b,9				; its name and type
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
	call TRDOS
	or a
	ret
.next	pop hl
	pop bc
	ld de,16
	add hl,de
	djnz .entry
.none	scf
	ret
load_rom.name	db "riverraid"			; (RIVERRAI.D)

lr_text:	db 9,"Put the cartridge file",0
	db 11,"River_Raid.rom",0
	db 13,"onto disk A or B as RIVERRAI.D",0
	db 16,"Press any key to try again",0
	db $FF

; The lines at HL (each its row, then its text, 0; $FF the end) in the middle of screen A, as
; the Atari's text screen shows it: its OS font (font.inc), cyan on blue, the border blue too.
; Then until a key is pressed (all of them up first).
lr_msg:	push hl
	ld a,1
	out ($FE),a
	ld hl,$4000			; the screen: paper, its attributes cyan on blue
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
lr_sp:		dw 0			; lr_drive's stack
lr_hsave:	dw 0			; the 2 bytes after TR_HOOK
