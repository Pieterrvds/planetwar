class_name Models
extends RefCounted
## All models, made in code. Buildings change shape with their upgrade tiers.
## A building fits in a circle with radius 0.5.

static var _cache := {}


static func building(kind: Balance.Kind, tiers: Array, reality: int) -> ArrayMesh:
	return _cached("b%d-%d%d%d-%d" % [kind, tiers[0], tiers[1], tiers[2], reality], func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		_pad(k, p, tiers)
		match kind:
			Balance.Kind.HOUSE: _house(k, p, tiers)
			Balance.Kind.LAB: _lab(k, p, tiers)
			Balance.Kind.BASE: _base(k, p, tiers)
			Balance.Kind.MINE: _mine(k, p, tiers)
			Balance.Kind.SOLAR: _solar(k, p, tiers)
			Balance.Kind.SHIELD: _shield(k, p, tiers)
			Balance.Kind.WORKSHOP: _workshop(k, p, tiers)
			Balance.Kind.WIND: _wind(k, p, tiers)
			Balance.Kind.REACTOR: _reactor(k, p, tiers)
			_:
				k.look(0.4).prism(Vector3(0, 0.02, 0), 0.36, 0.3, 0.12, 14, p.wall2)
				k.look(0.1).prism(Vector3(0, 0.05, 0), 0.352, 0.342, 0.025, 14, p.stripe if kind == Balance.Kind.CANNON else p.laser)
		return k.mesh())


## The part of a weapon that turns. Barrels point to -Z, tilted up.
static func turret(kind: Balance.Kind, tiers: Array, reality: int) -> ArrayMesh:
	return _cached("t%d-%d%d%d-%d" % [kind, tiers[0], tiers[1], tiers[2], reality], func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		if kind == Balance.Kind.LASER:
			_laser_turret(k, p, tiers)
		else:
			_cannon_turret(k, p, tiers)
		return k.mesh())


static func _cached(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func _best(t: Array) -> int:
	return maxi(t[0], maxi(t[1], t[2]))


static func _pad(k: ModelKit, p: Dictionary, t: Array) -> void:
	k.look().prism(Vector3(0, -0.14, 0), 0.5, 0.47, 0.16, 16, Color("a9aca8").lerp(p.rock, 0.35))
	k.prism(Vector3(0, 0.02, 0), 0.44, 0.44, 0.006, 16, Color("83878a").lerp(p.rock, 0.3))
	# One landing light per tier of the furthest path.
	k.look(0, 1)
	for i in _best(t):
		var a := TAU * i / 5.0 + 0.3
		k.box(Vector3(cos(a) * 0.455, 0.03, sin(a) * 0.455), Vector3.ONE * 0.035, p.accent)
	k.look()


## A block with lit window strips.
static func _block(k: ModelKit, p: Dictionary, at: Vector3, size: Vector3, floors: int, color: Color, roof := Color.TRANSPARENT) -> void:
	k.look(0.1).box(at + Vector3.UP * size.y * 0.5, size, color)
	k.box(at + Vector3.UP * (size.y + 0.008), Vector3(size.x * 0.92, 0.016, size.z * 0.92), p.dark if roof.a == 0.0 else roof)
	k.look(0.3, 0.75)
	for i in floors:
		var y := size.y * (i + 0.6) / floors
		k.box(at + Vector3.UP * y, Vector3(size.x * 0.8, size.y * 0.28 / floors, size.z + 0.008), p.window)
		k.box(at + Vector3.UP * y, Vector3(size.x + 0.008, size.y * 0.28 / floors, size.z * 0.8), p.window)
	k.look()


static func _house(k: ModelKit, p: Dictionary, t: Array) -> void:
	var tall: float = [0.2, 0.28, 0.38, 0.55, 0.78, 1.1][t[0]]
	_block(k, p, Vector3(-0.08, 0.02, -0.06), Vector3(0.3, tall, 0.26), 2 + t[0], p.wall, p.roof)
	_block(k, p, Vector3(0.2, 0.02, 0.0), Vector3(0.18, tall * 0.6, 0.24), 1 + t[0], p.wall2.lerp(p.wall, 0.5), p.roof2)
	_block(k, p, Vector3(-0.06, 0.02, 0.22), Vector3(0.34, 0.12, 0.16), 1, p.wall, p.roof)
	if t[0] >= 4:
		_block(k, p, Vector3(-0.28, 0.02, 0.05), Vector3(0.13, tall * 0.75, 0.16), 5, p.wall2)
	if t[0] == 5:
		k.look(0.6).prism(Vector3(-0.08, 1.12, -0.06), 0.02, 0.004, 0.35, 6, p.steel)
	if t[1] >= 1:
		k.look(0.2).ball(Vector3(0.24, 0.02, 0.27), 0.08 + 0.015 * t[1], p.wall, 1.0, 0.5)
	if t[1] >= 3:
		k.look(0.3, 0.5).ball(Vector3(0.24, 0.02, 0.27), 0.12 + 0.015 * t[1], p.accent.darkened(0.3), 0.9, 0.5)
	if t[2] >= 1:
		k.look(0.4).box(Vector3(-0.34, 0.2, -0.22), Vector3(0.035, 0.36 + 0.08 * t[2], 0.035), p.stripe)
		k.box(Vector3(-0.22, 0.38 + 0.04 * t[2], -0.22), Vector3(0.34, 0.03, 0.03), p.stripe)
	k.look()


static func _lab(k: ModelKit, p: Dictionary, t: Array) -> void:
	k.look(0.1).prism(Vector3(-0.1, 0.02, 0.04), 0.25, 0.24, 0.12 + 0.04 * t[0], 14, p.wall)
	k.look(0.5, 0.35).ball(Vector3(-0.1, 0.14 + 0.04 * t[0], 0.04), 0.225, p.accent.darkened(0.15), 0.85, 0.5)
	_block(k, p, Vector3(0.23, 0.02, 0.02), Vector3(0.18, 0.24 + 0.09 * t[0], 0.3), 2 + t[0], p.wall, p.roof2)
	k.look(0.5).prism(Vector3(0.23, 0.26 + 0.09 * t[0], -0.05), 0.012, 0.012, 0.16, 6, p.steel)
	# Dish antenna.
	var tilt := Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.23, 0.44 + 0.09 * t[0], -0.05))
	k.prism(Vector3.ZERO, 0.03, 0.1, 0.05, 12, p.wall, tilt)
	if t[1] >= 1:
		for i in 1 + int(t[1] / 2.0):
			k.look(0.7).prism(Vector3(-0.3 + 0.13 * i, 0.02, -0.28), 0.045, 0.045, 0.2 + 0.05 * t[1], 10, p.steel)
			k.look(0, 1).prism(Vector3(-0.3 + 0.13 * i, 0.12, -0.28), 0.048, 0.048, 0.03, 10, p.laser)
	if t[2] >= 1:
		k.look(0.2).box(Vector3(-0.06, 0.09, 0.34), Vector3(0.36, 0.13 + 0.03 * t[2], 0.12), p.wall2)
		k.look(0, 0.7).box(Vector3(-0.06, 0.09, 0.402), Vector3(0.28, 0.04, 0.006), p.window)
	k.look()


static func _base(k: ModelKit, p: Dictionary, t: Array) -> void:
	# Hangar with a round roof.
	var side := Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(-0.02, 0.1, -0.08))
	k.look(0.25).box(Vector3(-0.1, 0.07, -0.08), Vector3(0.42, 0.12, 0.38), p.wall)
	k.prism(Vector3(0, -0.29, 0), 0.19, 0.19, 0.42, 16, Color("7f9a5a").lerp(p.roof2, 0.25), side)
	k.look(0, 0.5).box(Vector3(0.115, 0.1, -0.08), Vector3(0.006, 0.12, 0.2), p.window)
	k.look().box(Vector3(0.11, 0.03, 0.27), Vector3(0.5, 0.012, 0.2), p.dark)
	k.box(Vector3(0.11, 0.038, 0.27), Vector3(0.4, 0.006, 0.02), p.stripe)
	# Watchtower.
	var h: float = 0.36 + 0.06 * t[2]
	k.look(0.4).prism(Vector3(0.3, 0.02, -0.2), 0.045, 0.03, h, 6, p.steel)
	k.look(0.2).box(Vector3(0.3, h + 0.05, -0.2), Vector3(0.14, 0.08, 0.14), p.wall)
	k.look(0, 0.9).box(Vector3(0.3, h + 0.055, -0.2), Vector3(0.146, 0.03, 0.146), p.window)
	for i in t[0]:
		k.look(0.1).box(Vector3(-0.34 + 0.13 * i, 0.055, 0.34 - 0.02 * absf(i - 1.5)), Vector3(0.1, 0.08, 0.1), p.wild.lightened(0.1))
	if t[1] >= 1:
		for i in 1 + int(t[1] / 2.0):
			k.look(0.3).prism(Vector3(-0.3 + 0.12 * i, 0.2, -0.16), 0.03, 0.025, 0.2 + 0.05 * t[1], 8, p.dark)
			k.look(0, 0.9).prism(Vector3(-0.3 + 0.12 * i, 0.39 + 0.05 * t[1], -0.16), 0.027, 0.027, 0.012, 8, p.shot)
	if t[2] >= 3:
		var dish := Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.3, h + 0.13, -0.2))
		k.look(0.5).prism(Vector3.ZERO, 0.03, 0.13, 0.05, 12, p.wall, dish)
	k.look()


static func _mine(k: ModelKit, p: Dictionary, t: Array) -> void:
	# Pit with a head frame above it.
	k.look().prism(Vector3(-0.05, 0.021, 0.02), 0.27, 0.27, 0.012, 14, Color("151312"))
	k.prism(Vector3(-0.05, 0.022, 0.02), 0.2, 0.2, 0.016, 14, Color("050505"))
	var h: float = 0.42 + 0.09 * t[0]
	k.look(0.5)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_beam(k, Vector3(-0.05 + s.x * 0.2, 0.02, 0.02 + s.y * 0.17), Vector3(-0.05 + s.x * 0.05, h, 0.02 + s.y * 0.05), 0.026, p.stripe)
	k.box(Vector3(-0.05, h, 0.02), Vector3(0.17, 0.05, 0.15), p.steel)
	var wheel := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.05, h + 0.07, 0.0))
	k.prism(Vector3.ZERO, 0.085, 0.085, 0.03, 14, p.dark, wheel)
	k.prism(Vector3(-0.05, 0.03, 0.02), 0.012, 0.012, h, 5, p.dark)
	k.look(0.2).box(Vector3(0.31, 0.1, -0.08), Vector3(0.17, 0.16, 0.24), p.roof2)
	k.look(0, 0.8).box(Vector3(0.31, 0.12, 0.043), Vector3(0.1, 0.04, 0.006), p.window)
	# Ore heaps.
	k.look(0.3).prism(Vector3(0.27, 0.02, 0.24), 0.11 + 0.012 * t[0], 0.0, 0.11 + 0.02 * t[0], 7, Color("6d5440"))
	if t[0] >= 3:
		k.prism(Vector3(0.08, 0.02, 0.36), 0.1, 0.0, 0.12, 7, Color("7d6248"))
	for i in t[1]:
		k.look(0.5).prism(Vector3(-0.36 + 0.02 * absf(i - 2.0), 0.02, -0.2 + 0.1 * i), 0.042, 0.042, 0.16 + 0.03 * t[1], 9, p.steel)
	if t[1] >= 3:
		k.look(0, 0.9).prism(Vector3(0.31, 0.18, -0.12), 0.05, 0.04, 0.12, 9, p.shot)
	if t[2] >= 1:
		k.look(0.8, 0.12)
		for i in t[2]:
			k.box(Vector3(0.0 + 0.075 * i, 0.05, -0.33), Vector3(0.055, 0.06, 0.09), p.accent.lerp(Color.WHITE, 0.3))
	k.look()


static func _beam(k: ModelKit, a: Vector3, b: Vector3, w: float, color: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	k.box(Vector3(0, a.distance_to(b) * 0.5, 0), Vector3(w, a.distance_to(b), w), color, Transform3D(Basis(x, y, x.cross(y)), a))


static func _solar(k: ModelKit, p: Dictionary, t: Array) -> void:
	var rows: int = [2, 2, 3, 3, 3, 3][t[0]]
	var wide: float = 0.62 + 0.04 * t[0]
	for r in rows:
		var z := (r - (rows - 1) * 0.5) * (0.62 / rows)
		k.look(0.5).box(Vector3(0, 0.09, z), Vector3(0.03, 0.16, 0.03), p.steel)
		var tilt := Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.2, z))
		k.look(0.4).box(Vector3.ZERO, Vector3(wide, 0.018, 0.5 / rows + 0.05), p.wall2, tilt)
		k.look(0.9, 0.05 * t[0])
		for i in 5:
			k.box(Vector3((i - 2) * wide * 0.196, 0.012, 0), Vector3(wide * 0.18, 0.008, 0.5 / rows + 0.02), p.panel.lerp(p.accent, 0.05 * t[0]), tilt)
	if t[0] >= 4:
		k.look(0.6).prism(Vector3(0, 0.02, 0), 0.025, 0.015, 0.6, 8, p.steel)
		k.look(0.2, 1.0).ball(Vector3(0, 0.66, 0), 0.06 + 0.02 * (t[0] - 4), p.window)
	for i in t[1]:
		k.look(0.6).prism(Vector3(0.4, 0.02, -0.2 + 0.1 * i), 0.034, 0.034, 0.14 + 0.025 * t[1], 9, p.dark)
		k.look(0, 1).prism(Vector3(0.4, 0.1, -0.2 + 0.1 * i), 0.036, 0.036, 0.02, 9, p.shot)
	for i in t[2]:
		k.look(0.3).box(Vector3(-0.4, 0.07, -0.2 + 0.1 * i), Vector3(0.07, 0.1 + 0.02 * t[2], 0.075), p.wall)
	k.look()


static func _shield(k: ModelKit, p: Dictionary, t: Array) -> void:
	k.look(0.3).prism(Vector3(0, 0.02, 0), 0.32, 0.22, 0.12, 8, p.wall)
	var h: float = 0.36 + 0.05 * t[0]
	k.look(0.6).prism(Vector3(0, 0.12, 0), 0.09, 0.06, h, 10, p.steel)
	for i in 2 + t[0]:
		k.look(0.2, 0.85).prism(Vector3(0, 0.18 + (h - 0.08) * i / (2.0 + t[0]), 0), 0.105, 0.105, 0.018, 14, p.accent)
	k.look(0.2, 1).ball(Vector3(0, h + 0.18, 0), 0.085 + 0.012 * t[0], p.accent.lightened(0.25))
	var arms: int = 3 + int(t[2] / 2.0)
	for i in arms:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / arms), Vector3.ZERO)
		k.look(0.5)
		_beam(k, turn * Vector3(0.36, 0.02, 0), turn * Vector3(0.24, h * 0.8 + 0.04 * t[2], 0), 0.035, p.wall)
		k.look(0, 1).box(turn * Vector3(0.235, h * 0.82 + 0.04 * t[2], 0), Vector3.ONE * 0.04, p.accent)
	for i in t[1]:
		var a: float = TAU * i / 5.0 + 0.5
		k.look(0.5).prism(Vector3(cos(a) * 0.4, 0.02, sin(a) * 0.4), 0.035, 0.035, 0.12, 8, p.dark)
	k.look()


static func _workshop(k: ModelKit, p: Dictionary, t: Array) -> void:
	# A small hut with a pitched roof and an open workbench.
	k.look().box(Vector3(-0.08, 0.13, -0.04), Vector3(0.36, 0.22, 0.3), Color("c99a62"))
	var a: Array[Vector3] = [Vector3(-0.3, 0.23, -0.24), Vector3(0.14, 0.23, -0.24), Vector3(-0.08, 0.4, -0.24)]
	var b: Array[Vector3] = [Vector3(-0.3, 0.23, 0.16), Vector3(0.14, 0.23, 0.16), Vector3(-0.08, 0.4, 0.16)]
	var mid := Vector3(-0.08, 0.28, -0.04)
	var roof: Color = p.roof
	k.tri(a[0], a[1], a[2], roof, mid)
	k.tri(b[0], b[1], b[2], roof, mid)
	for i in 3:
		var j := (i + 1) % 3
		k.quad(a[i], a[j], b[j], b[i], roof, mid)
	k.box(Vector3(-0.15, 0.11, 0.112), Vector3(0.09, 0.17, 0.012), Color("3b2a1d"))
	k.look(0, 0.9).box(Vector3(0.0, 0.15, 0.112), Vector3(0.09, 0.07, 0.01), p.window)
	k.look(0.2).box(Vector3(0.28, 0.09, 0.05), Vector3(0.14, 0.02, 0.32), Color("6b4f36"))
	k.box(Vector3(0.28, 0.05, -0.08), Vector3(0.12, 0.08, 0.03), Color("4a3726"))
	k.box(Vector3(0.28, 0.05, 0.18), Vector3(0.12, 0.08, 0.03), Color("4a3726"))
	k.look(0.6).box(Vector3(0.28, 0.12, 0.02), Vector3(0.07, 0.045, 0.1), Color("b5352a"))
	for i in t[0]:
		k.look(0.7).prism(Vector3(-0.32 + 0.08 * i, 0.02, 0.33), 0.028, 0.028, 0.1 + 0.02 * i, 8, p.steel)
	if t[1] >= 1:
		k.look(0.3).box(Vector3(0.24, 0.07, -0.27), Vector3(0.2 + 0.02 * t[1], 0.06, 0.11), p.stripe)
		k.box(Vector3(0.2, 0.12, -0.27), Vector3(0.09, 0.06, 0.1), p.wall)
		k.look().box(Vector3(0.24, 0.035, -0.27), Vector3(0.17, 0.03, 0.125), Color("111111"))
	for i in t[2]:
		k.look().box(Vector3(-0.38, 0.05 + 0.05 * i, -0.02), Vector3(0.09, 0.04, 0.22), Color("9a8a70").darkened(0.08 * i))
	k.look()


## The mast only. The blades turn, see rotor().
static func _wind(k: ModelKit, p: Dictionary, t: Array) -> void:
	var h := wind_height(t)
	k.look(0.2).prism(Vector3(0, 0.02, 0), 0.05, 0.026, h, 10, p.wall)
	k.box(Vector3(0, h + 0.03, -0.01), Vector3(0.06, 0.06, 0.15), p.wall)
	k.look(0, 1).box(Vector3(0, h + 0.07, 0.04), Vector3(0.02, 0.02, 0.02), Color("ff3524"))
	for i in t[0]:
		var a: float = TAU * i / 5.0
		k.look(0.4).prism(Vector3(cos(a) * 0.3, 0.02, sin(a) * 0.3), 0.012, 0.008, 0.28, 6, p.steel)
		k.look(0.2).box(Vector3(cos(a) * 0.3, 0.3, sin(a) * 0.3), Vector3(0.17, 0.014, 0.014), p.wall)
		k.box(Vector3(cos(a) * 0.3, 0.3, sin(a) * 0.3), Vector3(0.014, 0.014, 0.17), p.wall)
	for i in t[1]:
		k.look(0.3).box(Vector3(-0.36, 0.06 + 0.055 * i, -0.12), Vector3(0.1, 0.045, 0.1), p.wall2)
	for i in t[2]:
		k.look(0.5).prism(Vector3(0.36, 0.02, -0.2 + 0.1 * i), 0.036, 0.036, 0.11, 9, p.stripe)
	k.look()


static func wind_height(t: Array) -> float:
	return 0.62 + 0.09 * t[0]


static func rotor(tiers: Array, reality: int) -> ArrayMesh:
	return _cached("r%d-%d" % [tiers[0], reality], func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		var length: float = 0.38 + 0.035 * tiers[0]
		for i in 3:
			var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 3.0), Vector3.ZERO)
			k.look(0.2).box(Vector3(0, length * 0.5, 0), Vector3(0.045, length, 0.012), p.wall, turn)
			k.box(Vector3(0, length * 0.93, 0.0005), Vector3(0.046, length * 0.1, 0.0125), p.stripe, turn)
		k.ball(Vector3.ZERO, 0.035, p.steel)
		return k.mesh())


static func _reactor(k: ModelKit, p: Dictionary, t: Array) -> void:
	# Cooling towers with a waist, and a domed core.
	for i in 1 + int(t[1] / 2.0):
		var at: Vector3 = [Vector3(-0.2, 0.02, -0.12), Vector3(-0.17, 0.02, 0.24), Vector3(0.12, 0.02, 0.31)][i]
		k.look(0.05).prism(at, 0.16, 0.105, 0.26, 16, p.wall)
		k.prism(at + Vector3.UP * 0.26, 0.105, 0.125, 0.12, 16, p.wall.darkened(0.06))
		k.prism(at + Vector3.UP * 0.33, 0.1205, 0.1235, 0.03, 16, p.roof)
		k.look(0, 0.35).prism(at + Vector3.UP * 0.381, 0.1, 0.1, 0.004, 16, p.window)
	k.look(0.3).prism(Vector3(0.2, 0.02, -0.02), 0.16, 0.16, 0.13 + 0.02 * t[0], 16, p.wall2)
	k.look(0.6).ball(Vector3(0.2, 0.15 + 0.02 * t[0], -0.02), 0.155, p.steel, 0.8, 0.5)
	k.look(0, 1)
	for i in 1 + t[0]:
		k.prism(Vector3(0.2, 0.045 + 0.03 * i, -0.02), 0.164, 0.164, 0.012, 16, Color("7dffb0"))
	for i in t[2]:
		k.look(0.6).prism(Vector3(0.04 + 0.085 * i, 0.02, -0.33 + 0.02 * absf(i - 2.0)), 0.03, 0.03, 0.17, 8, p.dark)
		k.look(0, 1).prism(Vector3(0.04 + 0.085 * i, 0.19, -0.33 + 0.02 * absf(i - 2.0)), 0.026, 0.026, 0.01, 8, p.shot)
	k.look()


static func _cannon_turret(k: ModelKit, p: Dictionary, t: Array) -> void:
	k.look(0.45).prism(Vector3(0, 0.12, 0), 0.25, 0.2, 0.15, 12, p.wall)
	k.box(Vector3(0, 0.22, 0.13), Vector3(0.26, 0.12, 0.16), p.roof)
	k.look(0.2).box(Vector3(0, 0.285, 0.13), Vector3(0.2, 0.012, 0.04), p.stripe)
	var barrels: int = 1
	if t[1] >= 3:
		barrels = 2 if t[1] < 5 else 5
	elif t[2] == 5:
		barrels = 3
	var r: float = 0.05 + 0.013 * t[0]
	if barrels > 1:
		r *= 0.72
	var length: float = 0.5 + 0.06 * t[0] + 0.03 * t[2]
	for i in barrels:
		var x := (i - (barrels - 1) * 0.5) * r * 2.4
		var aim := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-52)), Vector3(x, 0.24, 0.02))
		k.look(0.65).prism(Vector3.ZERO, r * 1.35, r * 1.2, length * 0.4, 10, p.steel, aim)
		k.prism(Vector3(0, length * 0.4, 0), r, r * 0.88, length * 0.6, 10, p.dark, aim)
		k.prism(Vector3(0, length * 0.92, 0), r * 1.3, r * 1.3, length * 0.12, 10, p.steel, aim)
		if t[0] >= 4 or t[2] >= 4:
			k.look(0, 1).prism(Vector3(0, length * 0.55, 0), r * 1.08, r * 1.08, 0.03, 10, p.shot, aim)
	if t[2] >= 1:
		k.look(0.3).box(Vector3(0.16, 0.33, 0.1), Vector3(0.05, 0.1, 0.05), p.dark)
		k.look(0, 1).box(Vector3(0.16, 0.36, 0.072), Vector3(0.03, 0.03, 0.006), p.accent)
	k.look()


static func _laser_turret(k: ModelKit, p: Dictionary, t: Array) -> void:
	k.look(0.5).prism(Vector3(0, 0.12, 0), 0.2, 0.15, 0.12, 12, p.wall)
	k.box(Vector3(-0.13, 0.28, 0), Vector3(0.045, 0.22, 0.12), p.roof2)
	k.box(Vector3(0.13, 0.28, 0), Vector3(0.045, 0.22, 0.12), p.roof2)
	var beams: int = 1
	if t[1] >= 3:
		beams = [2, 3, 5][t[1] - 3]
	var length: float = 0.44 + 0.05 * t[0] + 0.03 * t[2]
	var r: float = (0.055 + 0.009 * t[0]) * (1.0 if beams == 1 else 0.6)
	for i in beams:
		var x := (i - (beams - 1) * 0.5) * 0.07
		var aim := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-52)), Vector3(x, 0.3, 0.06))
		k.look(0.6).box(Vector3(0, length * 0.3, 0), Vector3(r * 2.2, length * 0.65, r * 2.2), p.wall, aim)
		k.prism(Vector3(0, length * 0.6, 0), r, r * 0.55, length * 0.4, 10, p.dark, aim)
		k.look(0, 1)
		for j in 2 + t[0]:
			k.box(Vector3(0, length * (0.1 + 0.09 * j), 0), Vector3(r * 2.35, 0.014, r * 2.35), p.laser, aim)
		k.prism(Vector3(0, length, 0), r * 0.5, r * 0.3, 0.02, 8, p.laser.lightened(0.4), aim)
	if t[2] >= 3:
		k.look(0.1, 0.9).ball(Vector3(0, 0.3, 0.17), 0.05 + 0.01 * t[2], p.laser)
	k.look()


enum Role { CIVILIAN, SCIENTIST, SOLDIER, WORKER }

const HAIR := [Color("3a2417"), Color("7b4a26"), Color("d8a94a"), Color("22201f"), Color("b5482a")]


## `step` is -1, 0 or 1: left leg first, standing, right leg first.
static func person(suit: Color, skin: Color, role: Role, hair: int, step: int) -> ArrayMesh:
	return _cached("p%s%s%d%d%d" % [suit.to_html(), skin.to_html(), role, hair, step], func() -> ArrayMesh:
		var k := ModelKit.new()
		var hair_color: Color = HAIR[hair % HAIR.size()]
		match role:
			Role.SCIENTIST:
				_body(k, Color("f7fafc"), Color("51708a"), skin, step)
				# Open coat with a blue shirt.
				k.prism(Vector3(0, 0.055, 0), 0.047, 0.038, 0.045, 8, Color("eef3f7"))
				k.box(Vector3(0, 0.128, -0.037), Vector3(0.022, 0.066, 0.012), Color("3a86c0"))
			Role.SOLDIER:
				var green := Color("6f8f4e").lerp(suit, 0.2)
				_body(k, green, green.darkened(0.25), skin, step)
				k.box(Vector3(0, 0.125, 0.045), Vector3(0.055, 0.065, 0.03), green.darkened(0.35))
				k.box(Vector3(0, 0.128, -0.036), Vector3(0.05, 0.045, 0.014), green.darkened(0.3))
				k.look(0.5).box(Vector3(0.052, 0.112, -0.05), Vector3(0.012, 0.018, 0.11), Color("33383d"))
				k.look(0.15).ball(Vector3(0, 0.208, 0), 0.042, green.darkened(0.12), 0.95, 0.5)
			Role.WORKER:
				_body(k, suit, Color("3f5878"), skin, step)
				k.look(0, 0.2).box(Vector3(0, 0.125, 0), Vector3(0.09, 0.012, 0.075), Color("f3f58a"))
				_hard_hat(k, Color("ffcf2e"))
			_:
				_body(k, suit, suit.darkened(0.45).lerp(Color("35506e"), 0.5), skin, step)
				k.box(Vector3(0, 0.082, 0), Vector3(0.074, 0.01, 0.074), Color("4a3524"))
		k.look()
		if role in [Role.CIVILIAN, Role.SCIENTIST]:
			_hair(k, hair_color, hair % 2 == 0)
		return k.mesh())


static func handyman(skin: Color, step: int) -> ArrayMesh:
	return _cached("handyman%s%d" % [skin.to_html(), step], func() -> ArrayMesh:
		var k := ModelKit.new()
		# Blue overalls, orange shirt, toolbox and a moustache.
		_body(k, Color("ff7d1f"), Color("2f6fb5"), skin, step)
		k.box(Vector3(0, 0.107, 0), Vector3(0.066, 0.055, 0.079), Color("2f6fb5"))
		k.box(Vector3(0, 0.196, -0.033), Vector3(0.026, 0.007, 0.008), Color("5b3820"))
		_hard_hat(k, Color("ffd02b"))
		k.look(0.4).box(Vector3(0.068, 0.06, -0.004), Vector3(0.026, 0.034, 0.068), Color("dc3b2c"))
		k.box(Vector3(0.068, 0.082, -0.004), Vector3(0.006, 0.008, 0.036), Color("3a3f45"))
		return k.mesh())


static func _hard_hat(k: ModelKit, color: Color) -> void:
	k.look(0.3).ball(Vector3(0, 0.214, 0), 0.039, color, 0.9, 0.5)
	k.prism(Vector3(0, 0.211, -0.006), 0.05, 0.05, 0.006, 12, color)
	k.look()


static func _hair(k: ModelKit, color: Color, long: bool) -> void:
	k.ball(Vector3(0, 0.214, 0.004), 0.037, color, 0.95, 0.5)
	if long:
		k.box(Vector3(0, 0.193, 0.026), Vector3(0.056, 0.055, 0.02), color)


static func _body(k: ModelKit, top: Color, legs: Color, skin: Color, step: int) -> void:
	k.look()
	for side: int in [-1, 1]:
		# Legs and arms swing in opposite directions.
		var swing := 0.5 * step * side
		var leg := Transform3D(Basis(Vector3.RIGHT, swing), Vector3(0.02 * side, 0.083, 0))
		k.box(Vector3(0, -0.036, 0), Vector3(0.027, 0.072, 0.032), legs, leg)
		k.box(Vector3(0, -0.075, -0.006), Vector3(0.029, 0.016, 0.046), Color("3b2c24"), leg)
		var arm := Transform3D(Basis(Vector3.RIGHT, -swing), Vector3(0.05 * side, 0.16, 0))
		k.box(Vector3(0, -0.03, 0), Vector3(0.021, 0.064, 0.027), top.darkened(0.08), arm)
		k.box(Vector3(0, -0.068, 0), Vector3(0.018, 0.018, 0.02), skin, arm)
	k.prism(Vector3(0, 0.078, 0), 0.034, 0.042, 0.088, 8, top)
	k.prism(Vector3(0, 0.162, 0), 0.015, 0.015, 0.02, 8, skin)
	k.ball(Vector3(0, 0.206, 0), 0.034, skin)
	# Eyes.
	for side: int in [-1, 1]:
		k.box(Vector3(0.012 * side, 0.209, -0.0325), Vector3(0.0075, 0.0095, 0.005), Color("1c1613"))


static func tree(reality: int) -> ArrayMesh:
	return _cached("tree%d" % reality, func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		if p.tree == "spike":
			k.look(0.2).prism(Vector3(0, -0.05, 0), 0.05, 0.0, 0.26, 5, p.leaf)
			k.prism(Vector3(0.05, -0.05, 0.02), 0.03, 0.0, 0.17, 5, p.trunk, Transform3D(Basis(Vector3.BACK, -0.3)))
		else:
			k.prism(Vector3(0, -0.04, 0), 0.012, 0.01, 0.08, 5, p.trunk)
			k.prism(Vector3(0, 0.03, 0), 0.066, 0.022, 0.075, 8, p.leaf.darkened(0.08))
			k.prism(Vector3(0, 0.075, 0), 0.054, 0.016, 0.07, 8, p.leaf)
			k.prism(Vector3(0, 0.118, 0), 0.04, 0.0, 0.085, 8, p.leaf.lightened(0.12))
		return k.mesh())
