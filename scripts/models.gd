class_name Models
extends RefCounted
## People, trees and the store for everything that is made in code. Buildings are in building_models.gd.

static var _cache := {}


static func cached(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


enum Role { CIVILIAN, SCIENTIST, SOLDIER, WORKER }

const HAIR := [Color("3a2417"), Color("7b4a26"), Color("d8a94a"), Color("22201f"), Color("b5482a")]


## `step` is -1, 0 or 1: left leg first, standing, right leg first.
static func person(suit: Color, skin: Color, role: Role, hair: int, step: int) -> ArrayMesh:
	return cached("p%s%s%d%d%d" % [suit.to_html(), skin.to_html(), role, hair, step], func() -> ArrayMesh:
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
	return cached("handyman%s%d" % [skin.to_html(), step], func() -> ArrayMesh:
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
	return cached("tree%d" % reality, func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		_tree(k, p)
		return k.mesh())


static func _tree(k: ModelKit, p: Dictionary) -> void:
	var leaf: Color = p.leaf
	var trunk: Color = p.trunk
	match String(p.tree):
		"spike":
			k.look(0.2).prism(Vector3(0, -0.05, 0), 0.05, 0.0, 0.26, 5, leaf)
			k.prism(Vector3(0.05, -0.05, 0.02), 0.03, 0.0, 0.17, 5, trunk, Transform3D(Basis(Vector3.BACK, -0.3)))
		"jungle":
			k.prism(Vector3(0, -0.04, 0), 0.016, 0.01, 0.17, 5, trunk)
			for i in 5:
				var turn := Transform3D(Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.BACK, 0.35), Vector3(0, 0.13, 0))
				k.box(Vector3(0.05, 0, 0), Vector3(0.1, 0.008, 0.045), leaf.lightened(0.05 * (i % 3)), turn)
			k.ball(Vector3(0, 0.135, 0), 0.045, leaf.darkened(0.1), 0.7)
			k.ball(Vector3(0.05, 0.02, 0.03), 0.035, leaf.darkened(0.2), 0.7, 0.5)
		"cactus":
			k.prism(Vector3(0, -0.04, 0), 0.022, 0.02, 0.17, 8, leaf)
			k.ball(Vector3(0, 0.13, 0), 0.02, leaf)
			for side: int in [-1, 1]:
				k.box(Vector3(0.03 * side, 0.05 + 0.012 * side, 0), Vector3(0.045, 0.016, 0.016), leaf)
				k.prism(Vector3(0.05 * side, 0.045 + 0.012 * side, 0), 0.012, 0.01, 0.055, 6, leaf.lightened(0.06))
			k.look(0, 0.3).ball(Vector3(0, 0.152, 0), 0.01, Color("ff5a8a"))
		"palm":
			var lean := Transform3D(Basis(Vector3.BACK, 0.2), Vector3.ZERO)
			k.prism(Vector3(0, -0.04, 0), 0.014, 0.009, 0.2, 6, trunk, lean)
			for i in 7:
				var turn := lean * Transform3D(Basis(Vector3.UP, TAU * i / 7.0), Vector3(0, 0.16, 0))
				k.box(Vector3(0.035, 0.008, 0), Vector3(0.06, 0.006, 0.026), leaf, turn * Transform3D(Basis(Vector3.BACK, 0.25)))
				k.box(Vector3(0.082, 0.003, 0), Vector3(0.05, 0.006, 0.02), leaf.lightened(0.1), turn * Transform3D(Basis(Vector3.BACK, -0.35)))
			k.ball(lean * Vector3(0.012, 0.15, 0.01), 0.012, Color("7a4a24"))
		"mushroom":
			k.prism(Vector3(0, -0.04, 0), 0.02, 0.013, 0.13, 8, trunk)
			k.look(0.2).ball(Vector3(0, 0.075, 0), 0.07, leaf, 0.75, 0.5)
			k.look(0, 0.8)
			for i in 5:
				var a := TAU * i / 5.0
				k.ball(Vector3(cos(a) * 0.045, 0.108, sin(a) * 0.045), 0.011, Color("e8ffa0"))
			k.look().prism(Vector3(0.06, -0.04, 0.03), 0.01, 0.007, 0.075, 6, trunk)
			k.look(0.2).ball(Vector3(0.06, 0.03, 0.03), 0.032, leaf.lightened(0.2), 0.75, 0.5)
		"crystal":
			for i in 5:
				var tip := Basis(Vector3.UP, 1.26 * i) * Basis(Vector3.BACK, 0.0 if i == 0 else -0.5)
				var color := leaf.lerp(trunk, 0.22 * i)
				var h := 0.2 if i == 0 else 0.11 + 0.012 * i
				var xf := Transform3D(tip, Vector3.ZERO)
				k.look(1.0, 0.35).prism(Vector3(0, -0.04, 0), 0.02, 0.026, h * 0.65, 6, color, xf)
				k.prism(Vector3(0, -0.04 + h * 0.65, 0), 0.026, 0.0, h * 0.35, 6, color.lightened(0.25), xf)
		"lantern":
			var bend := Transform3D(Basis(Vector3.BACK, -0.5), Vector3(0, 0.1, 0))
			k.prism(Vector3(0, -0.04, 0), 0.012, 0.008, 0.145, 6, trunk)
			k.prism(Vector3.ZERO, 0.008, 0.005, 0.07, 6, trunk, bend)
			k.look(0, 1).ball(bend * Vector3(0, 0.075, 0), 0.028, leaf)
			k.look(0, 0.7).ball(Vector3(-0.03, 0.0, 0.03), 0.014, Color("ff5ad8"))
			k.ball(Vector3(0.02, -0.005, -0.04), 0.011, leaf)
		"mast":
			k.look(0.7).prism(Vector3(0, -0.04, 0), 0.02, 0.006, 0.26, 4, trunk)
			for i in 3:
				k.box(Vector3(0, 0.09 + 0.045 * i, 0), Vector3(0.075 - 0.018 * i, 0.006, 0.006), trunk.lightened(0.1))
			k.look(0, 1).ball(Vector3(0, 0.225, 0), 0.01, leaf)
			k.look(0.5).prism(Vector3(0.05, -0.04, 0.03), 0.022, 0.022, 0.07, 8, trunk.darkened(0.3))
		"blossom":
			k.prism(Vector3(0, -0.04, 0), 0.014, 0.009, 0.12, 6, trunk)
			for i in 6:
				var a := TAU * i / 5.0
				var at := Vector3(cos(a) * 0.042, 0.1 + 0.012 * (i % 2), sin(a) * 0.042) if i < 5 else Vector3(0, 0.135, 0)
				k.ball(at, 0.042, leaf.lightened(0.12 * (i % 3)), 0.85)
		"bent":
			# The wind always blows from the same side here.
			var lean := Transform3D(Basis(Vector3.BACK, -0.45), Vector3.ZERO)
			k.prism(Vector3(0, -0.04, 0), 0.014, 0.008, 0.14, 5, trunk, lean)
			for i in 3:
				k.ball(lean * Vector3(0.03 + 0.03 * i, 0.1 + 0.012 * i, 0), 0.036 - 0.006 * i, leaf.lightened(0.07 * i), 0.55)
		"rib":
			for i in 3:
				var z := (i - 1) * 0.045
				for side: int in [-1, 1]:
					var low := Transform3D(Basis(Vector3.BACK, -0.5 * side), Vector3(0.045 * side, -0.03, z))
					k.prism(Vector3.ZERO, 0.011, 0.009, 0.08, 6, leaf, low)
					var high := Transform3D(Basis(Vector3.BACK, 0.55 * side), low * Vector3(0, 0.075, 0))
					k.prism(Vector3.ZERO, 0.009, 0.0, 0.085 - 0.02 * absf(i - 1), 6, leaf.darkened(0.06), high)
			k.box(Vector3(0, -0.025, 0), Vector3(0.02, 0.02, 0.15), trunk)
		_:
			k.prism(Vector3(0, -0.04, 0), 0.012, 0.01, 0.08, 5, trunk)
			k.prism(Vector3(0, 0.03, 0), 0.066, 0.022, 0.075, 8, leaf.darkened(0.08))
			k.prism(Vector3(0, 0.075, 0), 0.054, 0.016, 0.07, 8, leaf)
			k.prism(Vector3(0, 0.118, 0), 0.04, 0.0, 0.085, 8, leaf.lightened(0.12))
	k.look()
