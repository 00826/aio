--!strict

local random = Random.new()

local function nextvaluefromweightedtable<T>(t: { { key: string, weight: number } & T }, R: Random?): T?
	if #t < 0 then
		return nil
	else
		local sum = 0
		for _, entry in ipairs(t) do
			sum += entry.weight
		end

		local roll, passed = (R or random):NextNumber(0, sum), 0
		for _, entry in ipairs(t) do
			passed += entry.weight

			if roll <= passed then
				return entry
			end
		end

		return nil
	end
end

--- ### forecast.luau
---
--- global weather, day/night cycle solver
local forecast = {
	--- interval, in minutes, where weather is subject to change
	weatherinterval = 30;
	scenes = {
		clear = {
			name = "clear";
			rain = false;
			lighting = {
				Brightness = 2;
				FogColor = Color3.fromRGB(153, 186, 217);
				FogStart = 512;
				FogEnd = 2048;
			};
			clouds = {
				Cover = 0;
				Density = 0;
				Color = Color3.fromRGB(300, 300, 300);
			};
		};
		foggy = {
			name = "foggy";
			rain = false;
			lighting = {
				Brightness = 2;
				FogColor = Color3.fromRGB(153, 186, 217);
				FogStart = 128;
				FogEnd = 1024;
			};
			clouds = {
				Cover = 0.9;
				Density = 0.1;
				Color = Color3.fromRGB(300, 300, 300);
			};
		};
		rainy = {
			name = "rainy";
			rain = true;
			lighting = {
				Brightness = 1.5;
				FogColor = Color3.fromRGB(153, 186, 217);
				FogStart = 64;
				FogEnd = 1024;
			};
			clouds = {
				Cover = 1;
				Density = 0.1;
				Color = Color3.fromRGB(300, 300, 300);
			};
		};
	};
	weatherweights = {
		{ key = "clear"; weight = 1.000; };
		{ key = "foggy"; weight = 0.200; };
		{ key = "rainy"; weight = 0.200; };
	};

	dayphaseinterval = "hour";
	phases = {
		day	= {
			range = {0, 2700};
			times = {6, 18};
		};
		night = {
			range = {2700, 3600};
			times = {18, 30};
		};
	};
}

--- returns weighted table result describing weather at current time \
--- note `seed = net.timestamp(net.s(), forecast.weatherinterval).seed`
function forecast.weather(seed: number)
	local weights = forecast.weatherweights

	local R = Random.new(seed)
	local value

	if value then
		value = nextvaluefromweightedtable(weights, R)
	else
		warn(weights, "empty weight table")
	end

	return value
end

--- returns \
--- `string phase key` \
--- `number lighting.clocktime` \
--- note `time = net.timestamp(net.s(), forecast.dayphaseinterval).change`
function forecast.timeofday(time: number)
	local cycletime = (3600 - time)
	local key: string?
	local clocktime: number?

	for phasekey, phasevalue in forecast.phases::any do
		local range, times = phasevalue.range, phasevalue.times
		if cycletime >= range[1] and cycletime <= range[2] then
			key = phasekey
			clocktime = math.lerp(times[1], times[2], math.map(cycletime, range[1], range[2], 0, 1)) % 24

			break
		end
	end

	return key, clocktime
end

return forecast