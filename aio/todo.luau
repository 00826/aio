--!strict

local random = Random.new()

--- ### todo.luau
---
--- task treadmill
local todo = {}

--- len * [u8 index, u16 value]
function todo.createlist(len: number)
	return buffer.create(len * 3)
end

--- returns list of tasks completed by index
function todo.update(t: buffer, tasks: {{[string]: any; goal: number}})
	local len = buffer.len(t) // 3
	local result = table.create(len)::{number}

	for i = 0, len - 1 do
		local offset = 3 * i
		local index = buffer.readu8(t, offset)
		local value = buffer.readu16(t, offset + 1)

		local task = tasks[index]
		if task then
			if value >= task.goal then
				--- task done, reset to 0
				buffer.fill(t, offset, value, 3)

				table.insert(result, index)
			else
				--- not done yet
			end
		else
			--- task dne, reset to 0
			buffer.fill(t, offset, 0, 3)
		end
	end

	return result
end

--- replaces empty task progress with random entry of tasks table \
--- returns list of new tasks assigned by index
function todo.next(t: buffer, tasks: {{[string]: any; goal: number}})
	local len = buffer.len(t) // 3
	local result = table.create(len)::{number}

	local available = table.create(#tasks)::{number}
	local needstask = table.create(len)::{number}
	for i, _ in ipairs(tasks) do
		table.insert(available, i)
	end
	for i = 0, len - 1 do
		local offset = 3 * i
		local index = buffer.readu8(t, offset)
		if tasks[index] ~= nil then
			table.remove(available, table.find(available, index) or 0)
		else
			table.insert(needstask, i)
		end
	end

	random:Shuffle(available)

	for index, i in ipairs(needstask) do
		local offset = 3 * i
		local taskindex = available[index]
		if taskindex then
			buffer.fill(t, offset, 0, 3)
			buffer.writeu8(t, offset, index)

			table.insert(result, taskindex)
		else
			warn("not enough tasks")
		end
	end

	return result
end

return todo