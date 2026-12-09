--!strict

local RunService = game:GetService("RunService")
local isserver = RunService:IsServer()

local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")

--- ### club.luau
---
--- player clubs \
--- datastore contains club.create()
local club = {
	datastorekey = "aio_clubs";
	datastore = nil::DataStore?;

	--- cumulative daily sortie progress \
	--- getasync(clubkey .. dailytimestamp): {[string stat]: number value} \
	--- should contain sortie objective progress
	dailysortiekey = "aio_clubdailysortie";
	dailysortiestore = nil::MemoryStoreHashMap?;
	dailysortiecache = {  }::{[string]: {[string]: number}};

	playerboardkey = "aio_clubplayerboards";
	playerboardstore = nil::MemoryStoreHashMap?;
	playerboardentryexpiry = 60000; --- 1m
	playerboardcache = {  }::{buffer};
	playerboardpagesize = 6; --- 2 rows 3 columns

	invitekey = "aio_clubinvites";
	invitestore = nil::MemoryStoreHashMap?;
	inviteexpiry = 24*60*60; --- 24h
	maxinvites = 12;

	maxplayers = 12;
}

--- exists in a datastore
function club.create()
	return {
		__version = 0;
		key = "";
		name = "";
		logo = 0;
		region = 0;

		--- {[hexadecimal member userid]: rank};
		--- 2 = admin
		--- 1 = member
		members = {  }::{[string]: number};
	}
end

function club.len(c: typeof(club.create()))
	local len = 0
	for k, v in c.members do
		len += 1
	end

	return len
end

function club.push(c: typeof(club.create()))
	assert(club.datastore)
	assert(c.key ~= "")

	return pcall(
		club.datastore.UpdateAsync,
		club.datastore,
		c.key,
		function(preexisting: typeof(club.create())?)
			if type(preexisting) == "table" then
				--- copy over name, logo
				preexisting.name = c.name or preexisting.name
				preexisting.logo = c.logo or preexisting.logo
				preexisting.region = c.region or preexisting.region
				
				return preexisting
			else
				--- treat as create
				return c
			end
		end
	)
end

function club.read(clubid: number): (boolean, typeof(club.create())?)
	assert(club.datastore)

	local clubkey = string.format("%x", clubid)

	return pcall(
		club.datastore.GetAsync,
		club.datastore,
		clubkey,
		nil
	)
end

function club.addmember(clubid: number, userid: number)
	assert(club.datastore)
	local hextargetuserid = string.format("%x", userid)
	local added = false
	return pcall(
		club.datastore.UpdateAsync,
		club.datastore,
		string.format("%x", clubid),
		function(c: typeof(club.create())?)
			if c then
				if club.len(c) < club.maxplayers then
					if not c.members[hextargetuserid] then
						c.members[hextargetuserid] = 1
						added = true
					end
				end
			else
				warn("club does not exist", clubid, string.format("%x", clubid))
			end
		end
	), added
end

function club.removemember(clubid: number, userid: number)
	assert(club.datastore)
	local hextargetuserid = string.format("%x", userid)
	local removed = false
	return pcall(
		club.datastore.UpdateAsync,
		club.datastore,
		string.format("%x", clubid),
		function(c: typeof(club.create())?)
			if c then
				removed = c.members[hextargetuserid] ~= nil
				c.members[hextargetuserid] = nil
			else
				warn("club does not exist", clubid, string.format("%x", clubid))
			end
		end
	), removed
end

--- invite buffer implied as: \
--- f64 timestamp
--- f64 club id
function club.addinvite(targetuserid: number, invite: buffer, unixtimestampmillis: number)
	assert(club.invitestore)

	local clubid = buffer.readf64(invite, 0)
	local hextargetuserid = string.format("%x", targetuserid)

	return pcall(
		club.invitestore.UpdateAsync,
		club.invitestore,
		hextargetuserid,
		function(invites: {buffer}?)
			if type(invites) == "table" then
				local addinvite = #invites < club.maxinvites
				for i = #invites, 1, -1 do
					if unixtimestampmillis - buffer.readf64(invites[i], 8) > club.inviteexpiry then
						--- remove expired
						table.remove(invites, i)
					elseif buffer.readf64(invites[i], 0) == clubid then
						--- refresh expiry if preexisting
						buffer.copy(invites[i], 0, invite, 0)
						addinvite = false
					end
				end

				if addinvite then
					table.insert(invites, invite)
				end

				return invites
			else
				return {invite}
			end
		end,
		club.inviteexpiry
	)
end

function club.removeinvite(targetuserid: number, clubid: number, unixtimestampmillis: number)
	assert(club.invitestore)
	local hextargetuserid = string.format("%x", targetuserid)

	local actuallyremoved = false

	return pcall(
		club.invitestore.UpdateAsync,
		club.invitestore,
		hextargetuserid,
		function(invites: {buffer}?)
			if type(invites) == "table" then
				for i = #invites, 1, -1 do
					if unixtimestampmillis - buffer.readf64(invites[i], 8) > club.inviteexpiry then
						--- remove expired
						table.remove(invites, i)
					elseif buffer.readf64(invites[i], 0) == clubid then
						--- remove targeted
						table.remove(invites, i)

						actuallyremoved = true
					end
				end

				return invites
			else
				return {}
			end
		end,
		club.inviteexpiry
	), actuallyremoved
end

--- expiry is 1000 * timestamptable.change
function club.incrdailysortie(clubkey: string, t: {[string]: number}, dailytimestampid: string, expiry: number)
	assert(club.dailysortiestore)
	local result
	local s, e = pcall(
		club.dailysortiestore.UpdateAsync,
		club.dailysortiestore,
		clubkey .. "_" .. dailytimestampid,
		function(contributions: {[string]: number}?)
			if type(contributions) == "table" then
				for k, v in t do
					if not contributions[k] then
						contributions[k] = 0
					end
					contributions[k] += v
				end

				result = contributions

				return result
			else
				result = t

				return result
			end
		end,
		expiry
	)
	if s then
		--- ok
	else
		warn(e)
	end

	return s, e, result
end

--- this should be called by the talkingstick instance
function club.updateplayerboard(playerboard: {buffer}?, unixtimestampmillis: number)
	if type(playerboard) == "table" then
		local userids = table.create(#playerboard)
		local filter = {} --- filter dupes in case of server hop or whatever
		for i = #playerboard, 1, -1 do
			if unixtimestampmillis - buffer.readf64(playerboard[i], 0) > club.playerboardentryexpiry then
				table.remove(playerboard, i)
			else
				local userid = buffer.readf64(playerboard[i], 8)
				if not table.find(userids, userid) then
					table.insert(userids, userid)
					table.insert(filter, playerboard[i])
				end
			end
		end

		return filter
	else
		return {}
	end
end

function club.checkversion(c: typeof(club.create()))
	local serverversion = club.create().__version
	local thisversion = c.__version

	return thisversion - serverversion
end

function club.reconcile(c: typeof(club.create()))
	local mockclub = club.create()
	for k, v in mockclub do
		c[k] = v
	end
	for k, v in c do
		if mockclub[k] == nil then
			c[k] = nil
		end
	end
end

if isserver then
	club.datastore = DataStoreService:GetDataStore(club.datastorekey)
	club.dailysortiestore = MemoryStoreService:GetHashMap(club.datastorekey)
	club.playerboardstore = MemoryStoreService:GetHashMap(club.playerboardkey)
	club.invitestore = MemoryStoreService:GetHashMap(club.invitekey)
end

return club