--!strict

local HttpService = game:GetService("HttpService")

local base64string = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

--- ### medalapi.luau
---
--- medaltv implementation \
--- github/00826 luaucase fork of MedalClipper v1.7 \
--- for more control over what gets sent to the medal api
local medalapi = {
	defaultduration = 30;
	tag = "[_MAPIEvent][v1/event/invoke]";
}

--- creates a game event \
--- `eventid`: developer-prescribed id for this game event \
--- `eventname`: clip title for this game event \
--- `options`: clip options
function medalapi.creategameevent(eventid: string, eventname: string, options: { duration: number; capturedelayms: number; contexttags: {any}? })
	return {
		eventId = eventid;
		eventName = eventname;
		triggerActions = { "SaveClip" };
		clipOptions = {
			duration = options.duration or medalapi.defaultduration;
			captureDelayMs = options.capturedelayms;
		};
		
		--- json-encoded empty tables are arrays `[]`, but the medal api expects objects `{"key":"value"}`
		contextTags = if options.contexttags and next(options.contexttags) ~= nil then options.contexttags else nil;
	}
end

--- returns a base64-encoded game event to be read by the medal api
function medalapi.encodegameevent(gameevent: typeof(medalapi.creategameevent(...)))
	return medalapi.base64encode(HttpService:JSONEncode({
		gameEvent = gameevent;
		universeId = game.GameId;
	})) :: string
end

--- equivalent to `print(medalapi.tag, base64gameevent)`
function medalapi.emitgameevent(base64gameevent: typeof(medalapi.base64encode(...)))
	print(medalapi.tag, base64gameevent)
end

--- returns `data` as a base-64-encoded string
function medalapi.base64encode(data: string)
	local len = string.len(data)
	local out = table.create(3 * len)

	--- local i = 1
	--- while i <= len do
	for i = 1, len, 3 do
		local b1 = string.byte(data, i)	or 0
		local b2 = string.byte(data, i + 1) or 0
		local b3 = string.byte(data, i + 2) or 0
		local n  = b1 * 65536 + b2 * 256 + b3
		local c1 = math.floor(n / 262144) % 64 + 1
		local c2 = math.floor(n / 4096) % 64 + 1
		local c3 = math.floor(n / 64) % 64 + 1
		local c4 = n % 64 + 1
		table.insert(out, string.sub(base64string, c1, c1))
		table.insert(out, string.sub(base64string, c2, c2))
		--- out[#out + 1] = string.sub(base64string, c1, c1)
		--- out[#out + 1] = string.sub(base64string, c2, c2)
		if i + 1 > len then
			--- out[#out + 1] = "=="
			table.insert(out, "==")

			break
		elseif i + 2 > len then
			--- out[#out + 1] = string.sub(base64string, c3, c3) .. "="
			table.insert(out, string.sub(base64string, c3, c3) .. "=")

			break
		else
			--- out[#out + 1] = string.sub(base64string, c3, c3)
			--- 	.. string.sub(base64string, c4, c4)
			table.insert(out, string.sub(base64string, c3, c3) .. string.sub(base64string, c4, c4))
		end

		--- i = i + 3
		--- i += 3
	end

	return table.concat(out)
end

return medalapi