--!strict

--- ### dialog.luau
---
--- dialog queue
local dialog = {
	queue = {} :: {string};
	--- default gsub capture pattern (alphanumerics enclosed in $$example$$)
	gsubpattern = "[$$][A-Za-z0-9 ]+[$$]";
}

--- loads set of dialog strings into queue \
--- optional gsub capture pattern and transform function to modify queued dialog strings in runtime
function dialog.load(strings: {string}, gsubpattern: string?, gsubtransform: any?)
	local queue = dialog.queue
	dialog.render = ""
	table.clear(queue)
	table.move(strings, 1, #strings, #queue + 1, queue)

	if gsubpattern and gsubtransform then
		for i, s in ipairs(queue) do
			queue[i] = string.gsub(s, gsubpattern, gsubtransform)
		end
	end

	return dialog.next()
end

--- pops queued dialog string \
--- equivalent to `return table.remove(dialog.queue, 1) or ""`
function dialog.next()
	return table.remove(dialog.queue, 1) or ""
end

return dialog