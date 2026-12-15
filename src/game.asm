; The game frame by frame, part 1: river_raid/port/src/game.cpp (Game::startAttract,
; prepare, the objects' movement, vbi). The rest of the main loop is in play.asm.
; Addresses in comments refer to the original cartridge code.

; ------------------------------------------------------------------------------------------
; POKEY's RANDOM ($D20A): a 17-bit polynomial counter stepping every machine cycle
; (river_raid/port/src/pokey_random.h). The game logic reads it at A205, always at the same
; point of the frame (scanline 192, cycle 13); rnd_state is the counter there in this frame.
random_read:				; A = the value read: bits 16-9
	ifdef TEST
	ld a,(rnd_feed_on)		; (the checks against the original: the value it read)
	or a
	jr z,.model
	ld a,(rnd_feed_reads)
	inc a
	ld (rnd_feed_reads),a
	ld a,(rnd_feed)
	ret
.model
	endif
	ld a,(rnd_state + 1)
	ld b,a
	ld a,(rnd_state + 2)
	rra
	ld a,b
	rra
	ret

; The counter one frame (262 x 114 cycles) on: a linear map, the XOR of column j (random.inc)
; for each set bit j. Taken 4 bits at a time: rnd_tab has, for each nibble k of bits 0-15 and
; each value v, the XOR of the columns of v's bits (at 64 k + 4 v, 3 bytes; rnd_tables makes it
; for the standard); bit 16 its own column (rnd_col16).
random_step:
	ld h,high rnd_tab
	ld a,(rnd_state)		; bits 0-3
	ld b,a
	and $0F
	add a,a
	add a,a
	ld l,a
	ld e,(hl)
	inc l
	ld d,(hl)
	inc l
	ld c,(hl)
	ld a,b				; bits 4-7
	and $F0
	rrca
	rrca
	or $40
	ld l,a
	ld a,e
	xor (hl)
	ld e,a
	inc l
	ld a,d
	xor (hl)
	ld d,a
	inc l
	ld a,c
	xor (hl)
	ld c,a
	ld a,(rnd_state + 1)		; bits 8-11
	ld b,a
	and $0F
	add a,a
	add a,a
	or $80
	ld l,a
	ld a,e
	xor (hl)
	ld e,a
	inc l
	ld a,d
	xor (hl)
	ld d,a
	inc l
	ld a,c
	xor (hl)
	ld c,a
	ld a,b				; bits 12-15
	and $F0
	rrca
	rrca
	or $C0
	ld l,a
	ld a,e
	xor (hl)
	ld e,a
	inc l
	ld a,d
	xor (hl)
	ld d,a
	inc l
	ld a,c
	xor (hl)
	ld c,a
	ld a,(rnd_state + 2)		; bit 16
	rra
	jr nc,.done
	ld hl,rnd_col16
	ld a,e
	xor (hl)
	ld e,a
	inc hl
	ld a,d
	xor (hl)
	ld d,a
	inc hl
	ld a,c
	xor (hl)
	ld c,a
.done	ld (rnd_state),de
	ld a,c
	ld (rnd_state + 2),a
	ret

; rnd_tab and rnd_col16 from the standard's columns (rnd_cols; tv_setup)
rnd_tables:
	ld ix,(rnd_cols)
	ld hl,rnd_tab
	ld b,4				; the nibbles
.k	push bc
	ld c,0				; their values
.v	ld (hl),0
	inc l
	ld (hl),0
	inc l
	ld (hl),0
	dec l
	dec l
	push ix
	ld a,c
	ld b,4
.b	rrca
	jr nc,.nb
	push af
	ld a,(ix + 0)
	xor (hl)
	ld (hl),a
	inc l
	ld a,(ix + 1)
	xor (hl)
	ld (hl),a
	inc l
	ld a,(ix + 2)
	xor (hl)
	ld (hl),a
	dec l
	dec l
	pop af
.nb	inc ix
	inc ix
	inc ix
	djnz .b
	pop ix
	ld a,l
	add a,4
	ld l,a
	inc c
	ld a,c
	cp 16
	jr c,.v
	ld de,12			; the next 4 columns
	add ix,de
	pop bc
	djnz .k
	push ix				; column 16
	pop hl
	ld de,rnd_col16
	ld bc,3
	ldir
	ret

; ------------------------------------------------------------------------------------------
; Bank colour of the frame (sub $AFD0): the shade switches while a bridge is still being
; drawn in near the top.
bank_colour:
	ld a,(BLOCK_FLAGS)
	and $04
	xor $D6
	ld c,a
	ld a,(ENTERING_SLOT)
	cp NO_SLOT
	ld a,c
	ret nc
	push hl
	push de
	ld a,(ENTERING_SLOT)
	ld e,a
	ld d,0
	ld hl,SLOT_FLAGS
	add hl,de
	bit 7,(hl)
	jr z,.done
	ld hl,SLOT_Y
	add hl,de
	ld a,(hl)
	cp $5C
	jr nc,.done
	ld a,c
	xor $04
	ld c,a
.done	ld a,c
	pop de
	pop hl
	ret

; The Atari's RAM's variables cleared: $0000-$00FF and $0500-$05FF (the rest of $0000-$05FF
; unused; render.asm's line code there on the Pentagon). A 0, HL ATARI + $0600
clear_atari_vars:
	ld hl,ATARI
	call clear_page
	ld hl,ATARI + $0500
; Page HL cleared (A 0, HL the next page)
clear_page:
	xor a
1:	ld (hl),a
	inc l
	jr nz,1B
	inc h
	ret

; ------------------------------------------------------------------------------------------
; The state of the attract mode at the frame its river starts (Game::startAttract): game 1,
; no plane, the first river line.
start_attract:
	call clear_atari_vars		; the Atari's RAM cleared but what is unused here
	ld hl,PANEL			; ($0100-$04FF, $0A00-$0FFF) and the tables ($0600-$09FF,
	call clear_page			; $1100-$1FFF: hit_init's): the panel's page, TEXT_LO
	assert low PANEL == 0 && (ATARI == 0 || high TEXT_LO == high PANEL)
	if ATARI == 0			; (with ATARI only $0000-$1FFF: TEXT_LO moved down)
	ld hl,$2000
	ld de,$2001
	ld bc,$1FFF
	ld (hl),l
	ldir
	endif
	call spans_clear
	call start_game			; the river: game 1 reset
	ld a,$0F			; GameState()
	ld (JOYSTICK),a
	ld a,$20
	ld (colour_edge),a
	ld a,$84
	ld (colour_water),a
	ld hl,ROM_PANEL_TEXT		; A0F0: the panel
	ld de,PANEL
	ld bc,60
	ldir
	ld a,60				; (all of it into the tilemap: panel_frame)
	ld (pf_dirty_n),a
	call pb_forget			; (the numbers printed again)
	ld a,$80
	ld (ATTRACT_FLAGS),a
	call set_up_game
	ld a,1
	ld (BULLET_Y),a
	ld (RESPAWNED),a
	ld (POWER_ON_DONE),a
	ld (SCREEN_ON),a
	ld a,4
	ld (LIVES),a
	ld (OTHER_LIVES),a
	ld a,$81
	ld (ATTRACT_FLAGS),a
	ld a,$FF
	ld (ATTRACT_TIMER),a
	ld (PLANE_STATE),a
	ld (FUEL),a
	ld (FUEL_FRAC),a
	ld a,$80
	ld (SPEED),a
	ld a,$7C
	ld (PLANE_X),a
	call bank_colour
	ld (colour_bank),a
	ld a,$4B			; the scrolling line has been moving since frame 11 (9 on PAL)
	ld (TEXT_LO),a
	ld a,(tv_pal)
	or a
	ld b,38 - 11 + 1
	jr z,.steps
	ld b,25 - 9 + 1
.steps
.scroll	push bc
	or 1
	call scroller_step
	pop bc
	djnz .scroll
	jp push_line

; T: the border's colour A (TM_COLOUR, while tm_show is on; TS-Conf: A spent)
tm_colour:
	ifdef NEXTBUILD
	nextreg $4A,a
	else
	push bc
	ld bc,BORDER
	out (c),a
	pop bc
	endif
	ret

	ifdef TSBUILD
; T's colours into CRAM (the FM window): TM_APPLY.. (the Next's RRRGGGBB as 5 bits each)
tm_cram:
	ld hl,.c
	ld de,CRAM_SHADOW + 2 * TM_APPLY
	ld bc,.end - .c
	ldir
	ret
	assert NEEDLE_PAL == 11
tm_rgb	macro n				; RRRGGGBB to 0RRRRRGG GGGBBBBB
	dw ((n >> 5) * 31 / 7) << 10 | (((n >> 2) & 7) * 31 / 7) << 5 | (n & 3) * 31 / 3
	endm
.c	tm_rgb $F0			; TM_APPLY orange
	tm_rgb $92			; TM_PREPARE grey
	tm_rgb $E0			; TM_DISPLAY red
	tm_rgb $FC			; TM_SPRITES yellow
	tm_rgb $03			; TM_LOGIC blue
	tm_rgb $E7			; TM_RIVER magenta
	tm_rgb $FF			; TM_VBI white
	tm_rgb $1F			; TM_SOUND cyan
	tm_rgb $1C			; TM_PANEL green
.end
	endif

; ------------------------------------------------------------------------------------------
; A new river line at the top of the screen (Game::pushLine): the generator, and the line in
; the picture (the Next: screen memory's top line moves up by one line, the line on Layer 2;
; TS-Conf: no screen memory, the check compares the picture with the C++ port's).
push_line:
	TM_COLOUR TM_RIVER
	call next_line
line_done:				; the checks look at the generator here
	ifdef NEXTBUILD
	ld a,(scroll)
	dec a
	ld (scroll),a
	add a,RIVER_TOP
	else
	ld hl,(scroll)			; (TS-Conf: the picture's 512 lines a ring)
	dec hl
	ld a,h
	and 1
	ld h,a
	ld (scroll),hl
	ld de,RIVER_TOP
	add hl,de
	endif
	call render_line
	TM_COLOUR TM_LOGIC		; (back to main_loop's)
	ret

; ------------------------------------------------------------------------------------------
; AE99-AF38, at the top of the frame: the shapes of the tank, the helicopter missile, the
; tank shell and the plane (the original puts them into player-missile memory; here the
; sprites' pictures and the collisions' rows come from the ROM's shapes: pl_pics, dh_lists).
prepare:
	xor a				; (the collisions' rows: dh_lists)
	ld (pm_empty),a
	ld a,(TANK_Y)			; the tank: gone once below the screen
	ld c,a
	cp $BC
	jr c,.tank
	xor a
	ld (TANK_KIND),a
	ld (TANK_Y),a
.tank
	ld a,(FRAME_COUNT)		; the shell's colour
	rrca
	rrca
	rrca
	and 7
	add a,low ROM_SHELL_COLOUR
	ld l,a
	ld h,high ROM_SHELL_COLOUR
	ld a,(hl)
	ld (shell_colour),a
.shell	ld a,(SHELL_Y)			; the shell: gone below the screen
	ld c,a
	cp $BC
	jr c,.s1
	ld a,$FF
	ld (SHELL_TIMER),a
	xor a
	ld (SHELL_FRAME),a
	ld (SHELL_Y),a
.s1
	ld a,(ATTRACT_TIMER)		; AF3A-AF58: lives, bridges and score into the panel
	or a
	call z,show_lives
	call show_bridges
	ld a,(PLAYER)
	or a
	jp z,show_score
	jp show_other_score
.shape					; DE = the pointer at HL + (2 * A & $FF)
	add a,a
	add a,l
	ld l,a
	jr nc,.s
	inc h
.s	ld e,(hl)
	inc hl
	ld d,(hl)
	ret
.copy					; sub $B00F: B rows from DE to HL, the last row first
	ld a,b
	dec a
	add a,l
	ld l,a
	jr nc,.c1
	inc h
.c1	ld a,b
	dec a
	add a,e
	ld e,a
	jr nc,.c
	inc d
.c	ld a,(de)
	ld (hl),a
	dec de
	dec hl
	djnz .c
	ret

; ------------------------------------------------------------------------------------------
; A21B-A26A: the tank on the road drives; at the river edge it fires.
drive_tank:
	ld a,(TANK_KIND)
	cp 4
	ld b,$0F
	jr c,.every
	cp 8
	jr nc,.every
	ld b,$03
.every	ld a,(FRAME_COUNT)
	and b
	ret nz
	ld a,(SHELL_TIMER)		; no shell in flight
	and $80
	jr z,.kind
	ld a,(ATTRACT_FLAGS)		; and the attract mode or a plane flying
	rla
	jr c,.fires
	ld a,(PLANE_STATE)
	or a
	jr nz,.kind
.fires
	ld a,(TANK_FIRES)
	and $80
	jr z,.bridge
	ld a,(TANK_Y)
	cp $1A
	jr c,.kind
	ld a,(HIT_TANK_AT_EDGE)
	and $80
	jr nz,.drive			; not at the river edge yet
	ld hl,SHELL_TIMER		; at the edge: fire
	inc (hl)
	jr .kind
.bridge	ld a,(BRIDGE_HIT)		; a tank on a bridge drives across
	or a
	jr nz,.kind
.drive	ld a,(TANK_KIND)
	and $7F
	cp 6
	ld hl,TANK_X
	jr nc,.left
	inc (hl)
	jr .kind
.left	dec (hl)
.kind	ld a,(TANK_KIND)
	bit 7,a
	ld a,3
	jr nz,.k
	ld a,(TANK_KIND)
	add a,low ROM_NEXT_TANK_KIND
	ld l,a
	ld a,high ROM_NEXT_TANK_KIND
	adc a,0
	ld h,a
	ld a,(hl)
.k	ld (TANK_KIND),a
	ret

; A26C-A2ED: animation and movement of the objects in the slots.
move_objects:
	ld a,(FIRST_SLOT)		; B: the slots from the first on
	ld e,a
	ld a,SLOTS
	sub e
	ret c
	ret z
	ld b,a
	ld a,(FRAME_COUNT)		; what this frame lets them do, once for all of them:
	ld d,a
	ld l,0				; the kinds animated from (all every 8 frames, 7+ every 2)
	and 7
	jr z,.af
	ld l,7
	ld a,d
	rra
	jr nc,.af
	ld l,$0C
.af	ld a,l
	ld (.an + 1),a
	ld a,(SLOT_PARITY)		; C: bit 0 the parity of the slots that move (odd and even
	xor d				; slots in turn), bit 1 the balloons' half speed, bit 7 any
	and 1				; moving at all (not until the plane flies, nor before
	bit 1,d				; bridge 2)
	jr z,.c
	or 2
.c	ld c,a
	ld a,(ATTRACT_FLAGS)
	rla
	jr c,.lv
	ld a,(PLANE_STATE)
	or a
	jr nz,.cs
.lv	ld a,(LEVEL)
	srl a
	jr z,.cs
	set 7,c
.cs	ld h,high SLOT_KIND		; HL: the slot's kind (L the slot), DE: its flags
	ld l,e
	ld a,e
	add a,low SLOT_FLAGS
	ld e,a
	ld d,high SLOT_FLAGS
	assert low SLOT_KIND == 0 && low SLOT_FLAGS + SLOTS <= $100 && high SLOT_X == high SLOT_KIND
.slot	ld a,(hl)
	cp $0C
	jr nc,.hi
.an	cp 0				; animated this frame
	jr c,.move
	push hl
	add a,low ROM_NEXT_KIND
	ld l,a
	ld a,high ROM_NEXT_KIND
	adc a,0
	ld h,a
	ld a,(hl)
	pop hl
	ld (hl),a
.move	cp 7				; not explosions (nor the empty kinds)
	jr c,.next
	bit 7,c				; nothing moves (the plane, the level)
	jr z,.next
	cp 7
	jr z,.step			; jets always fly
	cp $0C
	jr nz,.parity
	bit 1,c				; balloons at half speed
	jr nz,.next
.parity	ld a,l				; odd and even slots in turn
	xor c
	rra
	jr c,.next
	ld a,(de)
	bit 6,a
	jr z,.next
	bit 0,a
	jr z,.free
	bit 4,a				; turn round once, at the first contact with the bank edge
	jr nz,.step
	xor $18
	ld (de),a
	jr .step
.free	and $EF
	ld (de),a
.step	ld a,l				; A2CA: one step, wrapping round the screen
	add a,low SLOT_X
	ld l,a
	ld a,(de)
	and 8
	ld a,(hl)
	jr z,.right
	dec a
	cp $2C
	jr nc,.x
	ld a,$D4
	jr .x
.right	inc a
	cp $D5
	jr c,.x
	ld a,$2C
.x	ld (hl),a
	ld a,l
	sub low SLOT_X
	ld l,a
.next	inc l
	inc e
	djnz .slot
	ret
.hi	cp $0E				; bridges and depots stay put
	jr c,.move
	inc l
	inc e
	djnz .slot
	ret

; A5B7-A605: the shooting helicopter fires a missile the way it faces.
move_missile:
	ld b,0				; the new x
	ld a,(SHOOTER_SLOT)
	cp SLOTS
	jr nc,.set
	ld e,a
	ld d,0
	ld hl,SLOT_KIND
	add hl,de
	ld a,(hl)
	and $FE
	cp $0A
	jr nz,.set
	ld a,(MISSILE_X)
	or a
	jr z,.fire
	ld c,a				; flying until it hits the bank
	ld a,(HIT_MISSILE_BANK)
	and $80
	jr z,.set
	ld a,(MISSILE_STEP)
	add a,c
	ld b,a
	jr .set
.fire	ld a,(ATTRACT_FLAGS)		; not until the plane flies
	rla
	jr c,.f1
	ld a,(PLANE_STATE)
	or a
	jr nz,.set
.f1	ld hl,SLOT_Y
	add hl,de
	ld a,(hl)
	sub $3C
	cp $1C
	ret c				; too high on the screen: wait
	ld (MISSILE_Y),a
	ld a,9
	ld (SOUND_MISSILE),a
	ld hl,SLOT_X
	add hl,de
	ld a,(hl)
	sub 3
	ld b,a
	ld hl,SLOT_FLAGS
	add hl,de
	bit 3,(hl)
	ld a,$FE
	jr nz,.step
	ld a,b
	add a,10
	ld b,a
	ld a,2
.step	ld (MISSILE_STEP),a
.set	ld a,b
	ld (MISSILE_X),a
	ret

; A607-A671: the tank's shell flies across the river, then explodes.
move_shell:
	ld c,0				; the frame
	ld a,(SHELL_TIMER)
	bit 7,a
	jp nz,.done
	ld b,1				; count
	ld a,(TANK_KIND)
	cp 6
	sbc a,a
	ld (ms_right),a			; $FF: facing right
	ld a,(SHELL_TIMER)
	or a
	jr nz,.flight
	ld a,(TANK_Y)			; A60F: launch from the tank
	cp $19
	jr nc,.launch
	ld b,0				; the tank is too high: wait
	jr .count
.launch	sub 6
	ld (SHELL_Y),a
	xor a
	ld (SHELL_X_FRAC),a
	ld a,(ms_right)
	or a
	ld a,(TANK_X)
	jr z,.l_left
	add a,9				; ADC #9, SBC #4 with the carry of the sum
	ccf
	sbc a,4
	jr .l_set
.l_left	sub 4
.l_set	ld (SHELL_X),a
	ld c,1
	jr .count
.flight	cp $11
	jr nc,.explode
	ld e,a				; A62A: in flight
	ld d,0
	ld hl,ROM_SHELL_RISE
	add hl,de
	ld a,(SHELL_Y)
	add a,(hl)
	ld (SHELL_Y),a
	ld a,(ms_right)
	or a
	jr z,.f_left
	ld a,(SHELL_SPEED_FRAC)
	ld hl,SHELL_X_FRAC
	add a,(hl)
	ld (hl),a
	ld a,(SHELL_SPEED)
	ld hl,SHELL_X
	adc a,(hl)
	ld (hl),a
	jr .f_done
.f_left	ld a,(SHELL_SPEED_FRAC)
	ld e,a
	ld hl,SHELL_X_FRAC
	ld a,(hl)
	sub e
	ld (hl),a
	ld a,(SHELL_SPEED)
	ld e,a
	ld hl,SHELL_X
	ld a,(hl)
	sbc a,e
	ld (hl),a
.f_done	ld c,1
	jr .count
.explode				; A657: explosion frames
	sub $11
	rrca
	rrca
	rrca
	and $1F
	add a,2
	ld c,a
.count	ld a,b
	or a
	jr z,.done
	ld a,(SHELL_TIMER)		; A65E
	inc a
	cp $39
	jr c,.timer
	ld a,(PLANE_STATE)		; over: the tank fires again (no shell after a crash)
	or a
	ld a,0
	jr z,.again
	ld a,$FF
.again	ld c,0
.timer	ld (SHELL_TIMER),a
.done	ld a,c
	ld (SHELL_FRAME),a
	ret

; ------------------------------------------------------------------------------------------
; B2A5-B43E: the vertical blank: the sound driver's counters (the sound itself comes later),
; the frame counter, the colours of the next frame; POKEY's counter one frame on.
vbi:
	ld a,(vbi_before)		; PAL: this VBI comes before sub $B21A's game over
	or a
	jr z,.sound
	ld a,(vbi_saved)
	ld (FRAME_COUNT),a
	ld a,(vbi_saved + 1)
	ld (PLANE_STATE),a
	ld a,(vbi_saved + 2)
	ld (ATTRACT_TIMER),a
.sound	call sound_driver
	ld hl,FRAME_COUNT
	inc (hl)
	jr nz,.colours
	ld a,(ATTRACT_FLAGS)
	inc a
	and $C7
	ld (ATTRACT_FLAGS),a
	and 7
	jr nz,.colours
	ld hl,IDLE_TIME
	inc (hl)
	jr nz,.colours
	ld (hl),$80
.colours				; B3F2: the water flashes red while a hit bridge flashes
	ld c,$84
	ld a,(PAUSE_STATE)
	cp PAUSED
	jr nc,.water
	ld hl,BRIDGE_FLASH
	ld a,(hl)
	or a
	jr z,.water
	dec (hl)
	rra
	jr nc,.water
	ld c,$42
.water	ld a,c
	ld (colour_water),a
	ld a,$20
	ld (colour_edge),a
	call bank_colour		; sub $AFD0
	ld (colour_bank),a
	ld a,(SCREEN_ON)		; off while the screen is being cleared
	or a
	jr nz,.scroll
	ld (colour_bank),a
	ld (colour_edge),a
	ld (colour_water),a
.scroll	ld a,(ATTRACT_TIMER)		; B44B: the scrolling line moves while no game is played
	or a
	call scroller_step
	ld hl,vbi_before		; (then sub $B21A's values)
	ld a,(hl)
	or a
	jr z,.text
	ld (hl),0
	ld a,$FF
	ld (FRAME_COUNT),a
	ld (PLANE_STATE),a
	ld (ATTRACT_TIMER),a
.text	ld hl,game_over_text		; A3B4: "Game over" scrolls past first
	ld a,(hl)
	or a
	jp z,random_step
	ld (hl),0
	ld a,$20
	ld (TEXT_LO),a
	jp random_step

; B44B-B47F: the scrolling line, Z: during play (the logo text at $B8E7, still), NZ: it
; scrolls a colour clock a frame, a character every 8; the logo moves with its text.
scroller_step:
	ld a,(LOGO_X)
	ld (logo_shown),a
	jr nz,.scroll
	ld a,$44
	ld (LOGO_X),a
	ld a,$E7
	ld (TEXT_LO),a
	xor a
	ld (FINE_SCROLL),a
	ret
.scroll	dec a
	ld c,a
	ld hl,FINE_SCROLL
	ld a,(hl)
	or a
	jr z,.next
	dec (hl)
	jr .logo
.next	ld (hl),7
	ld hl,TEXT_LO			; the next character: $B84B-$B8D6, then from the start
	ld a,(hl)
	inc a
	cp $D7
	jr c,.t
	ld a,$4B
.t	ld (hl),a
	cp $7E				; the logo only while its text passes, coming in at the right
	jr c,.none
	jr z,.enter
	cp $9B
	jr c,.logo
.none	ld c,0
	jr .logo
.enter	ld c,$EC
.logo	ld a,c
	ld (LOGO_X),a
	ret

