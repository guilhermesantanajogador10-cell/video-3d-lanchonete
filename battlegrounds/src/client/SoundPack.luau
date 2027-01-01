--!strict
-- GERADO por tools/sounds.py. Não edite: rode o script de novo.
-- Começo e fim, em segundos, de cada som em assets/aurabreak-sons.ogg. Mais de um
-- trecho no mesmo nome são variações.

local SoundPack: { [string]: { { number } } } = {
	Swing = { { 0.2500, 0.4500 }, { 0.7000, 0.9000 }, { 1.1500, 1.3500 } },
	HeavySwing = { { 1.6000, 1.9400 }, { 2.1900, 2.5300 } },
	Hit = { { 2.7800, 3.0200 }, { 3.2700, 3.5100 }, { 3.7600, 4.0000 } },
	HeavyHit = { { 4.2500, 4.8700 }, { 5.1200, 5.7400 } },
	Block = { { 5.9900, 6.2900 } },
	Dash = { { 6.5400, 6.8400 } },
	Burst = { { 7.0900, 7.4900 } },
	Rise = { { 7.7400, 8.2900 } },
	Vanish = { { 8.5400, 8.8200 } },
	Charge = { { 9.0700, 9.5200 } },
	GreatCharge = { { 9.7700, 10.4500 } },
	Beam = { { 10.7000, 11.3000 } },
	GreatBeam = { { 11.5500, 12.6500 } },
	BeamBurst = { { 12.9000, 13.7000 } },
	GreatBeamBurst = { { 13.9500, 15.3500 } },
	Dragon = { { 15.6000, 16.6000 } },
	Counter = { { 16.8500, 17.6000 } },
	Stance = { { 17.8500, 18.4500 } },
	Awaken = { { 18.7000, 20.6000 } },
	TakeOff = { { 20.8500, 21.4000 } },
	Land = { { 21.6500, 22.0000 } },
	Wind = { { 22.2500, 25.2500 } },
	Aura = { { 25.5000, 27.5000 } },
	Volley = { { 27.7500, 28.7300 } },
	Shell = { { 28.9800, 29.5300 } },
	Verdict = { { 29.7800, 30.2000 } },
	Pillar = { { 30.4500, 31.5500 } },
	Implode = { { 31.8000, 32.5800 } },
	Nova = { { 32.8300, 34.0300 } },
	Sphere = { { 34.2800, 34.9799 } },
	SphereBurst = { { 35.2299, 36.7299 } },
	Squeeze = { { 36.9799, 37.2399 }, { 37.4899, 37.7499 } },
	Crash = { { 37.9999, 38.6999 } },
	GreatCrash = { { 38.9499, 40.0499 } },
	Blast = { { 40.2999, 40.6999 } },
	BlastBurst = { { 40.9499, 41.7499 } },
	Roar = { { 41.9999, 42.9999 } },
	Eruption = { { 43.2499, 44.2499 } },
}

return SoundPack
