class_name WeaponModels
extends RefCounted
## Guns, ships and everything they fire. Barrels and bows point to -Z.

const INK := BuildingModels.INK
const GOLD := BuildingModels.GOLD


## The fixed foot of a cannon or laser.
static func mount(k: ModelKit, c: Dictionary, kind: Balance.Kind, m: int, n: int) -> void:
	k.look(c.gloss).prism(Vector3(0, 0.02, 0), 0.36, 0.3, 0.12, 14 if n < 4 else 8, c.wall2 if n == 0 else c.body)
	k.look(0, 0.9 if n > 0 else 0.4).ring(Vector3(0, 0.065, 0), 0.345, 0.02, 0.025, c.main if n > 0 else (c.stripe if kind == Balance.Kind.CANNON else c.laser))
	if n >= 3:
		for i in 4:
			var a := TAU * i / 4 + 0.78
			k.look(0.7).bar(Vector3(cos(a) * 0.45, 0.03, sin(a) * 0.45), Vector3(cos(a) * 0.26, 0.14, sin(a) * 0.26), 0.07, c.trim)
	if kind == Balance.Kind.CANNON and m == 1 and n > 0:
		# Ammunition, more with every tier.
		for i in n + 1:
			var a := 2.2 + 0.32 * i
			k.look(0.7).prism(Vector3(cos(a) * 0.4, 0.02, sin(a) * 0.4), 0.032, 0.026, 0.13, 8, GOLD)
	k.look()


## The part that turns towards the target.
static func turret(kind: Balance.Kind, tiers: Array, reality: int) -> ArrayMesh:
	var n: int = tiers.max()
	var m := tiers.find(n)
	return Models.cached("t%d-%d%d-%d" % [kind, m, n, reality], func() -> ArrayMesh:
		var c := BuildingModels.paint(reality, m, n)
		var k := ModelKit.new()
		match kind:
			Balance.Kind.LASER: _laser(k, c, m, n)
			Balance.Kind.SHIP: _deck_gun(k, c, m, n)
			_: _cannon(k, c, m, n)
		return k.mesh())


static func _aim(at: Vector3, degrees := 40.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(degrees - 90.0)), at)


static func _barrel(k: ModelKit, xf: Transform3D, r: float, length: float, color: Color, tip: Color, x := 0.0, z := 0.0) -> void:
	k.look(0.7).prism(Vector3(x, 0, z), r * 1.35, r * 1.2, length * 0.35, 12, tip, xf)
	k.prism(Vector3(x, length * 0.35, z), r, r * 0.86, length * 0.65, 12, color, xf)
	k.prism(Vector3(x, length * 0.9, z), r * 1.25, r * 1.25, length * 0.13, 12, tip, xf)
	k.look().prism(Vector3(x, length * 1.031, z), r * 0.7, r * 0.7, 0.002, 10, Color("0b0b0d"), xf)


static func _house(k: ModelKit, c: Dictionary, size: float) -> void:
	k.look(c.gloss).prism(Vector3(0, 0.12, 0), 0.25 * size, 0.2 * size, 0.15 * size, 12, c.body)


static func _cannon(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	match [m if n > 0 else -1, n]:
		[0, 1]:
			_house(k, c, 1.0)
			_barrel(k, _aim(Vector3(0, 0.24, 0.02)), 0.075, 0.5, INK, c.main)
			k.look(0.3).box(Vector3(0, 0.27, 0.12), Vector3(0.28, 0.16, 0.14), c.main)
		[0, 2]:
			_house(k, c, 1.05)
			var xf := _aim(Vector3(0, 0.25, 0.06))
			_barrel(k, xf, 0.075, 0.8, c.body, c.main)
			for i in 3:
				k.look(0.6).ring(Vector3(0, 0.3 + 0.13 * i, 0), 0.08, 0.025, 0.04, c.main, xf)
			k.look(0.4).box(Vector3(0, 0.3, -0.06), Vector3(0.4, 0.26, 0.03), c.main, Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.02, 0.05)))
		[0, 3]:
			# A short, fat siege gun.
			_house(k, c, 1.25)
			var xf := _aim(Vector3(0, 0.26, 0.1), 52)
			_barrel(k, xf, 0.145, 0.6, INK, c.main)
			for side: int in [-1, 1]:
				k.look(0.7).box(Vector3(0.21 * side, 0.29, 0.06), Vector3(0.06, 0.28, 0.24), c.main)
				k.prism(Vector3(0.17 * side, 0.05, 0.05), 0.028, 0.022, 0.4, 8, c.steel, xf)
			k.look(0, 0.8).ring(Vector3(0, 0.34, 0), 0.146, 0.02, 0.035, c.light, xf)
		[0, 4]:
			_house(k, c, 1.4)
			var xf := _aim(Vector3(0, 0.32, 0.12), 38)
			k.look(0.6).box(Vector3(0, 0.33, 0.1), Vector3(0.42, 0.26, 0.4), c.body)
			k.box(Vector3(0, 0.47, 0.1), Vector3(0.34, 0.03, 0.32), c.trim)
			for i in 5:
				k.look(0.2).box(Vector3(-0.16 + 0.08 * i, 0.33, 0.302), Vector3(0.04, 0.2, 0.006), INK if i % 2 else GOLD)
			for side: int in [-1, 1]:
				_barrel(k, xf, 0.085, 0.86, INK, c.trim, 0.1 * side)
				k.look(0, 1).ring(Vector3(0.1 * side, 0.55, 0), 0.085, 0.02, 0.05, c.light, xf)
		[0, 5]:
			_house(k, c, 1.5)
			var xf := _aim(Vector3(0, 0.34, 0.16), 42)
			k.look(0.95).box(Vector3(0, 0.34, 0.14), Vector3(0.46, 0.3, 0.42), INK)
			k.look(0.95).prism(Vector3(0, 0, 0), 0.21, 0.17, 0.5, 12, GOLD, xf)
			k.prism(Vector3(0, 0.5, 0), 0.15, 0.13, 0.55, 12, INK, xf)
			k.prism(Vector3(0, 1.0, 0), 0.2, 0.22, 0.14, 12, GOLD, xf)
			k.look(0, 1).prism(Vector3(0, 1.142, 0), 0.15, 0.15, 0.004, 14, c.light, xf)
			for i in 4:
				k.ring(Vector3(0, 0.56 + 0.12 * i, 0), 0.19 + 0.012 * i, 0.022, 0.022, c.main, xf)
			for side: int in [-1, 1]:
				k.look(0, 1).ball(Vector3(0.27 * side, 0.36, 0.2), 0.08, c.main)
		[1, 1]:
			_house(k, c, 1.0)
			_barrel(k, _aim(Vector3(0, 0.25, 0.02)), 0.05, 0.52, c.dark, c.steel)
			k.look(0.6).prism(Vector3(0.08, 0.27, 0.06), 0.1, 0.1, 0.13, 14, c.main, Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-0.17, 0.35, 0)))
		[1, 2]:
			_house(k, c, 1.05)
			var xf := _aim(Vector3(0, 0.26, 0.02))
			_barrel(k, xf, 0.045, 0.62, c.dark, c.main)
			for i in 7:
				k.look(0.6).box(Vector3(0, 0.2 + 0.05 * i, 0), Vector3(0.15, 0.014, 0.15), c.main, xf)
			k.look(0.6).box(Vector3(-0.17, 0.28, 0.05), Vector3(0.09, 0.2, 0.18), c.main)
		[1, 3]:
			_house(k, c, 1.15)
			k.look(0.6).box(Vector3(0, 0.29, 0.07), Vector3(0.34, 0.18, 0.24), c.body)
			var xf := _aim(Vector3(0, 0.29, 0))
			for side: int in [-1, 1]:
				_barrel(k, xf, 0.055, 0.66, INK, c.main, 0.095 * side)
				k.look(0.6).box(Vector3(0.21 * side, 0.29, 0.06), Vector3(0.09, 0.17, 0.2), c.main)
			k.look(0, 0.9).box(Vector3(0, 0.385, 0.07), Vector3(0.26, 0.012, 0.05), c.light)
		[1, 4]:
			# A gatling gun.
			_house(k, c, 1.2)
			var xf := _aim(Vector3(0, 0.33, 0.04), 32)
			k.look(0.6).prism(Vector3(0, -0.12, 0), 0.15, 0.15, 0.26, 14, c.body, xf)
			for i in 6:
				var a := TAU * i / 6
				k.look(0.8).prism(Vector3(cos(a) * 0.075, 0.1, sin(a) * 0.075), 0.026, 0.026, 0.62, 8, INK, xf)
				k.look(0, 1).prism(Vector3(cos(a) * 0.075, 0.721, sin(a) * 0.075), 0.017, 0.017, 0.003, 8, c.light, xf)
			for y: float in [0.3, 0.6]:
				k.look(0.7).ring(Vector3(0, y, 0), 0.085, 0.06, 0.04, c.trim, xf)
			for side: int in [-1, 1]:
				k.look(0.6).prism(Vector3(0, 0.12 if side > 0 else -0.28, 0), 0.12, 0.12, 0.16, 14, c.main, Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0, 0.3, 0.1)))
		[1, 5]:
			# Storm battery: two pods full of rockets.
			_house(k, c, 1.4)
			k.look(0.95).box(Vector3(0, 0.36, 0.05), Vector3(0.16, 0.34, 0.2), INK)
			var xf := _aim(Vector3(0, 0.5, 0.05), 35)
			for side: int in [-1, 1]:
				k.look(0.95).box(Vector3(0.25 * side, 0.08, 0), Vector3(0.28, 0.48, 0.28), GOLD, xf)
				k.box(Vector3(0.25 * side, 0.3, 0), Vector3(0.3, 0.05, 0.3), INK, xf)
				for i in 9:
					var at := Vector3(0.25 * side + 0.085 * (i % 3 - 1), 0.32, 0.085 * (int(i / 3.0) - 1))
					k.look(0.4).prism(at, 0.033, 0.033, 0.01, 10, INK, xf)
					k.look(0, 0.7).prism(at, 0.026, 0.0, 0.07, 8, c.main, xf)
			k.look(0, 1).ball(Vector3(0, 0.6, 0.05), 0.07, c.light)
		[2, 1]:
			_house(k, c, 1.0)
			_barrel(k, _aim(Vector3(0, 0.25, 0.02)), 0.045, 0.66, c.dark, c.main)
			k.look(0.5).prism(Vector3(0.0, 0.05, 0.085), 0.03, 0.03, 0.26, 10, INK, _aim(Vector3(0, 0.27, 0.02)))
			k.look(0, 1).prism(Vector3(0.0, 0.311, 0.085), 0.026, 0.026, 0.004, 10, c.light, _aim(Vector3(0, 0.27, 0.02)))
		[2, 2]:
			# An open, light frame.
			_house(k, c, 0.95)
			var xf := _aim(Vector3(0, 0.27, 0.02))
			_barrel(k, xf, 0.04, 0.8, Color("f3f7fb"), c.main)
			for i in 4:
				var a := TAU * i / 4 + 0.78
				k.look(0.4).prism(Vector3(cos(a) * 0.085, 0.05, sin(a) * 0.085), 0.01, 0.01, 0.6, 5, Color("f3f7fb"), xf)
			for i in 3:
				k.look(0.4).ring(Vector3(0, 0.15 + 0.22 * i, 0), 0.085, 0.02, 0.02, c.main, xf, 12)
			BuildingModels._dish(k, c, Vector3(-0.17, 0.32, 0.12), 0.09)
		[2, 3], [2, 4]:
			# A launch rail with the missile on it.
			_house(k, c, 1.1)
			var xf := _aim(Vector3(0, 0.3, 0.12), 44)
			k.look(0.6).box(Vector3(0, 0.3, -0.045), Vector3(0.12, 0.72, 0.04), c.body, xf)
			for side: int in [-1, 1]:
				k.look(0.6).box(Vector3(0.1 * side, 0.1, 0.0), Vector3(0.03, 0.34, 0.14), c.main, xf)
				k.bar(Vector3(0.14 * side, 0.14, 0.02), Vector3(0.07 * side, 0.52, -0.12), 0.035, c.steel)
			rocket(k, c, Balance.Kind.CANNON, 2, n, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.34, 0.06)), 0.74)
			if n == 3:
				BuildingModels._dish(k, c, Vector3(0.24, 0.3, 0.14), 0.12)
			else:
				for side: int in [-1, 1]:
					k.look(0.7).prism(Vector3(0.28 * side, 0.12, 0.08), 0.045, 0.03, 0.36, 10, INK)
					for i in 4:
						k.look(0, 0.9).ring(Vector3(0.28 * side, 0.2 + 0.07 * i, 0.08), 0.05, 0.02, 0.02, Color("b98aff"))
					k.look(0, 1).ball(Vector3(0.28 * side, 0.54, 0.08), 0.06, Color("d8c0ff"))
		[2, 5]:
			_house(k, c, 1.35)
			k.look(0.95).prism(Vector3(0, 0.26, 0), 0.1, 0.06, 0.24, 10, GOLD)
			for i in 3:
				var xf := _aim(Vector3([-0.24, 0.0, 0.24][i], [0.36, 0.56, 0.36][i], 0.08), 40)
				k.look(0.9).box(Vector3(0, 0.24, -0.05), Vector3(0.11, 0.56, 0.035), GOLD, xf)
				rocket(k, c, Balance.Kind.CANNON, 2, 5, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.29, 0.05)), 0.68)
			k.look(0, 0.9).ring(Vector3(0, 0.34, 0.02), 0.4, 0.02, 0.012, c.light)
		_:
			_house(k, c, 0.95)
			_barrel(k, _aim(Vector3(0, 0.23, 0.02)), 0.055, 0.44, c.dark, c.steel)
			k.look(0.2).box(Vector3(0, 0.23, 0.12), Vector3(0.22, 0.11, 0.13), c.roof)
	k.look()


static func _fork(k: ModelKit, c: Dictionary, height := 0.22) -> void:
	k.look(c.gloss).prism(Vector3(0, 0.12, 0), 0.2, 0.15, 0.12, 12, c.body)
	for side: int in [-1, 1]:
		k.box(Vector3(0.14 * side, 0.18 + height * 0.5, 0), Vector3(0.05, height, 0.13), c.main)


static func _emitter(k: ModelKit, c: Dictionary, xf: Transform3D, r: float, length: float, beam: Color, x := 0.0, z := 0.0) -> void:
	k.look(c.gloss).box(Vector3(x, length * 0.25, z), Vector3(r * 2.3, length * 0.6, r * 2.3), c.body, xf)
	k.look(0.7).prism(Vector3(x, length * 0.55, z), r, r * 0.55, length * 0.45, 10, INK, xf)
	k.look(0, 1)
	for i in 3:
		k.box(Vector3(x, length * (0.08 + 0.14 * i), z), Vector3(r * 2.42, 0.016, r * 2.42), beam, xf)
	k.prism(Vector3(x, length, z), r * 0.5, r * 0.3, 0.02, 8, beam.lightened(0.5), xf)


static func _laser(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var beam: Color = c.laser
	var xf := _aim(Vector3(0, 0.32, 0.06))
	match [m if n > 0 else -1, n]:
		[0, 1]:
			_fork(k, c)
			_emitter(k, c, xf, 0.06, 0.46, beam)
			k.look(0.7).ring(Vector3(0, 0.5, 0), 0.09, 0.04, 0.035, c.main, xf)
			k.look(0.8, 0.7).ball(xf * Vector3(0, 0.5, 0), 0.07, beam.lightened(0.4), 0.6)
		[0, 2]:
			_fork(k, c, 0.26)
			k.look(0.8, 0.75).prism(Vector3(0, -0.05, 0), 0.05, 0.05, 0.62, 6, Color("ff3a5a"), xf)
			for i in 4:
				var a := TAU * i / 4 + 0.78
				k.look(0.6).prism(Vector3(cos(a) * 0.085, -0.08, sin(a) * 0.085), 0.02, 0.02, 0.62, 6, c.main, xf)
			for i in 3:
				k.look(0.6).ring(Vector3(0, 0.02 + 0.24 * i, 0), 0.085, 0.045, 0.035, c.body, xf, 12)
		[0, 3]:
			_fork(k, c, 0.28)
			k.look(0.8).prism(Vector3(0, 0.05, 0), 0.07, 0.26, 0.17, 16, c.body, xf)
			k.look(0, 0.9).prism(Vector3(0, 0.2, 0), 0.2, 0.22, 0.022, 16, Color("ff8a3a"), xf)
			k.look(0.7).prism(Vector3(0, 0.2, 0), 0.03, 0.015, 0.3, 8, c.main, xf)
			k.look(0, 1).ball(xf * Vector3(0, 0.52, 0), 0.05, Color("ffe0a0"))
		[0, 4]:
			_fork(k, c, 0.3)
			k.look(0, 1).ball(xf * Vector3(0, 0.0, 0), 0.15, Color("ffb070"))
			for i in 3:
				k.look(0.7).ring(Vector3(0, 0, 0), 0.17, 0.03, 0.05, c.trim, xf * Transform3D(Basis(Vector3.UP, TAU * i / 6) * Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
			k.look(0.8).prism(Vector3(0, 0.13, 0), 0.1, 0.055, 0.5, 10, c.body, xf)
			for i in 4:
				k.look(0, 1).ring(Vector3(0, 0.22 + 0.11 * i, 0), 0.1 - 0.01 * i, 0.03, 0.03, Color("ff9a5a"), xf)
		[0, 5]:
			_fork(k, c, 0.22)
			k.look(0, 1).ball(xf * Vector3(0, 0.38, 0), 0.17, Color("fff0b0"))
			for i in 3:
				var turn := xf * Transform3D(Basis(Vector3.UP, TAU * i / 3), Vector3.ZERO)
				k.look(0.95).bar(turn * Vector3(0.1, -0.05, 0), turn * Vector3(0.27, 0.3, 0), 0.06, GOLD)
				k.bar(turn * Vector3(0.27, 0.3, 0), turn * Vector3(0.1, 0.85, 0), 0.045, GOLD)
				k.look(0, 1).ball(turn * Vector3(0.27, 0.3, 0), 0.045, c.main)
			k.look(0, 1).prism(Vector3(0, 0.5, 0), 0.06, 0.0, 0.5, 8, Color("ffd060"), xf)
		[1, 1], [1, 2]:
			_fork(k, c, 0.24)
			_emitter(k, c, xf, 0.055, 0.5, beam)
			for i in 4 + 2 * n:
				var side := 1 if i % 2 else -1
				k.look(0.7).box(Vector3(0.13 * side, 0.03 + 0.06 * int(i / 2.0), 0), Vector3(0.16 if n == 2 else 0.1, 0.014, 0.2), c.main, xf)
		[1, 3], [1, 4]:
			_fork(k, c, 0.26)
			k.look(0.6).box(Vector3(0, 0.0, 0), Vector3(0.4, 0.16, 0.18), c.body, xf)
			var count := n - 1
			for i in count:
				_emitter(k, c, xf, 0.045, 0.6, beam, (i - (count - 1) * 0.5) * 0.15)
			if n == 4:
				# The prism that splits the light.
				k.look(1.0, 0.5).prism(Vector3(0, 0.0, 0.12), 0.13, 0.13, 0.22, 3, Color("ffe6ff"), xf)
		[1, 5]:
			_fork(k, c, 0.32)
			k.look(0.95).prism(Vector3(0, -0.05, 0), 0.26, 0.3, 0.14, 6, GOLD, xf)
			for i in 7:
				var a := TAU * i / 6
				var out := 0.0 if i == 6 else 0.19
				_emitter(k, c.merged({"body": INK}, true), xf, 0.042, 0.56 if i < 6 else 0.72, beam, cos(a) * out, sin(a) * out)
			k.look(0, 1).ring(Vector3(0, 0.12, 0), 0.31, 0.025, 0.025, c.light, xf)
		[2, 1], [2, 2]:
			_fork(k, c)
			_emitter(k, c, xf, 0.045, 0.6 + 0.08 * n, beam if n == 1 else Color("6affc0"))
			k.look(0.4).ring(Vector3(0, 0.44, 0), 0.075, 0.025, 0.12, c.main, xf)
			if n == 2:
				k.look(0.4).box(Vector3(0, 0.1, 0.09), Vector3(0.1, 0.3, 0.05), Color("f3f7fb"), xf)
				k.look(0, 1).box(Vector3(0, 0.1, 0.118), Vector3(0.05, 0.22, 0.006), Color("6affc0"), xf)
		[2, 3]:
			_fork(k, c, 0.28)
			_emitter(k, c, xf, 0.06, 0.4, Color("9a8aff"))
			k.look(0, 1).ball(xf * Vector3(0, 0.55, 0), 0.085, Color("cfc4ff"))
			for i in 3:
				var turn := xf * Transform3D(Basis(Vector3.UP, TAU * i / 3), Vector3.ZERO)
				k.look(0.7).bar(turn * Vector3(0.05, 0.3, 0), turn * Vector3(0.15, 0.52, 0), 0.025, c.main)
				k.bar(turn * Vector3(0.15, 0.52, 0), turn * Vector3(0.08, 0.72, 0), 0.02, c.main)
		[2, 4]:
			# Loose segments that float in line.
			_fork(k, c, 0.28)
			for i in 5:
				k.look(0.7).prism(Vector3(0, -0.06 + 0.17 * i, 0), 0.105 - 0.013 * i, 0.095 - 0.013 * i, 0.09, 8, c.body if i % 2 == 0 else c.trim, xf)
				k.look(0, 1).prism(Vector3(0, 0.03 + 0.17 * i, 0), 0.045, 0.045, 0.08, 8, Color("a88aff"), xf)
		[2, 5]:
			_fork(k, c, 0.24)
			for side: int in [-1, 1]:
				var last := Vector3(0.1 * side, -0.08, 0)
				for i in 6:
					var next := Vector3((0.1 + 0.16 * sin(PI * (i + 1) / 6.5)) * side, -0.08 + 0.19 * (i + 1), 0)
					k.look(0.95).bar(xf * last, xf * next, 0.06 - 0.006 * i, GOLD if i % 2 == 0 else INK)
					last = next
			k.look(0.9, 0.9).gem(Vector3(0, 0.0, 0), 0.085, 1.0, Color("c89aff"), xf)
			for i in 3:
				k.look(0, 1).ring(Vector3(0, 0.25 + 0.22 * i, 0), 0.15, 0.014, 0.014, Color("8ae0ff"), xf)
		_:
			_fork(k, c.merged({"main": c.roof2}, true))
			_emitter(k, c, xf, 0.052, 0.42, beam)
	k.look()


# --- Rockets, shells and beams ---

## A rocket along +Y in the space of `xf`, about `size` long. Each path has its own kind:
## fat bombs, slim fast rockets or guided missiles.
static func rocket(k: ModelKit, c: Dictionary, kind: int, m: int, n: int, xf: Transform3D, size: float, flame := false) -> void:
	var own: Color = Upgrades.COLORS[m] if n > 0 else Color(c.shot)
	var r := 0.075 * size
	var body: Color = Color("eceff2")
	var nose := own
	var fins := 4
	match m if n > 0 else -1:
		0:
			r = (0.1 + 0.014 * n) * size
			body = [body, Color("d8dbde"), Color("8a9098"), INK, INK, GOLD][n]
		1:
			r = 0.06 * size
			body = [body, Color("fff2d8"), Color("ffdf9a"), INK, INK, GOLD][n]
			fins = 3
		2:
			r = 0.062 * size
			body = [body, Color("ffffff"), Color("ffffff"), Color("e6f1fa"), Color("6a5ab8"), GOLD][n]
	var half := size * 0.5
	k.look(0.55).prism(Vector3(0, -half, 0), r * 0.75, r, size * 0.12, 12, INK.lightened(0.15), xf)
	k.prism(Vector3(0, -half + size * 0.12, 0), r, r, size * 0.53, 12, body, xf)
	if m == 0 and n > 0:
		# Round, heavy nose with a band of warning stripes.
		k.look(0.45).prism(Vector3(0, half - size * 0.35, 0), r, r * 0.82, size * 0.17, 12, nose, xf)
		k.prism(Vector3(0, half - size * 0.18, 0), r * 0.82, r * 0.25, size * 0.13, 12, nose.lightened(0.1), xf)
		for i in 6:
			var a := TAU * i / 6
			k.look(0.2).box(Vector3(cos(a) * r * 0.9, 0, sin(a) * r * 0.9), Vector3(r * 0.5, size * 0.05, r * 0.5), Color("ffd23a"), xf)
	else:
		k.look(0.45).prism(Vector3(0, half - size * 0.35, 0), r, r * 0.7, size * 0.2, 12, nose, xf)
		k.prism(Vector3(0, half - size * 0.15, 0), r * 0.7, 0.0, size * 0.18, 12, nose.lightened(0.15), xf)
	k.look(0, 0.9 if n >= 3 else 0.3).ring(Vector3(0, half - size * 0.38, 0), r, r * 0.14, size * 0.03, own.lightened(0.3), xf, 12)
	k.ring(Vector3(0, -half + size * 0.2, 0), r, r * 0.14, size * 0.03, own, xf, 12)
	for i in fins:
		var turn := xf * Transform3D(Basis(Vector3.UP, TAU * i / fins), Vector3.ZERO)
		var a := turn * Vector3(r * 0.9, -half + size * 0.26, 0)
		var b := turn * Vector3(r * 0.9, -half + size * 0.02, 0)
		var d := turn * Vector3(r * 2.5, -half - size * 0.04, 0)
		var e := turn * Vector3(r * 2.5, -half + size * 0.07, 0)
		var thick := turn.basis * Vector3(0, 0, r * 0.12)
		var mid := (a + b + d + e) * 0.25
		k.look(0.5).quad(a + thick, b + thick, d + thick, e + thick, own.darkened(0.12), mid)
		k.quad(a - thick, b - thick, d - thick, e - thick, own.darkened(0.12), mid)
		k.quad(a + thick, e + thick, e - thick, a - thick, own, mid)
		if m == 2 and n >= 3:
			# Small steering fins at the front.
			k.box(Vector3(r * 1.5, half - size * 0.42, 0), Vector3(r * 1.3, size * 0.05, r * 0.2), own, turn)
	if m == 2 and n == 4:
		for i in 3:
			k.look(0, 1).ring(Vector3(0, -size * (0.12 - 0.11 * i), 0), r * 1.5, r * 0.2, size * 0.02, Color("cfb4ff"), xf, 12)
	if m == 0 and n >= 4:
		for i in 4:
			# Extra boosters on the heaviest ones.
			var a := TAU * i / 4 + 0.78
			k.look(0.6).prism(Vector3(cos(a) * r * 1.25, -half - size * 0.03, sin(a) * r * 1.25), r * 0.34, r * 0.28, size * 0.36, 8, own, xf)
	if flame:
		var hot := Color("fff3c4") if m != 2 or n < 3 else Color("d8f4ff")
		var tail := Color("ff9a2e") if m != 2 or n < 3 else Color("4ab4ff")
		var down := xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -half, 0))
		k.look(0, 1).prism(Vector3.ZERO, r * 0.7, r * 0.95, size * 0.14, 10, hot, down)
		k.prism(Vector3(0, size * 0.14, 0), r * 0.95, 0.0, size * (0.42 + 0.05 * n), 10, tail, down)
	k.look()


## What a weapon fires, pointing to -Z.
static func shot(kind: int, m: int, n: int, reality: int) -> ArrayMesh:
	return Models.cached("shot%d-%d%d-%d" % [kind, m, n, reality], func() -> ArrayMesh:
		var k := ModelKit.new()
		var c: Dictionary = Reality.ALL[reality]
		var forward := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		if kind == Balance.Kind.LASER:
			_bolt(k, c, m, n, forward)
		else:
			var size: float = 0.42 + 0.045 * n
			if m == 0 and n > 0:
				size = [0.0, 0.5, 0.58, 0.66, 0.76, 0.95][n]
			elif m == 1 and n > 0:
				size = 0.42 + 0.02 * n
			rocket(k, c, kind, m, n, forward, size, true)
		return k.mesh())


const SILO_SPOT := Vector3(0.0, 0.0, 0.4)


## The hatch next to a base where the big one comes out.
static func silo() -> ArrayMesh:
	return Models.cached("silo", func() -> ArrayMesh:
		var k := ModelKit.new()
		k.look(0.5).prism(Vector3(0, -0.2, 0), 0.24, 0.21, 0.24, 14, INK.lightened(0.15))
		k.look(0.2).prism(Vector3(0, 0.041, 0), 0.13, 0.13, 0.004, 14, Color("0b0b0d"))
		for i in 12:
			k.look(0.2).box(Vector3.ZERO, Vector3(0.05, 0.02, 0.055), Color("ffd23a") if i % 2 else INK,
				Transform3D(Basis(Vector3.UP, -TAU * i / 12), BuildingModels._around(i, 12, 0.165) + Vector3.UP * 0.03))
		for side: int in [-1, 1]:
			k.look(0.6).box(Vector3(0.2 * side, 0.09, 0), Vector3(0.14, 0.1, 0.24), Color("8d969e"), Transform3D(Basis(Vector3.BACK, 0.9 * side), Vector3.ZERO))
			k.look(0, 1).box(Vector3(0.12 * side, 0.09, 0.16), Vector3.ONE * 0.035, Color("ff3a2a"))
		return k.mesh())


## The nuclear missile, standing up.
static func nuke(flame: bool) -> ArrayMesh:
	return Models.cached("nuke%s" % flame, func() -> ArrayMesh:
		var k := ModelKit.new()
		var white := Color("f2f4f6")
		var yellow := Color("ffd21f")
		var xf := Transform3D.IDENTITY
		k.look(0.5).prism(Vector3(0, -0.42, 0), 0.075, 0.1, 0.08, 14, INK)
		k.prism(Vector3(0, -0.34, 0), 0.11, 0.11, 0.46, 16, white)
		k.look(0.4).prism(Vector3(0, 0.12, 0), 0.112, 0.112, 0.07, 16, yellow)
		k.look(0.5).prism(Vector3(0, 0.19, 0), 0.11, 0.075, 0.14, 16, Color("e0352b"))
		k.prism(Vector3(0, 0.33, 0), 0.075, 0.0, 0.13, 16, Color("e0352b").lightened(0.1))
		k.look(0.3).ring(Vector3(0, -0.12, 0), 0.11, 0.012, 0.04, INK)
		k.look(0, 1).ring(Vector3(0, 0.195, 0), 0.11, 0.012, 0.014, Color("ffb02e"))
		for i in 3:
			# The well-known three blades, on three sides.
			var turn := Transform3D(Basis(Vector3.UP, TAU * i / 3), Vector3.ZERO)
			k.look(0.2).box(Vector3(0, 0.02, 0.107), Vector3(0.09, 0.09, 0.012), yellow, turn)
			for j in 3:
				var a := TAU * j / 3 + PI / 2
				k.look(0.1).box(Vector3(cos(a) * 0.024, 0.02 + sin(a) * 0.024, 0.115), Vector3(0.022, 0.022, 0.006), Color("15161a"), turn)
			k.box(Vector3(0, 0.02, 0.115), Vector3(0.01, 0.01, 0.006), Color("15161a"), turn)
		for i in 4:
			var turn := Transform3D(Basis(Vector3.UP, TAU * i / 4 + 0.78), Vector3.ZERO)
			k.look(0.5).bar(turn * Vector3(0.1, -0.16, 0), turn * Vector3(0.21, -0.4, 0), 0.03, Color("e0352b"))
			k.box(Vector3(0.15, -0.34, 0), Vector3(0.12, 0.13, 0.02), Color("e0352b"), turn)
		if flame:
			var down := xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.42, 0))
			k.look(0, 1).prism(Vector3.ZERO, 0.075, 0.12, 0.12, 12, Color("fff6d0"), down)
			k.prism(Vector3(0, 0.12, 0), 0.12, 0.0, 0.62, 12, Color("ff8a24"), down)
		return k.mesh())


static func _bolt(k: ModelKit, c: Dictionary, m: int, n: int, xf: Transform3D) -> void:
	var beam: Color = c.laser
	if m == 2 and n >= 3:
		beam = Color("a88aff")
	elif m == 0 and n >= 3:
		beam = Color("ff9a3a") if n < 5 else Color("ffd95a")
	var r := 0.022 + (0.012 * n if m == 0 else 0.004 * n)
	k.look(0, 1).prism(Vector3(0, -0.5, 0), 0.0, r, 0.4, 8, beam, xf)
	k.prism(Vector3(0, -0.1, 0), r, r, 0.45, 8, beam.lightened(0.55), xf)
	k.prism(Vector3(0, 0.35, 0), r, 0.0, 0.14, 8, Color.WHITE, xf)
	if n >= 3:
		for i in 3:
			k.ring(Vector3(0, -0.12 + 0.17 * i, 0), r * 2.6, r * 0.4, 0.02, beam, xf, 12)


# --- Warships ---

## A hull made of slices from stern to bow. Each slice is [z, half width at deck, half width at the water, deck height].
static func _slices(k: ModelKit, slices: Array, paint: Color, deck: Color, band: Color) -> void:
	for i in slices.size() - 1:
		var a: Array = slices[i]
		var b: Array = slices[i + 1]
		var mid := Vector3(0, 0, (a[0] + b[0]) * 0.5)
		for side: int in [-1, 1]:
			var au := Vector3(a[1] * side, a[3], a[0])
			var bu := Vector3(b[1] * side, b[3], b[0])
			var al := Vector3(a[2] * side, -0.06, a[0])
			var bl := Vector3(b[2] * side, -0.06, b[0])
			k.quad(au, bu, bl, al, paint, mid)
			# A painted line above the water.
			var out := Vector3(0.004 * side, 0, 0)
			k.quad(au.lerp(al, 0.42) + out, bu.lerp(bl, 0.42) + out, bu.lerp(bl, 0.6) + out, au.lerp(al, 0.6) + out, band, mid)
		k.quad(Vector3(-a[1], a[3], a[0]), Vector3(a[1], a[3], a[0]), Vector3(b[1], b[3], b[0]), Vector3(-b[1], b[3], b[0]), deck, mid - Vector3.UP)
	var s: Array = slices[0]
	k.quad(Vector3(-s[1], s[3], s[0]), Vector3(s[1], s[3], s[0]), Vector3(s[2], -0.06, s[0]), Vector3(-s[2], -0.06, s[0]), paint, Vector3.ZERO)


## The white trail a sailing ship leaves on the water.
static func wake(tiers: Array) -> ArrayMesh:
	var n: int = tiers.max()
	return Models.cached("wake%d" % n, func() -> ArrayMesh:
		var k := ModelKit.new()
		_foam(k, 0.46 + 0.09 * n, 0.13 + 0.022 * n)
		return k.mesh())


static func _foam(k: ModelKit, length: float, wide: float) -> void:
	k.look(0, 0.15)
	for side: int in [-1, 1]:
		k.bar(Vector3(wide * 0.9 * side, 0.004, length * 0.1), Vector3(wide * 2.1 * side, 0.004, length * 0.95), 0.02, Color("eaf8ff"))
		k.bar(Vector3(wide * 0.35 * side, 0.004, length * 0.5), Vector3(wide * 0.8 * side, 0.004, length * 1.15), 0.024, Color("d2eefa"))
	k.look()


static func hull(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var gray: Color = c.wall2.lerp(c.steel, 0.4)
	var wide := 0.13
	var l := 0.46
	match [m if n > 0 else -1, n]:
		[0, 1], [0, 2], [1, 1], [1, 2], [2, 1], [2, 2]:
			l = 0.5 + 0.04 * n
			wide = 0.14
			k.look(0.35)
			_slices(k, [[l, wide * 0.9, wide * 0.7, 0.1], [l * 0.3, wide, wide * 0.75, 0.09], [-l * 0.4, wide * 0.9, wide * 0.6, 0.11], [-l, 0.01, 0.005, 0.19]], gray, Color("8a6f52"), c.main)
			_bridge(k, c, Vector3(0, 0.09, 0.12), 0.8 + 0.12 * n)
			if m == 0:
				for i in n:
					k.look(0.5).prism(Vector3(0, 0.09, 0.34 + 0.1 * i), 0.055, 0.045, 0.06, 10, c.main)
					k.prism(Vector3.ZERO, 0.014, 0.012, 0.15, 8, INK, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.13, 0.36 + 0.1 * i)))
			elif m == 1:
				for i in 2 * n:
					k.look(0.5).box(Vector3(0.07 * (1 if i % 2 else -1), 0.13, 0.3 + 0.12 * int(i / 2.0)), Vector3(0.08, 0.07, 0.1), c.main)
					k.look(0, 0.7).box(Vector3(0.07 * (1 if i % 2 else -1), 0.168, 0.3 + 0.12 * int(i / 2.0)), Vector3(0.05, 0.008, 0.07), c.light)
			else:
				for side: int in [-1, 1]:
					k.look(0.6).prism(Vector3.ZERO, 0.05, 0.04, 0.2, 10, c.main, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.07 * side, 0.12, l)))
					if n == 2:
						k.look(0.8).box(Vector3(wide * 0.96 * side, 0.05, 0.1), Vector3(0.02, 0.1, 0.5), c.main)
		[0, 3], [0, 4]:
			l = 0.7
			wide = 0.18
			k.look(0.6)
			_slices(k, [[l, wide * 0.85, wide * 0.7, 0.13], [l * 0.3, wide, wide * 0.8, 0.12], [-l * 0.35, wide * 0.92, wide * 0.6, 0.14], [-l, 0.01, 0.005, 0.24]], INK.lightened(0.2) if n == 3 else c.body, Color("7d6248"), c.main)
			_bridge(k, c, Vector3(0, 0.12, 0.08), 1.25)
			k.look(0.5).prism(Vector3(0, 0.12, 0.3), 0.06, 0.05, 0.22, 10, INK)
			k.look(0, 1).ring(Vector3(0, 0.31, 0.3), 0.052, 0.02, 0.03, c.main)
			for z: float in [0.46, 0.6]:
				var y := 0.13 if z > 0.5 else 0.19
				k.look(0.6).prism(Vector3(0, 0.12, z), 0.09, 0.07, y - 0.05, 10, c.main if n == 3 else c.trim)
				for side: int in [-1, 1]:
					k.prism(Vector3(0.03 * side, 0, 0), 0.016, 0.014, 0.2, 8, INK, Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0, y + 0.04, z)))
			if n == 4:
				for side: int in [-1, 1]:
					k.look(0, 1).box(Vector3(wide * 0.97 * side, 0.07, 0.1), Vector3(0.012, 0.03, 0.8), c.light)
		[0, 5]:
			l = 0.92
			wide = 0.25
			k.look(0.9)
			_slices(k, [[l, wide * 0.8, wide * 0.7, 0.16], [l * 0.3, wide, wide * 0.8, 0.14], [-l * 0.3, wide * 0.95, wide * 0.7, 0.16], [-l * 0.75, wide * 0.5, wide * 0.3, 0.22], [-l, 0.01, 0.005, 0.34]], INK, GOLD.darkened(0.25), c.main)
			_bridge(k, c, Vector3(0, 0.15, 0.12), 1.7)
			# Teeth at the bow and three rows of guns.
			for i in 5:
				for side: int in [-1, 1]:
					k.look(0.9).box(Vector3((0.05 + 0.03 * i) * side, 0.1, -l + 0.1 + 0.075 * i), Vector3(0.02, 0.09, 0.03), Color("fff4dc"))
			for z: float in [0.42, 0.58, 0.74]:
				k.look(0.95).prism(Vector3(0, 0.15, z), 0.12, 0.09, 0.09, 8, GOLD)
				for x: float in [-0.05, 0.0, 0.05]:
					k.prism(Vector3(x, 0, 0), 0.018, 0.015, 0.24, 8, INK, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.22, z)))
			for side: int in [-1, 1]:
				k.look(0, 1).box(Vector3(wide * 0.98 * side, 0.09, 0.1), Vector3(0.014, 0.04, 1.0), c.main)
		[1, 3], [1, 4]:
			l = 0.68
			wide = 0.18
			k.look(0.5)
			_slices(k, [[l, wide, wide * 0.8, 0.12], [l * 0.3, wide, wide * 0.8, 0.12], [-l * 0.35, wide * 0.92, wide * 0.6, 0.13], [-l, 0.01, 0.005, 0.22]], c.body if n == 4 else INK.lightened(0.2), Color("5a636c"), c.main)
			_bridge(k, c, Vector3(0, 0.12, 0.02), 1.1)
			for i in (6 if n == 3 else 10):
				var at := Vector3(0.075 * (1 if i % 2 else -1), 0.12, 0.24 + 0.095 * int(i / 2.0))
				k.look(0.5).box(at + Vector3.UP * 0.03, Vector3(0.11, 0.07, 0.08), c.main if n == 3 else c.trim)
				k.look(0.3, 0.5).prism(at + Vector3.UP * 0.065, 0.03, 0.0, 0.07 if n == 4 else 0.03, 8, c.light)
		[1, 5]:
			# The flagship carries its own runway.
			l = 0.9
			wide = 0.24
			k.look(0.8)
			_slices(k, [[l, wide * 0.7, wide * 0.6, 0.12], [-l * 0.45, wide * 0.7, wide * 0.5, 0.13], [-l, 0.01, 0.005, 0.18]], INK, INK, c.main)
			k.look(0.4).box(Vector3(-0.02, 0.19, 0.05), Vector3(0.52, 0.03, 1.6), INK.lightened(0.12))
			k.look(0.95).box(Vector3(-0.02, 0.18, 0.05), Vector3(0.55, 0.025, 1.63), GOLD)
			k.look(0, 0.9)
			for i in 7:
				k.box(Vector3(-0.06, 0.207, -0.6 + 0.2 * i), Vector3(0.02, 0.004, 0.11), Color.WHITE)
			_bridge(k, c, Vector3(0.19, 0.2, 0.1), 1.2)
			for i in 4:
				# Jets waiting on deck.
				var jet := Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.18, 0.225, -0.35 + 0.24 * i))
				k.look(0.5).box(Vector3.ZERO, Vector3(0.025, 0.025, 0.14), c.main, jet)
				k.box(Vector3(0, 0, 0.02), Vector3(0.13, 0.008, 0.045), c.main, jet)
		[2, 3]:
			l = 0.62
			wide = 0.17
			k.look(0.7)
			_slices(k, [[l, wide * 0.5, wide, 0.1], [0.1, wide * 0.45, wide, 0.15], [-l * 0.4, wide * 0.3, wide * 0.7, 0.13], [-l, 0.005, 0.005, 0.07]], Color("2e3d52"), Color("39495f"), c.main)
			k.look(0.7).prism(Vector3(0, 0.12, 0.16), 0.14, 0.05, 0.2, 4, Color("26344a"), Transform3D(Basis(Vector3.UP, 0.78), Vector3(0.0, 0, 0.0)))
			k.look(0, 1).box(Vector3(0, 0.2, 0.06), Vector3(0.09, 0.014, 0.02), c.light)
		[2, 4]:
			l = 0.62
			k.look(0.7)
			var tube := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.0, 0.48))
			k.prism(Vector3.ZERO, 0.13, 0.15, 0.9, 14, c.body, tube)
			k.ball(Vector3(0, 0, -0.42), 0.15, c.body)
			k.prism(Vector3(0, -0.22, 0), 0.03, 0.13, 0.22, 14, c.trim, tube)
			k.box(Vector3(0, 0.19, -0.02), Vector3(0.09, 0.16, 0.24), c.main)
			k.box(Vector3(0, 0.21, -0.02), Vector3(0.3, 0.02, 0.09), c.main)
			k.prism(Vector3(0, 0.26, -0.04), 0.012, 0.01, 0.16, 6, c.steel)
			k.look(0, 1).box(Vector3(0, 0.42, -0.055), Vector3(0.035, 0.025, 0.03), c.light)
			for side: int in [-1, 1]:
				for i in 4:
					k.ball(Vector3(0.139 * side, 0.06, -0.3 + 0.2 * i), 0.016, c.light)
			k.look(0.7).box(Vector3(0, 0.1, 0.6), Vector3(0.03, 0.24, 0.1), c.main)
		[2, 5]:
			# A ghost ship with glowing sails.
			l = 0.72
			wide = 0.19
			k.look(0.3, 0.35)
			_slices(k, [[l, wide * 0.95, wide * 0.7, 0.3], [l * 0.45, wide, wide * 0.8, 0.17], [-l * 0.35, wide, wide * 0.7, 0.15], [-l, 0.01, 0.005, 0.27]], Color("1f5a78"), Color("2f7f98"), Color("8affea"))
			for i in 3:
				var z := 0.4 - 0.36 * i
				var h: float = [0.62, 0.8, 0.6][i]
				k.look(0.2, 0.3).prism(Vector3(0, 0.14, z), 0.02, 0.012, h, 8, Color("8fd8e8"))
				for j in 2:
					var top: float = 0.14 + h * (0.95 - 0.42 * j)
					var low: float = top - h * 0.36
					var w := 0.2 + 0.05 * j
					k.look(0, 0.75)
					for s in 4:
						# Sails filled by a wind from elsewhere.
						var x0 := -w + w * 0.5 * s
						var x1 := x0 + w * 0.5
						var b0 := -0.09 * (1.0 - pow(x0 / w, 2))
						var b1 := -0.09 * (1.0 - pow(x1 / w, 2))
						for side: float in [0.0, 0.006]:
							k.quad(Vector3(x0, top, z + b0 * 0.4 + side), Vector3(x1, top, z + b1 * 0.4 + side), Vector3(x1, low, z + b1 + side), Vector3(x0, low, z + b0 + side),
								Color("7afff0") if s % 2 else Color("5ae0ff"), Vector3(0, (top + low) * 0.5, z + (0.3 if side == 0.0 else -0.3)))
			k.look(0.2, 0.3).bar(Vector3(0, 0.25, -l), Vector3(0, 0.4, -l - 0.24), 0.02, Color("8fd8e8"))
			k.look(0, 1)
			for side: int in [-1, 1]:
				for i in 5:
					k.box(Vector3(wide * 0.99 * side, 0.1, -0.24 + 0.15 * i), Vector3(0.015, 0.035, 0.035), Color("d8ffb0"))
		_:
			k.look(0.3)
			_slices(k, [[l, wide * 0.9, wide * 0.7, 0.09], [l * 0.3, wide, wide * 0.75, 0.08], [-l * 0.4, wide * 0.9, wide * 0.6, 0.1], [-l, 0.01, 0.005, 0.17]], c.wall, Color("a8845e"), c.stripe)
			_bridge(k, c, Vector3(0, 0.08, 0.14), 0.72)
	k.look()


static func _bridge(k: ModelKit, c: Dictionary, at: Vector3, s: float) -> void:
	k.look(0.3).box(at + Vector3(0, 0.05, 0) * s, Vector3(0.17, 0.1, 0.22) * s, c.wall)
	k.box(at + Vector3(0, 0.13, -0.02) * s, Vector3(0.13, 0.07, 0.13) * s, c.body)
	k.look(0.3, 0.9).box(at + Vector3(0, 0.14, -0.02) * s, Vector3(0.137, 0.025, 0.137) * s, c.light)
	k.look(0.5).box(at + Vector3(0, 0.17, -0.02) * s, Vector3(0.15, 0.012, 0.15) * s, c.main)
	k.prism(at + Vector3(0, 0.17, 0.03) * s, 0.01 * s, 0.006 * s, 0.17 * s, 6, c.steel)
	k.box(at + Vector3(0, 0.29, 0.03) * s, Vector3(0.1, 0.01, 0.01) * s, c.steel)
	k.look(0, 1).ball(at + Vector3(0, 0.345, 0.03) * s, 0.012 * s, Color("ff4a3a"))
	k.look()


## Where the gun on deck stands.
static func gun_spot(tiers: Array) -> Vector3:
	var n: int = tiers.max()
	match [tiers.find(n) if n > 0 else -1, n]:
		[0, 3], [0, 4]: return Vector3(0, 0.13, -0.24)
		[0, 5]: return Vector3(0, 0.16, -0.26)
		[1, 3], [1, 4]: return Vector3(0, 0.125, -0.28)
		[1, 5]: return Vector3(0.0, 0.2, -0.62)
		[2, 3]: return Vector3(0, 0.12, -0.14)
		[2, 4]: return Vector3(0, 0.12, 0.26)
		[2, 5]: return Vector3(0, 0.19, -0.44)
	return Vector3(0, 0.1, -0.17)


static func _deck_gun(k: ModelKit, c: Dictionary, m: int, n: int) -> void:
	var xf := _aim(Vector3(0, 0.05, 0), 28)
	if m == 1 and n >= 3:
		# Missile box.
		k.look(0.7).prism(Vector3.ZERO, 0.08, 0.07, 0.06, 10, INK)
		xf = _aim(Vector3(0, 0.11, 0.03), 38)
		k.box(Vector3(0, 0.07, 0), Vector3(0.2, 0.24, 0.15), c.main if n < 5 else GOLD, xf)
		for i in 6:
			var at := Vector3(0.06 * (i % 3 - 1), 0.185, 0.035 * (1 if i < 3 else -1))
			k.look(0, 0.6).prism(at, 0.022, 0.0, 0.05, 8, c.light, xf)
	elif m == 2 and n == 5:
		k.look(0.4, 0.6).prism(Vector3.ZERO, 0.06, 0.05, 0.05, 10, Color("8fd8e8"))
		k.prism(Vector3.ZERO, 0.04, 0.03, 0.26, 10, Color("8affea"), xf)
	else:
		var size: float = 1.0 + (0.16 * n if m == 0 else 0.06 * n)
		k.look(0.5).prism(Vector3.ZERO, 0.085 * size, 0.065 * size, 0.08 * size, 10, c.main if n else c.wall2)
		var barrels: int = 1 if n < 2 or m != 0 else (2 if n < 5 else 3)
		for i in barrels:
			var x := (i - (barrels - 1) * 0.5) * 0.05 * size
			k.look(0.7).prism(Vector3(x, 0, 0), 0.02 * size, 0.016 * size, 0.26 * size, 8, INK, xf)
			if n >= 4 and m == 0:
				k.look(0, 1).ring(Vector3(x, 0.18 * size, 0), 0.02 * size, 0.012, 0.03, c.light, xf, 10)
	k.look()
