--!strict

--- ### bingo.luau
---
--- abstract bingo type

local bingo = {}

--- creates a bingo objective card \
--- functionally identical to a player stats table
function bingo.createobjectivecard()
	return {
		--- unique id of this card (for determining reset)
		__id = "";
		--- bit-flagged claimed bingo squares
		__bingo = buffer.create(4);
		--- bit-flagged claimed blackout squares
		__blackout = buffer.create(4);
	}
end

function bingo.resetobjectivecard(o: typeof(bingo.createobjectivecard()))
	table.clear(o)
	o.__id = ""
	o.__bingo = buffer.create(4)
	o.__blackout = buffer.create(4)
end

function bingo.readclaimedsquares(o: typeof(bingo.createobjectivecard()))
	local result = {}::{number}

	local bingoclaim = o.__bingo
	if type(bingoclaim) == "buffer" then
		for i = 1, 32 do
			local offset = i - 1
			if buffer.readbits(bingoclaim, offset, 1) == 1 then
				if not table.find(result, i) then
					table.insert(result, i)
				end
			end
		end
	end
	local blackoutclaim = o.__blackout
	if type(blackoutclaim) == "buffer" then
		for i = 1, 32 do
			local offset = i - 1
			if buffer.readbits(blackoutclaim, offset, 1) == 1 then
				if not table.find(result, i) then
					table.insert(result, i)
				end
			end
		end
	end

	return result
end

--- creates a `width`-wide bingo calling card with `numoptions` possible options and rng seed `seed` \
--- `numoptions` is the # of bingo objectives (ideally the length of the table that contains the bingo objectives)
function bingo.createcallingcard(width: number, numoptions: number, seed: number)
	local len = width * width
	assert(len <= numoptions)

	local t = table.create(len)::{number}
	local result = buffer.create(len)
	for i = 1, numoptions do
		table.insert(t, i)
	end

	local r = Random.new(seed)
	r:Shuffle(t)

	--- hard case free square
	local freesquareindex = 1 + (len // 2)
	table.remove(t, table.find(t, 1) or 0)
	if #t >= len then
		table.remove(t)
	end
	table.insert(t, freesquareindex, 1)

	for i = 1, len do
		buffer.writeu8(result, i - 1, t[i])
	end

	return result
end

function bingo.unpack(b: buffer)
	local len = buffer.len(b)
	local result = table.create(len)::{number}

	for i = 1, len do
		table.insert(result, buffer.readu8(b, i - 1))
	end

	return result
end

--- returns zero-indexed bit-flagged buffer describing completed bingo squares
function bingo.tobinary(objectivecard: typeof(bingo.createobjectivecard()), callingcard: typeof(bingo.createcallingcard(...)), objectives: {{requires: {[string]: number}; [string]: any}})
	local result = buffer.create(4)
	
	for i, index in ipairs(bingo.unpack(callingcard)) do
		local objective = objectives[index]
		if not objective then continue end

		local key, targetvalue = next(objective.requires)
		local value = (objectivecard::any)[key] or 0

		if value >= targetvalue then
			buffer.writebits(result, i - 1, 1, 1)
		end
	end

	return result
end

--- returns true if this bingo card has scored a length-wise (vertical, diagonal, horizontal) bingo
function bingo.readstraight(binary: buffer, width: number)
	local len = width * width

	do --- rows
		for row = 0, len - 1, width do
			local result = 0
			for column = 0, width - 1, 1 do
				local offset = row + column
				result += buffer.readbits(binary, offset, 1)
			end

			if result == width then
				return true
			end
		end
	end

	do --- columns
		for column = 0, width - 1, 1 do
			local result = 0
			for row = 0, len - 1, width do
				local offset = row + column
				result += buffer.readbits(binary, offset, 1)
			end

			if result == width then
				return true
			end
		end
	end

	do --- top left -> bottom right
		local result = 0
		for i = 0, len, width + 1 do
			result += buffer.readbits(binary, i, 1)
		end
		
		if result == width then
			return true
		end
	end

	do --- top right -> bottom left
		local result = 0
		for i = width - 1, len - 2, width - 1 do
			result += buffer.readbits(binary, i, 1)
		end
		
		if result == width then
			return true
		end
	end
	
	return false
end

--- returns true if this bingo card has scored a blackout-wise bingo
function bingo.readblackout(binary: buffer, width: number)
	local len = width * width

	for i = 0, len - 1, 1 do
		if buffer.readbits(binary, i, 1) == 0 then
			return false
		end
	end

	return true 
end

return bingo