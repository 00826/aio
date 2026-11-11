--!strict

--- ### gacha.luau
---
--- gacha type \
--- uses an unsigned n-bit integer to track collection progression \
--- offsets are assumed to be zero-indexed
local gacha = {
	--- max size of a gacha collection
	size = 16;
	--- random object for rolling
	random = Random.new();
}

--- rolls offset of random gacha item from set `t` \
--- an empty set will return `-1`
function gacha.roll(t: {{weight: number} & {[string]: any}}, count: number)
	local sum = 0
	for i, v in ipairs(t) do
		sum += v.weight
	end

	local result = table.create(count)
	for _ = 1, count do
		local x = 0
		local roll = gacha.random:NextNumber(0, sum)
		for i, v in ipairs(t) do
			x += v.weight

			if roll <= x then
				table.insert(result, i - 1)
				break
			end
		end
	end

	return result
end

--- returns array describing odds `[0, 1]` of rolling a gacha item from set `t`
function gacha.tos(t: {{weight: number} & {[string]: any}})
	local sum = 0
	for i, v in ipairs(t) do
		sum += v.weight
	end

	local result = table.create(#t, 0)
	for i, v in ipairs(t) do
		result[i] = v.weight / sum
	end

	return result
end

--- returns 2-byte path integer \
--- `gacha index i`
--- `item index j`
--- ```
--- key    gacha index  item index
--- bits   [00000000]   [00000000]
--- offset [0]          [8]
--- range  [0 .. 7]     [8 .. 15]
--- value  [0, 2^8-1]   [0, 2^8-1]
--- ```
function gacha.createpath(i: number, j: number)
	local x = bit32.replace(0, i, 0, 8)
		  x = bit32.replace(x, j, 8, 8)

	return x
end

--- returns, from 2-byte path integer: \
--- `gacha index i`
--- `item index j`
function gacha.readpath(p: number)
	return
		bit32.extract(p, 0, 8),
		bit32.extract(p, 8, 8)
end

--- writes ownership of item @ offset to gacha integer \
--- equivalent to `bit32.replace(x, 1, offset)`
function gacha.add(x: number, offset: number)
	return bit32.replace(x, 1, offset)
end

--- returns `bit32.extract(x, offset) == 1`
function gacha.read(x: number, offset: number)
	return bit32.extract(x, offset) == 1
end

--- returns binary (0|1) array of collected items in a gacha integer wrt item set size
function gacha.list(x: number, size: number)
	local result = table.create(size, 0)
	local shift = 1
	for i = 0, size - 1 do
		if bit32.btest(x, shift) then
			result[i + 1] = 1
		end
		
		shift = bit32.lshift(shift, 1)
	end
	
	return result
end

--- returns `bit32.bxor(old, new)` describing change in item ownership between two gacha integers
function gacha.delta(old: number, new: number)
	return bit32.bxor(old, new)
end

--- returns # of 1-bits in gacha integer
function gacha.count(x: number)
	local result = 0
	local shift = 1
	for i = 0, gacha.size - 1 do
		if bit32.btest(x, shift) then
			result += 1
		end
		
		shift = bit32.lshift(shift, 1)
	end
	
	return result
end

return gacha