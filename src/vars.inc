; The river generator's state, at the addresses the original keeps it in the Atari's RAM.
; The Atari's RAM ($0000-$3FFF) is at ATARI of the Z80 ($0000 on the Next and TS-Conf: a port
; with ROM there defines ATARI_BASE, a multiple of 256, before this), so a memory dump from
; ATARI compares byte for byte with the original and with the C++ port (RiverGen::saveToRam;
; the checks take ATARI from the build's symbols). Names and meanings as in
; river_raid/port/src/river_gen.h.
	ifndef ATARI_BASE
	define ATARI_BASE 0
	endif
ATARI			equ ATARI_BASE
	assert ATARI % 256 == 0

SECTION_BANK_COLOUR	equ ATARI + $0B		; bank colour of the section ($D2/$D6)
; A variable a build keeps elsewhere than its Atari place: NAME_HOME its place there, NAME_SIZE
; its bytes (the checks: pncheck takes each NAME_HOME's, NAME back there before comparing)
SLOT_Y_HOME		equ $0C
SLOT_Y_SIZE		equ 11
	ifndef PNBUILD
SLOT_Y			equ ATARI + $0C		; 11 slots: vertical position, +1 per generated line
	else
SLOT_Y			equ ATARI + $0540	; (the Pentagon: by SLOT_KIND, display's IY + $40; its
	endif					; checks take them from here to $0C, $42)
BLOCK_FLAGS		equ ATARI + $23		; $80 run-up to a bridge, $10 new block, $04 bank shade
PREV_SECTION_WIDTH	equ ATARI + $2C
ISLAND_FLAGS		equ ATARI + $2D		; $80 island, $40 opening
BRIDGE_HIT		equ ATARI + $2E
LINE_IN_BLOCK		equ ATARI + $2F		; 0..31
ENTERING_LINES		equ ATARI + $32		; lines until the newest object is fully drawn in
SLOT_PARITY		equ ATARI + $33
ISLAND_TARGET		equ ATARI + $34
ISLAND_STEP		equ ATARI + $35
DECO_FLAGS		equ ATARI + $36		; 0 none; bit 7: on the left bank
ISLAND_OBJ_SIDE		equ ATARI + $37
TANK_KIND		equ ATARI + $38
TANK_X			equ ATARI + $39
TANK_Y			equ ATARI + $3A
SHELL_SPEED		equ ATARI + $3E
SHELL_SPEED_FRAC	equ ATARI + $3F
SHELL_Y			equ ATARI + $40
TANK_FIRES		equ ATARI + $41
SLOT_FLAGS_HOME		equ $42
SLOT_FLAGS_SIZE		equ 11
	ifndef PNBUILD
SLOT_FLAGS		equ ATARI + $42		; 11 slots: $80 bridge, $40 awake, $08 facing left
	else
SLOT_FLAGS		equ ATARI + $054B	; (the Pentagon: IY + $4B)
	endif
FIRST_SLOT		equ ATARI + $4D		; slots fill from 10 down
ENTERING_SLOT		equ ATARI + $4E		; 11 = none
FLASH_LINES		equ ATARI + $4F
SHELL_TIMER		equ ATARI + $50
SHOOTER_SLOT		equ ATARI + $51
BANK			equ ATARI + $52		; left bank: where the water starts
WATER_WIDTH		equ ATARI + $53
ISLAND_WIDTH		equ ATARI + $54
BLOCKS_LEFT		equ ATARI + $5A
SECTIONS_LEFT		equ ATARI + $5D
SECTION_WIDTH		equ ATARI + $5F
LEVEL			equ ATARI + $60
CHECKPOINT		equ ATARI + $66		; 4: LFSR A, B, C and bank at the last bridge
RND_A			equ ATARI + $AA		; 24-bit LFSR
RND_B			equ ATARI + $AB
RND_C			equ ATARI + $AC
PREV_CHECKPOINT		equ ATARI + $AD		; 4
PLACE_WIDTH		equ ATARI + $B3
DRAW_POS		equ ATARI + $B4		; bytes of the line drawn so far
BANK_MARGIN		equ ATARI + $B5
WIDE_OBJECT		equ ATARI + $B8
DECO_BITMAP		equ ATARI + $BA		; 2: ROM address of the next bitmap row
DECO_WIDTH		equ ATARI + $BC
DECO_OFFSET		equ ATARI + $BD
DECO_ROWS		equ ATARI + $BE
MISSILE_X		equ ATARI + $C1
MISSILE_Y		equ ATARI + $C2
BANK_DIR		equ ATARI + $C3		; +1, $FF or 0
BANK_MIN		equ ATARI + $C4
BANK_MAX		equ ATARI + $C5
DEPOT_LEVEL_LIMIT	equ ATARI + $CB		; $2E NTSC, $2F PAL
SLOT_KIND		equ ATARI + $0500	; 11 slots: current kind
SLOT_TYPE		equ ATARI + $050B	; 11 slots: type as placed
SLOT_X			equ ATARI + $0516	; 11 slots: horizontal position
SLOT_SIZE		equ ATARI + $0521	; 11 slots: sprite width (SIZEP3)
CORRIDOR		equ ATARI + $052D

NO_SLOT			equ 11
SLOTS			equ 11

; Tables in the cartridge image, which is paged in at $A000 as on the Atari
ROM_START_CHECKPOINT	equ $B494	; 4 starts x 4 bytes, interleaved (start + 4 * i)
ROM_START_LEVEL		equ $B4A4
ROM_ROAD_COLOURS	equ $B4E5	; bank colour per row next to a bridge
ROM_COLOURS		equ $B700	; object colours, one per row
ROM_EDGE_PIECES		equ $B800	; 2-byte pieces where water meets the bank
ROM_SHAPES		equ $B900	; object shapes, one byte per row
ROM_BRIDGE_BANK_STEP	equ $BA8F
ROM_RESET_VALUES	equ $BAE1	; what sub $B0F1 loads into $4D..
ROM_ENEMY_CHOICE	equ $BB1C
ROM_COLOURS_OFFSET	equ $BB30
ROM_SHAPE_OFFSET	equ $BB40
ROM_OBJECT_HEIGHT	equ $BB60
ROM_OBJECT_SIZE		equ $BBA2
ROM_DECO_WIDTH		equ $BBB2
ROM_DECO_OFFSET_ODD	equ $BBCC
ROM_DECO_OFFSET_WIDTH	equ $BBD4
ROM_DECO_ROWS		equ $BBEB
ROM_DECO_BITMAP		equ $BBF0
ROM_SHELL_SPEED		equ $B7F4
ROM_ENGINE_TONE		equ $B4AC	; the sound: AUDC by up/down,
ROM_SHELL_PITCH		equ $B4C0	; the shell's whistle,
ROM_SCORE_PITCH		equ $B4E1	; a bonus life
ROM_TANK_START_X	equ $BFE4

; The game's state (river_raid/port/src/game.h, GameState), at the original's addresses
FRAME_COUNT		equ ATARI + $18		; +1 per frame (VBI)
JOYSTICK		equ ATARI + $19
HIT			equ ATARI + $1A		; 9 collision results ($1A-$22), $FF = none
HIT_BULLET_BANK		equ ATARI + $1A
HIT_PLANE_BANK		equ ATARI + $1B
HIT_BULLET_OBJECT	equ ATARI + $1C
HIT_PLANE_OBJECT	equ ATARI + $1D
HIT_PLANE_SHELL		equ ATARI + $1E
HIT_SHELL_OBJECT	equ ATARI + $1F
HIT_TANK_AT_EDGE	equ ATARI + $20
HIT_MISSILE_PLANE	equ ATARI + $21
HIT_MISSILE_BANK	equ ATARI + $22
PAUSE_STATE		equ ATARI + $24
SELECT_DELAY		equ ATARI + $25
POWER_ON_DONE		equ ATARI + $28
ATTRACT_FLAGS		equ ATARI + $29		; bit 7: attract mode
ATTRACT_TIMER		equ ATARI + $2A
PLANE_ACCEL		equ ATARI + $2B
SCROLL_FRAC		equ ATARI + $30
BRIDGE_FLASH		equ ATARI + $31
SHELL_FRAME		equ ATARI + $3B
SHELL_X			equ ATARI + $3C
SHELL_X_FRAC		equ ATARI + $3D
BULLET_Y		equ ATARI + $56
PLANE_X			equ ATARI + $57
SPEED			equ ATARI + $59
FUEL			equ ATARI + $5B
FUEL_FRAC		equ ATARI + $5C
PLANE_FRAME		equ ATARI + $5E
LIVES			equ ATARI + $6A
OTHER_LIVES		equ ATARI + $75
PLANE_STATE		equ ATARI + $76		; $FF: no plane
PLAYER			equ ATARI + $77
IDLE_TIME		equ ATARI + $78
RESPAWNED		equ ATARI + $79
SOUND_EXPLOSION		equ ATARI + $7C
SOUND_MISSILE		equ ATARI + $7F
JOYSTICK_PREV		equ ATARI + $B9
MISSILE_STEP		equ ATARI + $C0
SCREEN_ON		equ ATARI + $C7
CRASH_PITCH		equ ATARI + $052C
GAME_NUMBER		equ ATARI + $09


; Screen memory: a ring of two 80-line blocks, the address of the top line at $3F04

ROM_NEXT_KIND		equ $BB24
ROM_NEXT_TANK_KIND	equ $BAAF
ROM_SHELL_COLOUR	equ $BAC5
ROM_SHELL_RISE		equ $B4AF
ROM_TANK_SHAPE		equ $B4D1	; pointers
ROM_SHELL_SHAPE		equ $BAB7
ROM_PLANE_SHAPE		equ $BACD

; More of the game's state (the game proper)
PLANE_X_FRAC		equ ATARI + $58
BRIDGES			equ ATARI + $61		; 2, BCD
SCORE			equ ATARI + $63		; 3, BCD, high byte first
OTHER			equ ATARI + $6B		; the other player's $60-$6A
OTHER_BRIDGES		equ ATARI + $6C
OTHER_SCORE		equ ATARI + $6E
EVENT_SOUND		equ ATARI + $7A
EVENT_SOUND_TIME	equ ATARI + $7B
SOUND_FIRE		equ ATARI + $7D
SOUND_BONUS		equ ATARI + $7E
HIGH_SCORE		equ ATARI + $80		; 16
HIGH_SCORE_CHECK	equ ATARI + $90		; 16
START_BEEP		equ ATARI + $C6
PANEL			equ ATARI + $1000	; 60 characters

; PLANE_STATE
FLYING			equ 0
WAITING			equ $2F
LIFE_LOST		equ $30
CRASHED			equ $FE
NO_PLANE		equ $FF

; PAUSE_STATE
PLAYING			equ 0
RESUMING		equ 1
PAUSED			equ 2
PAUSING			equ 3

; EVENT_SOUND
CRASH_SOUND		equ 1
OUT_OF_FUEL_SOUND	equ 2
TANK_FULL_SOUND		equ 3
REFUEL_SOUND		equ 4

; panel positions and digit characters
PANEL_SCORE		equ $02
PANEL_PLAYER1_MARK	equ $0B
PANEL_HIGH_SCORE	equ $0C		; or the other player's score
PANEL_PLAYER2_MARK	equ $12
PANEL_BRIDGES		equ $23
PANEL_GAME_NUMBER	equ $2A
PANEL_LIVES		equ $33
PANEL_OTHER_BRIDGES	equ $37
LIFE_SYMBOL		equ $9C
DIGITS_SCORE		equ $10
DIGITS_OTHER		equ $50
DIGITS_BRIDGES		equ $90
DIGITS_HIGH_SCORE	equ $D0

ROM_START_BRIDGES	equ $B4A8	; BCD
ROM_POINTS		equ $BB0B
ROM_PANEL_TEXT		equ $BB70
ROM_PLAYER_TWO_TEXT	equ $BB8F

; The scrolling line (VBI B44B-B47F)
	if ATARI == 0
TEXT_LO			equ $3FB3	; its text: $B800 + this (the display list's LMS)
	else
TEXT_LO			equ ATARI + $10FF	; (moved down, where start_attract clears and start_game
	endif				; does not: the rest of $2000-$3FFF is not used, so
					; a port with ATARI keeps only $0000-$1FFF; the checks take
					; it from the build's symbols)
FINE_SCROLL		equ ATARI + $26		; HSCROL, 7-0
LOGO_X			equ ATARI + $27		; the rainbow logo's position, 0: none

ROM_SCROLL_TEXT		equ $B800
ROM_LOGO_COLOURS	equ $B48D	; 7 rows, the bottom one first
ROM_LOGO_LETTERING	equ $BEEE
ROM_PANEL_SYMBOLS	equ $BF2E
ROM_PLAYER_LABELS	equ $BF9E
ROM_YEAR_DIGITS		equ $BFB6
