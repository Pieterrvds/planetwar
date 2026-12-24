class_name Models
extends RefCounted
## People, trees and the store for everything that is made in code. Buildings are in building_models.gd.

static var _cache := {}


static func cached(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


enum Role { CIVILIAN, SCIENTIST, SOLDIER, WORKER }

## Left leg first, passing, right leg first, passing back, standing, and busy with your hands.
enum Pose { LEFT, PASS_LEFT, RIGHT, PASS_RIGHT, STAND, WORK }

const HAIR := [Color("553522"), Color("7b4a26"), Color("d8a94a"), Color("3b3532"), Color("b5482a"), Color("9a9691")]
const LEATHER := Color("7a5334")
const STEEL := Color("aab4bc")


static func person(suit: Color, skin: Color, role: Role, look: int, pose: Pose) -> ArrayMesh:
	return cached("p%s%s%d%d%d" % [suit.to_html(), skin.to_html(), role, look, pose], func() -> ArrayMesh:
		var k := ModelKit.new()
		var hair: Color = HAIR[look % HAIR.size()]
		match role:
			Role.SCIENTIST:
				var coat := Color("f4f7fa")
				var hands := _figure(k, {"top": coat, "sleeve": coat, "legs": Color("6b87a0"), "shoes": Color("5a4636"), "skin": skin}, pose)
				# A long open coat over a blue shirt, glasses, a pen and a clipboard.
				k.tube([Vector3(0, 0.066, 0.003), Vector3(0, 0.092, 0.002), Vector3(0, 0.122, 0)], [0.046, 0.042, 0.0335], [coat.darkened(0.07), coat, coat], 9, 0.86)
				k.tube([Vector3(0, 0.05, -0.0375), Vector3(0, 0.115, -0.0305)], [0.0035, 0.002], [Color("8fa3b5")], 4)
				k.tube([Vector3(0, 0.125, -0.0215), Vector3(0, 0.166, -0.019)], [0.008, 0.013], [Color("2f7fc4")], 6, 0.45)
				k.tube([Vector3(0, 0.13, -0.026), Vector3(0, 0.164, -0.0235)], [0.0045, 0.003], [Color("c23b3b")], 5, 0.5)
				k.bead(Vector3(0.02, 0.152, -0.025), 0.0035, Color("2a56c8"), 1.8)
				_glasses(k)
				k.look(0.1).box(hands[1] + Vector3(-0.004, 0.012, -0.014), Vector3(0.03, 0.038, 0.004), Color("a9743f"))
				k.look().box(hands[1] + Vector3(-0.004, 0.011, -0.0165), Vector3(0.025, 0.031, 0.002), Color.WHITE)
				_hair(k, hair, look % 4)
			Role.SOLDIER:
				var green := Color("8fb266").lerp(suit, 0.15)
				var hands := _figure(k, {"top": green, "sleeve": green, "legs": green.darkened(0.12), "shoes": Color("5a4634"), "skin": skin, "gloves": Color("6a6f52")}, pose)
				# Vest with pouches, a backpack with a bedroll, a helmet with a strap and a rifle.
				var vest := green.darkened(0.28)
				k.tube([Vector3(0, 0.122, 0), Vector3(0, 0.143, 0), Vector3(0, 0.16, 0)], [0.036, 0.039, 0.034], [vest], 9, 0.8)
				for i in 3:
					k.tube([Vector3(0.019 * (i - 1), 0.123, -0.031), Vector3(0.019 * (i - 1), 0.133, -0.032)], [0.0075, 0.0075], [vest.lightened(0.13)], 6, 0.7)
				k.tube([Vector3(0, 0.12, 0.04), Vector3(0, 0.152, 0.039)], [0.021, 0.019], [green.darkened(0.28)], 7, 0.8)
				k.tube([Vector3(-0.026, 0.172, 0.036), Vector3(0.026, 0.172, 0.036)], [0.0095, 0.0095], [Color("a5905f")], 7)
				k.look(0.15).ball(Vector3(0, 0.209, 0.002), 0.0355, green.darkened(0.12), 0.92, 0.52, 4, 10)
				k.tube([Vector3(0, 0.208, 0.001), Vector3(0, 0.2085, 0.001)], [0.0375, 0.0365], [green.darkened(0.22)], 10, 1.0)
				k.look().tube([Vector3(-0.0265, 0.2, -0.004), Vector3(-0.016, 0.177, -0.014), Vector3(0, 0.1715, -0.018), Vector3(0.016, 0.177, -0.014), Vector3(0.0265, 0.2, -0.004)], [0.0025], [LEATHER], 4)
				_rifle(k, hands[1], pose == Pose.WORK)
			Role.WORKER:
				var hands := _figure(k, {"top": suit, "sleeve": suit.darkened(0.12), "legs": Color("5577a3"), "shoes": Color("6b4a2a"), "skin": skin, "gloves": Color("d9b36a")}, pose)
				# Safety vest with bright bands, tool belt, hard hat and a wrench.
				k.tube([Vector3(0, 0.12, 0), Vector3(0, 0.143, 0), Vector3(0, 0.163, 0)], [0.0355, 0.0385, 0.034], [Color("ff8a1f")], 9, 0.8)
				k.look(0, 0.25)
				k.tube([Vector3(0, 0.128, 0), Vector3(0, 0.133, 0)], [0.0365, 0.0378], [Color("f3f58a")], 9, 0.82)
				for side: int in [-1, 1]:
					k.tube([Vector3(0.018 * side, 0.133, -0.0305), Vector3(0.019 * side, 0.165, -0.026)], [0.0036, 0.0036], [Color("f3f58a")], 5)
				k.look()
				_belt(k)
				_hard_hat(k, Color("ffcf2e"))
				_wrench(k, hands[1])
				if look % 3 == 0:
					_beard(k, hair)
			_:
				_civilian(k, suit, skin, hair, look, pose)
		return k.mesh())


static func handyman(skin: Color, pose: Pose) -> ArrayMesh:
	return cached("handyman%s%d" % [skin.to_html(), pose], func() -> ArrayMesh:
		var k := ModelKit.new()
		var blue := Color("2f6fb5")
		var hands := _figure(k, {"top": Color("ff7d1f"), "sleeve": Color("ff7d1f"), "short": true, "legs": blue, "shoes": Color("5a3d25"), "skin": skin, "gloves": Color("f0d089")}, pose)
		# Overalls with a bib, straps and brass buttons.
		k.tube([Vector3(0, 0.098, 0), Vector3(0, 0.122, 0)], [0.0365, 0.036], [blue], 9, 0.8)
		k.tube([Vector3(0, 0.125, -0.024), Vector3(0, 0.147, -0.0245)], [0.02, 0.018], [blue, blue.lightened(0.06)], 8, 0.42)
		k.tube([Vector3(0, 0.133, -0.0325), Vector3(0, 0.139, -0.0325)], [0.009, 0.009], [blue.darkened(0.18)], 6, 0.3)
		for side: int in [-1, 1]:
			k.tube([Vector3(0.016 * side, 0.15, -0.0295), Vector3(0.019 * side, 0.17, -0.016), Vector3(0.018 * side, 0.171, 0.01), Vector3(0.012 * side, 0.13, 0.0305)], [0.0046], [blue.darkened(0.12)], 5)
			k.look(0.8).bead(Vector3(0.016 * side, 0.151, -0.0345), 0.0036, Color("ffd76a"))
			k.look()
			# The moustache.
			k.tube([Vector3(0.001 * side, 0.1905, -0.029), Vector3(0.008 * side, 0.189, -0.028), Vector3(0.014 * side, 0.1865, -0.024)], [0.0038, 0.0036, 0.0016], [Color("5b3820")], 5)
		_belt(k)
		_hard_hat(k, Color("ffd02b"))
		if pose == Pose.WORK:
			_wrench(k, hands[1])
		else:
			var box: Vector3 = hands[1] + Vector3(0.004, -0.024, 0)
			k.look(0.4).tube([box + Vector3(0, 0, -0.024), box + Vector3(0, 0, 0.024)], [0.0155, 0.0155], [Color("dc3b2c")], 8)
			k.box(box + Vector3(0, 0.002, 0), Vector3(0.0325, 0.004, 0.056), Color("8f1f16"))
			k.tube([box + Vector3(0, 0.013, -0.014), box + Vector3(0, 0.024, -0.008), box + Vector3(0, 0.024, 0.008), box + Vector3(0, 0.013, 0.014)], [0.0022], [Color("3a3f45")], 5)
			k.look()
		return k.mesh())


## Everybody dresses in their own way: a jacket, a dress, a hoodie or a shirt with a backpack.
static func _civilian(k: ModelKit, suit: Color, skin: Color, hair: Color, look: int, pose: Pose) -> void:
	var trousers := suit.darkened(0.25).lerp(Color("5f86b0"), 0.65)
	var light := suit.lightened(0.45)
	match look % 4:
		0:
			_figure(k, {"top": suit, "sleeve": suit, "legs": trousers, "shoes": Color("3b2c24"), "skin": skin}, pose)
			# Open jacket with a collar.
			k.tube([Vector3(0, 0.112, -0.0225), Vector3(0, 0.166, -0.019)], [0.009, 0.013], [light], 6, 0.45)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.005 * side, 0.15, -0.031), Vector3(0.014 * side, 0.171, -0.02), Vector3(0.013 * side, 0.175, 0.008)], [0.004], [suit.darkened(0.2)], 5)
		1:
			_figure(k, {"top": suit, "sleeve": suit, "short": true, "legs": skin, "shoes": suit.darkened(0.5), "skin": skin}, pose)
			# A dress that flares out.
			k.tube([Vector3(0, 0.063, 0), Vector3(0, 0.09, 0), Vector3(0, 0.12, 0)], [0.048, 0.041, 0.032], [suit.darkened(0.1), suit, suit], 10, 0.85)
			k.tube([Vector3(0, 0.12, 0), Vector3(0, 0.124, 0)], [0.0335, 0.0335], [light], 9, 0.8)
			k.look(0.6).bead(Vector3(0, 0.167, -0.0215), 0.0032, Color("ffd76a"))
			k.look()
		2:
			_figure(k, {"top": suit, "sleeve": suit, "legs": Color("727a88"), "shoes": Color("f0ece2"), "skin": skin}, pose)
			# Hoodie: the hood on the back, a pocket and two cords.
			k.tube([Vector3(-0.017, 0.171, 0.012), Vector3(0, 0.165, 0.027), Vector3(0.017, 0.171, 0.012)], [0.01, 0.014, 0.01], [suit.darkened(0.14)], 7)
			k.tube([Vector3(-0.012, 0.117, -0.0245), Vector3(0.012, 0.117, -0.0245)], [0.0085, 0.0085], [suit.darkened(0.12)], 6)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.007 * side, 0.167, -0.023), Vector3(0.008 * side, 0.149, -0.031)], [0.0016, 0.0016], [Color.WHITE], 4)
		_:
			_figure(k, {"top": light, "sleeve": light, "short": true, "legs": trousers, "shoes": Color("7a4a2a"), "skin": skin}, pose)
			# Backpack with straps.
			k.tube([Vector3(0, 0.12, 0.037), Vector3(0, 0.15, 0.036)], [0.021, 0.018], [suit], 8, 0.75)
			k.tube([Vector3(0, 0.122, 0.052), Vector3(0, 0.13, 0.052)], [0.012, 0.012], [suit.darkened(0.2)], 6, 0.5)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.019 * side, 0.163, 0.022), Vector3(0.021 * side, 0.172, 0), Vector3(0.022 * side, 0.155, -0.0265), Vector3(0.028 * side, 0.128, -0.014)], [0.0038], [suit.darkened(0.25)], 5)
	_hair(k, hair, look % 5)
	if look % 4 != 1 and look % 7 == 0:
		_beard(k, hair)
	if look % 6 == 2:
		_glasses(k)


static func _hard_hat(k: ModelKit, color: Color) -> void:
	k.look(0.3).ball(Vector3(0, 0.21, 0), 0.034, color, 0.92, 0.5, 4, 10)
	k.tube([Vector3(0, 0.2095, -0.004), Vector3(0, 0.2105, -0.004)], [0.041, 0.0385], [color.darkened(0.08)], 12)
	k.tube([Vector3(0, 0.224, -0.031), Vector3(0, 0.2405, -0.012), Vector3(0, 0.2405, 0.012), Vector3(0, 0.224, 0.031)], [0.0042], [color.lightened(0.15)], 5)
	k.look()


## Five haircuts: short, long, in a bun, curly and combed to the side.
static func _hair(k: ModelKit, color: Color, style: int) -> void:
	k.ball(Vector3(0, 0.2075, 0.0045), 0.0332, color, 1.06, 0.5, 4, 10)
	k.tube([Vector3(0, 0.187, 0.0135), Vector3(0, 0.207, 0.0115)], [0.0195, 0.0225], [color], 8)
	match style:
		0:
			k.tube([Vector3(-0.02, 0.2145, -0.0195), Vector3(0.004, 0.2215, -0.0265), Vector3(0.021, 0.216, -0.0185)], [0.0065, 0.0085, 0.006], [color.lightened(0.06)], 6)
		1:
			k.tube([Vector3(0, 0.21, 0.018), Vector3(0, 0.182, 0.023), Vector3(0, 0.153, 0.027)], [0.024, 0.0245, 0.013], [color, color, color.lightened(0.08)], 8, 0.62)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.012 * side, 0.2255, -0.0195), Vector3(0.0275 * side, 0.209, -0.009), Vector3(0.0275 * side, 0.176, 0.002)], [0.006, 0.0075, 0.0045], [color], 6)
		2:
			k.bead(Vector3(0, 0.234, 0.022), 0.0145, color.lightened(0.05))
			k.tube([Vector3(-0.021, 0.217, -0.0165), Vector3(0, 0.226, -0.0225), Vector3(0.021, 0.217, -0.0165)], [0.0055], [color], 6)
		3:
			for i in 9:
				var a := TAU * i / 8.0
				var at := Vector3(sin(a) * 0.025, 0.223, cos(a) * 0.025 + 0.002) if i < 8 else Vector3(0, 0.236, 0.002)
				k.bead(at, 0.0125, color.lightened(0.05 * (i % 3)))
		_:
			k.tube([Vector3(0.018, 0.2295, -0.0165), Vector3(-0.006, 0.228, -0.0225), Vector3(-0.0265, 0.2085, -0.012)], [0.006, 0.0095, 0.005], [color.lightened(0.07)], 6)


static func _beard(k: ModelKit, color: Color) -> void:
	k.tube([Vector3(-0.0235, 0.194, -0.011), Vector3(-0.0135, 0.18, -0.0205), Vector3(0, 0.1765, -0.0235), Vector3(0.0135, 0.18, -0.0205), Vector3(0.0235, 0.194, -0.011)],
		[0.0045, 0.0068, 0.0078, 0.0068, 0.0045], [color], 6)


static func _glasses(k: ModelKit) -> void:
	k.look(0.5)
	for side: int in [-1, 1]:
		var front := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.0108 * side, 0.2045, -0.0305))
		k.ring(Vector3.ZERO, 0.0072, 0.0018, 0.002, Color("23262b"), front, 8)
		k.tube([Vector3(0.0185 * side, 0.206, -0.027), Vector3(0.0275 * side, 0.206, -0.004)], [0.0012], [Color("23262b")], 4)
	k.look()


static func _belt(k: ModelKit) -> void:
	k.tube([Vector3(0, 0.1045, 0), Vector3(0, 0.1095, 0)], [0.0365, 0.0365], [LEATHER], 9, 0.82)
	for side: int in [-1, 1]:
		k.tube([Vector3(0.03 * side, 0.092, -0.008), Vector3(0.03 * side, 0.103, -0.008)], [0.0085, 0.0085], [LEATHER.lightened(0.12)], 6, 0.8)
	k.look(0.8).bead(Vector3(0, 0.107, -0.0305), 0.0045, Color("ffd76a"), 0.8)
	k.look()


static func _wrench(k: ModelKit, hand: Vector3) -> void:
	k.look(0.8).tube([hand + Vector3(0, -0.01, 0.004), hand + Vector3(0, 0.03, -0.012)], [0.0032, 0.0032], [STEEL], 6)
	k.ring(Vector3.ZERO, 0.0065, 0.0045, 0.0045, STEEL.lightened(0.1), Transform3D(Basis(Vector3.BACK, PI / 2), hand + Vector3(0, 0.036, -0.0145)), 8)
	k.look()


static func _rifle(k: ModelKit, hand: Vector3, aiming: bool) -> void:
	var way := Vector3(0, 0.05, -1).normalized() if aiming else Vector3(0, 0.72, -0.5).normalized()
	var dark := Color("2e3338")
	k.look(0.5).tube([hand - way * 0.03, hand + way * 0.03], [0.0062, 0.0055], [dark], 6)
	k.tube([hand + way * 0.03, hand + way * 0.078], [0.0026, 0.0026], [dark.lightened(0.15)], 6)
	k.tube([hand - way * 0.052, hand - way * 0.03], [0.0085, 0.006], [Color("7a5230")], 6, 0.8)
	k.look()


## A whole figure with bent knees and elbows. Returns where both hands are, left first.
## `wear` has the colours: top, sleeve, legs, shoes, skin and optionally gloves and short sleeves.
static func _figure(k: ModelKit, wear: Dictionary, pose: Pose) -> Array[Vector3]:
	k.look()
	var hands: Array[Vector3] = []
	var skin: Color = wear.skin
	var top: Color = wear.top
	var legs: Color = wear.legs
	for side: int in [-1, 1]:
		# How far this leg is in front, and how much the knee is bent. Arms go the other way.
		var swing := 0.0
		var bend := 0.05
		match pose:
			Pose.LEFT, Pose.RIGHT:
				var ahead := (side == -1) == (pose == Pose.LEFT)
				swing = 0.5 if ahead else -0.45
				bend = 0.12 if ahead else 0.4
			Pose.PASS_LEFT, Pose.PASS_RIGHT:
				# The leg that comes forward is lifted.
				var lifted := (side == 1) == (pose == Pose.PASS_LEFT)
				swing = 0.3 if lifted else -0.03
				bend = 0.95 if lifted else 0.04
		var hip := Vector3(0.0165 * side, 0.098, 0)
		var knee := hip + Vector3(0.001 * side, -cos(swing), -sin(swing)) * 0.044
		var ankle := knee + Vector3(0, -cos(swing - bend), -sin(swing - bend)) * 0.043
		k.tube([hip, knee, ankle], [0.0175, 0.0142, 0.0115], [legs, legs.darkened(0.05), legs.darkened(0.1)], 6)
		var tilt := Basis(Vector3.RIGHT, (swing - bend) * 0.7)
		k.tube([ankle + tilt * Vector3(0, -0.004, 0.0065), ankle + tilt * Vector3(0, -0.003, -0.008), ankle + tilt * Vector3(0, -0.0055, -0.021)], [0.0118, 0.0125, 0.0095], [wear.shoes], 6)

		var arm := -swing * 0.95
		var elbow_bend := 0.35 + 0.4 * absf(arm)
		if pose == Pose.WORK:
			arm = 1.15 if side == 1 else 0.6
			elbow_bend = 1.15 if side == 1 else 0.9
		var shoulder := Vector3(0.0375 * side, 0.1605, 0)
		var elbow := shoulder + Vector3(0.0085 * side, -cos(arm) * 0.034, -sin(arm) * 0.034)
		var hand := elbow + Vector3(-0.002 * side, -cos(arm + elbow_bend) * 0.034, -sin(arm + elbow_bend) * 0.034)
		var sleeve: Color = wear.sleeve
		if wear.get("short", false):
			k.tube([shoulder, shoulder.lerp(elbow, 0.62)], [0.0138, 0.0128], [sleeve], 7)
			k.tube([shoulder.lerp(elbow, 0.5), elbow, hand], [0.0092, 0.0092, 0.0075], [skin], 6)
		else:
			k.tube([shoulder, elbow, elbow.lerp(hand, 0.85)], [0.0138, 0.0115, 0.0098], [sleeve, sleeve, sleeve.darkened(0.08)], 7)
		var glove: Color = wear.get("gloves", skin)
		k.bead(hand, 0.0102, glove)
		k.bead(hand + Vector3(-0.0075 * side, 0.003, -0.005), 0.0045, glove)
		hands.append(hand)
	# Hips, waist, chest and shoulders in one smooth shape.
	k.tube([Vector3(0, 0.094, 0), Vector3(0, 0.106, 0), Vector3(0, 0.108, 0), Vector3(0, 0.124, 0), Vector3(0, 0.148, 0), Vector3(0, 0.164, 0)],
		[0.031, 0.033, 0.033, 0.0315, 0.0365, 0.028], [legs, legs, top, top, top, top.lightened(0.05)], 10, 0.74)
	k.tube([Vector3(0, 0.168, 0.001), Vector3(0, 0.181, 0)], [0.0125, 0.0115], [skin.darkened(0.08)], 7)
	# The head, with a chin, cheeks, a nose and ears.
	k.ball(Vector3(0, 0.205, 0), 0.0295, skin, 1.08, 1.0, 6, 9)
	k.ball(Vector3(0, 0.1885, -0.0065), 0.0205, skin, 0.85, 1.0, 4, 8)
	k.bead(Vector3(0, 0.1975, -0.0305), 0.0052, skin.lerp(Color("d9705a"), 0.18), 1.15)
	for side: int in [-1, 1]:
		k.bead(Vector3(0.0292 * side, 0.2015, 0.001), 0.0068, skin.darkened(0.06), 1.25)
		k.bead(Vector3(0.0105 * side, 0.2055, -0.0262), 0.0052, Color("fbfaf6"), 1.1)
		k.bead(Vector3(0.0103 * side, 0.2055, -0.0297), 0.0029, Color("2a1d16"), 1.15)
		k.tube([Vector3(0.0055 * side, 0.2135, -0.0287), Vector3(0.0155 * side, 0.2137, -0.0258)], [0.0014, 0.0011], [Color("4a3020")], 4)
	k.tube([Vector3(-0.0062, 0.1868, -0.0262), Vector3(0, 0.1852, -0.0275), Vector3(0.0062, 0.1868, -0.0262)], [0.0012, 0.0017, 0.0012], [Color("a8453f")], 4)
	return hands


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
