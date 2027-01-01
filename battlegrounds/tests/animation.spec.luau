--!nocheck
return function(shared, load, t)
	local PoseMath = load(shared.Animation.PoseMath)
	local Clips = load(shared.Animation.Clips)
	local Joints = load(shared.Rig.Joints)
	local Kits = load(shared.Characters.Kits)
	local Codec = load(shared.Network.IntentCodec)
	local Limiter = load(shared.Network.RateLimiter)
	local Config = load(shared.Config.Combat)

	print("Animação")

	local function attacks(kit)
		local list = table.clone(kit.basics.chain)
		table.move(kit.basics.air, 1, #kit.basics.air, #list + 1, list)
		table.insert(list, kit.basics.uppercut)
		table.insert(list, kit.basics.downslam)
		return list
	end

	-- Os básicos são comuns a todos os personagens; um clipe só não serve a dois golpes.
	t.test("todo golpe tem clipe próprio com a mesma duração", function()
		local used = {}
		for _, kit in Kits.all() do
			local seen = {}
			for _, attack in attacks(kit) do
				local step = attack.id:match("%.(.+)$")
				local clip = Clips.clips[attack.clip]
				t.truthy(clip, `falta o clipe {attack.clip}`)
				t.near(clip.length, attack.duration, 1e-6, attack.clip)
				t.truthy(not seen[attack.clip], `{attack.clip} repetido em {kit.id}`)
				t.truthy((used[attack.clip] or step) == step, `{attack.clip} serve a dois golpes`)
				seen[attack.clip], used[attack.clip] = true, step
			end
		end
	end)

	t.test("quadro de impacto coincide com a hitbox", function()
		for _, kit in Kits.all() do
			for _, attack in attacks(kit) do
				local best = math.huge
				for _, key in Clips.clips[attack.clip].keys do
					best = math.min(best, math.abs(key.time - attack.hits[1].at))
				end
				t.truthy(best <= 1 / 60, `{attack.clip}: {best * 1000} ms fora do impacto`)
			end
		end
	end)

	t.test("dash: clipe e movimento duram o mesmo", function()
		for direction, spec in Config.Dash do
			t.near(Clips.clips[`Dash{direction}`].length, spec.duration, 1e-6, direction)
		end
	end)

	t.test("nenhuma pose tem NaN, e as poses-chave estão em ordem", function()
		local pose = PoseMath.newPose()
		for name, clip in Clips.clips do
			local previous = -1
			for _, key in clip.keys do
				t.truthy(key.time > previous, `{name} fora de ordem`)
				previous = key.time
			end
			for step = 0, 20 do
				PoseMath.sample(clip, clip.length * step / 20, pose)
				for channel = 1, PoseMath.CHANNELS do
					t.truthy(pose[channel] == pose[channel] and pose[channel] ~= nil, `{name} canal {channel}`)
				end
			end
		end
	end)

	t.test("giro completo volta pelo caminho curto", function()
		local pose, target = PoseMath.newPose(), PoseMath.newPose()
		pose[2], target[2] = 332, -28
		PoseMath.blend(pose, target, 0.5)
		t.near(pose[2], 332, 1e-6)
	end)

	t.test("soco reto aponta para a frente mesmo com o tronco girado", function()
		-- Monta a corrente de juntas como o motor do Roblox faz.
		local pose = PoseMath.newPose()
		PoseMath.sample(Clips.clips.M1_1, 0.13, pose)
		local root = PoseMath.root(pose)
		local inverse = root.Rotation:Inverse()
		local torso = CFrame.new() * Joints.list[1].c0 * Joints.toTransform(Joints.list[1], root) * Joints.list[1].c1:Inverse()
		local shoulder = Joints.list[3]
		local arm = torso * shoulder.c0 * Joints.toTransform(shoulder, PoseMath.limb(pose, inverse, 3)) * shoulder.c1:Inverse()
		local fist = arm * Vector3.new(0, -1, 0)
		t.truthy(fist.Z < -1.8, `punho em Z {fist.Z}`)
		t.near((arm.Rotation * Vector3.new(0, -1, 0)).Z, -1, 0.02, "direção do braço")
	end)

	print("Rede")

	t.test("codificar e decodificar devolve a mesma entrada", function()
		for _, intent in {
			{ kind = "Basic", jumpHeld = true, airborne = false },
			{ kind = "Ability", slot = 3 },
			{ kind = "Dash", direction = "Left" },
			{ kind = "Block", held = false },
			{ kind = "Ultimate" },
			{ kind = "Flight", on = true },
			{ kind = "Flight", on = false },
		} do
			local decoded = Codec.decode(Codec.encode(intent))
			for key, value in intent do
				t.equal(decoded[key], value, key)
			end
		end
	end)

	t.test("valores hostis são recusados", function()
		for _, value in { 0, 5, -1, 1.5, 0 / 0, math.huge, "1", true, {} } do
			t.equal(Codec.decode(2, value), nil, tostring(value))
			t.equal(Codec.decode(3, value), nil, tostring(value))
		end
		for _, value in { 0, 1, "true", {} } do
			t.equal(Codec.decode(6, value), nil, tostring(value))
		end
		t.equal(Codec.decode(6, nil), nil)
		t.equal(Codec.decode(1, nil), nil)
		t.equal(Codec.decode(99, 1), nil)
		t.equal(Codec.decode(nil, nil), nil)
	end)

	t.test("limite de taxa: rajada, recusa e recuperação", function()
		local limiter = Limiter.new(10, 5)
		for _ = 1, 5 do
			t.truthy(Limiter.allow(limiter, "a", 0))
		end
		t.equal(Limiter.allow(limiter, "a", 0), false)
		t.equal(Limiter.allow(limiter, "b", 0), true, "outro jogador")
		t.equal(Limiter.allow(limiter, "a", 0.11), true)
	end)
end
