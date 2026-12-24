class_name PlantModels
extends RefCounted
## Everything that grows or lies around on a planet. Each reality has its own kinds.

## What else you find besides the main tree: a second kind, small plants, bright spots and stones.
const KINDS := {
	"pine": ["round", "grass", "flower"], "jungle": ["round", "fern", "flower"], "palm": ["bush", "grass", "flower"],
	"blossom": ["pine", "grass", "flower"], "bent": ["bush", "grass", "flower"], "spike": ["smoker", "shard", "ember"],
	"cactus": ["dry", "grass", "flower"], "mushroom": ["puff", "fern", "ember"], "crystal": ["crystal_low", "shard", "ember"],
	"lantern": ["puff", "fern", "ember"], "mast": ["pipe", "bolt", "ember"], "rib": ["dry", "bone", "ember"],
}


static func tree(reality: int) -> ArrayMesh:
	return Models.cached("tree%d" % reality, func() -> ArrayMesh:
		var k := ModelKit.new()
		_tree(k, Reality.ALL[reality])
		return k.mesh())


## The other plants: 0 = second tree, 1 = small and everywhere, 2 = bright, 3 = stones.
static func other(reality: int, which: int) -> ArrayMesh:
	return Models.cached("plant%d_%d" % [reality, which], func() -> ArrayMesh:
		var p: Dictionary = Reality.ALL[reality]
		var k := ModelKit.new()
		var kind := "stone" if which == 3 else String(KINDS[p.tree][which])
		if reality == 2 and which > 0 and which < 3:
			kind = ["", "shard", "tuft_white"][which]
		_other(k, kind, p)
		return k.mesh())


## A cone without a bottom, with a wavy edge. Cheap enough for a whole forest.
static func _skirt(k: ModelKit, y: float, radius: float, height: float, color: Color, turn := 0.0, sides := 9) -> void:
	var top := Vector3(0, y + height, 0)
	for i in sides:
		var a := TAU * i / sides + turn
		var b := TAU * (i + 1) / sides + turn
		var low := Vector3(cos(a), 0, sin(a)) * radius * (1.0 if i % 2 == 0 else 0.8) + Vector3(0, y - (0.012 if i % 2 == 0 else 0.0), 0)
		var next := Vector3(cos(b), 0, sin(b)) * radius * (0.8 if i % 2 == 0 else 1.0) + Vector3(0, y - (0.0 if i % 2 == 0 else 0.012), 0)
		var lift := Vector3.UP * radius / height
		k.tri(low, next, top, color, Vector3(0, y, 0), (Vector3(cos(a), 0, sin(a)) + lift).normalized(), (Vector3(cos(b), 0, sin(b)) + lift).normalized(), Vector3(cos((a + b) / 2), 0.6, sin((a + b) / 2)).normalized())


static func _pine(k: ModelKit, leaf: Color, trunk: Color) -> void:
	k.prism(Vector3(0, -0.04, 0), 0.013, 0.009, 0.09, 5, trunk)
	for i in 5:
		var t := i / 4.0
		_skirt(k, 0.034 + 0.034 * i, lerpf(0.066, 0.026, t), lerpf(0.066, 0.056, t), leaf.darkened(0.2).lerp(leaf.lightened(0.18), t), 0.5 * i, 10)


## A thin leaf that bends outward.
static func _blade(k: ModelKit, angle: float, reach: float, height: float, wide: float, color: Color) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-out.z, 0, out.x) * wide
	var root := out * 0.004
	var middle := out * reach * 0.4 + Vector3.UP * height * 0.7
	var tip := out * reach + Vector3.UP * height
	var n := (Vector3.UP * 1.4 + out).normalized()
	for way: float in [1.0, -1.0]:
		var inside := (root + tip) * 0.5 - (Vector3.UP * 0.1 - out * 0.1) * way
		k.tri(root - side, root + side, middle, color.darkened(0.18), inside, n, n, n)
		k.tri(middle - side * 0.8, middle + side * 0.8, tip, color, inside, n, n, n)


static func _other(k: ModelKit, kind: String, p: Dictionary) -> void:
	var leaf: Color = p.leaf
	var trunk: Color = p.trunk
	var wild: Color = p.wild
	match kind:
		"round":
			k.prism(Vector3(0, -0.04, 0), 0.011, 0.007, 0.115, 5, trunk)
			var green := leaf.lerp(p.low, 0.4)
			for i in 5:
				var a := TAU * i / 4.0
				var at := Vector3(cos(a) * 0.03, 0.098 + 0.01 * (i % 2), sin(a) * 0.03) if i < 4 else Vector3(0, 0.13, 0)
				k.ball(at, 0.037 if i < 4 else 0.034, green.lightened(0.05 * i), 0.9, 1.0, 4, 7)
		"pine":
			_pine(k, Color("4f8a5a"), trunk)
		"bush":
			for i in 4:
				var a := 1.9 * i
				k.ball(Vector3(cos(a) * 0.03, 0.012 + 0.008 * (i % 2), sin(a) * 0.03), 0.032 - 0.003 * i, leaf.lightened(0.06 * i), 0.8, 0.6, 3, 7)
		"dry":
			for i in 6:
				var a := TAU * i / 6.0
				k.bar(Vector3.ZERO, Vector3(cos(a) * 0.035, 0.05 + 0.012 * (i % 3), sin(a) * 0.035), 0.004, Color("8a6b45").lightened(0.05 * (i % 3)))
				k.bar(Vector3(cos(a) * 0.02, 0.03, sin(a) * 0.02), Vector3(cos(a + 0.6) * 0.045, 0.045, sin(a + 0.6) * 0.045), 0.003, Color("a5855a"))
		"smoker":
			# A small vent with glowing lava inside.
			k.prism(Vector3(0, -0.03, 0), 0.055, 0.022, 0.085, 8, Color(p.rock).darkened(0.35))
			k.look(0, 1.0).prism(Vector3(0, 0.05, 0), 0.017, 0.017, 0.007, 7, Color("ff8a2a"))
			k.look().prism(Vector3(0.05, -0.03, 0.02), 0.028, 0.012, 0.055, 6, Color(p.rock).darkened(0.25))
		"puff":
			for i in 3:
				var a := 2.1 * i
				var at := Vector3(cos(a) * 0.026, 0, sin(a) * 0.026)
				k.look().prism(at + Vector3(0, -0.03, 0), 0.006, 0.005, 0.055 + 0.018 * i, 5, trunk)
				k.look(0, 0.25).ball(at + Vector3(0, 0.03 + 0.018 * i, 0), 0.021 - 0.003 * i, leaf.lightened(0.12 * i), 0.8, 1.0, 4, 7)
		"crystal_low":
			for i in 6:
				var tip := Basis(Vector3.UP, 1.05 * i) * Basis(Vector3.BACK, -0.75)
				k.look(1.0, 0.25).prism(Vector3(0, -0.02, 0), 0.013, 0.0, 0.08 + 0.01 * (i % 3), 5, trunk.lerp(leaf, 0.18 * i), Transform3D(tip, Vector3.ZERO))
		"pipe":
			k.look(0.6).prism(Vector3(0, -0.04, 0), 0.026, 0.026, 0.1, 8, trunk)
			k.prism(Vector3(0, 0.055, 0), 0.031, 0.031, 0.012, 8, Color(p.rock).lightened(0.2))
			k.look(0.4).prism(Vector3(0.055, -0.04, 0.01), 0.016, 0.016, 0.08, 7, Color(p.roof))
			k.bar(Vector3(0, 0.03, 0), Vector3(0.055, 0.03, 0.01), 0.012, trunk.darkened(0.2))
		"grass":
			var green := Color(p.low).lerp(leaf, 0.45).lightened(0.12)
			for i in 7:
				_blade(k, TAU * i / 7.0 + 0.3 * (i % 2), 0.014 + 0.004 * (i % 3), 0.024 + 0.006 * (i % 3), 0.0026, green.lightened(0.05 * (i % 3)))
		"fern":
			for i in 7:
				_blade(k, TAU * i / 7.0, 0.036, 0.02 + 0.008 * (i % 2), 0.0055, wild.lerp(leaf, 0.5).lightened(0.05 + 0.05 * (i % 3)))
		"tuft_white":
			k.ball(Vector3(0, -0.004, 0), 0.03, p.snow, 0.5, 0.5, 3, 8)
			k.ball(Vector3(0.022, -0.004, 0.012), 0.02, p.snow, 0.55, 0.5, 3, 7)
		"flower":
			var kinds: Array = [Color(p.suits[2]), Color(p.accent), Color(p.suits[0])]
			for i in 5:
				var a := 2.4 * i
				var at := Vector3(cos(a), 0, sin(a)) * (0.008 + 0.0045 * i)
				var h := 0.02 + 0.004 * (i % 3)
				_blade(k, a, 0.02, 0.014, 0.0028, leaf.lightened(0.1))
				k.bar(at, at + Vector3.UP * h, 0.0018, leaf)
				var petals: Color = kinds[i % 3].lightened(0.25)
				for j in 5:
					var b := TAU * j / 5.0
					var tip := at + Vector3(cos(b) * 0.0085, h + 0.003, sin(b) * 0.0085)
					var off := Vector3(-sin(b), 0, cos(b)) * 0.0042
					k.tri(at + Vector3.UP * h, tip - off, tip + off, petals, at, Vector3.UP, Vector3.UP, Vector3.UP)
				k.look(0, 0.2).bead(at + Vector3.UP * (h + 0.002), 0.0032, Color("ffd34a"))
				k.look()
		"ember":
			var glow: Color = p.vein if p.veins > 0.0 else p.stripe
			for i in 4:
				var a := 1.7 * i
				k.look(0, 0.9).ball(Vector3(cos(a) * 0.017, 0.006 + 0.004 * (i % 2), sin(a) * 0.017), 0.006 - 0.0008 * i, glow, 1.0, 1.0, 3, 6)
			k.look()
		"shard":
			var color: Color = Color("bfe6f2") if p.tree == "pine" else (Color(p.rock).darkened(0.3) if p.tree == "spike" else leaf.lerp(p.rock, 0.35))
			for i in 3:
				k.look(0.8, 0.12 if p.tree != "spike" else 0.0).prism(Vector3(0, -0.01, 0), 0.007, 0.0, 0.042 - 0.008 * i, 4, color.lightened(0.08 * i),
					Transform3D(Basis(Vector3.UP, 2.2 * i) * Basis(Vector3.BACK, -0.22 - 0.35 * i), Vector3(0.01 * i, 0, 0)))
			k.look()
		"bolt":
			k.look(0.7).prism(Vector3(0, -0.004, 0), 0.011, 0.011, 0.01, 6, trunk.lightened(0.15))
			k.prism(Vector3(0, 0.005, 0), 0.0055, 0.0055, 0.008, 6, trunk.darkened(0.2))
			k.box(Vector3(0.022, 0.001, 0.01), Vector3(0.018, 0.005, 0.012), Color(p.roof))
			k.look()
		"bone":
			k.tube([Vector3(-0.018, 0.004, 0), Vector3(0, 0.006, 0.002), Vector3(0.018, 0.004, 0.003)], [0.0035, 0.0026, 0.0035], [Color(leaf)], 5)
			for side: int in [-1, 1]:
				k.bead(Vector3(0.02 * side, 0.005, 0.003), 0.005, leaf)
				k.bead(Vector3(0.02 * side, 0.005, -0.004), 0.005, leaf)
		_:
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var grey: Color = Color(p.rock).lightened(0.12)
			_boulder(k, Vector3(0, 0.006, 0), 0.022, grey, rng)
			_boulder(k, Vector3(0.028, 0.002, 0.01), 0.012, grey.darkened(0.12), rng)
			_boulder(k, Vector3(-0.012, 0.0, 0.026), 0.008, grey.lightened(0.1), rng)
	k.look()


static func _boulder(k: ModelKit, at: Vector3, radius: float, color: Color, rng: RandomNumberGenerator) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in 4:
		var row := PackedVector3Array()
		var lat := PI * 0.72 * i / 3.0
		for j in 6:
			var lon := TAU * j / 6.0 + 0.4 * i
			row.append(at + Vector3(sin(lat) * cos(lon), cos(lat) * 0.75, sin(lat) * sin(lon)) * radius * (1.0 if i == 0 else rng.randf_range(0.78, 1.18)))
		rows.append(row)
	for i in 3:
		for j in 6:
			k.quad(rows[i][j], rows[i][(j + 1) % 6], rows[i + 1][(j + 1) % 6], rows[i + 1][j], color.darkened(rng.randf() * 0.18), at)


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
			_pine(k, leaf, trunk)
	k.look()
