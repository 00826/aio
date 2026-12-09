--!strict

--- ### pet.luau
---
--- basic pet solver
local pet = {
	boxsize = Vector3.one * 2;
	interpolationbase = 10e-14;

	offsetx = -4;
}

--- creates a pet
function pet.create(t: {meshid: string?, textureid: string?, offset: Vector3?, scale: Vector3?})
	local petpart = Instance.new("Part")
	petpart.Name = "Pet"
	petpart.Size = pet.boxsize
	petpart.Material = Enum.Material.Plastic
	petpart.Shape = Enum.PartType.Ball
	petpart.CastShadow = true
	petpart.EnableFluidForces = false
	petpart.CanCollide = false
	petpart.CanQuery = false
	petpart.CanTouch = false
	petpart.AudioCanCollide = false
	petpart.Anchored = true
	petpart.Massless = true
	petpart.Parent = script

	--- mesh
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = t.meshid or ""
	mesh.TextureId = t.textureid or ""
	mesh.Scale = t.scale or Vector3.one
	mesh.Offset = t.offset or Vector3.zero
	mesh.Parent = petpart

	return petpart
end

--- writes appearance properties to pet `p`
function pet.writemesh(p: typeof(pet.create(...)), t: {meshid: string?, textureid: string?, offset: Vector3?, scale: Vector3?})
	for _, specialmesh in p:QueryDescendants(">SpecialMesh") do
		specialmesh.MeshType = Enum.MeshType.FileMesh
		specialmesh.MeshId = t.meshid or ""
		specialmesh.TextureId = t.textureid or ""
		specialmesh.Offset = t.offset or Vector3.zero
		specialmesh.Scale = t.scale or Vector3.one
	end

	if next(t::any) == nil then
		p.Transparency = 1
	else
		p.Transparency = 0
	end
end

--- returns y-offset of pet wrt elapsed time `t` \
--- for procedural hopping when pet is in motion \
--- speed is typically 16 \
--- amplitude is typically 0.5
function pet.readoffsety(t: number, speed: number, amplitude: number)
	return (math.sin(t * speed) + (0.5 * pet.boxsize.Y)) * amplitude
end

--- returns x-rotation of pet wrt elapsed time `t` \
--- for procedural back-and-forth rocking when pet is in motion \
--- speed is typically 16 \
--- angle is typically math.pi/8
function pet.readrotationx(t: number, speed: number, angle: number)
	return (math.cos(t * speed) - 0.5) * angle
end

--- returns framerate-independent interpolant
function pet.i(dt: number)
	return 1 - (pet.interpolationbase ^ dt)
end

return pet