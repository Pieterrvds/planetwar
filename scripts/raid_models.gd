class_name RaidModels
extends RefCounted
## The Launch Pad and the troopship, made in code. The path that went furthest decides how they look.

const GOLD := BuildingModels.GOLD
const INK := BuildingModels.INK
## Where the ship stands on the pad.
const SPOT := Vector3(0.05, 0.085, 0.05)


static func pad(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var path := m if n > 0 else -1
	# The round platform with a flame pit, yellow marks and lamps.
	k.look(0.3).prism(Vector3(0.05, 0.02, 0.05), 0.31, 0.28, 0.055, 18, Color("8b939b") if n < 3 else c.body)
	k.look(0.1).prism(Vector3(0.05, 0.0755, 0.05), 0.12, 0.12, 0.004, 14, Color("2a2c30"))
	for i in 12:
		var a := TAU * i / 12
		k.look(0.2).box(Vector3.ZERO, Vector3(0.05, 0.006, 0.075), Color("ffd23a") if i % 2 else INK,
			Transform3D(Basis(Vector3.UP, -a), Vector3(0.05 + cos(a) * 0.24, 0.077, 0.05 + sin(a) * 0.24)))
	for i in 6:
		var a := TAU * (i + 0.5) / 6
		k.look(0, 1).bead(Vector3(0.05 + cos(a) * 0.285, 0.085, 0.05 + sin(a) * 0.285), 0.016, c.light if n > 0 else Color("ff5a3c"))
	_gantry(k, c, path, n)
	# Fuel tanks with a pipe.
	for i in 2 + (1 if n >= 3 else 0):
		var at := Vector3(0.33, 0.02, -0.12 - 0.12 * i)
		k.look(0.4).prism(at, 0.05, 0.05, 0.12, 12, Color("f1f3f4"))
		k.look(0.4).ball(at + Vector3.UP * 0.12, 0.05, Color("f1f3f4"), 0.7, 0.5)
		k.look(0.2).prism(at + Vector3.UP * 0.05, 0.0515, 0.0515, 0.022, 12, c.main if n > 0 else Color("e0533a"))
	k.look(0.5).bar(Vector3(0.33, 0.045, -0.12), Vector3(0.16, 0.045, -0.03), 0.02, c.steel)
	match path:
		0:
			_barracks(k, c, n)
		1:
			_armour(k, c, n)
		2:
			_cargo(k, c, n)
		_:
			_crate(k, Vector3(-0.3, 0.02, 0.26), 0.075, Color("b98a52"))
			_crate(k, Vector3(-0.22, 0.02, 0.33), 0.055, Color("a87a45"))


## The tower that holds the ship.
static func _gantry(k: ModelKit, c: Dictionary, path: int, n: int) -> void:
	var red: Color = Color("d9503a") if n < 3 else c.main
	var high := 0.66 + 0.035 * n
	var at := Vector3(-0.24, 0.02, -0.24)
	var r := 0.055
	var posts: Array[Vector3] = [Vector3(-r, 0, -r), Vector3(r, 0, -r), Vector3(r, 0, r), Vector3(-r, 0, r)]
	k.look(0.5)
	for p in posts:
		k.bar(at + p, at + p + Vector3.UP * high, 0.018, red)
	for i in 5:
		var y := high * (i + 0.5) / 5
		for j in 4:
			var up := Vector3.UP * high * 0.2
			k.bar(at + posts[j] + Vector3.UP * (y - high * 0.1), at + posts[(j + 1) % 4] + Vector3.UP * (y - high * 0.1) + up, 0.009, red.lightened(0.15))
	k.look(0.3).box(at + Vector3.UP * (high + 0.012), Vector3(0.17, 0.024, 0.17), INK.lightened(0.25))
	k.look(0, 1).bead(at + Vector3.UP * (high + 0.05), 0.02, Color("ff4a3a"))
	# Arms that reach for the ship.
	var to := Vector3(SPOT.x, 0, SPOT.z)
	for i in 2 if n < 4 else 3:
		var y := high * (0.3 + 0.2 * i)
		var from := at + Vector3(r, y, r)
		k.look(0.4).bar(from, from.lerp(to + Vector3.UP * (from.y), 0.55), 0.028, c.steel if n < 2 else c.trim)
	if path == 1 and n >= 2:
		k.look(0.5).box(at + Vector3(0, high * 0.35, 0), Vector3(0.14, high * 0.5, 0.14), c.main.darkened(0.1))


static func _barracks(k: ModelKit, c: Dictionary, n: int) -> void:
	# Tents, later a real training hall with banners.
	if n < 3:
		for i in n + 1:
			var at := Vector3(-0.33 + 0.02 * i, 0.02, 0.05 + 0.13 * i)
			k.look().prism(at, 0.085, 0.0, 0.1, 4, c.main.darkened(0.12 * (i % 2)), Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO))
			k.box(at + Vector3(0.05, 0.022, 0), Vector3(0.012, 0.045, 0.035), INK)
	else:
		k.look(0.4).box(Vector3(-0.33, 0.09, 0.2), Vector3(0.17, 0.14, 0.3), c.body)
		k.look(0.3).box(Vector3(-0.33, 0.175, 0.2), Vector3(0.2, 0.03, 0.33), c.trim)
		for i in 3:
			k.look(0, 1).box(Vector3(-0.243, 0.1, 0.1 + 0.1 * i), Vector3(0.006, 0.05, 0.05), c.light)
	for i in n:
		var a := 1.2 + 0.42 * i
		BuildingModels._flag(k, c, Vector3(cos(a) * 0.41, 0.02, sin(a) * 0.41), 0.2 + 0.02 * n)
	if n == 5:
		_statue(k, Vector3(-0.33, 0.19, 0.2))


static func _statue(k: ModelKit, at: Vector3) -> void:
	k.look(0.95).prism(at, 0.045, 0.04, 0.04, 8, INK)
	k.tube([at + Vector3(0, 0.04, 0), at + Vector3(0, 0.13, 0)], [0.026, 0.034], [GOLD], 8)
	k.ball(at + Vector3(0, 0.17, 0), 0.026, GOLD)
	k.bar(at + Vector3(0.03, 0.12, 0), at + Vector3(0.07, 0.24, 0), 0.014, GOLD)


static func _armour(k: ModelKit, c: Dictionary, n: int) -> void:
	# Blast walls around the platform, taller with every tier, and flare launchers from tier 3.
	var count := 3 + n
	for i in count:
		var a := 0.15 + 1.9 * i / maxf(1.0, count - 1)
		var turn := Transform3D(Basis(Vector3.UP, -a), Vector3(0.05 + cos(a) * 0.36, 0.02, 0.05 + sin(a) * 0.36))
		var high := 0.09 + 0.025 * n
		k.look(0.6).box(Vector3(0, high * 0.5, 0), Vector3(0.035, high, 0.13), c.body if i % 2 else c.main, turn)
		k.look(0, c.shine).box(Vector3(0.019, high * 0.75, 0), Vector3(0.004, 0.014, 0.1), c.light, turn)
	if n >= 3:
		for i in 2 + (n - 3):
			var at := Vector3(-0.36 + 0.1 * i, 0.02, 0.3 + 0.03 * i)
			k.look(0.5).box(at + Vector3.UP * 0.03, Vector3(0.07, 0.06, 0.07), INK.lightened(0.2))
			for j in 4:
				var x := 0.016 * (1 if j % 2 else -1)
				var z := 0.016 * (1 if j > 1 else -1)
				k.look(0.4, 0.3).prism(at + Vector3(x, 0.06, z), 0.011, 0.011, 0.045, 7, Color("ff9a3a"))
	if n == 5:
		k.look(0.95).ring(Vector3(0.05, 0.085, 0.05), 0.33, 0.03, 0.03, GOLD, Transform3D.IDENTITY, 24)


static func _cargo(k: ModelKit, c: Dictionary, n: int) -> void:
	# Crates, containers and a crane. A glowing gate at the end.
	for i in 2 + n:
		var row := i % 3
		_crate(k, Vector3(-0.38 + 0.105 * row, 0.02 + 0.075 * (i / 3), 0.25 + 0.02 * row), 0.075, c.main if i % 2 else Color("b98a52"))
	if n >= 2:
		BuildingModels._crane(k, c, Vector3(-0.38, 0.02, 0.06), 0.34 + 0.03 * n)
	if n >= 3:
		for i in 2:
			k.look(0.3).box(Vector3(-0.02 + 0.17 * i, 0.055, 0.4 - 0.05 * i), Vector3(0.15, 0.07, 0.065), c.main.lightened(0.12 * i))
	if n == 5:
		k.look(0.9).ring(Vector3(0.05, 0.12, 0.05), 0.34, 0.035, 0.035, GOLD, Transform3D.IDENTITY, 26)
		k.look(0, 1).ring(Vector3(0.05, 0.15, 0.05), 0.34, 0.012, 0.03, c.light, Transform3D.IDENTITY, 26)


static func _crate(k: ModelKit, at: Vector3, size: float, color: Color) -> void:
	k.look().box(at + Vector3.UP * size * 0.5, Vector3.ONE * size, color)
	k.box(at + Vector3.UP * size * 0.5, Vector3(size * 1.04, size * 0.12, size * 1.04), color.darkened(0.3))


# --- The ship ---

## The troopship stands on its legs, nose up, and is about 0.62 high.
static func ship(tiers: Array, reality: int) -> ArrayMesh:
	return Models.cached("troopship%s-%d" % [tiers, reality], func() -> ArrayMesh:
		var k := ModelKit.new()
		var n: int = tiers.max()
		var m := tiers.find(n)
		var c := BuildingModels.paint(reality, m, n)
		var white := Color("eef1f3")
		var hull: Color = white if n < 3 else (c.body if n < 5 else GOLD)
		var band: Color = c.main if n > 0 else c.accent
		if hull.get_luminance() < 0.2:
			hull = hull.lightened(0.18)
		# A round belly that gets narrower towards the nose.
		k.look(0.35)
		k.prism(Vector3(0, 0.09, 0), 0.095, 0.135, 0.08, 18, hull.darkened(0.12))
		k.prism(Vector3(0, 0.17, 0), 0.135, 0.13, 0.17, 18, hull)
		k.prism(Vector3(0, 0.34, 0), 0.13, 0.1, 0.11, 18, hull)
		k.look(0.3).prism(Vector3(0, 0.45, 0), 0.1, 0.055, 0.09, 18, band)
		k.ball(Vector3(0, 0.54, 0), 0.055, band.lightened(0.08), 1.25, 0.5, 5, 18)
		k.look(0.4).prism(Vector3(0, 0.2, 0), 0.1375, 0.1365, 0.035, 18, band)
		k.look(0.5).ring(Vector3(0, 0.34, 0), 0.13, 0.012, 0.016, INK.lightened(0.2))
		# The windows of the cockpit, and one for every seat.
		for i in 3:
			var turn := Transform3D(Basis(Vector3.UP, 0.42 * (i - 1)), Vector3.ZERO)
			k.look(0.5, 0.5).box(Vector3(0, 0.4, 0.113), Vector3(0.038, 0.045, 0.02), Color("8fe0ff"), turn)
		for i in 8:
			var a := TAU * (i + 0.5) / 8
			k.look(0.3, 0.7).bead(Vector3(cos(a) * 0.13, 0.3, sin(a) * 0.13), 0.0165, Color("ffe6a0"))
		# The hatch with a ramp.
		k.look(0.2).box(Vector3(0, 0.145, 0.127), Vector3(0.075, 0.1, 0.022), INK)
		k.look(0.4).box(Vector3.ZERO, Vector3(0.07, 0.012, 0.13), c.steel, Transform3D(Basis(Vector3.RIGHT, 0.72), Vector3(0, 0.05, 0.185)))
		# Four legs with feet, engines underneath.
		for i in 4:
			var turn := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 4), Vector3.ZERO)
			k.look(0.5).bar(turn * Vector3(0.11, 0.17, 0), turn * Vector3(0.2, 0.012, 0), 0.026, c.steel)
			k.bar(turn * Vector3(0.09, 0.1, 0), turn * Vector3(0.18, 0.045, 0), 0.014, c.steel.darkened(0.2))
			k.look(0.3).prism(turn * Vector3(0.2, 0, 0), 0.036, 0.028, 0.016, 10, INK.lightened(0.15))
			k.look(0.7).prism(turn * Vector3(0.05, 0.045, 0), 0.036, 0.022, 0.05, 10, Color("5c646c"))
		match m if n > 0 else -1:
			0: _guns(k, c, n)
			1: _plates(k, c, n)
			2: _pods(k, c, n)
		return k.mesh())


static func _guns(k: ModelKit, c: Dictionary, n: int) -> void:
	# Little cannons on the sides, and fins like wings later on.
	for i in 2 if n < 3 else 4:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / (2 if n < 3 else 4)), Vector3.ZERO)
		k.look(0.5).box(Vector3(0.15, 0.27, 0), Vector3(0.05, 0.06, 0.05), c.main, turn)
		k.look(0.6).bar(turn * Vector3(0.165, 0.28, 0), turn * Vector3(0.165, 0.38 + 0.01 * n, 0), 0.016, INK.lightened(0.25))
	if n >= 4:
		for i in 4:
			var turn := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 4), Vector3.ZERO)
			k.look(0.6).box(Vector3(0.17, 0.2, 0), Vector3(0.09, 0.16, 0.014), c.trim if n < 5 else GOLD, turn)
			k.look(0, 1).box(Vector3(0.217, 0.2, 0), Vector3(0.008, 0.16, 0.018), c.light, turn)


static func _plates(k: ModelKit, c: Dictionary, n: int) -> void:
	# Armour plates over the belly, a shield ring for the best.
	for i in 2 + 2 * mini(n, 3):
		var turn := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / (2 + 2 * mini(n, 3))), Vector3.ZERO)
		k.look(0.7).box(Vector3(0.138, 0.255, 0), Vector3(0.022, 0.13 + 0.012 * n, 0.07), c.main.darkened(0.08 * (i % 2)), turn)
		k.look(0.8).bead(turn * Vector3(0.15, 0.3, 0.02), 0.007, Color("dfe5e9"))
	if n >= 3:
		for i in 3:
			var a := TAU * i / 3 + 0.5
			k.look(0.2, 0.8).prism(Vector3(cos(a) * 0.12, 0.4, sin(a) * 0.12), 0.012, 0.012, 0.05, 7, Color("ff9a3a"))
	if n >= 4:
		k.look(0.3, 0.9).ring(Vector3(0, 0.25, 0), 0.215, 0.014, 0.02, c.light, Transform3D.IDENTITY, 26)
		for i in 4:
			var turn := Transform3D(Basis(Vector3.UP, TAU * i / 4), Vector3.ZERO)
			k.look(0.6).bar(turn * Vector3(0.13, 0.25, 0), turn * Vector3(0.21, 0.25, 0), 0.014, c.steel)


static func _pods(k: ModelKit, c: Dictionary, n: int) -> void:
	# Round cargo pods and extra engines.
	var count := 2 if n < 3 else (3 if n < 4 else 4)
	for i in count:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / count + PI / 2 + (0.0 if count < 4 else 0.785)), Vector3.ZERO)
		var at := turn * Vector3(0.165, 0.13, 0)
		k.look(0.4).prism(at, 0.045, 0.045, 0.13 + 0.012 * n, 12, c.main)
		k.ball(at + Vector3.UP * (0.13 + 0.012 * n), 0.045, c.main.lightened(0.15), 0.9, 0.5)
		k.look(0.7).prism(at + Vector3.DOWN * 0.03, 0.036, 0.022, 0.03, 10, Color("5c646c"))
		if n >= 4:
			k.look(0, 1).ring(at + Vector3.UP * 0.07, 0.046, 0.008, 0.02, c.light, Transform3D.IDENTITY, 14)


## Fire from the engines, pointing down.
static func flame() -> ArrayMesh:
	return Models.cached("troopship flame", func() -> ArrayMesh:
		var k := ModelKit.new()
		var down := Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.05, 0))
		for i in 4:
			var a := TAU * (i + 0.5) / 4
			var at := Vector3(cos(a) * 0.05, 0, sin(a) * 0.05)
			k.look(0, 1).prism(at, 0.026, 0.036, 0.05, 10, Color("fff6d0"), down)
			k.prism(at + Vector3.UP * 0.05, 0.036, 0.0, 0.24, 10, Color("ff9a30"), down)
		return k.mesh())
