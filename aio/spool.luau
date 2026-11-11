--!strict

local RunService = game:GetService("RunService")

--- ### spool.luau
---
--- item scrolling spool
local spool = {}

--- creates a spool
function spool.create()
	return {
		--- heartbeat connection
		connection = nil::RBXScriptConnection?;
		--- time of first input hold (for spool elapsed/windup)
		start = 0;
		--- time of most recent input hold (for spool debounce)
		recent = 0;
		--- time to hit raterange[2]
		tomaxrate = 500;
		--- time between scrolls
		raterange = {200, 100};
		--- actuation value (for 0,1 inputs) \
		--- resets if input is below \
		--- activates if input is above
		deadzone = 0.2;
	}
end

function spool.connect(
	s: typeof(spool.create()),
	state: boolean,
	readinputvector: (() -> Vector3)?,
	callback: ((direction: Vector3) -> ())?
)
	if s.connection then
		s.connection:Disconnect()
		s.connection = nil
		s.start = 0
		s.recent = 0
	end

	if state == true then
		assert(readinputvector)
		assert(callback)

		s.connection = RunService.Heartbeat:Connect(function(dt: number)
			local now = os.clock() * 1000

			local inputvector = readinputvector()

			if vector.magnitude(inputvector::any) < s.deadzone then
				--- at rest
				s.start = 0
				s.recent = 0
			else
				if s.start == 0 then
					--- start from rest
					s.start = now
				else
					local elapsed = now - s.start
					local rate = math.lerp(
						s.raterange[1],
						s.raterange[2],
						math.clamp(elapsed, 0, s.tomaxrate) / s.tomaxrate
					)
					local elapsedsincelastscroll = now - s.recent
					if elapsedsincelastscroll >= rate then
						s.recent = now
						
						callback(inputvector)
					end
				end
			end
		end)
	end
end

return spool