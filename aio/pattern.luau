--!strict

local TweenService = game:GetService("TweenService")

local function tween(object: Instance, properties: {[string]: any}, time: number, style: Enum.EasingStyle?, ...)
	TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Linear, ...), properties):Play()
end

--- ### pattern.luau
---
--- pattern choreography for squares, rectangles, circles, cones
local pattern = {
	backgroundcolor = Color3.fromRGB(255, 85, 85);
	backgroundtransparency = 0.667;
	backgroundthickness = 0.050;
	bordercolor = Color3.fromRGB(255, 85, 85);
	bordertransparency = 0.000;
	borderthickness = 0.250;
	fillcolor = Color3.fromRGB(255, 255, 255);
	filltransparency = 0.000;
	fillthickness = 0.250;

	cylindertilt = CFrame.fromOrientation(math.pi/2, 0, 0);

	adornee = workspace.Terrain;
	dst = workspace.Terrain;

	halfcardinals = {
		Vector3.new(0.5, 0, 0);
		Vector3.new(-0.5, 0, 0);
		Vector3.new(0, 0, 0.5);
		Vector3.new(0, 0, -0.5);
	};
}

--- creates a square pattern
function pattern.square(params: {
	position: Vector3;
	lookvector: Vector3;
	size: Vector3;
	prefill: Vector3;
})
	local cframe = CFrame.lookAlong(params.position, params.lookvector)
	local background = Instance.new("BoxHandleAdornment")
	background.Name = "background"
	background.CFrame = cframe
	background.Size = (params.size * Vector3.new(1, 0, 1)) + (pattern.backgroundthickness * Vector3.yAxis)
	background.Color3 = pattern.backgroundcolor
	background.Transparency = pattern.backgroundtransparency
	background.Adornee = pattern.adornee
	background.Parent = pattern.dst

	local result = {
		background = background;
		border1 = nil :: BoxHandleAdornment?; --- +x
		border2 = nil :: BoxHandleAdornment?; --- -x
		border3 = nil :: BoxHandleAdornment?; --- +z
		border4 = nil :: BoxHandleAdornment?; --- -z
		fill1 = nil :: BoxHandleAdornment?;
		fill2 = nil :: BoxHandleAdornment?;
		fill3 = nil :: BoxHandleAdornment?;
		fill4 = nil :: BoxHandleAdornment?;

		position = params.position;
		lookvector = params.lookvector;
		size = params.size;
		prefill = params.prefill;
	}

	for i, vec in ipairs(pattern.halfcardinals) do
		local border = Instance.new("BoxHandleAdornment")
		border.Name = "border" .. tostring(i)
		border.Color3 = pattern.bordercolor
		border.Transparency = pattern.bordertransparency
		border.Adornee = pattern.adornee
		border.Parent = pattern.dst

		local fill = Instance.new("BoxHandleAdornment")
		fill.Size = Vector3.zero
		fill.Name = "fill" .. tostring(i)
		fill.Color3 = pattern.fillcolor
		fill.Transparency = pattern.filltransparency
		fill.Adornee = pattern.adornee
		fill.Parent = pattern.dst
		
		local thicknessvector = Vector3.one * pattern.borderthickness

		if i < 3 then
			--- SIDES
			--- use +/-x
			border.CFrame = cframe * (CFrame.new(vec * params.size.X))
			border.Size = thicknessvector + (Vector3.zAxis * params.size.Z)
		else
			--- FRONTS
			--- use +/-z
			border.CFrame = cframe * (CFrame.new(vec * params.size.Z))
			border.Size = thicknessvector + (Vector3.xAxis * params.size.X)
		end
		
		fill.CFrame = border.CFrame.Rotation + (border.CFrame.Y * Vector3.yAxis)

		result["border" .. tostring(i)] = border
		result["fill" .. tostring(i)] = fill
	end

	return result
end

--- tweens fill adornments toward border adornments of square `s` in time `t`
function pattern.squaretween(s: typeof(pattern.square(...)), t: number)
	local width = s.size.X
	local depth = s.size.Z

	local prewidth = s.prefill.X * width
	local predepth = s.prefill.Z * depth

	for j, halfcardinal in ipairs(pattern.halfcardinals) do
		local border: BoxHandleAdornment = s["border" .. tostring(j)]
		local fill: BoxHandleAdornment = s["fill" .. tostring(j)]

		local cframe = CFrame.identity
		local size = Vector3.zero
		
		if j < 3 then
			--- SIDES
			--- extend z size wrt predepth
			--- extend x cframe wrt prewidth
			size = Vector3.new(pattern.fillthickness, pattern.fillthickness, pattern.fillthickness + predepth)
			cframe = CFrame.new(halfcardinal.X * prewidth, 0, 0)
		else
			--- FRONTS
			--- extend x size wrt prewidth
			--- extend z cframe wrt predepth
			size = Vector3.new(pattern.fillthickness + prewidth, pattern.fillthickness, pattern.fillthickness)
			cframe = CFrame.new(0, 0, halfcardinal.Z * predepth)
		end

		fill.CFrame = border.CFrame.Rotation * cframe
		fill.Size = size

		tween(fill, {
			CFrame = border.CFrame;
			Size = border.Size;
		}, t)
	end
end

--- resizes and repositions fill adornments toward border adornments of square `s` at interpolant `i`
function pattern.squaredraw(s: typeof(pattern.square(...)), i: number)
	local background = s.background

	local width = s.size.X
	local depth = s.size.Z

	local prewidth = s.prefill.X * width
	local predepth = s.prefill.Z * depth

	local drawcframe = CFrame.lookAlong(s.position, s.lookvector)
	--- update position/lookvector/size
	background.CFrame = drawcframe
	background.Size = (s.size * Vector3.new(1, 0, 1)) + (pattern.backgroundthickness * Vector3.yAxis)
	background.Transparency = pattern.backgroundtransparency
	
	for j, halfcardinal in ipairs(pattern.halfcardinals) do
		local border: BoxHandleAdornment = s["border" .. tostring(j)]::any
		local fill: BoxHandleAdornment = s["fill" .. tostring(j)]::any

		local cframe = CFrame.identity
		local size = Vector3.zero
		
		if j < 3 then
			--- SIDES
			--- extend z size wrt predepth
			--- extend x cframe wrt prewidth
			size = Vector3.new(pattern.fillthickness, pattern.fillthickness, pattern.fillthickness + predepth)
			cframe = CFrame.new(halfcardinal.X * prewidth, 0, 0)
		else
			--- FRONTS
			--- extend x size wrt prewidth
			--- extend z cframe wrt predepth
			size = Vector3.new(pattern.fillthickness + prewidth, pattern.fillthickness, pattern.fillthickness)
			cframe = CFrame.new(0, 0, halfcardinal.Z * predepth)
		end

		fill.CFrame = (border.CFrame.Rotation * cframe):Lerp(border.CFrame, i)
		fill.Size = vector.lerp(size::any, border.Size::any, i)::any
	end
end

--- creates a circle pattern \
--- angle arg is in degrees
function pattern.circle(params: {
	position: Vector3;
	lookvector: Vector3;
	radius: number;
	innerradius: number;
	angle: number;
})
	local result = {
		background = nil :: CylinderHandleAdornment?;
		border1 = nil :: BoxHandleAdornment?; --- +x
		border2 = nil :: BoxHandleAdornment?; --- -x
		border3 = nil :: CylinderHandleAdornment?; --- +z
		border4 = nil :: CylinderHandleAdornment?; --- -z
		fill = nil :: CylinderHandleAdornment?;

		position = params.position;
		lookvector = params.lookvector;
		radius = params.radius;
		innerradius = params.innerradius;
		angle = params.angle;
	}
	local cframe = CFrame.lookAlong(params.position, params.lookvector)
	local rotation = pattern.cylindertilt * CFrame.fromOrientation(0, 0, -math.pi/2 + math.rad(-0.5 * params.angle))
	local halfwidth = 0.5 * pattern.borderthickness

	local background = Instance.new("CylinderHandleAdornment")
	background.Name = "background"
	background.CFrame = cframe * rotation
	background.Radius = params.radius
	background.InnerRadius = math.max(0, params.innerradius)
	background.Height = pattern.backgroundthickness
	background.Angle = params.angle
	background.Color3 = pattern.backgroundcolor
	background.Transparency = pattern.backgroundtransparency
	background.Adornee = pattern.adornee
	background.Parent = pattern.dst

	result.background = background

	for i = -1, 1, 2 do
		local thisrotation = CFrame.fromOrientation(0, math.rad(i * 0.5 * params.angle), 0)
		local border = Instance.new("BoxHandleAdornment")
		border.Name = "border" .. tostring(i == -1 and 2 or 1)
		border.Color3 = pattern.bordercolor
		border.Transparency = pattern.bordertransparency
		border.Adornee = pattern.adornee
		border.Parent = pattern.dst

		border.CFrame = cframe * thisrotation * CFrame.new(0, 0, -math.lerp(params.innerradius, params.radius, 0.5))
		border.Size = Vector3.new(pattern.borderthickness, pattern.borderthickness, pattern.borderthickness + params.radius - params.innerradius)

		border.Visible = params.angle < 360

		result["border" .. tostring(i == -1 and 2 or 1)] = border
	end

	local border3 = Instance.new("CylinderHandleAdornment")
	border3.Name = "border3"
	border3.CFrame = cframe * rotation
	border3.Color3 = pattern.bordercolor
	border3.Transparency = pattern.bordertransparency
	border3.Radius = params.radius + halfwidth
	border3.InnerRadius = math.max(0, params.radius - halfwidth)
	border3.Height = pattern.borderthickness
	border3.Angle = params.angle
	border3.Adornee = pattern.adornee
	border3.Parent = pattern.dst

	result.border3 = border3

	local border4 = Instance.new("CylinderHandleAdornment")
	border4.Name = "border4"
	border4.CFrame = cframe * rotation
	border4.Color3 = pattern.bordercolor
	border4.Transparency = pattern.bordertransparency
	border4.Radius = params.innerradius + halfwidth
	border4.InnerRadius = math.max(0, params.innerradius - halfwidth)
	border4.Height = pattern.borderthickness
	border4.Angle = params.angle
	border4.Adornee = pattern.adornee
	border4.Parent = pattern.dst

	border4.Visible = params.innerradius > 0
	result.border4 = border4

	local fill = Instance.new("CylinderHandleAdornment")
	fill.Name = "fill"
	fill.CFrame = cframe * rotation
	fill.Color3 = pattern.fillcolor
	fill.Transparency = pattern.filltransparency
	fill.Radius = params.innerradius + halfwidth
	fill.InnerRadius = math.max(0, params.innerradius - halfwidth)
	fill.Height = pattern.fillthickness
	fill.Angle = params.angle
	fill.Adornee = pattern.adornee
	fill.Parent = pattern.dst

	result.fill = fill

	return result
end

--- tweens fill adornment toward border3 (outer radius) adornment of circle `c` in time `t`
function pattern.circletween(c: typeof(pattern.circle(...)), t: number)
	local fill = c.fill

	local halfwidth = 0.5 * pattern.borderthickness

	;(fill::any).Radius = c.innerradius + halfwidth
	;(fill::any).InnerRadius = math.max(0, c.innerradius - halfwidth)

	tween(fill::any, {
		Radius = c.radius + halfwidth;
		InnerRadius = math.max(0, c.radius - halfwidth);
	}, t)
end

--- resizes and repositions fill adornment toward border3 (outer radius) adornment of circle `c` at interpolant `i`
function pattern.circledraw(c: typeof(pattern.circle(...)), i: number)
	local fill = c.fill::any
	local background = c.background::any
	local border1 = c.border1::any
	local border2 = c.border2::any
	local border3 = c.border3::any
	local border4 = c.border4::any

	local cframe = CFrame.lookAlong(c.position, c.lookvector)
	local halfwidth = 0.5 * pattern.borderthickness

	local drawcframe = CFrame.lookAlong(c.position, c.lookvector)
	local drawrotation = pattern.cylindertilt * CFrame.fromOrientation(0, 0, -math.pi/2 + math.rad(-0.5 * c.angle))

	local drawradius = c.radius
	local drawinnerradius = math.max(0, c.innerradius)
	local drawradiusprogress = math.lerp(drawinnerradius, drawradius, i)

	background.CFrame = drawcframe * drawrotation
	background.Radius = drawradius
	background.InnerRadius = drawinnerradius
	
	local thissize = Vector3.new(pattern.borderthickness, pattern.borderthickness, pattern.borderthickness + c.radius - c.innerradius)
	local thisdepth = CFrame.new(0, 0, -math.lerp(c.innerradius, c.radius, 0.5))
	border1.CFrame = cframe * CFrame.fromOrientation(0, math.rad(-0.5 * c.angle), 0) * thisdepth
	border1.Size = thissize
	border2.CFrame = cframe * CFrame.fromOrientation(0, math.rad(0.5 * c.angle), 0) * thisdepth
	border2.Size = thissize

	border3.CFrame = drawcframe * drawrotation
	border3.Radius = c.radius + halfwidth
	border3.InnerRadius = math.max(0, c.radius - halfwidth)

	border4.CFrame = drawcframe * drawrotation
	border4.Radius = c.innerradius + halfwidth
	border4.InnerRadius = math.max(0, c.innerradius - halfwidth)

	fill.CFrame = drawcframe * drawrotation
	fill.Radius = drawradiusprogress + halfwidth
	fill.InnerRadius = math.max(0, drawradiusprogress - halfwidth)
end

function pattern.destroy(p: {[string]: HandleAdornment})
	for k, handleadornment in p do
		if handleadornment:IsA("HandleAdornment") then
			handleadornment.Adornee = nil::any
			handleadornment:Destroy()
		end
	end

	table.clear(p)
end

return pattern