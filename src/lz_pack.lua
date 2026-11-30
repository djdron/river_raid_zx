-- The packer of unpack.asm (lz_pack(first, last): the bytes at first..last - 1, as the
-- device's memory maps them in the last pass, packed: a table of bytes). The format (as zx7's,
-- offsets of one or two bytes): a token's first bit (MSB first, from a flag byte read where
-- the stream needs one) 0: a literal byte; 1: a match: its length - 1 Elias gamma coded (k
-- zeros, a one, k bits), then its offset - 1: one byte below $80, else two ($80 | (v >> 8),
-- v & $FF; offset - 1 = v + 128). A match may overlap its own output. No end mark: the
-- unpacker knows where the output ends.
--
-- An optimal parse: each position's cheapest way from the start (a literal 9 bits; a match
-- 1 + gamma(length - 1) + 8 or 16), the candidates the last 48 places its two bytes were at
-- (lengths up to 64 each, and the longest; a candidate no longer than a nearer one skipped).
function lz_pack(first, last)
	local N = last - first
	local d = {}
	for i = 0, N - 1 do d[i] = sj.get_byte(first + i) end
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
	return out
end
