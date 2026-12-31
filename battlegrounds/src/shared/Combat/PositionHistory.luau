--!strict
-- Buffer circular de posições para compensação de latência. Não aloca em regime.

local CAPACITY = 32 -- ~0,5 s a 60 Hz

export type History = {
	times: { number },
	frames: { CFrame },
	head: number,
	count: number,
}

local PositionHistory = {}

function PositionHistory.new(): History
	return {
		times = table.create(CAPACITY, 0),
		frames = table.create(CAPACITY, CFrame.identity),
		head = 0,
		count = 0,
	}
end

function PositionHistory.push(history: History, time: number, frame: CFrame)
	history.head = history.head % CAPACITY + 1
	history.times[history.head] = time
	history.frames[history.head] = frame
	history.count = math.min(history.count + 1, CAPACITY)
end

function PositionHistory.clear(history: History)
	history.head = 0
	history.count = 0
end

-- Posição no instante pedido, interpolada; fora do intervalo devolve a ponta.
function PositionHistory.at(history: History, time: number): CFrame?
	if history.count == 0 then
		return nil
	end
	local newer = history.head
	if time >= history.times[newer] then
		return history.frames[newer]
	end
	for step = 1, history.count - 1 do
		local older = (history.head - step - 1) % CAPACITY + 1
		if history.times[older] <= time then
			local span = history.times[newer] - history.times[older]
			local alpha = if span > 0 then (time - history.times[older]) / span else 1
			return history.frames[older]:Lerp(history.frames[newer], alpha)
		end
		newer = older
	end
	return history.frames[newer]
end

return PositionHistory
