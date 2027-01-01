--!nocheck
-- Peças básicas do gerador do mapa: sorteio repetível, triângulos feitos de cunhas e a
-- lista de peças. Nada aqui sabe onde as coisas ficam (ver layout.luau).

local roblox = require("@lune/roblox")
local Vector3, CFrame, Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3

local Geometry = {}

-- Mesma semente, mesmo mapa.
function Geometry.random(seed)
	local state = seed
	return function(low, high)
		state = state * 16807 % 2147483647
		return low + (high - low) * state / 2147483647
	end
end

function Geometry.hex(code)
	return Color3.fromRGB(code // 65536, code // 256 % 256, code % 256)
end

function Geometry.shade(color, factor)
	return Color3.new(
		math.clamp(color.R * factor, 0, 1),
		math.clamp(color.G * factor, 0, 1),
		math.clamp(color.B * factor, 0, 1)
	)
end

function Geometry.flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- 1 perto de "center", 0 longe, com passagem suave entre os dois raios.
function Geometry.bump(point, center, inner, outer)
	local t = math.clamp((outer - Geometry.flat(point - center).Magnitude) / (outer - inner), 0, 1)
	return t * t * (3 - 2 * t)
end

function Geometry.lerp(a, b, t)
	return a + (b - a) * t
end

-- Duas cunhas cuja face de cima é o triângulo a, b, c. A espessura vai para baixo.
function Geometry.triangle(a, b, c, thickness)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		a, c = c, a
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b -- "bc" agora é o lado maior, e a altura cai dentro dele
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local sink = (if right.Y > 0 then right else -right) * (-thickness / 2)
	return {
		{
			size = Vector3.new(thickness, height, math.abs(ab:Dot(back))),
			frame = CFrame.fromMatrix((a + b) / 2 + sink, right, up, back),
		},
		{
			size = Vector3.new(thickness, height, math.abs(ac:Dot(back))),
			frame = CFrame.fromMatrix((a + c) / 2 + sink, -right, up, -back),
		},
	}
end

-- Altura do triângulo sobre (x, z), ou nil se o ponto está fora dele.
function Geometry.heightOn(triangle, x, z)
	local a, b, c = triangle[1], triangle[2], triangle[3]
	local d = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
	if math.abs(d) < 1e-9 then
		return nil
	end
	local u = ((b.Z - c.Z) * (x - c.X) + (c.X - b.X) * (z - c.Z)) / d
	local v = ((c.Z - a.Z) * (x - c.X) + (a.X - c.X) * (z - c.Z)) / d
	local w = 1 - u - v
	if u < -1e-6 or v < -1e-6 or w < -1e-6 then
		return nil
	end
	return u * a.Y + v * b.Y + w * c.Y
end

return Geometry
