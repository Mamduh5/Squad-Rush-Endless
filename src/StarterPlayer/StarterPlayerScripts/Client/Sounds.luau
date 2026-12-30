--!strict
-- Roblox licensed library: effects by Pro Sound Effects, music by Kosinus and KPM (APM Music).
return {
	music = {
		battle = 1839465913, -- "Battle Action"
		lobby = 1842285773, -- "The Cactus Kid"
	},
	clips = {
		rifle = { id = 9114727268, volume = 0.22, voices = 4, vary = 0.05, to = 0.6 },
		machinegun = { id = 9114727096, volume = 0.15, voices = 6, speed = 1.2, vary = 0.07, to = 0.4 },
		shotgun = { id = 9117399569, volume = 0.38, voices = 3, speed = 0.78, vary = 0.05, to = 0.9, also = { { "pump", 0.17 } } },
		pump = { id = 9119717529, volume = 0.3, voices = 2, speed = 0.7, vary = 0.05 },
		sniper = { id = 9114727268, volume = 0.5, voices = 3, speed = 0.52, vary = 0.03, also = { { "thump", 0 }, { "pump", 0.38 } } },
		thump = { id = 9116477061, volume = 0.3, voices = 3, speed = 2.2, vary = 0.06, to = 1.2 },
		boom = { id = 9116476627, volume = 0.75, voices = 3, speed = 1.25, vary = 0.05 },
		rocket = { id = 9117399569, volume = 0.3, voices = 3, speed = 1.35, vary = 0.05, to = 0.7 },
		blast = { id = 9117399569, volume = 0.3, voices = 4, speed = 0.55, vary = 0.08, also = { { "thump", 0 } } },
		tank = { id = 9117399569, volume = 0.5, voices = 2, speed = 0.4, vary = 0.04, also = { { "boom", 0 } } },
		shellHit = { id = 9113524242, volume = 0.55, voices = 2, speed = 1.05, vary = 0.06, also = { { "clatter", 0.05 } } },
		clatter = { id = 9120876483, volume = 0.35, voices = 2, speed = 1.25, vary = 0.1 }, -- toy bricks
		wall = { id = 9126260819, volume = 0.6, voices = 2, speed = 1.1, vary = 0.08, also = { { "clatter", 0.08 } } },
		whistle = { id = 9120223277, volume = 0.6, voices = 1, vary = 0 }, -- a wooden toy train whistle
		train = { id = 9116477065, volume = 0.6, voices = 4, speed = 1.9, vary = 0.05 },
		arrive = { id = 9045751375, volume = 0.5, voices = 1, vary = 0 }, -- 1812 Overture sting (APM Music)
		engine = { id = 9120225609, volume = 0.6, voices = 1, speed = 0.8, vary = 0 }, -- a real wind-up toy
		heavyDown = { id = 9116728705, volume = 0.6, voices = 2, vary = 0.08 },
		hit = { id = 9117969584, volume = 0.14, voices = 4, speed = 1.3, vary = 0.12 },
		kill = { id = 9113480917, volume = 0.4, voices = 4, speed = 1.15, vary = 0.14 },
		loss = { id = 9117969717, volume = 0.45, voices = 3, vary = 0.1 },
		crate = { id = 9120801590, volume = 0.55, voices = 2 },
		crateHit = { id = 9117969878, volume = 0.16, voices = 3, speed = 0.8, vary = 0.1 },
		gateGood = { id = 9126073001, volume = 0.4, voices = 2, vary = 0.02 },
		gateBad = { id = 9126229255, volume = 0.5, voices = 2, speed = 0.75 },
		gateTick = { id = 9113728625, volume = 0.3, voices = 4, speed = 1.3, vary = 0 },
		streak = { id = 9126073001, volume = 0.3, voices = 2, speed = 1.4, vary = 0 },
		coin = { id = 9113728625, volume = 0.12, voices = 3, speed = 1.9, vary = 0.05 },
		warn = { id = 9126229255, volume = 0.45, voices = 1, speed = 1.5, vary = 0 },
		buy = { id = 9113728625, volume = 0.4, voices = 2 },
		denied = { id = 9119717523, volume = 0.5, voices = 1, speed = 0.6 },
		click = { id = 9119717529, volume = 0.5, voices = 2 },
		roar = { id = 9113980480, volume = 0.7, voices = 1, speed = 0.75 },
		stomp = { id = 9113524242, volume = 0.6, voices = 2, speed = 0.8 },
		bossDown = { id = 9120705982, volume = 0.6, voices = 1 },
		-- the Destroyer
		cannon = { id = 9117399569, volume = 0.6, voices = 3, speed = 0.5, vary = 0.05, also = { { "thump", 0 } } },
		hatch = { id = 9117180053, volume = 0.5, voices = 1, to = 1.2 }, -- an oven door
		-- the Automaton
		ratchet = { id = 9118199231, volume = 0.7, voices = 1, vary = 0.03, to = 1.6 }, -- a robot's arm
		mallet = { id = 9116502840, volume = 0.5, voices = 3, speed = 1.15, vary = 0.06, to = 1.1, also = { { "zap", 0 } } }, -- a steel drum
		zap = { id = 9116279339, volume = 0.45, voices = 3, vary = 0.08 },
		wheel = { id = 9119077661, volume = 0.6, voices = 1, speed = 1.3, vary = 0, to = 2.6 }, -- a ship's wheel
		clang = { id = 9116684884, volume = 0.45, voices = 2, speed = 0.9, to = 1.2 },
		unwind = { id = 9117612318, volume = 0.8, voices = 1, speed = 0.6, vary = 0, also = { { "engine", 0.1 } } },
		win = { id = 9126073011, volume = 0.5, voices = 1 },
		lose = { id = 9117969717, volume = 0.5, voices = 1, speed = 0.5 },
	},
}
