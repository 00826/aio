--!strict

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local isserver = RunService:IsServer()

--- ### metrics.luau
---
--- game-specific metrics
local metrics = {
	datastore = nil::DataStore?;
	datastorekey = "aio_metrics";

	cache = {}::{[string]: { scope: string, name: string, interval: number, buckets: {number} }};

	timestampid = "day";
	interval = 60;
}

--- publishes `h` to its associated global histogram \
--- `string key`: ideally a formatted (string) timestamp \
--- `boolean? clear`: clear histogram bucket if success
function metrics.publish(key: string, clear: boolean?)
	assert(isserver)
	local datastore = metrics.datastore
	assert(datastore)

	local updateasyncsuccess, updateasyncerror = pcall(
		datastore.UpdateAsync,
		datastore,
		key,
		function(histograms: {[string]: typeof(metrics.createhistogram("", "", 0))}?)
			if histograms then
				for scope, h in metrics.cache do
					local global = histograms[scope]
					if global then
						for i, v in ipairs(h.buckets) do
							if not global.buckets[i] then
								global.buckets[i] = 0
							end
							
							global.buckets[i] += v
						end
					else
						histograms[scope] = h
					end
				end

				return histograms
			else
				return metrics.cache
			end
		end
	)
	if updateasyncsuccess then
		--- ok
		if clear == true then
			for scope, h in metrics.cache do
				table.clear(h.buckets)
			end
		end
	else
		warn(string.format("[metrics.publish()]: updateasyncerror '%s'", updateasyncerror))
	end
end

function metrics.createhistogram(scope: string, name: string, interval: number)
	return {
		name = name;
		scope = scope;
		interval = interval;
		buckets = table.create(0, 0);
	}
end

function metrics.histogramincr(h: typeof(metrics.createhistogram(...)), value: number)
	local i = 1 + (value // h.interval)
	for j = 1, i do
		if not h.buckets[j] then
			h.buckets[j] = 0
		end

		if i == j then
			h.buckets[j] += 1
		end
	end
end

function metrics.histogramread(h: typeof(metrics.createhistogram(...)))
	local buckets = h.buckets
	local interval = h.interval
	
	--- solve samples, median
	local samples = 0
	local median = 0
	local mtable = {}
	local toconcat = {}

	for i, v in ipairs(buckets) do
		samples += v
		
		local t = table.create(v, (i - 1) * interval)
		table.move(t, 1, #t, #mtable + 1, mtable)
	end
	
	for i, v in ipairs(buckets) do
		toconcat[i] = string.format("%d(%.2f)", v, v / samples)
	end
	
	local len = #mtable
	local midpoint = len // 2
	if len > 1 then
		if len % 2 == 0 then
			median = 0.5 * (mtable[midpoint] + mtable[midpoint + 1])
		else
			median = mtable[midpoint]
		end
	else
		median = mtable[1]
	end
	
	return string.format("%s\nsamples=%d, interval=%.3f, median=%.3f\nhistogram=[%s]", h.name, samples, interval, median, table.concat(toconcat, " "))
end

if isserver then
	metrics.datastore = DataStoreService:GetDataStore(metrics.datastorekey)
end

return metrics