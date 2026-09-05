--!strict

--- ### party.luau
---
--- small party thing
local party = {}

--- stringuserid for serialization
type partyintersect = { leader: number; invites: {[string]: boolean}; }

--- returns true if `e` has a party invite from `userid`
function party.readinvite(e: {[string]: any} & partyintersect, userid: number)
	return e.invites[tostring(userid)] == true
end

--- writes party invite from `userid` to `e`
function party.writeinvite(e: {[string]: any} & partyintersect, userid: number, value: boolean)
	if value == true then
		e.invites[tostring(userid)] = true
	else
		e.invites[tostring(userid)] = nil
	end
end

--- returns `e.leader or 0`
function party.readleader(e: {[string]: any} & partyintersect)
	return (e.leader or 0)::number
end

--- equivalent to `e.leader = value`
function party.writeleader(e: {[string]: any} & partyintersect, value: number)
	e.leader = value
end

--- clears all occurrences of `userid` in `e`
function party.clear(e: {[string]: any} & partyintersect, userid: number)
	if e.leader == userid then
		e.leader = 0
	end
	e.invites[tostring(userid)] = nil
end

return party