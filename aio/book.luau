--!strict

--- ### book.luau
---
--- item book
local book = {}

--- creates a book
function book.create<T>(...: T)
	return {
		--- index of
		selectedindex = 0;
		--- # of displayable items per page
		pagesize = 0;
		--- page #
		pageoffset = 0;
		--- runtime set of items on current page (moved from filteredset wrt pageoffset)
		runtimeset = { ... };
		--- filtered set of items (moved from blobset wrt externally-written item filter)
		filteredset = { ... };
		--- full set of items
		blobset = { ... };
	}
end

function book.nextitem(b: typeof(book.create()), delta: number)
	local newindex = math.clamp(b.selectedindex + delta, 0, #b.runtimeset + 1)

	if newindex == 0 then
		--- next -1
		book.next(b, -1)
		b.selectedindex = #b.runtimeset
	elseif newindex == #b.runtimeset + 1 then
		--- next 1
		book.next(b, 1)
		b.selectedindex = 1
	else
		b.selectedindex = newindex
	end
end

--- advances page offset of book by delta
function book.next(b: typeof(book.create()), delta: number)
	local maxpage = book.readmaxpage(b)
	b.pageoffset = math.clamp(b.pageoffset + delta, 0, math.max(0, maxpage - 1))
	
	local pageoffset = b.pageoffset
	local pagesize = b.pagesize
	local i = 1 + (pagesize * pageoffset)
	local j = i + pagesize - 1
	table.clear(b.runtimeset)
	table.move(b.filteredset, i, j, #b.runtimeset + 1, b.runtimeset)
end

--- returns max # of book pages
function book.readmaxpage(b: typeof(book.create()))
	local len = #b.filteredset
	local pagesize = b.pagesize
	local fullpages = len // pagesize
	local remainder = len % pagesize
	
	return fullpages + math.sign(remainder)
end

--- returns bearing string \
--- \u{2581} ▁ lower one-eigth block
--- \u{2583} ▃ lower three-eights block
function book.createbearingstring(b: typeof(book.create()), reverse: boolean?)
	local maxpage = book.readmaxpage(b)
	if b.pageoffset == 0 then
		if reverse == true then
			return string.rep("\u{2581}", maxpage - 1) .. "\u{2583}"
		else
			return "\u{2583}" .. string.rep("\u{2581}", maxpage - 1)
		end
	else
		local prevpages = b.pageoffset
		local nextpages = maxpage - b.pageoffset - 1

		if reverse == true then
			return string.format(
				"%s\u{2583}%s",
				string.rep("\u{2581}", nextpages),
				string.rep("\u{2581}", prevpages)
			)
		else
			return string.format(
				"%s\u{2583}%s",
				string.rep("\u{2581}", prevpages),
				string.rep("\u{2581}", nextpages)
			)
		end
	end
end

return book