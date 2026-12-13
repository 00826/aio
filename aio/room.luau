--!strict

local function createbasepart(name: string, cframe: CFrame, size: Vector3, dst: Instance)
	local basepart = Instance.new("Part")
	basepart.Name = name
	basepart.CFrame = cframe
	basepart.Size = size
	basepart.CastShadow = false
	basepart.Transparency = 1
	basepart.Anchored = true
	basepart.CanCollide = false
	basepart.CanTouch = false
	basepart.CanQuery = false
	basepart.AudioCanCollide = false
	basepart.EnableFluidForces = false

	basepart.Parent = dst

	return basepart
end

local function sidelength(v: number, r: number)
	return 2 * r * math.sin(0.5 * (math.tau / v))
end

--- ### room.luau
---
--- combat encounter room
local room = {
	rootsize = 2 * Vector3.one;

	walltexturecontent = Content.fromUri("rbxassetid://14812249012");
	walltexturecolor = Color3.fromRGB(150, 350, 400);
	walltextureheight = 64.000;
	walltexturetransparency = 0.800;
	wallthickness = 2.000;

	floorbordershading = Enum.AdornShading.Shaded;
	floorborderheight = 0.200;
	floorborderthickness = 1.000;
}

--- creates a room \
--- for square rooms, multiply radius by math.sqrt2 and rotate lookvector by math.pi/4
function room.create(params: {
	at: Vector3;
	lookvector: Vector3;
	radius: number;
	height: number;
	vertices: number;

	dst: Instance?;
	color: Color3?;
	texture: Content?;
})
	local model = Instance.new("Model")
	model.Name = "room" .. tostring(params.radius // 1)
	model.Parent = params.dst or script

	local wall = Instance.new("Folder")
	wall.Name = "wall"
	wall.Parent = model
	
	local floorborder = Instance.new("Folder")
	floorborder.Name = "floorborder"
	floorborder.Parent = model

	local walltexture = Instance.new("Folder")
	walltexture.Name = "walltexture"
	walltexture.Parent = model

	local rootpart = createbasepart("RootPart", CFrame.identity, room.rootsize, model)
	model.PrimaryPart = rootpart

	local v = params.vertices
	local r = params.radius
	local circle = table.create(v)::{Vector3}
	local step = math.tau / v
	local basepartwidth = sidelength(v, r + (0.5 * room.wallthickness))
	local walltexturewidth = sidelength(v, r)
	for i = 0, v - 1, 1 do
		local theta = i * step
		table.insert(circle, Vector3.new(math.cos(theta), 0, math.sin(theta)) * r)
	end

	local basepartoffset = (Vector3.yAxis * 0.5 * params.height) - (Vector3.yAxis * 0.5 * room.rootsize.Y)
	local basepartsize = Vector3.new(basepartwidth, params.height, room.wallthickness)
	local walltextureoffset = (Vector3.yAxis * 0.5 * room.walltextureheight) - (Vector3.yAxis * 0.5 * room.wallthickness)
	local floorborderoffset = (Vector3.yAxis * 0.5 * room.floorborderheight) - (Vector3.yAxis * 0.5 * room.wallthickness)
	local floorbordersize = Vector3.new(sidelength(v, r + (0.5 * room.floorborderthickness)), room.floorborderheight, room.floorborderthickness)

	for i, position in ipairs(circle) do
		local nextposition = circle[i + 1] or circle[1]
		local midpoint = vector.lerp(position::any, nextposition::any, 0.5)
		local direction = vector.cross(vector.normalize(nextposition - position::any)::any, Vector3.yAxis::any)

		local cframe = CFrame.lookAlong(midpoint::any, direction::any)

		createbasepart(
			tostring(i),
			cframe + basepartoffset,
			basepartsize,
			wall
		)

		local imagehandleadornment = Instance.new("ImageHandleAdornment")
		imagehandleadornment.Name = tostring(i)
		imagehandleadornment.CFrame = cframe + walltextureoffset
		imagehandleadornment.Size = Vector2.new(walltexturewidth, room.walltextureheight)
		imagehandleadornment.Color3 = params.color or room.walltexturecolor
		imagehandleadornment.Transparency = room.walltexturetransparency
		imagehandleadornment.ImageContent = params.texture or room.walltexturecontent
		imagehandleadornment.Adornee = rootpart
		imagehandleadornment.Parent = walltexture

		local boxhandleadornment = Instance.new("BoxHandleAdornment")
		boxhandleadornment.Name = tostring(i)
		boxhandleadornment.CFrame = cframe + floorborderoffset
		boxhandleadornment.Size = floorbordersize
		boxhandleadornment.Color3 = params.color or room.walltexturecolor
		boxhandleadornment.Shading = room.floorbordershading
		boxhandleadornment.Adornee = rootpart
		boxhandleadornment.Parent = floorborder
	end

	--- pivot after
	model:PivotTo(CFrame.lookAlong(params.at, params.lookvector))

	return model
end

--- room query comparison function
function room.querycomp(a: Instance, b: Instance)
	return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
end

--- returns sorted list of collidable walls (baseparts) in room `r`
function room.querywalls(r: typeof(room.create(...)))
	local result = r:QueryDescendants("#wall > BasePart")
	table.sort(result, room.querycomp)

	return result
end

--- returns sorted list of wall textures (imagehandleadornments) in room `r`
function room.querywalltextures(r: typeof(room.create(...)))
	local result = r:QueryDescendants("#walltexture > ImageHandleAdornment")
	table.sort(result, room.querycomp)

	return result
end

--- returns sorted list of floor borders (boxhandleadornments) in room `r`
function room.queryfloorborders(r: typeof(room.create(...)))
	local result = r:QueryDescendants("#floorborder > BoxHandleAdornment")
	table.sort(result, room.querycomp)

	return result
end

return room