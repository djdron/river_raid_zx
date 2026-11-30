; The .nex holds one 16K bank (7: pages 14, 15, mapped at $C000 by the NEX loader, the entry
; bank): this unpacker and pages 4, 5, 6, 7, 12, 13 packed (48K, packed by the Lua below while
; assembling). It unpacks them into slots 0-5 ($0000-$BFFF), puts the loader's map back (ROM,
; bank 5, pages 4 and 5) and jumps to `entry`; `start` maps pages 0 and 1 at $C000 as the
; loader would have. Pages 14 and 15 are POKEY's 17-bit counter afterwards (poly_make).
;
; The format (as zx7's, offsets of one or two bytes): a token's first bit (MSB first, from a
; flag byte read where the stream needs one) 0: a literal byte; 1: a match: its length - 1
; Elias gamma coded (k zeros, a one, k bits), then its offset - 1: one byte below $80, else
; two ($80 | (v >> 8), v & $FF; offset - 1 = v + 128). A match may overlap its own output.
; Ends when the output reaches $C000.

	mmu 6 7,14
	org $C000
unpack:
	ld a,i				; (the interrupts as the loader left them: none while
	push af				; slot 0 is not the ROM)
	di
	nextreg $07,3			; (28 MHz: start sets it again)
	nextreg $50,4
	nextreg $51,5
	nextreg $52,6
	nextreg $53,7
	nextreg $54,12
	nextreg $55,13
	ld hl,packed
	ld de,0
	ld b,$80			; B: the flag bits (a set bit past them)
.token	call .bit
	jr c,.match
	ld a,(hl)			; a literal
	inc hl
	ld (de),a
	inc de
	jr .next
.match	ld c,0				; its length - 1: Elias gamma into IX (C the zeros)
.zero	call .bit
	jr c,.one
	inc c
	jr .zero
.one	ld ix,1
.gbit	ld a,c
	or a
	jr z,.glen
	dec c
	add ix,ix
	call .bit
	jr nc,.gbit
	inc ix
	jr .gbit
.glen	inc ix				; IX: the length
	ld a,(hl)			; C, A: the offset - 1
	inc hl
	cp $80
	jr c,.off
	and $7F
	ld c,a
	ld a,(hl)
	inc hl
	add a,$80
	jr nc,.off
	inc c
.off	push hl
	ld l,a				; HL = DE - offset
	ld a,e
	sub l
	ld l,a
	ld a,d
	sbc a,c
	ld h,a
	dec hl
	push bc
	push ix
	pop bc
	ldir
	pop bc
	pop hl
.next	ld a,d
	cp $C0
	jr nz,.token
	nextreg $50,$FF			; the loader's map: the ROM, bank 5, pages 4, 5
	nextreg $51,$FF
	nextreg $52,10
	nextreg $53,11
	nextreg $54,4
	nextreg $55,5
	pop af
	jp po,entry
	ei
	jp entry

; Carry: the next bit (B: the bits left, a set bit past them)
.bit	sla b
	ret nz
	ld b,(hl)
	inc hl
	scf
	rl b
	ret

packed:
	mmu 0,4				; what is packed, where it is unpacked
	mmu 1,5
	mmu 2,6
	mmu 3,7
	mmu 4,12
	mmu 5,13
	savebin "build/nex_pages.bin",$0000,$C000	; (for nxcheck -nex)
	lua pass3 ; luamc-ok
	-- an optimal parse: each position's cheapest way from the start (a literal 9 bits; a
	-- match 1 + gamma(length - 1) + 8 or 16), the candidates the last 48 places its two
	-- bytes were at (lengths up to 64 each, and the longest)
	local N = 0xC000
	local d = {}
	for i = 0, N - 1 do d[i] = sj.get_byte(i) end
	local function gam(v) local n = 0 while v > 1 do v = v >> 1 n = n + 1 end return 2 * n + 1 end
	local cost, from, off = {}, {}, {}
	cost[0] = 0
	for i = 1, N do cost[i] = math.huge end
	local heads = {}
	local prevJ, prevL = -1, 0		-- (a long match goes on at the next place: no compare)
	for i = 0, N - 1 do
		local c = cost[i]
		if c + 9 < cost[i + 1] then cost[i + 1] = c + 9 from[i + 1] = i off[i + 1] = 0 end
		if i + 1 < N then
			local key = d[i] * 256 + d[i + 1]
			local list = heads[key]
			if list then
				local maxL, nJ, nL = 1, -1, 0
				for k = #list, math.max(1, #list - 47), -1 do
					local j = list[k]
					local o = i - j
					if o > 32896 or maxL >= 1024 then break end
					local L
					if j == prevJ + 1 and prevL > 64 then
						L = prevL - 1
					else
						L = 0
						while i + L < N and L < 1024 and d[j + L] == d[i + L] do L = L + 1 end
					end
					if L > maxL then
						local ob = o <= 128 and 8 or 16
						local top = math.min(L, 64)
						for l = maxL + 1, top do
							local b = c + 1 + gam(l - 1) + ob
							if b < cost[i + l] then cost[i + l] = b from[i + l] = i off[i + l] = o end
						end
						if L > top then
							local b = c + 1 + gam(L - 1) + ob
							if b < cost[i + L] then cost[i + L] = b from[i + L] = i off[i + L] = o end
						end
						if L > nL then nJ, nL = j, L end
						maxL = L
					end
				end
				prevJ, prevL = nJ, nL
			else
				list = {}
				heads[key] = list
				prevJ, prevL = -1, 0
			end
			list[#list + 1] = i
		end
	end
	local steps = {}
	local p = N
	while p > 0 do steps[#steps + 1] = p p = from[p] end
	local out, flag, nbits = {}, nil, 8
	local function bit(v)
		if nbits == 8 then out[#out + 1] = 0 flag = #out nbits = 0 end
		if v == 1 then out[flag] = out[flag] | (0x80 >> nbits) end
		nbits = nbits + 1
	end
	local q = 0
	for s = #steps, 1, -1 do
		local e = steps[s]
		local o = off[e]
		if o == 0 then
			bit(0)
			out[#out + 1] = d[q]
		else
			bit(1)
			local v = e - q - 1
			local n = 0
			while (v >> (n + 1)) > 0 do n = n + 1 end
			for _ = 1, n do bit(0) end
			bit(1)
			for k = n - 1, 0, -1 do bit((v >> k) & 1) end
			if o <= 128 then
				out[#out + 1] = o - 1
			else
				local w = o - 129
				out[#out + 1] = 0x80 | (w >> 8)
				out[#out + 1] = w & 0xFF
			end
		end
		q = e
	end
	local at = sj.current_address
	for k = 1, #out do sj.add_byte(out[k]) end
	print(string.format("> packed: 48K into %d bytes, $%04X-$%04X", #out, at, at + #out))
	if at + #out > 0xFF00 then sj.error("the packed pages reach the stack") end
	endlua
