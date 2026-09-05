--!strict

--- ### dailies.luau
---
--- daily rewards as a max-16-wide 32-bit integer \
local dailies = {}

--- writes next-available day of daily reward integer `d` wrt reward schedule length `len`
function dailies.step(d: number, len: number)
	for i = 0, len - 1 do
		local field = i * 2
		local value = bit32.extract(d, field, 2)

		if value == 0 then
			--- make reward available for this day, break loop
			d = bit32.replace(d, 1, field, 2)

			break
		elseif value == 1 then
			--- nothing needed
		elseif value == 2 then
			--- if last reward was claimed \
			--- reset entire integer and set day 1 as claimable
			if i == len - 1 then
				d = bit32.replace(0, 1, 0, 2)

				break
			end
		end
	end

	return d
end

--- writes value to day of of daily reward integer `d` \
--- `0`: reward should be made available \
--- `1`: reward available, not claimed \
--- `2`: reward claimed
function dailies.write(d: number, day: number, value: number)
	return bit32.replace(d, value, 2 * (day - 1), 2)
end

--- returns value of reward on day of daily reward integer `d` \
--- `0`: reward should be made available \
--- `1`: reward available, not claimed \
--- `2`: reward claimed
function dailies.read(d: number, day: number)
	return bit32.extract(d, 2 * (day - 1), 2)
end

return dailies