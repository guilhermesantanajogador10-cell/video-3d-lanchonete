--!nocheck
-- Procura o combo de maior dano de um kit no núcleo puro: a vítima está sempre ao
-- alcance e nunca fica livre entre um acerto e o seguinte. Cada golpe entra no primeiro
-- instante que as regras deixam, ou no primeiro depois de cada acerto a mais do golpe em
-- curso; isso inclui emendar quando ele acaba sozinho. Em voo os M1 causam o mesmo dano
-- com menos stun, e por isso não entram na busca.
-- Um projétil passa pela vítima uma vez só: de cada golpe valem os acertos que alcançam
-- uma mesma distância, a melhor delas.

local STEP = 1 / 60
local ATTACKER, VICTIM = 1, 2

return function(shared, load)
	local CombatCore = load(shared.Combat.CombatCore)

	local BODY = load(shared.Combat.Hitbox).BODY_RADIUS

	-- Acertos que não pegam quem está na melhor distância do golpe.
	local function outOfReach(kit)
		local missed = {}
		for _, set in { kit.abilities, kit.ultimate } do
			for _, attack in set do
				local function missing(distance)
					local list, damage = {}, 0
					for _, hit in attack.hits do
						if math.abs(-hit.offset.Z - distance) > hit.size.Z / 2 + BODY then
							list[hit] = true
						else
							damage += hit.damage
						end
					end
					return list, damage
				end
				local most, list = -1, {}
				for distance = 2, 80 do
					local now, damage = missing(distance)
					if damage > most then
						most, list = damage, now
					end
				end
				for hit in list do
					missed[hit] = true
				end
			end
		end
		return missed
	end

	local function copyFighter(f)
		local copy = table.clone(f)
		copy.cooldowns, copy.combo = table.clone(f.cooldowns), table.clone(f.combo)
		if f.action then
			copy.action = table.clone(f.action)
			copy.action.struck = {}
			for index, struck in f.action.struck do
				copy.action.struck[index] = table.clone(struck)
			end
		end
		return copy
	end

	local function copyCore(core)
		local copy = table.clone(core)
		copy.pending = {}
		copy.fighters = { copyFighter(core.fighters[ATTACKER]), copyFighter(core.fighters[VICTIM]) }
		return copy
	end

	local DASH = { name = "dash", into = "Dash", intent = { kind = "Dash", direction = "Left" } }
	local ULTIMATE = { name = "Ultimate", intent = { kind = "Ultimate" } }
	local JAB = { into = "Basic", intent = { kind = "Basic", jumpHeld = false, airborne = false } }
	local LAST = {
		JAB,
		{ into = "Basic", intent = { kind = "Basic", jumpHeld = true, airborne = false } },
		{ into = "Basic", intent = { kind = "Basic", jumpHeld = false, airborne = true } },
	}
	local ABILITIES = {}
	for slot = 1, 4 do
		ABILITIES[slot] = { into = "Ability", intent = { kind = "Ability", slot = slot } }
	end

	-- mode: "normal", "ultimate" (já ativada) ou "virada" (ativada no meio do combo).
	local function best(kit, mode)
		local record = { damage = 0, moves = {}, time = 0 }
		local nodes = 0
		local missed = outOfReach(kit)
		local victimKit = table.clone(kit)
		victimKit.maxHealth = 1e6

		local function choices(f, now)
			local list = {}
			if mode == "virada" and f.ultimateEnds == 0 then
				table.insert(list, ULTIMATE)
			end
			for _, ability in ABILITIES do
				table.insert(list, ability)
			end
			if f.chainStep == 3 and now <= f.chainExpires then
				for _, basic in LAST do
					table.insert(list, basic)
				end
			else
				table.insert(list, JAB)
			end
			table.insert(list, DASH)
			return list
		end

		local function isOpen(f, choice, now)
			if f.state == "Free" then
				return true
			end
			local rule = f.action and choice.into and f.action.attack.cancels[choice.into]
			return rule ~= nil and now >= f.action.startedAt + rule.at
		end

		local explore
		explore = function(core, now, moves, firstAt)
			nodes += 1
			local f, victim = core.fighters[ATTACKER], core.fighters[VICTIM]
			local tried, landed = {}, victim.combo.hits
			while true do
				now += STEP
				local before = victim.health
				CombatCore.tick(core, now)
				if victim.health < before then
					firstAt = firstAt or now
					local damage = victimKit.maxHealth - victim.health
					local gain = damage - record.damage
					if gain > 1e-6 or (gain > -1e-6 and #moves < #record.moves) then
						record.damage, record.moves, record.time = damage, moves, now - firstAt
					end
				end
				if victim.combo.hits > landed then
					landed = victim.combo.hits
					table.clear(tried)
				end
				if (firstAt and victim.state ~= "Stunned") or (not firstAt and f.state == "Free") then
					return
				end
				if firstAt then
					for _, choice in choices(f, now) do
						if not tried[choice] and isOpen(f, choice, now) then
							local branch = copyCore(core)
							if CombatCore.request(branch, ATTACKER, choice.intent, now) == "Started" then
								tried[choice] = true
								local after = table.clone(moves)
								local action = branch.fighters[ATTACKER].action
								table.insert(after, if action then action.attack.id:match("%.(.+)$") else choice.name)
								explore(branch, now, after, firstAt)
							end
						end
					end
				end
			end
		end

		for _, opener in { JAB, ABILITIES[1], ABILITIES[2], ABILITIES[3], ABILITIES[4] } do
			local core = CombatCore.new({
				findTargets = function(id, hit)
					return if id == ATTACKER and not missed[hit] then { { id = VICTIM, facingAttacker = true } } else {}
				end,
			}, function() end)
			CombatCore.add(core, ATTACKER, kit, 0)
			CombatCore.add(core, VICTIM, victimKit, 0)
			CombatCore.tick(core, 0)
			if mode == "ultimate" then
				CombatCore.setUltimate(core, ATTACKER, math.huge)
			elseif mode == "virada" then
				CombatCore.setMeter(core, ATTACKER, 100)
			end
			if CombatCore.request(core, ATTACKER, opener.intent, 0) == "Started" then
				explore(core, 0, { core.fighters[ATTACKER].action.attack.id:match("%.(.+)$") }, nil)
			end
		end
		record.nodes = nodes
		return record
	end

	return { best = best }
end
