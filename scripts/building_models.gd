class_name BuildingModels
extends RefCounted
## Every building, made in code. The path that went furthest decides the shape and the colours,
## so each upgrade looks different. A building fits in a circle with radius 0.5.

const GOLD := Color("f2bd3c")
const INK := Color("2b303a")


## `spin` is the part that turns by itself, see spinner().
static func base(kind: Balance.Kind, tiers: Array, reality: int) -> ArrayMesh:
	return Models.cached("b%d-%s-%d" % [kind, _key(tiers), reality], func() -> ArrayMesh:
		var k := ModelKit.new()
		var n := _best(tiers)
		var m := tiers.find(n)
		var c := paint(reality, m, n)
		if kind != Balance.Kind.SHIP:
			_pad(k, c, tiers, m, n)
		match kind:
			Balance.Kind.HOUSE: _house(k, c, m, n)
			Balance.Kind.LAB: _lab(k, c, m, n)
			Balance.Kind.BASE: _base(k, c, m, n)
			Balance.Kind.MINE: _mine(k, c, m, n)
			Balance.Kind.SOLAR: _solar(k, c, m, n)
			Balance.Kind.SHIELD: _shield(k, c, m, n)
			Balance.Kind.WORKSHOP: _workshop(k, c, m, n)
			Balance.Kind.WIND: _wind(k, c, m, n)
			Balance.Kind.REACTOR: _reactor(k, c, m, n)
			Balance.Kind.SHIP: WeaponModels.hull(k, c, m, n)
			Balance.Kind.PAD: RaidModels.pad(k, c, m, n)
			_: WeaponModels.mount(k, c, kind, m, n)
		return k.mesh())


static func _key(t: Array) -> String:
	return "%d%d%d" % [t[0], t[1], t[2]]


static func _best(t: Array) -> int:
	return maxi(t[0], maxi(t[1], t[2]))


## The colours of a reality, repainted for the path and tier: plain walls first, then the colour of the path,
## then dark steel, then full armour in that colour, and gold at the end.
static func paint(reality: int, m: int, n: int) -> Dictionary:
	var c: Dictionary = Reality.ALL[reality].duplicate()
	var own: Color = Upgrades.COLORS[m]
	c["main"] = c.stripe if n == 0 else own
	c["body"] = [c.wall, c.wall, Color(c.wall).lerp(own, 0.22), INK.lightened(0.12), own.darkened(0.22), GOLD][n]
	c["trim"] = [c.wall2, own, own, own, Color("f4f6f8"), INK][n]
	c["light"] = c.window if n < 2 else own.lightened(0.35)
	c["shine"] = [0.0, 0.25, 0.45, 0.8, 1.0, 1.0][n]
	c["gloss"] = [0.1, 0.15, 0.3, 0.6, 0.55, 0.95][n]
	return c


static func _pad(k: ModelKit, c: Dictionary, t: Array, m: int, n: int) -> void:
	var stone: Color = Color("a9aca8").lerp(c.rock, 0.35)
	k.look().prism(Vector3(0, -0.2, 0), 0.5, 0.47, 0.22, 16, stone if n < 3 else INK.lightened(0.18))
	k.prism(Vector3(0, 0.02, 0), 0.44, 0.44, 0.006, 16, Color("83878a").lerp(c.rock, 0.3) if n < 3 else INK)
	if n >= 2:
		# A band of light that gets brighter.
		k.look(0, c.shine).ring(Vector3(0, 0.025, 0), 0.455, 0.022 + 0.004 * n, 0.012, c.main)
	if n == 5:
		k.look(0.9).ring(Vector3(0, 0.005, 0), 0.49, 0.03, 0.05, GOLD)
	# One lamp per tier.
	k.look(0, 1)
	for i in n:
		var a := TAU * i / 5.0 + 0.3
		k.box(Vector3(cos(a) * 0.455, 0.045, sin(a) * 0.455), Vector3.ONE * 0.04, c.main)
	# The side path shows as extra equipment along the edge.
	for path in 3:
		if path != m:
			for i in int(t[path]):
				var a := 2.2 * path + 0.55 * i + 0.9
				var at := Vector3(cos(a) * 0.37, 0.02, sin(a) * 0.37)
				k.look(0.4).box(at + Vector3(0, 0.05, 0), Vector3(0.09, 0.1, 0.09), Upgrades.COLORS[path])
				k.look(0, 1).box(at + Vector3(0, 0.105, 0), Vector3(0.055, 0.012, 0.055), Color(Upgrades.COLORS[path]).lightened(0.5))
				k.look(0.6).prism(at + Vector3(0.03, 0.1, 0.03), 0.006, 0.004, 0.09 + 0.05 * i, 5, c.steel)
	k.look()


## A block with lit window strips.
static func _block(k: ModelKit, c: Dictionary, at: Vector3, size: Vector3, floors: int, color: Color, roof := Color.TRANSPARENT, gloss := 0.1) -> void:
	k.look(gloss).box(at + Vector3.UP * size.y * 0.5, size, color)
	k.box(at + Vector3.UP * (size.y + 0.008), Vector3(size.x * 0.92, 0.016, size.z * 0.92), c.dark if roof.a == 0.0 else roof)
	k.look(0.3, 0.8)
	for i in floors:
		var y := size.y * (i + 0.6) / floors
		k.box(at + Vector3.UP * y, Vector3(size.x * 0.8, size.y * 0.28 / floors, size.z + 0.008), c.light)
		k.box(at + Vector3.UP * y, Vector3(size.x + 0.008, size.y * 0.28 / floors, size.z * 0.8), c.light)
	k.look()


static func _around(i: int, count: int, radius: float, shift := 0.0) -> Vector3:
	var a := TAU * i / count + shift
	return Vector3(cos(a) * radius, 0.02, sin(a) * radius)


static func _chimney(k: ModelKit, c: Dictionary, at: Vector3, height: float, hot := true) -> void:
	k.look(0.2).prism(at, 0.035, 0.026, height, 10, c.body.darkened(0.1))
	k.ring(at + Vector3.UP * height * 0.85, 0.03, 0.012, 0.03, c.main)
	if hot:
		k.look(0, 1).prism(at + Vector3.UP * height, 0.02, 0.02, 0.008, 8, c.light)
	k.look()


static func _flag(k: ModelKit, c: Dictionary, at: Vector3, height: float) -> void:
	k.look(0.6).prism(at, 0.009, 0.006, height, 6, c.steel)
	k.look(0, 0.25).box(at + Vector3(0.06, height - 0.04, 0), Vector3(0.12, 0.07, 0.008), c.main)
	k.look()


static func _dish(k: ModelKit, c: Dictionary, at: Vector3, radius: float, lean := 0.8) -> void:
	var tilt := Transform3D(Basis(Vector3.RIGHT, lean), at)
	k.look(0.5).prism(Vector3.ZERO, radius * 0.25, radius, radius * 0.4, 14, c.wall, tilt)
	k.prism(Vector3(0, radius * 0.4, 0), 0.008, 0.004, radius * 0.5, 5, c.steel, tilt)
	k.look(0, 1).ball(tilt * Vector3(0, radius * 0.95, 0), radius * 0.13, c.light)
	k.look()


static func _cottage(k: ModelKit, c: Dictionary) -> void:
	_block(k, c, Vector3(-0.08, 0.02, -0.06), Vector3(0.3, 0.2, 0.26), 2, c.wall, c.roof)
	_block(k, c, Vector3(0.2, 0.02, 0.0), Vector3(0.18, 0.12, 0.24), 1, Color(c.wall2).lerp(c.wall, 0.5), c.roof2)
	_block(k, c, Vector3(-0.06, 0.02, 0.22), Vector3(0.34, 0.12, 0.16), 1, c.wall, c.roof)


static func _house(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	match [m if n > 0 else -1, n]:
		[0, 1]:
			_block(k, c, Vector3(-0.08, 0.02, -0.06), Vector3(0.3, 0.32, 0.26), 3, c.body, c.main)
			_block(k, c, Vector3(0.2, 0.02, 0.0), Vector3(0.18, 0.2, 0.24), 2, c.wall2, c.main)
			_block(k, c, Vector3(-0.06, 0.02, 0.22), Vector3(0.34, 0.12, 0.16), 1, c.wall, c.roof)
		[0, 2]:
			for i in 3:
				_block(k, c, Vector3(-0.24 + 0.24 * i, 0.02, -0.12 + 0.1 * (i % 2)), Vector3(0.2, 0.44 - 0.08 * (i % 2), 0.2), 4, c.body, c.main)
				k.look(0.2)
				for j in 3:
					k.box(Vector3(-0.24 + 0.24 * i, 0.12 + 0.1 * j, 0.01 + 0.1 * (i % 2)), Vector3(0.15, 0.012, 0.06), c.main)
			_block(k, c, Vector3(0, 0.02, 0.27), Vector3(0.4, 0.09, 0.12), 1, c.wall, c.roof)
		[0, 3]:
			_block(k, c, Vector3(0, 0.02, 0), Vector3(0.5, 0.14, 0.46), 1, c.body, c.main, 0.5)
			_block(k, c, Vector3(-0.07, 0.16, -0.05), Vector3(0.24, 0.62, 0.24), 8, c.body, c.main, 0.5)
			_block(k, c, Vector3(0.13, 0.16, 0.08), Vector3(0.16, 0.36, 0.16), 5, c.body, c.main, 0.5)
			k.look(0, 1).box(Vector3(-0.07, 0.47, 0.073), Vector3(0.03, 0.6, 0.01), c.main)
			k.look(0.6).prism(Vector3(-0.07, 0.78, -0.05), 0.012, 0.004, 0.2, 6, c.steel)
		[0, 4]:
			# Terraces with gardens and a glass top.
			for i in 4:
				var size := 0.66 - 0.14 * i
				_block(k, c, Vector3(0, 0.02 + 0.17 * i, 0), Vector3(size, 0.14, size), 2, c.body, Color("4fae4a"), 0.4)
				k.look(0.2)
				for j in 8:
					k.ball(Vector3(0, 0.185 + 0.17 * i, 0) + _around(j, 8, size * 0.58, 0.39) * Vector3(1, 0, 1), 0.026, Color("3a9a3c"), 0.9)
			k.look(0.8, 0.7).ball(Vector3(0, 0.7, 0), 0.13, c.light, 1.3, 0.5)
		[0, 5]:
			for i in 6:
				var tall: float = [0.75, 0.55, 0.9, 0.6, 0.8, 0.5][i]
				var at := _around(i, 6, 0.29)
				_block(k, c, at, Vector3(0.15, tall, 0.15), 7, INK.lightened(0.1) if i % 2 else GOLD.darkened(0.1), c.main, 0.8)
				k.look(0, 1).prism(at + Vector3.UP * tall, 0.02, 0.0, 0.1, 6, c.main)
			_block(k, c, Vector3(0, 0.02, 0), Vector3(0.24, 1.15, 0.24), 12, GOLD, c.main, 0.9)
			k.look(0.9).prism(Vector3(0, 1.17, 0), 0.09, 0.0, 0.35, 8, GOLD)
			k.look(0.7).ring(Vector3(0, 0.5, 0), 0.3, 0.05, 0.03, c.steel)
			k.look(0, 1).ring(Vector3(0, 0.52, 0), 0.3, 0.02, 0.012, c.light)
		[1, 1]:
			_cottage(k, c)
			_chimney(k, c, Vector3(-0.18, 0.2, -0.1), 0.16)
			for i in 5:
				k.look().box(Vector3(-0.2 + 0.07 * i, 0.155, 0.33), Vector3(0.07, 0.014, 0.1), c.main if i % 2 == 0 else Color.WHITE)
		[1, 2]:
			_block(k, c, Vector3(0.1, 0.02, 0), Vector3(0.42, 0.18, 0.4), 2, c.body, c.main)
			k.look(0.1).box(Vector3(-0.22, 0.27, 0), Vector3(0.16, 0.5, 0.16), c.wall)
			k.prism(Vector3(-0.22, 0.52, 0), 0.14, 0.0, 0.18, 4, c.main)
			var face := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.22, 0.42, 0.08))
			k.look(0, 1).prism(Vector3.ZERO, 0.058, 0.058, 0.012, 14, Color("fff6d8"), face)
			k.look().box(Vector3(-0.22, 0.435, 0.095), Vector3(0.008, 0.04, 0.006), INK)
			k.box(Vector3(-0.208, 0.42, 0.095), Vector3(0.03, 0.008, 0.006), INK)
		[1, 3]:
			var side := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.3, 0.17, -0.05))
			k.look(0.2).box(Vector3(0, 0.1, -0.05), Vector3(0.6, 0.16, 0.44), c.wall)
			for i in 6:
				k.look(0.1, 0.1).prism(Vector3(0, 0.1 * i, 0), 0.22, 0.22, 0.1, 16, c.main if i % 2 == 0 else Color("fff6e6"), side)
			k.look(0, 0.9).box(Vector3(0, 0.1, 0.175), Vector3(0.44, 0.08, 0.008), c.light)
			for i in 3:
				var at := Vector3(-0.24 + 0.24 * i, 0.02, 0.33)
				k.look().box(at + Vector3.UP * 0.035, Vector3(0.12, 0.05, 0.08), Color("9a6b42"))
				k.prism(at + Vector3.UP * 0.13, 0.1, 0.0, 0.06, 6, [Color("e8485e"), c.main, Color("3fb878")][i])
				k.prism(at, 0.008, 0.008, 0.14, 5, c.steel)
		[1, 4]:
			for side: int in [-1, 1]:
				k.look(0.95, 0.12).box(Vector3(0.17 * side, 0.42, -0.06), Vector3(0.2, 0.8, 0.2), Color("4f8fb8"))
				k.look(0.3)
				for i in 9:
					k.box(Vector3(0.17 * side, 0.07 + 0.09 * i, -0.06), Vector3(0.208, 0.014, 0.208), c.main)
				k.look(0.5).prism(Vector3(0.17 * side, 0.82, -0.06), 0.1, 0.02, 0.1, 4, c.main)
			k.look(0.4, 0.4).box(Vector3(0, 0.55, -0.06), Vector3(0.18, 0.07, 0.1), c.light)
			for i in 6:
				k.look(0.2).box(Vector3(-0.25 + 0.1 * i, 0.055 + 0.07 * (i % 2), 0.3), Vector3(0.09, 0.065, 0.14), [Color("d8483c"), Color("3f8fd0"), c.main][i % 3])
		[1, 5]:
			k.look(0.3).box(Vector3(0, 0.11, 0), Vector3(0.6, 0.18, 0.5), Color("fff4dc"))
			k.look(0, 0.9).box(Vector3(0, 0.11, 0.253), Vector3(0.46, 0.09, 0.008), c.light)
			k.look(0.5).prism(Vector3(0, 0.2, 0), 0.2, 0.19, 0.16, 16, Color("fff4dc"))
			k.look(1.0, 0.18).ball(Vector3(0, 0.36, 0), 0.2, GOLD, 1.25, 0.5)
			k.prism(Vector3(0, 0.6, 0), 0.02, 0.0, 0.16, 8, GOLD)
			for i in 4:
				var at := Vector3(0.32 if i & 1 else -0.32, 0.02, 0.27 if i & 2 else -0.27)
				k.look(0.4).prism(at, 0.045, 0.036, 0.52, 10, Color("fff4dc"))
				k.look(1.0, 0.18).ball(at + Vector3.UP * 0.52, 0.055, GOLD, 1.3, 0.6)
				k.prism(at + Vector3.UP * 0.58, 0.01, 0.0, 0.08, 6, GOLD)
			for i in 6:
				k.look(0.4).prism(Vector3(-0.25 + 0.1 * i, 0.02, 0.29), 0.014, 0.014, 0.17, 8, GOLD)
		[2, 1]:
			_cottage(k, c)
			k.look(0.5).box(Vector3(0.28, 0.07, 0.24), Vector3(0.17, 0.09, 0.1), c.main)
			k.box(Vector3(0.28, 0.13, 0.24), Vector3(0.08, 0.02, 0.015), c.dark)
			k.bar(Vector3(0.13, 0.02, 0.2), Vector3(0.09, 0.24, 0.06), 0.015, c.steel)
			k.bar(Vector3(0.18, 0.02, 0.2), Vector3(0.14, 0.24, 0.06), 0.015, c.steel)
		[2, 2]:
			_block(k, c, Vector3(0.1, 0.02, 0.08), Vector3(0.34, 0.22, 0.32), 2, c.body, c.main)
			_crane(k, c, Vector3(-0.24, 0.02, -0.2), 0.68)
		[2, 3]:
			_crane(k, c, Vector3(-0.28, 0.02, -0.22), 0.74)
			for i in 2:
				k.look(0.6).prism(Vector3(0.05 + 0.2 * i, 0.12, -0.16), 0.03, 0.09, 0.08, 12, c.steel)
				k.prism(Vector3(0.05 + 0.2 * i, 0.2, -0.16), 0.09, 0.09, 0.26, 12, c.body)
				k.look(0, 0.9).prism(Vector3(0.05 + 0.2 * i, 0.34, -0.16), 0.092, 0.092, 0.03, 12, c.main)
				k.look(0.5).prism(Vector3(0.05 + 0.2 * i, 0.46, -0.16), 0.09, 0.02, 0.06, 12, c.main)
			_digger(k, c, Vector3(0.12, 0.02, 0.22))
		[2, 4]:
			for i in 8:
				var at := _around(i, 8, 0.36, 0.39)
				k.look(0.2).box(Vector3.ZERO, Vector3(0.12, 0.24, 0.29), Color("a8adb2"), Transform3D(Basis(Vector3.UP, -TAU * i / 8 - 0.39), at + Vector3.UP * 0.12))
				k.look(0, 0.9).box(Vector3.ZERO, Vector3(0.125, 0.025, 0.2), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 8 - 0.39), at + Vector3.UP * 0.19))
			_block(k, c, Vector3(0, 0.02, 0), Vector3(0.32, 0.46, 0.32), 4, c.body, c.trim, 0.4)
			k.look(0.6).prism(Vector3(0, 0.5, 0), 0.13, 0.06, 0.12, 6, c.steel)
		[2, 5]:
			k.look(0.8).prism(Vector3(0, 0.02, 0), 0.32, 0.16, 0.42, 12, GOLD)
			k.prism(Vector3(0, 0.44, 0), 0.16, 0.26, 0.3, 12, INK)
			for i in 4:
				k.look(0, 1).ring(Vector3(0, 0.12 + 0.12 * i, 0), 0.3 - 0.04 * i, 0.03, 0.025, Color("5aff9a"))
			k.look(0, 1).prism(Vector3(0, 0.73, 0), 0.22, 0.22, 0.02, 14, Color("8affc0"))
			for i in 4:
				var at := _around(i, 4, 0.38, 0.78)
				k.look(0.7).prism(at, 0.05, 0.05, 0.3, 10, c.steel)
				k.bar(at + Vector3.UP * 0.28, Vector3(0, 0.4, 0) + (at - Vector3.UP * 0.02) * 0.45, 0.04, GOLD)
				k.look().ball(at + Vector3.UP * 0.32, 0.05, Color("3fae4a"), 1.0, 0.6)
		_:
			_cottage(k, c)
	k.look()


static func _crane(k: ModelKit, c: Dictionary, at: Vector3, height: float) -> void:
	k.look(0.4)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		k.box(at + Vector3(s.x * 0.025, height * 0.5, s.y * 0.025), Vector3(0.012, height, 0.012), c.main)
	for i in 7:
		k.box(at + Vector3(0, height * (i + 0.5) / 7.0, 0), Vector3(0.062, 0.01, 0.062), c.main)
	k.box(at + Vector3(0.17, height, 0.12), Vector3(0.012, 0.03, 0.012), c.main)
	var arm := Transform3D(Basis(Vector3.UP, -0.6), at + Vector3.UP * height)
	k.box(Vector3(0.16, 0.02, 0), Vector3(0.52, 0.035, 0.035), c.main, arm)
	k.box(Vector3(-0.1, 0.0, 0), Vector3(0.09, 0.07, 0.06), c.dark, arm)
	k.box(Vector3(0.02, 0.06, 0), Vector3(0.06, 0.06, 0.06), c.wall, arm)
	k.box(Vector3(0.36, -0.1, 0), Vector3(0.006, 0.22, 0.006), c.dark, arm)
	k.box(Vector3(0.36, -0.23, 0), Vector3(0.09, 0.05, 0.06), c.wall2, arm)
	k.look()


static func _digger(k: ModelKit, c: Dictionary, at: Vector3) -> void:
	for side: int in [-1, 1]:
		k.look().box(at + Vector3(0, 0.03, 0.055 * side), Vector3(0.2, 0.05, 0.035), INK)
	k.look(0.4).box(at + Vector3(-0.02, 0.085, 0), Vector3(0.14, 0.06, 0.1), c.main)
	k.look(0.3, 0.4).box(at + Vector3(-0.05, 0.14, 0), Vector3(0.07, 0.06, 0.08), c.light)
	k.look(0.5).box(at + Vector3(0.14, 0.045, 0), Vector3(0.02, 0.07, 0.17), c.steel)
	k.look()


static func _lab(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var small := func(color: Color) -> void:
		k.look(0.1).prism(Vector3(-0.1, 0.02, 0.04), 0.25, 0.24, 0.12, 14, c.body)
		k.look(0.5, 0.35).ball(Vector3(-0.1, 0.14, 0.04), 0.225, color, 0.85, 0.5)
		_block(k, c, Vector3(0.23, 0.02, 0.02), Vector3(0.18, 0.24, 0.3), 2, c.body, c.roof2)
	match [m if n > 0 else -1, n]:
		[0, 1]:
			small.call(c.wall)
			k.look(0.3).box(Vector3(-0.1, 0.27, 0.06), Vector3(0.06, 0.13, 0.4), INK)
			var tube := Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(-0.1, 0.22, 0.08))
			k.look(0.6).prism(Vector3.ZERO, 0.05, 0.065, 0.34, 12, c.main, tube)
			k.look(0.4, 0.8).prism(Vector3(0, 0.341, 0), 0.05, 0.05, 0.006, 12, c.light, tube)
		[0, 2]:
			for i in 6:
				var at := Vector3(-0.25 + 0.25 * (i % 3), 0.02, -0.16 + 0.3 * int(i / 3.0))
				k.look(0.6).box(at + Vector3.UP * 0.19, Vector3(0.17, 0.38, 0.2), INK)
				k.look(0, 1)
				for j in 5:
					k.box(at + Vector3(0, 0.07 + 0.065 * j, 0.102), Vector3(0.12, 0.012, 0.005), c.main if (i + j) % 3 else Color("6affc0"))
				k.look(0.4).box(at + Vector3.UP * 0.39, Vector3(0.18, 0.02, 0.21), c.main)
		[0, 3]:
			for i in 3:
				var at := _around(i, 3, 0.24, 0.5)
				k.look(0.3).prism(at, 0.17, 0.17, 0.08, 14, c.body)
				k.look(0.9, 0.3).ball(at + Vector3.UP * 0.12, 0.17, Color("f4f8fc"), 0.95)
				k.look(0, 1).ring(at + Vector3.UP * 0.13, 0.172, 0.014, 0.02, c.main)
				k.look(0.5).bar(at + Vector3.UP * 0.1, Vector3(0, 0.12, 0), 0.08, c.steel)
			k.look(0.6).prism(Vector3(0, 0.02, 0), 0.09, 0.05, 0.5, 10, c.steel)
			_dish(k, c, Vector3(0, 0.52, 0), 0.12)
		[0, 4]:
			k.look(0.5).prism(Vector3(0, 0.02, 0), 0.34, 0.28, 0.12, 8, c.body)
			for i in 4:
				var at := _around(i, 4, 0.29, 0.78)
				k.look(0.6).bar(at + Vector3.UP * 0.1, Vector3(at.x * 0.5, 0.78, at.z * 0.5), 0.045, c.trim)
			k.look(0.7).ring(Vector3(0, 0.78, 0), 0.16, 0.05, 0.05, c.trim)
			var turned := Transform3D(Basis(Vector3(1, 0, 1).normalized(), 0.8), Vector3(0, 0.45, 0))
			k.look(0, 1).box(Vector3.ZERO, Vector3.ONE * 0.2, c.light, turned)
			k.look(0.8).ring(Vector3(0, 0.45, 0), 0.25, 0.02, 0.02, c.main)
		[0, 5]:
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.36, 0.2, 0.16, 6, GOLD)
			for i in 3:
				var turn := Transform3D(Basis(Vector3.UP, TAU * i / 3.0), Vector3.ZERO)
				k.look(0.9)
				k.bar(turn * Vector3(0.36, 0.05, 0), turn * Vector3(0.42, 0.45, 0), 0.06, INK)
				k.bar(turn * Vector3(0.42, 0.45, 0), turn * Vector3(0.22, 0.85, 0), 0.05, GOLD)
			k.look(0.4, 0.7).ball(Vector3(0, 0.6, 0), 0.23, c.main)
			var eye := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.6, 0.2))
			k.look(0, 1).prism(Vector3.ZERO, 0.12, 0.09, 0.03, 16, Color("fff2d0"), eye)
			k.look().prism(Vector3(0, 0.02, 0), 0.05, 0.05, 0.022, 12, INK, eye)
		[1, 1], [1, 2]:
			small.call(c.main.lightened(0.15))
			k.look(0.4).box(Vector3(0, 0.04, 0.36), Vector3(0.6, 0.03, 0.09), INK)
			k.look(0, 0.5)
			for i in 3:
				var target := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.29 + 0.008 * i, 0.13, 0.36))
				k.prism(Vector3.ZERO, 0.075 - 0.024 * i, 0.075 - 0.024 * i, 0.01, 12, Color("e8403a") if i % 2 == 0 else Color.WHITE, target)
			k.look(0.6).box(Vector3(0.24, 0.1, 0.36), Vector3(0.12, 0.05, 0.05), c.main)
			if n == 2:
				# A hologram of a flight path.
				k.look(0, 0.9)
				for i in 9:
					var x := -0.28 + 0.07 * i
					k.box(Vector3(x, 0.5 + 0.16 * (1.0 - pow(x / 0.28, 2)), -0.05), Vector3(0.045, 0.02, 0.02), c.main)
				k.ring(Vector3(0, 0.46, -0.05), 0.28, 0.012, 0.01, c.light)
		[1, 3]:
			_block(k, c, Vector3(-0.18, 0.02, -0.08), Vector3(0.28, 0.3, 0.4), 2, c.body, c.main, 0.5)
			_chimney(k, c, Vector3(-0.26, 0.32, -0.18), 0.3)
			_chimney(k, c, Vector3(-0.1, 0.32, -0.18), 0.22)
			k.look(0.5).prism(Vector3(0.2, 0.02, 0.05), 0.12, 0.17, 0.2, 14, INK)
			k.look(0, 1).prism(Vector3(0.2, 0.2, 0.05), 0.15, 0.15, 0.025, 14, Color("ff8a2a"))
			for i in 3:
				k.look(0.6, 0.5).box(Vector3(-0.1 + 0.13 * i, 0.05, 0.36), Vector3(0.1, 0.05, 0.05), Color("ffa040"))
		[1, 4]:
			k.look(0.4).prism(Vector3(0, 0.02, 0), 0.34, 0.3, 0.14, 12, c.body)
			k.look(0.6).ring(Vector3(0, 0.3, 0), 0.27, 0.15, 0.13, INK.lightened(0.15))
			for i in 10:
				k.look(0.6).box(Vector3.ZERO, Vector3(0.18, 0.17, 0.045), c.trim, Transform3D(Basis(Vector3.UP, -TAU * i / 10), _around(i, 10, 0.27) + Vector3.UP * 0.28))
			k.look(0, 1).ring(Vector3(0, 0.38, 0), 0.27, 0.07, 0.03, c.light)
			k.ball(Vector3(0, 0.34, 0), 0.1, c.light)
		[1, 5]:
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.36, 0.26, 0.12, 8, GOLD)
			for side: int in [-1, 1]:
				k.look(0.8).bar(Vector3(0.3 * side, 0.1, 0), Vector3(0.4 * side, 0.5, 0), 0.09, INK)
				k.bar(Vector3(0.4 * side, 0.5, 0), Vector3(0.28 * side, 0.8, 0), 0.07, GOLD)
				k.look(0, 1).box(Vector3(0.3 * side, 0.55, 0), Vector3(0.06, 0.1, 0.1), c.main)
			k.look(0.9).ball(Vector3(0, 0.55, 0), 0.19, Color("0a0812"))
			k.look(0, 1).ring(Vector3(0, 0.55, 0), 0.24, 0.035, 0.012, c.light, Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0.18, 0.03, 0)))
		[2, 1]:
			small.call(c.main)
			var board := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(-0.1, 0.12, 0.36))
			k.look(0, 0.35).box(Vector3.ZERO, Vector3(0.34, 0.2, 0.012), Color("2f6fd0"), board)
			k.look(0, 0.8)
			for i in 3:
				k.box(Vector3(-0.08 + 0.08 * i, 0, 0.008), Vector3(0.008, 0.14, 0.004), Color.WHITE, board)
				k.box(Vector3(0, -0.05 + 0.05 * i, 0.008), Vector3(0.26, 0.006, 0.004), Color.WHITE, board)
		[2, 2], [2, 5]:
			# A printer; the biggest one makes whole houses.
			var gold := n == 5
			var frame: Color = GOLD if gold else c.main
			k.look(0.4).box(Vector3(0, 0.05, 0), Vector3(0.62, 0.06, 0.56), INK)
			var h := 0.85 if gold else 0.5
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				k.look(0.8).box(Vector3(s.x * 0.28, h * 0.5, s.y * 0.25), Vector3(0.045, h, 0.045), frame)
			k.box(Vector3(0, h, -0.25), Vector3(0.6, 0.045, 0.045), frame)
			k.box(Vector3(0, h, 0.25), Vector3(0.6, 0.045, 0.045), frame)
			k.box(Vector3(0.05, h, 0), Vector3(0.05, 0.04, 0.54), c.steel)
			k.prism(Vector3(0.05, h - 0.16, 0), 0.01, 0.05, 0.14, 8, INK)
			k.look(0, 1).prism(Vector3(0.05, h - 0.3, 0), 0.006, 0.006, 0.15, 5, c.light)
			if gold:
				_block(k, c, Vector3(0, 0.08, 0), Vector3(0.28, 0.26, 0.24), 3, Color("dff2ff"), c.main, 0.5)
				k.look(0, 1).box(Vector3(0, 0.36, 0), Vector3(0.3, 0.012, 0.26), c.light)
			else:
				k.look(0, 0.8).prism(Vector3(0.0, 0.08, 0), 0.12, 0.08, 0.12, 6, c.light)
		[2, 3]:
			_block(k, c, Vector3(-0.02, 0.02, -0.14), Vector3(0.66, 0.24, 0.32), 1, c.body, c.main, 0.5)
			for i in 4:
				k.look(0.2).box(Vector3(-0.26 + 0.16 * i, 0.3, -0.14), Vector3(0.1, 0.07, 0.3), c.main, Transform3D(Basis(Vector3.BACK, 0.0), Vector3.ZERO))
			k.look(0.3).box(Vector3(0, 0.07, 0.22), Vector3(0.74, 0.05, 0.16), INK)
			for i in 4:
				k.look(0.3, 0.2).box(Vector3(-0.27 + 0.18 * i, 0.13, 0.22), Vector3.ONE * 0.085, c.wall if i % 2 else c.main)
		[2, 4]:
			for i in 7:
				var at := Vector3(0, 0.02, 0) if i == 6 else _around(i, 6, 0.27)
				var h: float = 0.5 if i == 6 else 0.22 + 0.07 * (i % 3)
				k.look(0.6).prism(at, 0.145, 0.145, h, 6, c.body)
				k.look(0, 1).prism(at + Vector3.UP * h, 0.11, 0.11, 0.012, 6, c.light)
				k.look(0.6).ring(at + Vector3.UP * h, 0.13, 0.025, 0.03, c.trim, Transform3D.IDENTITY, 6)
		_:
			small.call(c.accent.darkened(0.15))
			k.look(0.5).prism(Vector3(0.23, 0.26, -0.05), 0.012, 0.012, 0.16, 6, c.steel)
			_dish(k, c, Vector3(0.23, 0.42, -0.05), 0.1)
	k.look()


static func _hangar(k: ModelKit, c: Dictionary, color: Color) -> void:
	var side := Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(-0.02, 0.1, -0.08))
	k.look(0.25).box(Vector3(-0.1, 0.07, -0.08), Vector3(0.42, 0.12, 0.38), c.wall)
	k.prism(Vector3(0, -0.29, 0), 0.19, 0.19, 0.42, 16, color, side)
	k.look(0, 0.5).box(Vector3(0.115, 0.1, -0.08), Vector3(0.006, 0.12, 0.2), c.light)
	k.look()


static func _watchtower(k: ModelKit, c: Dictionary, at: Vector3, h: float, color: Color) -> void:
	k.look(0.4).prism(at, 0.045, 0.03, h, 6, c.steel)
	k.look(0.2).box(at + Vector3.UP * (h + 0.03), Vector3(0.15, 0.09, 0.15), color)
	k.look(0, 0.9).box(at + Vector3.UP * (h + 0.035), Vector3(0.156, 0.03, 0.156), c.light)
	k.look(0.2).prism(at + Vector3.UP * (h + 0.075), 0.12, 0.0, 0.06, 4, c.main)
	k.look()


static func _missile(k: ModelKit, at: Vector3, r: float, h: float, body: Color, nose: Color) -> void:
	k.look(0.5).prism(at, r, r, h * 0.7, 10, body)
	k.prism(at + Vector3.UP * h * 0.7, r, 0.0, h * 0.3, 10, nose)
	k.prism(at + Vector3.UP * h * 0.58, r * 1.03, r * 1.03, h * 0.05, 10, nose)
	for i in 4:
		var a := TAU * i / 4.0
		k.box(at + Vector3(cos(a) * r * 1.3, h * 0.1, sin(a) * r * 1.3), Vector3(r * 1.1 if i % 2 == 0 else r * 0.2, h * 0.18, r * 0.2 if i % 2 == 0 else r * 1.1), nose)
	k.look()


static func _base(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var olive: Color = Color("7f9a5a").lerp(c.roof2, 0.25)
	match [m if n > 0 else -1, n]:
		[0, 1], [0, 2]:
			_hangar(k, c, olive if n == 1 else c.main)
			for i in 2 + n:
				var at := Vector3(-0.3 + 0.17 * i, 0.02, 0.28 - 0.05 * absf(i - 1.5))
				k.look().prism(at, 0.085, 0.0, 0.12, 4, c.main.darkened(0.1 * (i % 2)))
				k.box(at + Vector3(0, 0.03, 0.06), Vector3(0.03, 0.05, 0.01), INK)
			_flag(k, c, Vector3(0.28, 0.02, -0.18), 0.3 + 0.16 * n)
			if n == 2:
				k.look(0.1).box(Vector3(0.28, 0.025, 0.02), Vector3(0.2, 0.01, 0.3), Color("c9a06a"))
				for i in 3:
					k.look(0.3).prism(Vector3(0.22 + 0.06 * i, 0.02, 0.05), 0.012, 0.012, 0.09, 6, c.main)
		[0, 3]:
			k.look(0.2).box(Vector3(0, 0.05, 0), Vector3(0.66, 0.06, 0.46), c.wall2)
			_block(k, c, Vector3(0, 0.08, -0.05), Vector3(0.54, 0.26, 0.28), 2, c.body, c.main, 0.4)
			for i in 6:
				k.look(0.2).prism(Vector3(-0.25 + 0.1 * i, 0.08, 0.15), 0.022, 0.018, 0.24, 10, Color("f4efe2"))
			k.box(Vector3(0, 0.34, 0.12), Vector3(0.6, 0.04, 0.12), Color("f4efe2"))
			k.prism(Vector3(0, 0.36, 0.06), 0.34, 0.0, 0.14, 4, c.main, Transform3D(Basis(Vector3.UP, PI / 4).scaled(Vector3(1, 1, 0.5)), Vector3(0, 0, 0.05)))
			_flag(k, c, Vector3(0, 0.42, -0.05), 0.34)
		[0, 4], [0, 5]:
			var stone: Color = c.body if n == 4 else INK.lightened(0.1)
			var count := 4 if n == 4 else 6
			for i in count:
				var at := _around(i, count, 0.36, 0.78)
				var next := _around(i + 1, count, 0.36, 0.78)
				k.look(0.4).bar(at + Vector3.UP * 0.1, next + Vector3.UP * 0.1, 0.09, stone)
				k.bar(at + Vector3.UP * 0.17, next + Vector3.UP * 0.17, 0.05, c.main if n == 4 else GOLD)
				k.prism(at, 0.085, 0.075, 0.34 if n == 4 else 0.46, 8, stone.lightened(0.08))
				k.prism(at + Vector3.UP * (0.34 if n == 4 else 0.46), 0.1, 0.0, 0.12, 8, c.trim if n == 4 else GOLD)
				k.look(0, 1).box(at * Vector3(1.23, 1, 1.23) + Vector3.UP * 0.25, Vector3.ONE * 0.04, c.light)
			_block(k, c, Vector3(0, 0.02, 0), Vector3(0.3, 0.42 if n == 4 else 0.62, 0.3), 4, stone.darkened(0.08), c.main, 0.5)
			if n == 5:
				k.look(0.9).prism(Vector3(0, 0.64, 0), 0.2, 0.05, 0.2, 4, GOLD)
				k.look(0, 1).ball(Vector3(0, 0.9, 0), 0.07, c.light)
			_flag(k, c, Vector3(0.08, 0.44 if n == 4 else 0.68, 0.08), 0.34)
		[1, 1], [1, 2]:
			_hangar(k, c, c.main)
			k.look(0.3).box(Vector3(0.0, 0.05, 0.27), Vector3(0.7, 0.04, 0.17), INK)
			for i in 3 + n * 2:
				_missile(k, Vector3(-0.3 + 0.6 * i / (2.0 + n * 2), 0.07, 0.27), 0.03, 0.17 + 0.04 * n, c.wall, c.main)
			if n == 2:
				_watchtower(k, c, Vector3(0.31, 0.02, -0.2), 0.3, c.wall)
		[1, 3]:
			k.look(0.4).box(Vector3(0, 0.12, -0.05), Vector3(0.7, 0.2, 0.42), c.body)
			k.look(0, 0.8).box(Vector3(0, 0.12, 0.163), Vector3(0.56, 0.06, 0.006), c.light)
			for i in 4:
				# Saw-tooth roof.
				var x := -0.26 + 0.175 * i
				k.look(0.3).tri(Vector3(x - 0.085, 0.22, 0.16), Vector3(x + 0.085, 0.22, 0.16), Vector3(x + 0.085, 0.33, 0.16), c.main, Vector3(x, 0.24, 0))
				k.tri(Vector3(x - 0.085, 0.22, -0.26), Vector3(x + 0.085, 0.22, -0.26), Vector3(x + 0.085, 0.33, -0.26), c.main, Vector3(x, 0.24, 0))
				k.quad(Vector3(x - 0.085, 0.22, 0.16), Vector3(x + 0.085, 0.33, 0.16), Vector3(x + 0.085, 0.33, -0.26), Vector3(x - 0.085, 0.22, -0.26), c.main, Vector3(x, 0.2, 0))
				k.look(0.4, 0.8).quad(Vector3(x + 0.085, 0.22, 0.16), Vector3(x + 0.085, 0.33, 0.16), Vector3(x + 0.085, 0.33, -0.26), Vector3(x + 0.085, 0.22, -0.26), c.light, Vector3(x, 0.24, 0))
			_chimney(k, c, Vector3(-0.28, 0.2, -0.2), 0.42)
			_chimney(k, c, Vector3(-0.16, 0.2, -0.2), 0.34)
			for i in 5:
				_missile(k, Vector3(-0.24 + 0.12 * i, 0.02, 0.31), 0.028, 0.15, c.steel, c.main)
		[1, 4]:
			_block(k, c, Vector3(-0.02, 0.02, -0.2), Vector3(0.62, 0.26, 0.24), 2, c.body, c.trim, 0.5)
			for i in 6:
				_missile(k, Vector3(-0.22 + 0.22 * (i % 3), 0.02, 0.06 + 0.22 * int(i / 3.0)), 0.055, 0.46, Color("eef1f4"), c.main)
		[1, 5]:
			for i in 3:
				var at := _around(i, 3, 0.24, 0.52)
				k.look(0.9).ring(at + Vector3.UP * 0.04, 0.14, 0.05, 0.09, GOLD)
				k.look(0, 1).prism(at, 0.11, 0.11, 0.012, 12, c.light)
				_missile(k, at, 0.09, 0.95, INK.lightened(0.15), c.main)
				k.look(0.9).ring(at + Vector3.UP * 0.35, 0.095, 0.02, 0.05, GOLD)
			k.look(0.8).prism(Vector3(0, 0.02, 0), 0.07, 0.05, 0.75, 6, GOLD)
			for i in 3:
				k.bar(Vector3(0, 0.5, 0), _around(i, 3, 0.16, 0.52) + Vector3.UP * 0.5, 0.025, c.steel)
		[2, 1]:
			_hangar(k, c, olive)
			_watchtower(k, c, Vector3(0.28, 0.02, -0.18), 0.52, c.main)
			_watchtower(k, c, Vector3(0.24, 0.02, 0.24), 0.36, c.main)
		[2, 2]:
			_hangar(k, c, c.main)
			k.look(0.5).prism(Vector3(0.26, 0.02, -0.12), 0.06, 0.012, 0.8, 4, c.steel)
			for i in 3:
				k.box(Vector3(0.26, 0.4 + 0.13 * i, -0.12), Vector3(0.2 - 0.05 * i, 0.012, 0.012), c.main)
				k.look(0, 1).ball(Vector3(0.26, 0.4 + 0.13 * i, -0.12), 0.022, c.light)
				k.look(0.5)
			_dish(k, c, Vector3(0.18, 0.12, 0.25), 0.12)
			_dish(k, c, Vector3(-0.12, 0.14, 0.29), 0.1, 0.5)
		[2, 3]:
			k.look(0.4).prism(Vector3(0, 0.02, 0), 0.4, 0.26, 0.2, 6, c.body)
			k.look(0, 0.9).ring(Vector3(0, 0.12, 0), 0.34, 0.02, 0.025, c.light, Transform3D.IDENTITY, 6)
			k.look(0.5).prism(Vector3(0, 0.22, 0), 0.2, 0.2, 0.04, 16, INK)
			k.look(0.2, 0.75).ball(Vector3(0, 0.46, 0), 0.16, c.main)
			k.look(0, 1).ring(Vector3(0, 0.46, 0), 0.2, 0.012, 0.012, c.light)
			k.ring(Vector3.ZERO, 0.19, 0.01, 0.01, c.light, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.46, 0)))
		[2, 4]:
			k.look(0.4).prism(Vector3(0, 0.02, 0), 0.32, 0.24, 0.24, 8, c.body)
			k.look(0.6).prism(Vector3(0, 0.24, 0), 0.08, 0.06, 0.16, 10, c.steel)
			_dish(k, c, Vector3(0, 0.42, 0), 0.34, 0.75)
			_watchtower(k, c, Vector3(-0.34, 0.02, 0.16), 0.22, c.trim)
		[2, 5]:
			k.look(0.8).prism(Vector3(0, 0.02, 0), 0.42, 0.26, 0.14, 4, INK)
			k.look(0.95).prism(Vector3(0, 0.16, 0), 0.24, 0.05, 0.9, 4, GOLD)
			for i in 5:
				k.look(0, 1).ring(Vector3(0, 0.26 + 0.14 * i, 0), 0.225 - 0.029 * i, 0.02, 0.02, c.main, Transform3D.IDENTITY, 4)
			k.look(0, 1).gem(Vector3(0, 1.08, 0), 0.08, 0.24, c.light)
			for i in 4:
				_dish(k, c, _around(i, 4, 0.35, 0.0) + Vector3.UP * 0.1, 0.08, 0.5)
		_:
			_hangar(k, c, olive)
			k.look().box(Vector3(0.11, 0.03, 0.27), Vector3(0.5, 0.012, 0.2), c.dark)
			k.box(Vector3(0.11, 0.038, 0.27), Vector3(0.4, 0.006, 0.02), c.stripe)
			_watchtower(k, c, Vector3(0.3, 0.02, -0.2), 0.36, c.wall)
	k.look()


static func _headframe(k: ModelKit, c: Dictionary, at: Vector3, h: float, color: Color, w := 0.026) -> void:
	k.look().prism(at + Vector3.UP * 0.001, 0.24, 0.24, 0.012, 14, Color("151312"))
	k.look(0.5)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		k.bar(at + Vector3(s.x * 0.19, 0, s.y * 0.16), at + Vector3(s.x * 0.05, h, s.y * 0.05), w, color)
	k.box(at + Vector3(0, h, 0), Vector3(0.17, 0.05, 0.15), c.steel)
	k.ring(Vector3.ZERO, 0.075, 0.025, 0.03, c.dark, Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3(0, h + 0.08, 0)), 12)
	k.prism(at, 0.012, 0.012, h, 5, c.dark)
	k.look()


static func _heap(k: ModelKit, at: Vector3, r: float, color := Color("6d5440")) -> void:
	k.look(0.3).prism(at, r, 0.0, r, 7, color)
	k.look()


static func _mine(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	match [m if n > 0 else -1, n]:
		[0, 1]:
			_headframe(k, c, Vector3(-0.05, 0.02, 0.0), 0.52, c.main)
			k.look(0.7).prism(Vector3(-0.05, 0.06, 0), 0.0, 0.06, 0.16, 8, c.steel)
			k.prism(Vector3(-0.05, 0.22, 0), 0.03, 0.03, 0.26, 8, c.main)
			_heap(k, Vector3(0.28, 0.02, 0.22), 0.12)
			_heap(k, Vector3(0.26, 0.02, -0.2), 0.1)
		[0, 2]:
			_headframe(k, c, Vector3(-0.16, 0.02, -0.06), 0.5, c.main)
			for i in 2:
				var low := Vector3(-0.1, 0.12, 0.06 + 0.16 * i)
				var high := Vector3(0.32, 0.3, 0.06 + 0.16 * i)
				k.look(0.3).bar(low, high, 0.05, INK)
				k.look(0.3, 0.1).bar(low + Vector3.UP * 0.03, high + Vector3.UP * 0.03, 0.03, Color("8a6a4a"))
				k.look(0.4).bar(Vector3(0.24, 0.02, 0.06 + 0.16 * i), Vector3(0.24, 0.27, 0.06 + 0.16 * i), 0.025, c.main)
			_heap(k, Vector3(0.33, 0.02, 0.14), 0.15)
			_heap(k, Vector3(0.24, 0.02, -0.24), 0.12)
		[0, 3]:
			# Bucket-wheel excavator.
			for side: int in [-1, 1]:
				k.look().box(Vector3(-0.14, 0.055, 0.12 * side), Vector3(0.36, 0.07, 0.09), INK)
			k.look(0.5).box(Vector3(-0.16, 0.17, 0), Vector3(0.26, 0.16, 0.2), c.main)
			k.look(0.3, 0.6).box(Vector3(-0.06, 0.28, 0.05), Vector3(0.08, 0.08, 0.08), c.light)
			k.look(0.5).bar(Vector3(-0.1, 0.28, -0.02), Vector3(0.24, 0.3, -0.02), 0.045, c.main)
			k.bar(Vector3(-0.16, 0.25, -0.02), Vector3(-0.12, 0.62, -0.02), 0.035, c.main)
			k.bar(Vector3(-0.12, 0.62, -0.02), Vector3(0.22, 0.32, -0.02), 0.014, c.steel)
			k.bar(Vector3(-0.12, 0.62, -0.02), Vector3(-0.36, 0.26, -0.02), 0.014, c.steel)
			k.box(Vector3(-0.36, 0.26, -0.02), Vector3(0.1, 0.1, 0.14), c.dark)
			var wheel := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.28, 0.26, -0.02))
			k.look(0.6).ring(Vector3.ZERO, 0.17, 0.035, 0.05, c.steel, wheel)
			for i in 9:
				var a := TAU * i / 9
				k.box(wheel * Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), Vector3(0.055, 0.055, 0.075), c.main)
			_heap(k, Vector3(0.12, 0.02, 0.33), 0.12)
		[0, 4]:
			k.look(0.2)
			for i in 4:
				k.ring(Vector3(0, 0.15 - 0.035 * i, 0), 0.4 - 0.075 * i, 0.08, 0.06, Color("8a6a4c").darkened(0.13 * i))
			k.look(0, 1).prism(Vector3(0, 0.022, 0), 0.15, 0.15, 0.01, 14, Color("ff9a3a"))
			for i in 3:
				var at := _around(i, 3, 0.38, 0.4)
				k.look(0.5).bar(at + Vector3.UP * 0.1, Vector3(at.x * 0.2, 0.62, at.z * 0.2), 0.05, c.body)
			k.look(0.5).prism(Vector3(0, 0.56, 0), 0.1, 0.12, 0.12, 8, c.trim)
			k.look(0.7).prism(Vector3(0, 0.12, 0), 0.0, 0.07, 0.2, 8, c.steel)
			k.prism(Vector3(0, 0.32, 0), 0.035, 0.035, 0.25, 8, c.main)
		[0, 5]:
			for i in 4:
				var at := _around(i, 4, 0.42, 0.78)
				k.look(0.9).bar(at, at * Vector3(1.0, 1, 1.0) + Vector3.UP * 0.45, 0.09, INK)
				k.bar(at + Vector3.UP * 0.43, Vector3(at.x * 0.25, 0.8, at.z * 0.25), 0.075, GOLD)
				k.look(0, 1).box(at + Vector3.UP * 0.44, Vector3.ONE * 0.075, c.main)
			k.look(0.9).prism(Vector3(0, 0.7, 0), 0.17, 0.11, 0.2, 8, GOLD)
			k.prism(Vector3(0, 0.5, 0), 0.05, 0.15, 0.2, 8, INK)
			k.look(0, 1).prism(Vector3(0, 0.02, 0), 0.035, 0.05, 0.5, 8, Color("ffb070"))
			k.prism(Vector3(0, 0.02, 0), 0.24, 0.2, 0.015, 12, Color("ff6a2a"))
			for i in 7:
				k.look(0.2, 0.3).box(_around(i, 7, 0.27) + Vector3.UP * (0.05 + 0.03 * (i % 3)), Vector3.ONE * 0.07, Color("9a5a3a"), Transform3D(Basis(Vector3.UP, i), Vector3.ZERO))
		[1, 1]:
			_headframe(k, c, Vector3(-0.14, 0.02, -0.05), 0.42, c.main)
			k.look(0.4).prism(Vector3(0.24, 0.02, 0.05), 0.15, 0.15, 0.13, 14, c.main)
			k.look(0.6, 0.35).prism(Vector3(0.24, 0.15, 0.05), 0.13, 0.13, 0.01, 14, Color("4fb8e8"))
			k.look(0.5).box(Vector3(0.24, 0.18, 0.05), Vector3(0.3, 0.025, 0.03), c.steel)
		[1, 2], [1, 3], [1, 4]:
			_block(k, c, Vector3(-0.2, 0.02, -0.12), Vector3(0.3, 0.2 + 0.05 * n, 0.32), 1, c.body, c.main, 0.4)
			for i in n - 1:
				_chimney(k, c, Vector3(-0.3 + 0.12 * i, 0.2, -0.22), 0.34 + 0.08 * n - 0.05 * i)
			k.look(0.4).prism(Vector3(0.17, 0.02, -0.04), 0.15, 0.1, 0.24 + 0.05 * n, 12, INK)
			k.look(0, 1).ring(Vector3(0.17, 0.09, -0.04), 0.145, 0.02, 0.03, Color("ff8a2a"))
			k.prism(Vector3(0.17, 0.262 + 0.05 * n, -0.04), 0.085, 0.085, 0.01, 12, Color("ffb04a"))
			if n >= 3:
				k.look(0.6).bar(Vector3(0.17, 0.3, 0.05), Vector3(0.17, 0.1, 0.24), 0.05, c.steel)
				k.look(0, 1).bar(Vector3(0.17, 0.33, 0.05), Vector3(0.17, 0.13, 0.24), 0.028, Color("ff9a3a"))
				k.look(0, 1).box(Vector3(0.05, 0.03, 0.32), Vector3(0.5, 0.02, 0.09), Color("ff8a2a"))
			for i in n + 1:
				k.look(0.8, 0.5 if n >= 3 else 0.0).box(Vector3(-0.26 + 0.12 * i, 0.06, 0.3), Vector3(0.1, 0.05, 0.06), Color("ffa24a") if n >= 3 else c.steel)
		[1, 5]:
			for i in 10:
				var row := 0 if i < 4 else (1 if i < 7 else (2 if i < 9 else 3))
				var first: int = [0, 4, 7, 9][row]
				k.look(1.0, 0.15).box(Vector3(-0.27 + 0.12 * (i - first) + 0.06 * row, 0.055 + 0.075 * row, 0.24), Vector3(0.11, 0.07, 0.2), GOLD.lightened(0.05 * (i % 2)))
			k.look(0.9).prism(Vector3(0.05, 0.02, -0.12), 0.24, 0.2, 0.06, 12, GOLD)
			k.look(0.8, 0.55).ball(Vector3(0.05, 0.3, -0.12), 0.21, Color("5affa0"))
			k.look(0.8).prism(Vector3(0.05, 0.48, -0.12), 0.07, 0.06, 0.18, 12, Color("d8fff0"))
			k.ring(Vector3(0.05, 0.66, -0.12), 0.065, 0.025, 0.025, GOLD)
			k.look(0, 1)
			for i in 4:
				k.ball(Vector3(0.05 + 0.03 * sin(i * 2.0), 0.72 + 0.07 * i, -0.12), 0.035 - 0.005 * i, Color("9affc8"))
		[2, 1], [2, 2]:
			_headframe(k, c, Vector3(-0.08, 0.02, -0.08), 0.44 + 0.04 * n, c.main, 0.03 + 0.008 * n)
			for i in 3 + 2 * n:
				k.look(0.95, 0.05).box(Vector3(-0.28 + 0.11 * (i % 5), 0.05 + 0.065 * int(i / 5.0), 0.3), Vector3(0.095, 0.055, 0.1), Color("b8d4ea") if n == 1 else Color("6f8aa6"))
			k.look(0.8).box(Vector3(0.3, 0.12, -0.02), Vector3(0.17, 0.2, 0.22), c.main.darkened(0.2))
			k.ring(Vector3.ZERO, 0.05, 0.016, 0.02, c.steel, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.3, 0.13, 0.1)), 10)
		[2, 3]:
			k.look(0.7).prism(Vector3(0, 0.02, 0), 0.38, 0.28, 0.2, 8, c.body)
			for i in 8:
				k.look(0.8).box(Vector3.ZERO, Vector3(0.03, 0.2, 0.2), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 8 - 0.39) * Basis(Vector3.BACK, 0.45), _around(i, 8, 0.36, 0.39) + Vector3.UP * 0.11))
			_headframe(k, c, Vector3(0, 0.2, 0), 0.42, c.steel, 0.045)
		[2, 4]:
			_block(k, c, Vector3(-0.18, 0.02, -0.16), Vector3(0.26, 0.24, 0.26), 2, c.body, c.trim, 0.5)
			for i in 7:
				var lean := Transform3D(Basis(Vector3(sin(i * 2.4), 0, cos(i * 2.4)), 0.35), Vector3(0.12, 0.02, 0.08) + _around(i, 7, 0.16) * Vector3(1, 0, 1))
				k.look(1.0, 0.45).gem(Vector3.ZERO, 0.07, 0.34 + 0.06 * (i % 3), c.light.lerp(Color("c8a0ff"), 0.15 * i), lean)
			k.gem(Vector3(0.12, 0.02, 0.08), 0.1, 0.62, c.light)
		[2, 5]:
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.38, 0.24, 0.12, 6, GOLD)
			for i in 6:
				var at := _around(i, 6, 0.36)
				k.look(0.9).bar(at, at * Vector3(1, 0, 1) * 0.95 + Vector3.UP * 0.4, 0.06, INK)
				k.look(0, 1).box(at * Vector3(0.95, 0, 0.95) + Vector3.UP * 0.42, Vector3.ONE * 0.07, c.main)
			k.look(1.0).ball(Vector3(0, 0.5, 0), 0.25, Color("171426"))
			k.look(0, 1).ring(Vector3(0, 0.5, 0), 0.27, 0.02, 0.014, c.light)
			k.ring(Vector3.ZERO, 0.27, 0.02, 0.014, c.light, Transform3D(Basis(Vector3(1, 0, 1).normalized(), 1.2), Vector3(0, 0.5, 0)))
		_:
			_headframe(k, c, Vector3(-0.05, 0.02, 0.0), 0.42, c.stripe)
			k.look(0.2).box(Vector3(0.31, 0.1, -0.08), Vector3(0.17, 0.16, 0.24), c.roof2)
			_heap(k, Vector3(0.27, 0.02, 0.24), 0.11)
	k.look()


static func _panel(k: ModelKit, c: Dictionary, at: Vector3, size: Vector2, lean: float, turn := 0.0, frame := Color.TRANSPARENT) -> void:
	var tilt := Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean), at)
	k.look(0.5).box(Vector3.ZERO, Vector3(size.x, 0.02, size.y), c.wall2 if frame.a == 0.0 else frame, tilt)
	k.look(0.95, 0.1 + 0.25 * float(c.shine))
	var columns := maxi(2, roundi(size.x / 0.12))
	for i in columns:
		k.box(Vector3((i - (columns - 1) * 0.5) * size.x * 0.96 / columns, 0.013, 0), Vector3(size.x * 0.88 / columns, 0.008, size.y * 0.92),
			c.panel.lerp(c.main, 0.3 * float(c.shine)), tilt)
	k.look()


static func _rows(k: ModelKit, c: Dictionary, rows: int, frame := Color.TRANSPARENT) -> void:
	for r in rows:
		var z := (r - (rows - 1) * 0.5) * (0.62 / rows)
		k.look(0.5).box(Vector3(0, 0.09, z), Vector3(0.03, 0.16, 0.03), c.steel)
		_panel(k, c, Vector3(0, 0.2, z), Vector2(0.6, 0.5 / rows + 0.05), 0.55, 0.0, frame)


static func _solar(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	match [m if n > 0 else -1, n]:
		[0, 1]:
			_rows(k, c, 3, c.main)
		[0, 2]:
			k.look(0.5).prism(Vector3(0, 0.02, 0), 0.08, 0.04, 0.32, 10, c.main)
			_panel(k, c, Vector3(0, 0.42, 0), Vector2(0.8, 0.56), 0.6, 0.3, c.main)
		[0, 3]:
			for i in 7:
				var at := Vector3(0, 0.02, 0) if i == 6 else _around(i, 6, 0.3)
				k.look(0.6).prism(at, 0.03, 0.02, 0.22 + 0.05 * (i % 2), 8, c.steel)
				_panel(k, c, at + Vector3.UP * (0.26 + 0.05 * (i % 2)), Vector2(0.24, 0.22), 0.6, 0.3, c.main)
		[0, 4]:
			for i in 8:
				var at := _around(i, 8, 0.38)
				k.look(1.0, 0.25).box(Vector3.ZERO, Vector3(0.02, 0.2, 0.2), Color("dff4ff"), Transform3D(Basis(Vector3.UP, -TAU * i / 8) * Basis(Vector3.BACK, -0.45), at + Vector3.UP * 0.12))
				k.look(0.5).box(Vector3.ZERO, Vector3(0.015, 0.23, 0.23), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 8) * Basis(Vector3.BACK, -0.45), at * Vector3(1.05, 1, 1.05) + Vector3.UP * 0.115))
			k.look(0.5).prism(Vector3(0, 0.02, 0), 0.08, 0.05, 0.62, 10, c.trim)
			k.look(0, 1).ball(Vector3(0, 0.72, 0), 0.12, Color("fff2b0"))
			k.look(0.6).ring(Vector3(0, 0.62, 0), 0.09, 0.03, 0.03, c.main)
		[0, 5]:
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.34, 0.1, 0.22, 10, GOLD)
			k.look(0, 1).prism(Vector3(0, 0.24, 0), 0.02, 0.05, 0.16, 8, Color("ffe08a"))
			k.ball(Vector3(0, 0.62, 0), 0.23, Color("ffd24a"))
			k.look(0.9)
			for i in 6:
				k.bar(_around(i, 6, 0.34), _around(i, 6, 0.42) + Vector3.UP * 0.28, 0.04, INK)
		[1, 1], [1, 2]:
			_rows(k, c, 2, c.main)
			for i in 2 * n:
				var at := Vector3(0.4 if i % 2 else -0.4, 0.02, -0.12 + 0.24 * int(i / 2.0))
				k.look(0.6).prism(at, 0.04, 0.03, 0.24, 9, c.dark)
				k.look(0, 1).ring(at + Vector3.UP * 0.19, 0.045, 0.016, 0.03, c.light)
			if n == 2:
				k.look(0, 0.9).bar(Vector3(-0.4, 0.25, -0.12), Vector3(0.4, 0.25, -0.12), 0.012, c.light)
				k.bar(Vector3(-0.4, 0.25, 0.12), Vector3(0.4, 0.25, 0.12), 0.012, c.light)
		[1, 3], [1, 4]:
			_panel(k, c, Vector3(-0.2, 0.2, 0), Vector2(0.3, 0.6), 0.0, 0.0, c.main)
			for i in 2 * (n - 2):
				var at := Vector3(0.18 if i < 2 else -0.2, 0.02, -0.18 + 0.36 * (i % 2))
				k.look(0.5).prism(at, 0.1, 0.09, 0.42, 12, c.body)
				for j in 5:
					k.look(0, 1).ring(at + Vector3.UP * (0.09 + 0.075 * j), 0.1, 0.02, 0.018, c.light)
				k.look(0.8).ball(at + Vector3.UP * 0.45, 0.07, c.steel)
		[1, 5]:
			var gate := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.52, 0))
			k.look(0.9).ring(Vector3.ZERO, 0.36, 0.1, 0.14, GOLD, gate, 24)
			k.look(0, 1).ring(Vector3.ZERO, 0.3, 0.03, 0.16, c.light, gate, 24)
			k.look(0, 0.85).prism(Vector3(0, -0.01, 0), 0.28, 0.28, 0.02, 20, Color("a85aff"), gate)
			k.look(0, 1).prism(Vector3(0, -0.02, 0), 0.13, 0.13, 0.04, 16, Color("ffe6ff"), gate)
			for side: int in [-1, 1]:
				k.look(0.8).box(Vector3(0.26 * side, 0.1, 0), Vector3(0.16, 0.18, 0.26), INK)
				_panel(k, c, Vector3(0.2 * side, 0.1, 0.3), Vector2(0.3, 0.2), 0.5, 0.0, GOLD)
		[2, 1]:
			_rows(k, c, 2, c.main)
			for i in 6:
				k.look(0.6).box(_around(i, 6, 0.4) + Vector3.UP * 0.05, Vector3(0.1, 0.12, 0.1), c.steel)
		[2, 2]:
			_rows(k, c, 2, c.main)
			k.look(0.7)
			for i in 4:
				k.bar(Vector3(-0.3 + 0.2 * i, 0.05, -0.36), Vector3(-0.3 + 0.2 * i, 0.05, 0.36), 0.03, Color("d98a4a"))
			k.prism(Vector3(0.36, 0.02, 0.18), 0.07, 0.07, 0.34, 12, c.main)
		[2, 3]:
			for i in 6:
				var at := Vector3(-0.24 + 0.24 * (i % 3), 0.02, 0.1 + 0.2 * int(i / 3.0))
				k.look(0.4).box(at + Vector3.UP * 0.13, Vector3(0.2, 0.26, 0.16), c.body)
				k.look(0, 1)
				for j in 4:
					k.box(at + Vector3(0, 0.05 + 0.05 * j, 0.082), Vector3(0.12, 0.03, 0.004), Color("5aff8a"))
			_panel(k, c, Vector3(0, 0.3, -0.18), Vector2(0.72, 0.34), 0.5, 0.0, c.main)
		[2, 4]:
			_panel(k, c, Vector3(0, 0.12, 0), Vector2(0.66, 0.6), 0.12, 0.0, c.trim)
			for i in 4:
				var at := _around(i, 4, 0.27, 0.6) + Vector3.UP * (0.42 + 0.1 * (i % 2))
				k.look(0.4).box(at, Vector3(0.1, 0.045, 0.1), c.main)
				for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					k.ring(at + Vector3(s.x * 0.075, 0.03, s.y * 0.075), 0.035, 0.012, 0.008, INK, Transform3D.IDENTITY, 8)
				k.look(0, 1).box(at - Vector3.UP * 0.03, Vector3.ONE * 0.03, c.light)
		[2, 5]:
			_panel(k, c, Vector3(0, 0.1, 0), Vector2(0.7, 0.62), 0.0, 0.0, GOLD)
			for j in 3:
				for i in 11:
					var a := PI * i / 10.0
					var r := 0.44 - 0.11 * j
					k.look(0, 0.9).box(Vector3(cos(a) * r, 0.1 + sin(a) * r * 1.6, -0.16 + 0.16 * j), Vector3(0.05, 0.13, 0.02),
						[Color("4affb0"), Color("4ac8ff"), Color("b07aff")][j], Transform3D.IDENTITY)
			for side: int in [-1, 1]:
				k.look(0.9).prism(Vector3(0.42 * side, 0.02, 0), 0.05, 0.03, 0.3, 8, GOLD)
		_:
			_rows(k, c, 2)
	k.look()


static func _shield(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	k.look(0.3).prism(Vector3(0, 0.02, 0), 0.32, 0.22, 0.12, 8, c.body)
	var glow: Color = c.accent if n == 0 else c.light
	match [m if n > 0 else -1, n]:
		[0, 1], [0, 2]:
			k.look(0.6).prism(Vector3(0, 0.12, 0), 0.11 + 0.02 * n, 0.09, 0.42, 10, c.steel)
			for i in 2 + 2 * n:
				k.look(0.3, 0.8).ring(Vector3(0, 0.2 + 0.32 * i / (1.0 + 2 * n), 0), 0.15 + 0.02 * n, 0.04, 0.03, c.main)
			k.look(0, 1).ball(Vector3(0, 0.6, 0), 0.1 + 0.02 * n, glow)
		[0, 3]:
			for i in 4:
				k.look(0.9, 0.55).gem(_around(i, 4, 0.33) + Vector3.UP * 0.02, 0.07, 0.46, glow)
			k.look(0.9, 0.7).gem(Vector3(0, 0.14, 0), 0.14, 0.75, c.main)
		[0, 4]:
			for i in 4:
				var at := _around(i, 4, 0.36, 0.78)
				k.look(0.5).prism(at, 0.09, 0.07, 0.5, 6, c.body)
				k.prism(at + Vector3.UP * 0.5, 0.1, 0.0, 0.14, 6, c.trim)
				k.look(0, 1).box(at + Vector3.UP * 0.35, Vector3(0.05, 0.16, 0.18), glow, Transform3D(Basis.IDENTITY, Vector3.ZERO))
				k.look(0.5).bar(at + Vector3.UP * 0.3, Vector3(0, 0.55, 0), 0.03, c.steel)
			k.look(0.5).prism(Vector3(0, 0.12, 0), 0.12, 0.08, 0.46, 8, c.trim)
			k.look(0, 1).ball(Vector3(0, 0.68, 0), 0.15, glow)
		[0, 5]:
			k.look(1.0, 0.1).box(Vector3(0, 0.62, 0), Vector3(0.26, 1.0, 0.12), INK)
			k.look(0, 1).box(Vector3(0, 0.62, 0), Vector3(0.05, 0.9, 0.13), glow)
			k.look(0.95).box(Vector3(0, 1.13, 0), Vector3(0.3, 0.05, 0.16), GOLD)
			k.box(Vector3(0, 0.15, 0), Vector3(0.34, 0.08, 0.2), GOLD)
			for i in 6:
				k.look(0.4, 0.8).box(Vector3.ZERO, Vector3(0.02, 0.3, 0.17), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 6), _around(i, 6, 0.38) + Vector3.UP * (0.3 + 0.12 * (i % 2))))
		[1, 1], [1, 2], [1, 3]:
			k.look(0.6).prism(Vector3(0, 0.12, 0), 0.09, 0.06, 0.4, 10, c.steel)
			k.look(0, 1).ball(Vector3(0, 0.6, 0), 0.11, Color("7affa0") if n == 3 else glow)
			for i in 2 + n:
				var at := _around(i, 2 + n, 0.36)
				k.look(0.4).prism(at, 0.055, 0.055, 0.14 + 0.07 * n, 10, c.body)
				for j in 1 + n:
					k.look(0, 0.9).ring(at + Vector3.UP * (0.07 + 0.075 * j), 0.056, 0.02, 0.025, c.main)
				k.look(0.6).bar(at + Vector3.UP * (0.12 + 0.07 * n), Vector3(0, 0.3, 0), 0.018, c.main)
		[1, 4]:
			for i in 5:
				var at := _around(i, 5, 0.33)
				k.look(0.6).prism(at, 0.075, 0.075, 0.46, 12, c.body)
				k.look(0, 1).prism(at + Vector3.UP * 0.1, 0.079, 0.079, 0.26, 12, glow)
				k.look(0.6).ball(at + Vector3.UP * 0.46, 0.075, c.trim, 0.8, 0.5)
			k.look(0.5).prism(Vector3(0, 0.12, 0), 0.1, 0.05, 0.5, 10, c.trim)
			k.look(0, 1).ball(Vector3(0, 0.72, 0), 0.13, glow)
		[1, 5]:
			# An hourglass that never runs out.
			k.look(0.95).prism(Vector3(0, 0.14, 0), 0.24, 0.24, 0.05, 12, GOLD)
			k.prism(Vector3(0, 0.95, 0), 0.24, 0.24, 0.05, 12, GOLD)
			k.look(0.6, 0.75).prism(Vector3(0, 0.19, 0), 0.19, 0.03, 0.38, 14, glow)
			k.prism(Vector3(0, 0.57, 0), 0.03, 0.19, 0.38, 14, glow)
			for i in 4:
				k.look(0.95).prism(_around(i, 4, 0.21, 0.78) + Vector3.UP * 0.14, 0.02, 0.02, 0.78, 8, GOLD)
		[2, 1], [2, 2]:
			k.look(0.6).prism(Vector3(0, 0.12, 0), 0.07, 0.04, 0.5, 10, c.steel)
			k.look(0.3, 0.8).ring(Vector3(0, 0.62, 0), 0.24 + 0.04 * n, 0.04, 0.03, c.main)
			for i in 4:
				k.look(0.6).bar(Vector3(0, 0.6, 0), _around(i, 4, 0.24 + 0.04 * n) + Vector3.UP * 0.6, 0.02, c.wall)
			k.look(0, 1).ball(Vector3(0, 0.66, 0), 0.1, glow)
			if n == 2:
				_dish(k, c, Vector3(0.24, 0.1, 0.26), 0.12)
				_dish(k, c, Vector3(-0.28, 0.1, 0.2), 0.1, 0.6)
		[2, 3]:
			for i in 3:
				var at := _around(i, 3, 0.42)
				k.look(0.6).bar(at, Vector3(at.x * 0.12, 0.78, at.z * 0.12), 0.045, c.body)
				k.look(0, 1).box(at + Vector3.UP * 0.05, Vector3.ONE * 0.08, c.main)
			for i in 3:
				k.look(0.3, 0.9).ring(Vector3(0, 0.6 + 0.1 * i, 0), 0.36 - 0.1 * i, 0.04, 0.025, c.main)
			k.look(0, 1).ball(Vector3(0, 0.9, 0), 0.11, glow)
		[2, 4]:
			k.look(0.5).prism(Vector3(0, 0.12, 0), 0.14, 0.09, 0.2, 10, c.trim)
			k.look(1.0, 0.12).ball(Vector3(0, 0.56, 0), 0.26, Color("e4f2ff"))
			k.look(0, 1).ring(Vector3(0, 0.56, 0), 0.3, 0.025, 0.02, glow)
			for i in 6:
				k.look(1.0, 0.2).box(Vector3.ZERO, Vector3(0.015, 0.26, 0.16), Color("e4f2ff"), Transform3D(Basis(Vector3.UP, -TAU * i / 6) * Basis(Vector3.BACK, 0.35), _around(i, 6, 0.4) + Vector3.UP * 0.16))
		[2, 5]:
			k.look(0.95).prism(Vector3(0, 0.12, 0), 0.13, 0.03, 1.0, 8, GOLD)
			for i in 4:
				k.look(0.4, 0.9).ring(Vector3(0, 0.42 + 0.17 * i, 0), 0.4 - 0.08 * i, 0.045, 0.025, c.main)
			for i in 3:
				var at := _around(i, 3, 0.4)
				k.look(0.9).bar(at, Vector3(at.x * 0.3, 0.5, at.z * 0.3), 0.05, INK)
			k.look(0, 1).gem(Vector3(0, 1.08, 0), 0.09, 0.26, glow)
		_:
			k.look(0.6).prism(Vector3(0, 0.12, 0), 0.09, 0.06, 0.36, 10, c.steel)
			k.look(0.2, 0.85).ring(Vector3(0, 0.26, 0), 0.09, 0.04, 0.02, glow)
			k.look(0, 1).ball(Vector3(0, 0.54, 0), 0.085, glow.lightened(0.25))
			for i in 3:
				var turn := Transform3D(Basis(Vector3.UP, TAU * i / 3), Vector3.ZERO)
				k.look(0.5).bar(turn * Vector3(0.36, 0.02, 0), turn * Vector3(0.24, 0.3, 0), 0.035, c.wall)
	k.look()


static func _hut(k: ModelKit, c: Dictionary, at: Vector3, size: float, walls: Color, roof: Color) -> void:
	var o := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x, y, z) * size
	k.look().box(o.call(0, 0.11, 0), Vector3(0.36, 0.22, 0.3) * size, walls)
	var a: Array[Vector3] = [o.call(-0.22, 0.21, -0.2), o.call(0.22, 0.21, -0.2), o.call(0, 0.38, -0.2)]
	var b: Array[Vector3] = [o.call(-0.22, 0.21, 0.2), o.call(0.22, 0.21, 0.2), o.call(0, 0.38, 0.2)]
	var mid: Vector3 = o.call(0, 0.26, 0)
	k.tri(a[0], a[1], a[2], roof, mid)
	k.tri(b[0], b[1], b[2], roof, mid)
	for i in 3:
		var j := (i + 1) % 3
		k.quad(a[i], a[j], b[j], b[i], roof, mid)
	k.box(o.call(-0.07, 0.09, 0.152), Vector3(0.09, 0.17, 0.012) * size, Color("3b2a1d"))
	k.look(0, 0.9).box(o.call(0.08, 0.13, 0.152), Vector3(0.09, 0.07, 0.01) * size, c.light)
	k.look()


static func _truck(k: ModelKit, c: Dictionary, at: Vector3, color: Color) -> void:
	k.look(0.5).box(at + Vector3(0, 0.06, 0), Vector3(0.26, 0.05, 0.12), color)
	k.box(at + Vector3(0.05, 0.11, 0), Vector3(0.09, 0.06, 0.11), color)
	k.look(0.5, 0.4).box(at + Vector3(0.05, 0.115, 0), Vector3(0.094, 0.035, 0.09), Color("bfe8ff"))
	k.look(0.3).box(at + Vector3(-0.07, 0.095, 0), Vector3(0.1, 0.03, 0.09), c.steel)
	for x: float in [-0.08, 0.08]:
		for z: int in [-1, 1]:
			k.look().prism(Vector3.ZERO, 0.03, 0.03, 0.02, 10, INK, Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3(x, 0.03, 0.05 * z + 0.01)))
	k.look(0, 1).box(at + Vector3(0.132, 0.065, 0), Vector3(0.006, 0.02, 0.09), Color("fff2c0"))
	k.look()


static func _workshop(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var wood := Color("c99a62")
	var home := Vector3(-0.08, 0.02, -0.04)
	match [m if n > 0 else -1, n]:
		[0, 1], [0, 2]:
			_hut(k, c, home, 1.0 + 0.06 * n, wood, c.main)
			k.look(0.7).box(Vector3(0.3, 0.06, 0.12), Vector3(0.06, 0.09, 0.06), INK)
			k.box(Vector3(0.3, 0.12, 0.12), Vector3(0.17, 0.045, 0.07), c.steel)
			for i in n * 2:
				k.look(0.7).prism(Vector3(0.24 + 0.06 * i, 0.02, -0.18), 0.02, 0.02, 0.2, 6, c.main)
				k.box(Vector3(0.24 + 0.06 * i, 0.22, -0.18), Vector3(0.05, 0.03, 0.03), c.steel)
			if n == 2:
				k.look(0, 1).ball(Vector3(0.3, 0.18, 0.12), 0.045, Color("9adfff"))
		[0, 3]:
			_block(k, c, Vector3(-0.05, 0.02, -0.08), Vector3(0.6, 0.26, 0.4), 1, c.body, c.main, 0.5)
			for i in 2:
				k.look(0.4).box(Vector3(-0.2 + 0.3 * i, 0.11, 0.125), Vector3(0.22, 0.17, 0.01), c.main)
				for j in 4:
					k.look(0.3).box(Vector3(-0.2 + 0.3 * i, 0.05 + 0.04 * j, 0.131), Vector3(0.22, 0.005, 0.004), INK)
			var gear := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.05, 0.4, -0.02))
			_gear(k, c.steel, gear, 0.12)
		[0, 4]:
			_hut(k, c, Vector3(-0.24, 0.02, -0.16), 0.75, c.wall, c.main)
			# The repair robot.
			for side: int in [-1, 1]:
				k.look(0.6).box(Vector3(0.12 + 0.07 * side, 0.12, 0.08), Vector3(0.07, 0.2, 0.08), INK)
				k.box(Vector3(0.12 + 0.17 * side, 0.36, 0.1), Vector3(0.06, 0.24, 0.07), c.trim)
				k.look(0.5).ball(Vector3(0.12 + 0.17 * side, 0.48, 0.08), 0.06, c.main)
			k.look(0.5).box(Vector3(0.12, 0.36, 0.08), Vector3(0.24, 0.26, 0.17), c.main)
			k.look(0, 1).prism(Vector3.ZERO, 0.045, 0.045, 0.01, 12, c.light, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.12, 0.38, 0.166)))
			k.look(0.5).box(Vector3(0.12, 0.56, 0.08), Vector3(0.15, 0.12, 0.13), c.trim)
			k.look(0, 1)
			for side: int in [-1, 1]:
				k.box(Vector3(0.12 + 0.035 * side, 0.57, 0.147), Vector3(0.03, 0.03, 0.006), Color("6affff"))
			k.look(0.8).bar(Vector3(0.29, 0.24, 0.1), Vector3(0.38, 0.24, 0.2), 0.03, c.steel)
		[0, 5]:
			k.look(0.95).prism(Vector3(0, 0.02, 0), 0.36, 0.2, 0.14, 6, GOLD)
			for j in 3:
				for i in 6:
					var at := _around(i, 6, [0.17, 0.24, 0.17][j], 0.52 * (j % 2)) + Vector3.UP * (0.24 + 0.17 * j)
					k.look(0.8).prism(at, 0.09, 0.09, 0.14, 6, INK)
					k.look(0, 1).prism(at + (at * Vector3(1, 0, 1)).normalized() * 0.035 + Vector3.UP * 0.02, 0.06, 0.06, 0.1, 6, c.main if (i + j) % 2 else c.light)
			k.look(0, 1)
			for i in 9:
				k.box(_around(i, 9, 0.42) + Vector3.UP * (0.3 + 0.09 * (i % 4)), Vector3.ONE * 0.028, c.light)
		[1, 1], [1, 2]:
			_hut(k, c, home, 1.0, wood, c.main)
			if n == 1:
				# A giant cup of coffee.
				k.look(0.2).prism(Vector3(0.28, 0.02, 0.18), 0.075, 0.1, 0.17, 14, Color("fbf7ee"))
				k.look(0.4).prism(Vector3(0.28, 0.18, 0.18), 0.085, 0.085, 0.012, 14, Color("5a3218"))
				k.look(0.2).ring(Vector3.ZERO, 0.045, 0.02, 0.02, Color("fbf7ee"), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.39, 0.1, 0.18)), 10)
			else:
				k.look(0.1).ring(Vector3(0, 0.028, 0), 0.39, 0.08, 0.01, Color("d8583a"))
				k.look(0, 0.4).ring(Vector3(0, 0.035, 0), 0.39, 0.008, 0.004, Color.WHITE)
				_flag(k, c, Vector3(0.24, 0.02, 0.2), 0.32)
		[1, 3]:
			_hut(k, c, Vector3(-0.2, 0.02, -0.12), 0.85, c.wall, c.main)
			_hut(k, c, Vector3(0.18, 0.02, 0.1), 0.85, c.wall, c.main)
			_flag(k, c, Vector3(0.22, 0.02, -0.26), 0.4)
		[1, 4]:
			_block(k, c, Vector3(-0.06, 0.02, -0.16), Vector3(0.56, 0.24, 0.28), 1, c.body, c.trim, 0.4)
			_truck(k, c, Vector3(0.06, 0.02, 0.16), c.main)
			_truck(k, c, Vector3(-0.12, 0.02, 0.33), Color("e8edf2"))
		[1, 5]:
			_block(k, c, Vector3(0, 0.02, -0.14), Vector3(0.7, 0.4, 0.3), 3, INK.lightened(0.1), GOLD, 0.7)
			_block(k, c, Vector3(0, 0.42, -0.14), Vector3(0.36, 0.2, 0.22), 2, GOLD, c.main, 0.9)
			for i in 3:
				k.look(0, 0.9).box(Vector3(-0.22 + 0.22 * i, 0.1, 0.012), Vector3(0.17, 0.15, 0.01), c.light)
				_truck(k, c, Vector3(-0.2 + 0.2 * i, 0.02, 0.17 + 0.09 * (i % 2)), c.main)
			_gear(k, GOLD, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.75, -0.12)), 0.13)
		[2, 1], [2, 3]:
			_hut(k, c, home, 1.0, wood if n == 1 else c.wall, c.main)
			for i in 2 + 2 * n:
				k.look(0.2).box(Vector3(0.22 + 0.13 * (i % 2), 0.055 + 0.07 * int(i / 4.0), -0.16 + 0.13 * (int(i / 2.0) % 2) + (0.24 if n == 3 else 0.12)), Vector3(0.11, 0.065, 0.11), c.main if i % 3 else Color("a87b4c"))
			if n == 3:
				for i in 4:
					k.look(0.4).box(Vector3(-0.3 + 0.035 * i, 0.14, 0.32), Vector3(0.02, 0.24, 0.2), c.steel.lightened(0.06 * i))
				_crane(k, c, Vector3(0.3, 0.02, -0.24), 0.46)
		[2, 2]:
			_hut(k, c, home, 1.0, wood, c.main.darkened(0.3))
			for i in 4:
				var at := _around(i, 4, 0.38, 0.5)
				k.look(0.5).prism(at, 0.012, 0.01, 0.3, 6, INK)
				k.look(0, 1).ball(at + Vector3.UP * 0.32, 0.042, Color("fff0a0"))
		[2, 4]:
			_block(k, c, Vector3(0, 0.02, -0.05), Vector3(0.52, 0.3, 0.4), 2, Color("f6fafc"), c.main, 0.3)
			k.look(0, 1).box(Vector3(0, 0.42, -0.05), Vector3(0.24, 0.07, 0.05), Color("4aff8a"))
			k.box(Vector3(0, 0.42, -0.05), Vector3(0.07, 0.24, 0.05), Color("4aff8a"))
			for i in 5:
				k.look().ball(Vector3(-0.28 + 0.14 * i, 0.05, 0.27), 0.055, Color("3fae4a"), 1.0)
		[2, 5]:
			k.look(0.95).prism(Vector3(0, 0.02, 0), 0.34, 0.26, 0.14, 8, INK)
			_gear(k, GOLD, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.55, -0.06)), 0.34)
			k.look(0, 1).prism(Vector3.ZERO, 0.11, 0.11, 0.14, 14, c.light, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.55, -0.07)))
			for side: int in [-1, 1]:
				k.look(0.9).bar(Vector3(0.3 * side, 0.1, 0.05), Vector3(0.12 * side, 0.3, 0), 0.06, GOLD)
				k.look(0, 1).box(Vector3(0.3 * side, 0.12, 0.08), Vector3.ONE * 0.07, c.main)
		_:
			_hut(k, c, home, 1.0, wood, c.roof)
			k.look(0.2).box(Vector3(0.28, 0.09, 0.05), Vector3(0.14, 0.02, 0.32), Color("6b4f36"))
			k.box(Vector3(0.28, 0.05, -0.08), Vector3(0.12, 0.08, 0.03), Color("4a3726"))
			k.box(Vector3(0.28, 0.05, 0.18), Vector3(0.12, 0.08, 0.03), Color("4a3726"))
			k.look(0.6).box(Vector3(0.28, 0.12, 0.02), Vector3(0.07, 0.045, 0.1), Color("b5352a"))
	k.look()


static func _gear(k: ModelKit, color: Color, xf: Transform3D, radius: float) -> void:
	k.look(0.9).ring(Vector3(0, 0.03, 0), radius * 0.72, radius * 0.3, 0.06, color, xf)
	for i in 10:
		var a := TAU * i / 10
		k.box(Vector3(radius * 0.94, 0.03, 0), Vector3(radius * 0.24, 0.06, radius * 0.26), color, xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	for i in 3:
		var a := TAU * i / 3
		k.box(Vector3(radius * 0.32, 0.03, 0), Vector3(radius * 0.64, 0.045, radius * 0.13), color, xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	k.look()


static func wind_height(tiers: Array) -> float:
	var n := _best(tiers)
	match tiers.find(n):
		0: return [0.62, 0.68, 0.86, 0.8, 0.8, 0.72][n]
		2: return 0.62 if n == 0 else 0.5
	return 0.66


## The mast. The blades turn, see spinner().
static func _wind(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var tiers := [0, 0, 0]
	tiers[m] = n
	var h := wind_height(tiers)
	if m == 2 and n > 0:
		# An old windmill that becomes a factory.
		var wall: Color = [Color.WHITE, Color("e8dcc4"), Color("b98a5a"), INK.lightened(0.15), c.body, GOLD][n]
		k.look(0.15 if n < 3 else 0.6).prism(Vector3(0, 0.02, -0.06), 0.2, 0.11, h, 8, wall)
		k.prism(Vector3(0, h + 0.02, -0.06), 0.14, 0.02, 0.14, 8, c.main)
		k.look(0, 0.9)
		for i in 3:
			k.box(Vector3(0, 0.13 + 0.13 * i, 0.105 - 0.025 * i), Vector3(0.05, 0.05, 0.02), c.light)
		match n:
			1:
				k.look(0.4).prism(Vector3(0.3, 0.02, 0.1), 0.1, 0.1, 0.12, 12, c.steel)
				k.look(0.6, 0.35).prism(Vector3(0.3, 0.135, 0.1), 0.085, 0.085, 0.01, 12, Color("4fb8e8"))
			2:
				for i in 5:
					k.look().prism(Vector3.ZERO, 0.035, 0.035, 0.26, 8, Color("8a5a34"), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.4, 0.06 + 0.06 * int(i / 3.0), 0.12 + 0.07 * (i % 3))))
			3:
				for i in 3:
					k.look(0.6).box(Vector3(-0.24 + 0.24 * i, 0.08, 0.3), Vector3(0.14, 0.12, 0.12), c.main)
					k.look(0, 1).box(Vector3(-0.24 + 0.24 * i, 0.1, 0.362), Vector3(0.09, 0.03, 0.005), c.light)
			4:
				k.look(0.7).ring(Vector3(0, 0.035, 0), 0.38, 0.018, 0.018, c.steel, Transform3D.IDENTITY, 24)
				k.ring(Vector3(0, 0.035, 0), 0.31, 0.018, 0.018, c.steel, Transform3D.IDENTITY, 24)
				for i in 4:
					k.look(0.5).box(Vector3.ZERO, Vector3(0.12, 0.09, 0.16), [c.main, Color("8a5a34"), Color("5a6a7a"), c.main][i], Transform3D(Basis(Vector3.UP, -0.5 * i), _around(0, 1, 0.345, 0.5 * i + 0.3) + Vector3.UP * 0.08))
			5:
				_gear(k, GOLD, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.27, 0.26, 0.1)), 0.17)
				_gear(k, c.main, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.27, 0.2, 0.12)), 0.13)
				k.look(0, 1).ring(Vector3(0, 0.3, -0.06), 0.18, 0.02, 0.03, c.light)
		k.look()
		return
	k.look(0.2 if n < 3 else 0.7).prism(Vector3(0, 0.02, 0), 0.055, 0.028, h, 10, c.body if n else c.wall)
	k.box(Vector3(0, h + 0.03, -0.01), Vector3(0.07, 0.07, 0.17), c.main if n else c.wall)
	k.look(0, 1).box(Vector3(0, h + 0.075, 0.04), Vector3(0.02, 0.02, 0.02), Color("ff3524"))
	match [m if n > 0 else -1, n]:
		[0, 2]:
			for i in 3:
				k.look(0.3).ring(Vector3(0, 0.2 + 0.2 * i, 0), 0.05, 0.02, 0.04, c.main)
		[0, 3]:
			for i in 4:
				var at := _around(i, 4, 0.34, 0.78)
				k.look(0.3).prism(at, 0.018, 0.012, 0.38, 8, c.body)
				for j in 3:
					k.look(0.2).box(Vector3(0, 0.075, 0), Vector3(0.022, 0.15, 0.008), c.main, Transform3D(Basis(Vector3.BACK, TAU * j / 3 + i), at + Vector3(0, 0.38, 0.02)))
		[0, 4]:
			for i in 4:
				var at := _around(i, 4, 0.36, 0.5)
				var sky := at * Vector3(1.15, 0, 1.15) + Vector3.UP * (0.85 + 0.12 * (i % 2))
				k.look().bar(at, sky, 0.006, Color.WHITE)
				k.look(0.1, 0.3).quad(sky + Vector3(-0.12, 0, 0), sky + Vector3(0, 0.09, 0.03), sky + Vector3(0.12, 0, 0), sky + Vector3(0, -0.12, 0.03), c.main if i % 2 else c.light, sky + Vector3(0, 0, -1))
				k.quad(sky + Vector3(-0.12, 0, -0.004), sky + Vector3(0, 0.09, 0.026), sky + Vector3(0.12, 0, -0.004), sky + Vector3(0, -0.12, 0.026), c.main, sky + Vector3(0, 0, 1))
				k.look(0.6).box(at + Vector3.UP * 0.04, Vector3.ONE * 0.08, INK)
		[0, 5]:
			var ring := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, h + 0.03, 0.08))
			k.look(0.95).ring(Vector3.ZERO, 0.46, 0.07, 0.2, GOLD, ring, 26)
			k.look(0, 1).ring(Vector3(0, 0.09, 0), 0.44, 0.03, 0.03, c.light, ring, 26)
			for side: int in [-1, 1]:
				k.look(0.8).bar(Vector3(0.3 * side, 0.02, 0), Vector3(0.36 * side, h - 0.2, 0.05), 0.07, INK)
		[1, 1]:
			k.look(0.2).box(Vector3(0.28, 0.1, 0.12), Vector3(0.14, 0.14, 0.14), c.wall)
			k.look(0.4).prism(Vector3(-0.28, 0.02, 0.16), 0.01, 0.01, 0.4, 6, c.steel)
			for i in 3:
				var a := TAU * i / 3
				k.look(0.5).ball(Vector3(-0.28 + cos(a) * 0.07, 0.42, 0.16 + sin(a) * 0.07), 0.03, c.main)
		[1, 2]:
			for i in 5:
				var at := _around(i, 5, 0.33)
				k.look(0.5).prism(at, 0.05, 0.035, 0.12, 10, c.main)
				k.look(0, 0.25).ball(at + Vector3.UP * 0.17, 0.075, Color("eef4f8"), 0.7)
				k.ball(at + Vector3(0.05, 0.22, 0.02), 0.05, Color.WHITE, 0.7)
		[1, 3]:
			for i in 6:
				k.look(0, 0.2).ball(_around(i, 6, 0.24) * Vector3(1, 0, 1) + Vector3.UP * (1.0 + 0.03 * (i % 2)), 0.15, Color("dfeaf4"), 0.65)
			for i in 14:
				k.look(0.3, 0.7).box(_around(i, 14, 0.1 + 0.05 * (i % 5)) + Vector3.UP * (0.5 + 0.08 * (i % 4)), Vector3(0.008, 0.09, 0.008), c.main)
		[1, 4]:
			for i in 4:
				var at := _around(i, 4, 0.36, 0.78)
				k.look(0.8).prism(at, 0.035, 0.01, 0.62, 8, c.trim)
				k.look(0, 1).ball(at + Vector3.UP * 0.65, 0.045, c.light)
				var last := at + Vector3.UP * 0.65
				for j in 3:
					var next := last.lerp(Vector3(0, h, 0), 0.33 * (j + 1)) + Vector3(0.03 * (1 if j % 2 else -1), 0.05 * (1 if j % 2 else -1), 0)
					k.bar(last, next, 0.012, Color("fff6c0"))
					last = next
		[1, 5]:
			for i in 7:
				k.look(0.2, 0.45).ring(Vector3(0.03 * sin(i * 1.4), 0.1 + 0.12 * i, 0.03 * cos(i * 1.4)), 0.14 + 0.045 * i, 0.05, 0.03, Color("dff0ff").lerp(c.main, 0.12 * i))
			k.look(0.95).prism(Vector3(0, 0.02, 0), 0.3, 0.2, 0.07, 10, GOLD)
	k.look()


static func _tower(k: ModelKit, c: Dictionary, at: Vector3, s: float) -> void:
	k.look(0.05).prism(at, 0.16 * s, 0.105 * s, 0.26 * s, 16, c.wall)
	k.prism(at + Vector3.UP * 0.26 * s, 0.105 * s, 0.125 * s, 0.12 * s, 16, c.wall.darkened(0.06))
	k.ring(at + Vector3.UP * 0.35 * s, 0.12 * s, 0.012, 0.03, c.main)
	k.look(0, 0.35).prism(at + Vector3.UP * 0.381 * s, 0.1 * s, 0.1 * s, 0.004, 16, c.light)
	k.look()


static func _reactor(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var green := Color("7dffb0")
	match [m if n > 0 else -1, n]:
		[0, 1], [0, 2]:
			_tower(k, c, Vector3(-0.22, 0.02, -0.12), 1.0)
			k.look(0.4).prism(Vector3(0.15, 0.02, 0.02), 0.2, 0.2, 0.2, 16, c.body)
			k.look(0.6).ball(Vector3(0.15, 0.22, 0.02), 0.19, c.main, 0.8, 0.5)
			for i in 1 + 2 * n:
				k.look(0, 1).ring(Vector3(0.15, 0.05 + 0.032 * i, 0.02), 0.2, 0.012, 0.014, green)
			if n == 2:
				for i in 4:
					k.look(0.7).bar(Vector3(-0.12 + 0.02 * i, 0.06 + 0.05 * i, 0.3), Vector3(0.32, 0.06 + 0.05 * i, 0.3), 0.032, c.main if i % 2 else c.steel)
		[0, 3]:
			for i in 3:
				var at := _around(i, 3, 0.23, 0.5)
				k.look(0.5).prism(at, 0.16, 0.16, 0.24, 14, c.body)
				k.look(0.7).ball(at + Vector3.UP * 0.24, 0.155, c.main, 0.8, 0.5)
				k.look(0, 1).ring(at + Vector3.UP * 0.14, 0.162, 0.016, 0.05, green)
			k.look(0.6).prism(Vector3(0, 0.02, 0), 0.07, 0.04, 0.62, 10, c.steel)
			k.look(0, 1).ball(Vector3(0, 0.66, 0), 0.06, green)
		[0, 4]:
			k.look(0.5).prism(Vector3(0, 0.02, 0), 0.4, 0.32, 0.12, 12, c.body)
			k.look(0.7).ring(Vector3(0, 0.33, 0), 0.27, 0.16, 0.16, c.steel, Transform3D.IDENTITY, 24)
			for i in 8:
				k.look(0.6).box(Vector3.ZERO, Vector3(0.22, 0.24, 0.05), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 8), _around(i, 8, 0.27) + Vector3.UP * 0.31))
			k.look(0, 1).ring(Vector3(0, 0.42, 0), 0.27, 0.07, 0.03, Color("ffb0ff"), Transform3D.IDENTITY, 24)
			k.prism(Vector3(0, 0.12, 0), 0.06, 0.06, 0.55, 10, Color("ffd8ff"))
		[0, 5]:
			for i in 3:
				k.look(0.95).ring(Vector3.ZERO, 0.36, 0.045, 0.045, GOLD, Transform3D(Basis(Vector3.UP, TAU * i / 6) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.56, 0)), 26)
			k.look(0, 1).ball(Vector3(0, 0.56, 0), 0.2, Color("ffffff"))
			k.look(0, 0.9)
			for i in 6:
				k.gem(Vector3(0, 0.16, 0), 0.03, 0.18, c.main, Transform3D(Basis(Vector3.BACK, TAU * i / 6), Vector3(0, 0.56, 0)))
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.34, 0.2, 0.16, 8, INK)
		[1, 1], [1, 2]:
			for i in 1 + n:
				_tower(k, c, [Vector3(-0.22, 0.02, -0.14), Vector3(0.05, 0.02, -0.26), Vector3(-0.22, 0.02, 0.2)][i], 0.95)
			k.look(0.3).prism(Vector3(0.17, 0.02, 0.1), 0.19, 0.17, 0.2, 8, c.main)
			k.look(0.6).ball(Vector3(0.17, 0.22, 0.1), 0.14, c.steel, 0.8, 0.5)
		[1, 3]:
			k.look(0.3).prism(Vector3(0, 0.02, 0), 0.38, 0.36, 0.22, 16, c.body)
			k.look(0.4).ball(Vector3(0, 0.24, 0), 0.36, c.wall2, 0.8, 0.5)
			for i in 6:
				k.look(0.4).box(Vector3.ZERO, Vector3(0.05, 0.26, 0.09), c.main, Transform3D(Basis(Vector3.UP, -TAU * i / 6), _around(i, 6, 0.38) + Vector3.UP * 0.13))
			k.look(0, 1).ring(Vector3(0, 0.24, 0), 0.37, 0.02, 0.025, c.light)
			k.look(0.4).ring(Vector3(0, 0.5, 0), 0.1, 0.03, 0.03, c.main)
		[1, 4]:
			k.look(0.5).prism(Vector3(0, 0.02, 0), 0.2, 0.18, 0.2, 14, c.trim)
			k.look(0, 1).ball(Vector3(0, 0.26, 0), 0.15, green, 1.0)
			for i in 8:
				var turn := Transform3D(Basis(Vector3.UP, TAU * i / 8), Vector3.ZERO)
				var last := turn * Vector3(0.42, 0.02, 0)
				for j in 5:
					var a := PI * 0.5 * (j + 1) / 5
					var next := turn * Vector3(cos(a) * 0.42, 0.02 + sin(a) * 0.6, 0)
					k.look(0.3, 0.85 if i % 2 else 0.0).bar(last, next, 0.022, c.light if i % 2 else c.main)
					last = next
		[1, 5]:
			k.look(0.95).prism(Vector3(0, 0.02, 0), 0.38, 0.22, 0.14, 8, GOLD)
			k.look(1.0, 0.5).prism(Vector3(0, 0.2, 0), 0.0, 0.25, 0.32, 6, Color("8fe0ff"))
			k.prism(Vector3(0, 0.52, 0), 0.25, 0.0, 0.5, 6, Color("c8f2ff"))
			for i in 6:
				k.look(1.0, 0.35).gem(_around(i, 6, 0.36), 0.05, 0.24 + 0.05 * (i % 2), Color("a8ecff"))
		[2, 1], [2, 2]:
			_tower(k, c, Vector3(-0.22, 0.02, -0.14), 0.95)
			k.look(0.4).prism(Vector3(0.18, 0.02, -0.06), 0.17, 0.17, 0.18, 16, c.main)
			k.look(0.6).ball(Vector3(0.18, 0.2, -0.06), 0.16, c.steel, 0.8, 0.5)
			for i in 2:
				var at := Vector3(-0.22 + 0.44 * i, 0.02, 0.28)
				k.look(0.5).prism(at, 0.05, 0.012, 0.44, 4, c.steel)
				k.box(at + Vector3.UP * 0.36, Vector3(0.016, 0.016, 0.18), c.main)
			k.look(0, 1).bar(Vector3(-0.22, 0.38, 0.36), Vector3(0.22, 0.38, 0.36), 0.01, c.light)
			k.bar(Vector3(-0.22, 0.38, 0.2), Vector3(0.22, 0.38, 0.2), 0.01, c.light)
			if n == 2:
				for i in 4:
					_missile(k, Vector3(-0.1 + 0.07 * i, 0.02, 0.28), 0.026, 0.18, Color("ff9a4a"), c.main)
		[2, 3]:
			k.look(0.6).prism(Vector3(0, 0.02, 0), 0.3, 0.24, 0.26, 10, c.body)
			k.look(0, 1).prism(Vector3(0, 0.28, 0), 0.2, 0.14, 0.05, 10, Color("ff7a2a"))
			for i in 5:
				var turn := Transform3D(Basis(Vector3.UP, TAU * i / 5) * Basis(Vector3.BACK, -0.55), Vector3.ZERO)
				k.look(0.7).prism(Vector3(0.3, 0.12, 0), 0.055, 0.075, 0.36, 10, c.main, turn)
				k.look(0, 1).prism(Vector3(0.3, 0.482, 0), 0.055, 0.055, 0.01, 10, Color("ffb04a"), turn)
		[2, 4]:
			k.look(0.6).prism(Vector3(0, 0.02, 0), 0.24, 0.2, 0.42, 10, c.body)
			k.look(0, 1)
			for i in 4:
				k.ring(Vector3(0, 0.1 + 0.1 * i, 0), 0.225, 0.02, 0.03, green)
			k.look(0.6).ball(Vector3(0, 0.44, 0), 0.19, c.trim, 0.9, 0.5)
			for i in 6:
				_missile(k, _around(i, 6, 0.36), 0.042, 0.34, Color("4aff7a"), c.trim)
		[2, 5]:
			k.look(0.9).prism(Vector3(0, 0.02, 0), 0.36, 0.16, 0.24, 6, INK)
			k.prism(Vector3(0, 0.26, 0), 0.14, 0.05, 0.66, 6, INK)
			for i in 6:
				var at := _around(i, 6, 0.4)
				k.look(0.95).bar(at, at * Vector3(1.05, 0, 1.05) + Vector3.UP * 0.42, 0.055, GOLD)
				k.bar(at * Vector3(1.05, 0, 1.05) + Vector3.UP * 0.42, at * Vector3(0.45, 0, 0.45) + Vector3.UP * 0.78, 0.04, INK)
			k.look(0, 1).ball(Vector3(0, 0.98, 0), 0.13, Color("ff3a2a"))
			for i in 4:
				k.ring(Vector3(0, 0.36 + 0.14 * i, 0), 0.135 - 0.02 * i, 0.018, 0.03, Color("ff4a2a"), Transform3D.IDENTITY, 6)
		_:
			_tower(k, c, Vector3(-0.2, 0.02, -0.12), 1.0)
			k.look(0.3).prism(Vector3(0.2, 0.02, -0.02), 0.16, 0.16, 0.13, 16, c.wall2)
			k.look(0.6).ball(Vector3(0.2, 0.15, -0.02), 0.155, c.steel, 0.8, 0.5)
			k.look(0, 1).ring(Vector3(0.2, 0.06, -0.02), 0.162, 0.012, 0.014, green)
	k.look()


# --- Parts that turn by themselves ---

## The blades of a windmill, or a halo above the best buildings. Null when there is nothing to turn.
static func spinner(kind: Balance.Kind, tiers: Array, reality: int) -> ArrayMesh:
	var n := _best(tiers)
	var m := tiers.find(n)
	if kind != Balance.Kind.WIND and (n < 4 or kind == Balance.Kind.SHIP):
		return null
	return Models.cached("s%d-%d%d-%d" % [kind, m, n, reality], func() -> ArrayMesh:
		var k := ModelKit.new()
		var c := paint(reality, m, n)
		if kind == Balance.Kind.WIND:
			_blades(k, c, m, n)
		else:
			_halo(k, c, n)
		return k.mesh())


static func spins_flat(kind: Balance.Kind) -> bool:
	return kind != Balance.Kind.WIND


static func spinner_spot(kind: Balance.Kind, tiers: Array) -> Vector3:
	if kind == Balance.Kind.WIND:
		return Vector3(0, wind_height(tiers) + 0.03, 0.09)
	return Vector3(0, 0.3, 0)


static func _halo(k: ModelKit, c: Dictionary, n: int) -> void:
	# Lights that circle around it, and a broken golden ring for the very best.
	var count := 3 if n == 4 else 6
	for i in count:
		var at := Vector3(cos(TAU * i / count), 0, sin(TAU * i / count)) * 0.56
		k.look(0, 1).gem(at, 0.028, 0.1, c.light)
		if n == 5:
			var turn := Transform3D(Basis(Vector3.UP, -TAU * (i + 0.5) / count), Vector3.ZERO)
			k.look(0.9, 0.15).box(Vector3(0.57, 0.04, 0), Vector3(0.03, 0.03, 0.34), GOLD, turn)


static func _blades(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	if m == 2 and n > 0:
		for i in 4:
			var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 4.0), Vector3.ZERO)
			k.look(0.1).box(Vector3(0, 0.2, 0), Vector3(0.022, 0.4, 0.014), Color("6b4a2e") if n < 3 else INK, turn)
			k.look(0.0 if n < 5 else 0.8, 0.0).box(Vector3(0.045, 0.24, 0.004), Vector3(0.08, 0.28, 0.006), [Color.WHITE, Color("fbf4e4"), Color("fbf4e4"), c.main, c.trim, GOLD][n], turn)
			for j in 4:
				k.look().box(Vector3(0.045, 0.13 + 0.075 * j, 0.009), Vector3(0.085, 0.008, 0.006), c.main if n < 3 else INK, turn)
	else:
		var count := 3 if m != 0 or n < 5 else 9
		var length: float = 0.38 + (0.05 * n if m == 0 and n < 5 else 0.0)
		for i in count:
			var turn := Transform3D(Basis(Vector3.BACK, TAU * i / count) * Basis(Vector3.UP, 0.25), Vector3.ZERO)
			var color: Color = c.wall if n < 3 else (c.body if n < 5 else INK)
			k.look(0.2 if n < 3 else 0.7).box(Vector3(0, length * 0.5, 0), Vector3(0.05, length, 0.012), color, turn)
			k.look(0, c.shine).box(Vector3(0, length * 0.9, 0.0005), Vector3(0.052, length * 0.16, 0.0135), c.main, turn)
	k.look(0.7).ball(Vector3.ZERO, 0.045, c.steel)
