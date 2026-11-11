--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local isserver = RunService:IsServer()

--- ### banlist.luau
---
--- banned userid list
local banlist = {
	datastore = nil::DataStore?;
	datastorekey = "aio_banlist";
	datastorescope = "list";

	cache = {}::{number};
	interval = 300;
}

--- adds set of userids to the banlist
function banlist.add(userids: {number|string})
	assert(isserver)
	local datastore = banlist.datastore
	assert(datastore)

	for i = #userids, 1, -1 do
		local value = userids[i]
		if type(value) == "number" then
			--- ok
		elseif type(value) == "string" then
			userids[i] = Players:GetUserIdFromNameAsync(value)
		else
			warn("invalid type", type(value))
			table.remove(userids, i)
		end
	end

	local updateasyncsuccess, updateasyncresult = pcall(datastore.UpdateAsync, datastore, banlist.datastorescope, function(list: {number}?, datastorekeyinfo: DataStoreKeyInfo?)
		if type(list) == "table" then
			--- remove duplicates
			for i = #userids, 1, -1 do
				if table.find(list, (userids::any)[i]) then
					table.remove(userids, i)
				end
			end

			--- move
			table.move(userids::any, 1, #userids, #list + 1, list)

			print("banlist updated:", userids)

			return list
		else
			return userids::any
		end
	end)

	if updateasyncsuccess then
		--- ok
		--- print("banlist updated:", banlist.cache)

		banlist.step()
	else
		warn("gamestate banlist updateasync error:", updateasyncresult)
	end
end

--- returns index of userid in banlist
function banlist.findban(userid: number)
	return table.find(banlist.cache, userid)
end

--- iterates through all userids in this server and kicks them with a ban message
function banlist.step()
	for _, player in Players:GetPlayers() do
		if table.find(banlist.cache, player.UserId) then
			player:Kick()
		end
	end
end

if isserver then
	banlist.datastore = DataStoreService:GetDataStore(banlist.datastorekey)

	local elapsed = banlist.interval
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < banlist.interval then return end
		elapsed = 0

		local datastore = banlist.datastore
		if datastore then
			local getasyncsuccess, getasyncresult = pcall(datastore.GetAsync, datastore, banlist.datastorescope, nil)
			if getasyncsuccess then
				if type(getasyncresult) == "table" then
					table.clear(banlist.cache)
					table.move(getasyncresult, 1, #getasyncresult, #banlist.cache + 1, banlist.cache)

					--- print("banlist resynced:", getasyncresult)
					for _, userid in ipairs(getasyncresult) do
						if type(userid) == "number" then
							local player = Players:GetPlayerByUserId(userid)
							if player then
								player:Kick()
							end
						end
					end
				else
					--- empty
				end
			else
				warn("gamestate banlist getasync error:", getasyncresult)
			end
		else
			banlist.datastore = DataStoreService:GetDataStore(banlist.datastorekey)
		end
		
		banlist.step()
	end)
end

return banlist