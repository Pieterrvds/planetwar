class_name Models
extends RefCounted
## People and the store for everything that is made in code.
## Buildings are in building_models.gd, weapons in weapon_models.gd and plants in plant_models.gd.

static var _cache := {}


static func cached(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


enum Role { CIVILIAN, SCIENTIST, SOLDIER, WORKER, TROOPER }

const HAIR := [Color("4a2e1e"), Color("7b4a26"), Color("d8a94a"), Color("2c2726"), Color("a8431f"), Color("a39f9a"), Color("5c3a24")]
const EYES := [Color("5a3a20"), Color("3f7fb8"), Color("4f8a4a"), Color("3a2618"), Color("6a8a94")]
const LEATHER := Color("7a5334")
const STEEL := Color("aab4bc")


## People are built standing straight. The shader makes them walk, work and wave.
## `fine` is for close by, the others have a quarter of the triangles.
static func person(suit: Color, skin: Color, role: Role, look: int, fine := true) -> ArrayMesh:
	return cached("p%s%s%d_%d%s" % [suit.to_html(), skin.to_html(), role, look, fine], func() -> ArrayMesh:
		var k := ModelKit.new()
		k.coarse = not fine
		var hair: Color = HAIR[look % HAIR.size()]
		match role:
			Role.SCIENTIST:
				_scientist(k, skin, hair, look)
			Role.SOLDIER:
				_soldier(k, Color("8fb266").lerp(suit, 0.15), skin, look)
			Role.TROOPER:
				# In the colours of their planet, so you see at once who is who.
				_soldier(k, suit.lerp(Color("59636b"), 0.25), skin, look)
			Role.WORKER:
				_worker(k, suit, skin, hair, look)
			_:
				_civilian(k, suit, skin, hair, look)
		return k.mesh())


static func _scientist(k: ModelKit, skin: Color, hair: Color, look: int) -> void:
	var coat := Color("f4f7fa")
	var shade := coat.darkened(0.1)
	_figure(k, {"top": coat, "sleeve": coat, "legs": Color("5f7d9a"), "shoes": Color("4a382c"), "skin": skin, "eyes": look,
		"lips": look % 2 == 1, "left": Vector3(-0.012, 0.128, -0.045)})
	# A long open coat with lapels, buttons and pockets over a blue shirt and a tie.
	k.on(ModelKit.Part.CLOTH).tube([Vector3(0, 0.06, 0.003), Vector3(0, 0.08, 0.0025), Vector3(0, 0.1, 0.001), Vector3(0, 0.124, 0)], [0.0475, 0.0445, 0.0395, 0.034], [shade, coat, coat, coat], 14, 0.84)
	k.tube([Vector3(0, 0.058, -0.0385), Vector3(0, 0.09, -0.0365), Vector3(0, 0.12, -0.0295)], [0.0032, 0.003, 0.002], [Color("6d86a0")], 5)
	for side: int in [-1, 1]:
		k.box(Vector3(0.023 * side, 0.094, -0.0315), Vector3(0.016, 0.0016, 0.005), Color("b9c5cf"))
		k.box(Vector3(0.023 * side, 0.0865, -0.0335), Vector3(0.0145, 0.013, 0.003), Color("e6ecf1"))
	k.on(ModelKit.Part.BODY).tube([Vector3(0, 0.125, -0.0225), Vector3(0, 0.167, -0.0195)], [0.0085, 0.013], [Color("3a86c8")], 8, 0.45)
	k.tube([Vector3(0, 0.128, -0.0275), Vector3(0, 0.136, -0.028), Vector3(0, 0.163, -0.0245), Vector3(0, 0.167, -0.0235)], [0.002, 0.0052, 0.003, 0.0042], [Color("c23b3b")], 6, 0.5)
	for side: int in [-1, 1]:
		k.tube([Vector3(0.004 * side, 0.13, -0.0305), Vector3(0.0135 * side, 0.153, -0.0285), Vector3(0.0145 * side, 0.172, -0.0165), Vector3(0.0125 * side, 0.176, 0.008)], [0.0025, 0.0055, 0.0045, 0.0035], [shade], 6, 0.6)
		k.bead(Vector3(0.0055 * side, 0.118, -0.031), 0.0017, Color("9aa7b2"))
	k.tube([Vector3(0.0215, 0.149, -0.0275), Vector3(0.0215, 0.159, -0.0265)], [0.0014], [Color("2a56c8")], 5)
	k.tube([Vector3(0.0245, 0.149, -0.0265), Vector3(0.0245, 0.157, -0.0258)], [0.0013], [Color("c83a3a")], 5)
	# Clipboard on the arm.
	var board := Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.25), Vector3(-0.008, 0.139, -0.052))
	k.look(0.1).box(Vector3.ZERO, Vector3(0.032, 0.041, 0.0025), Color("a9743f"), board)
	k.look().box(Vector3(0, -0.002, 0.0018), Vector3(0.027, 0.034, 0.001), Color.WHITE, board)
	k.look(0.8).box(Vector3(0, 0.0185, 0.002), Vector3(0.012, 0.005, 0.003), STEEL, board)
	k.look()
	for i in 4:
		k.box(Vector3(-0.002, 0.009 - 0.0065 * i, 0.0026), Vector3(0.018 - 0.003 * (i % 2), 0.0012, 0.0005), Color("6a86a8"), board)
	k.on(ModelKit.Part.HEAD)
	_glasses(k)
	_hair(k, hair, [1, 0, 5, 2, 4][look % 5])


static func _soldier(k: ModelKit, suit: Color, skin: Color, look: int) -> void:
	var green := suit
	var dark := green.darkened(0.28)
	_figure(k, {"top": green, "sleeve": green, "legs": green.darkened(0.1), "shoes": Color("4d3a2a"), "boots": true, "skin": skin, "gloves": Color("6a6f52"), "eyes": look,
		"left": Vector3(-0.021, 0.14, -0.046), "right": Vector3(0.022, 0.117, -0.042)})
	# Spots of camouflage.
	for i in 10:
		var a := 2.4 * i
		k.on(ModelKit.Part.LEFT_LEG if i % 2 == 0 else ModelKit.Part.RIGHT_LEG)
		k.bead(Vector3((-0.017 if i % 2 == 0 else 0.017) + cos(a) * 0.0115, 0.04 + 0.0055 * i, sin(a) * 0.0115), 0.0048, dark if i % 3 else Color("a5a06a"), 1.5)
	# Vest with pouches and a radio, knee pads, a backpack with a bedroll.
	for side: int in [-1, 1]:
		k.on(ModelKit.Part.LEFT_LEG if side < 0 else ModelKit.Part.RIGHT_LEG)
		k.tube([Vector3(0.0175 * side, 0.049, -0.0125), Vector3(0.0175 * side, 0.061, -0.0128)], [0.0085, 0.0085], [Color("55603f")], 7, 0.5)
	k.on(ModelKit.Part.BODY).tube([Vector3(0, 0.118, 0), Vector3(0, 0.143, 0), Vector3(0, 0.161, 0)], [0.036, 0.0395, 0.034], [dark], 12, 0.8)
	for i in 4:
		var x := 0.0145 * (i - 1.5)
		k.tube([Vector3(x, 0.1205, -0.0312), Vector3(x, 0.1325, -0.0322)], [0.0065, 0.0065], [dark.lightened(0.14)], 6, 0.7)
		k.box(Vector3(x, 0.1325, -0.0355), Vector3(0.0095, 0.004, 0.002), dark.darkened(0.2))
	k.tube([Vector3(0.026, 0.152, -0.022), Vector3(0.026, 0.164, -0.021)], [0.005, 0.005], [Color("30353a")], 6)
	k.tube([Vector3(0.028, 0.163, -0.021), Vector3(0.03, 0.195, -0.018)], [0.0011], [Color("30353a")], 4)
	k.tube([Vector3(0, 0.1045, 0), Vector3(0, 0.1095, 0)], [0.0365, 0.0365], [Color("55603f")], 12, 0.82)
	k.tube([Vector3(0, 0.112, 0.041), Vector3(0, 0.135, 0.043), Vector3(0, 0.156, 0.04)], [0.022, 0.0235, 0.019], [green.darkened(0.3)], 9, 0.8)
	k.tube([Vector3(0, 0.117, 0.058), Vector3(0, 0.131, 0.0585)], [0.0125, 0.0125], [green.darkened(0.4)], 7, 0.5)
	k.tube([Vector3(-0.027, 0.172, 0.036), Vector3(0.027, 0.172, 0.036)], [0.0098, 0.0098], [Color("a5905f")], 8)
	for x: float in [-0.013, 0.013]:
		k.tube([Vector3(x, 0.1615, 0.036), Vector3(x, 0.172, 0.0255), Vector3(x, 0.182, 0.036)], [0.0018], [Color("5a4a30")], 4)
	_rifle(k)
	# Helmet with a net, a band, goggles and a chin strap.
	k.on(ModelKit.Part.HEAD).look(0.12).ball(Vector3(0, 0.2085, 0.0025), 0.0362, green.darkened(0.12), 0.92, 0.54, 5, 14)
	k.tube([Vector3(0, 0.2065, 0.001), Vector3(0, 0.2085, 0.001)], [0.0378, 0.037], [green.darkened(0.25)], 14, 1.0)
	k.look()
	for i in 7:
		var a := 0.9 * i
		k.bead(Vector3(cos(a) * 0.029, 0.224 + 0.004 * (i % 2), sin(a) * 0.029 + 0.002), 0.0058, dark if i % 2 else Color("a5a06a"), 0.6)
	k.tube([Vector3(-0.0235, 0.2205, -0.023), Vector3(0, 0.2235, -0.0335), Vector3(0.0235, 0.2205, -0.023)], [0.0058, 0.0072, 0.0058], [Color("23292e")], 7)
	k.look(0.9).tube([Vector3(-0.016, 0.2225, -0.0315), Vector3(0, 0.2238, -0.0375), Vector3(0.016, 0.2225, -0.0315)], [0.0035, 0.0045, 0.0035], [Color("7fc4e8")], 6)
	k.look().tube([Vector3(-0.0275, 0.2, -0.003), Vector3(-0.017, 0.177, -0.014), Vector3(0, 0.1712, -0.019), Vector3(0.017, 0.177, -0.014), Vector3(0.0275, 0.2, -0.003)], [0.0021], [LEATHER], 5)


static func _worker(k: ModelKit, suit: Color, skin: Color, hair: Color, look: int) -> void:
	_figure(k, {"top": suit, "sleeve": suit.darkened(0.12), "legs": Color("4f739f"), "shoes": Color("6b4a2a"), "boots": true, "skin": skin, "gloves": Color("d9b36a"), "eyes": look, "lips": look % 3 == 1})
	# Safety vest with bright bands and a zip, tool belt, hard hat and a hammer.
	var orange := Color("ff8a1f")
	k.on(ModelKit.Part.BODY).tube([Vector3(0, 0.115, 0), Vector3(0, 0.143, 0), Vector3(0, 0.1635, 0)], [0.0355, 0.039, 0.034], [orange.darkened(0.06), orange, orange], 12, 0.8)
	k.box(Vector3(0, 0.139, -0.0315), Vector3(0.0022, 0.046, 0.002), Color("7a3d0a"))
	k.look(0, 0.25)
	k.tube([Vector3(0, 0.1255, 0), Vector3(0, 0.131, 0)], [0.0369, 0.0382], [Color("f3f58a")], 12, 0.82)
	for side: int in [-1, 1]:
		k.tube([Vector3(0.0185 * side, 0.131, -0.0308), Vector3(0.0195 * side, 0.15, -0.0305), Vector3(0.0195 * side, 0.168, -0.0225), Vector3(0.019 * side, 0.168, 0.021), Vector3(0.0185 * side, 0.13, 0.0312)], [0.0036], [Color("f3f58a")], 5)
	k.look()
	_belt(k)
	_hammer(k)
	k.on(ModelKit.Part.HEAD)
	_hard_hat(k, [Color("ffcf2e"), Color("f4f4f0"), Color("ff8a2a")][look % 3])
	if look % 3 == 1:
		# A ponytail under the hat.
		k.tube([Vector3(0, 0.2, 0.026), Vector3(0, 0.186, 0.039), Vector3(0, 0.162, 0.038)], [0.0085, 0.0095, 0.004], [hair], 7)
	elif look % 2 == 0:
		_beard(k, hair)
	else:
		_moustache(k, hair)


static func handyman(skin: Color, fine := true) -> ArrayMesh:
	return cached("handyman%s%s" % [skin.to_html(), fine], func() -> ArrayMesh:
		var k := ModelKit.new()
		k.coarse = not fine
		var blue := Color("2f6fb5")
		var shirt := Color("ff7d1f")
		_figure(k, {"top": shirt, "sleeve": shirt, "short": true, "legs": blue, "shoes": Color("5a3d25"), "boots": true, "skin": skin, "gloves": Color("f0d089"), "eyes": 1, "belly": 1.1})
		# Overalls with a bib, a pocket, straps, stitches and brass buttons.
		k.on(ModelKit.Part.BODY).tube([Vector3(0, 0.096, 0), Vector3(0, 0.112, 0), Vector3(0, 0.122, 0)], [0.037, 0.0385, 0.0375], [blue], 12, 0.82)
		k.tube([Vector3(0, 0.12, -0.0265), Vector3(0, 0.134, -0.0275), Vector3(0, 0.149, -0.0255)], [0.021, 0.02, 0.0175], [blue, blue, blue.lightened(0.06)], 10, 0.42)
		k.box(Vector3(0, 0.1345, -0.0365), Vector3(0.017, 0.013, 0.0025), blue.darkened(0.16))
		k.box(Vector3(0, 0.1405, -0.038), Vector3(0.017, 0.0014, 0.0012), Color("e8b04a"))
		k.tube([Vector3(0.004, 0.137, -0.038), Vector3(0.004, 0.1475, -0.037)], [0.0014], [Color("e8c23a")], 5)
		for side: int in [-1, 1]:
			k.tube([Vector3(0.0155 * side, 0.149, -0.031), Vector3(0.019 * side, 0.165, -0.0225), Vector3(0.0195 * side, 0.1725, -0.003), Vector3(0.0185 * side, 0.166, 0.0205), Vector3(0.012 * side, 0.13, 0.0315)], [0.0043], [blue.darkened(0.12)], 6)
			k.look(0.8).bead(Vector3(0.0155 * side, 0.1495, -0.0355), 0.0034, Color("ffd76a"))
			k.look()
		_belt(k)
		_wrench(k)
		# The red toolbox in his other hand.
		k.on(ModelKit.Part.LEFT_ARM, true)
		var box := Vector3(-0.047, 0.066, 0)
		k.look(0.4).box(box, Vector3(0.026, 0.024, 0.052), Color("dc3b2c"))
		k.tube([box + Vector3(0, 0.0125, -0.0235), box + Vector3(0, 0.0125, 0.0235)], [0.0105, 0.0105], [Color("e85040")], 8, 0.6)
		k.box(box + Vector3(0, 0.0105, 0), Vector3(0.0275, 0.003, 0.0535), Color("8f1f16"))
		for z: float in [-0.013, 0.013]:
			k.look(0.8).box(box + Vector3(-0.0138, 0.0105, z), Vector3(0.002, 0.007, 0.005), Color("ffd76a"))
		k.look(0.5).tube([box + Vector3(0, 0.017, -0.013), box + Vector3(0, 0.0255, -0.009), box + Vector3(0, 0.0255, 0.009), box + Vector3(0, 0.017, 0.013)], [0.002], [Color("3a3f45")], 5)
		k.look().on(ModelKit.Part.HEAD)
		_moustache(k, Color("5b3820"))
		_hard_hat(k, Color("ffd02b"))
		return k.mesh())


## Everybody dresses in their own way. There are eight kinds of clothes.
static func _civilian(k: ModelKit, suit: Color, skin: Color, hair: Color, look: int) -> void:
	var trousers := suit.darkened(0.25).lerp(Color("54789f"), 0.7)
	var light := suit.lightened(0.45)
	var dark := suit.darkened(0.3)
	var body := ModelKit.Part.BODY
	var cut := look % 6
	match look % 8:
		0:
			# Open jacket with a collar and a zip over a light shirt.
			_figure(k, {"top": suit, "sleeve": suit, "legs": trousers, "shoes": Color("3b2c24"), "skin": skin, "eyes": look, "cuffs": dark})
			k.on(body).tube([Vector3(0, 0.11, -0.0235), Vector3(0, 0.14, -0.0255), Vector3(0, 0.167, -0.0195)], [0.0085, 0.0105, 0.013], [light], 8, 0.45)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.0085 * side, 0.111, -0.0265), Vector3(0.011 * side, 0.14, -0.0295), Vector3(0.0145 * side, 0.17, -0.0205), Vector3(0.0135 * side, 0.176, 0.008)], [0.0022, 0.003, 0.0048, 0.004], [dark], 6)
				k.box(Vector3(0.023 * side, 0.119, -0.0245), Vector3(0.012, 0.0016, 0.004), dark)
			_buttons(k, 0.118, 0.154, 3, Color.WHITE)
		1:
			# A dress that flares out, with a belt, a necklace and a small bag.
			_figure(k, {"top": suit, "sleeve": suit, "short": true, "legs": skin, "shoes": suit.darkened(0.45), "skin": skin, "eyes": look, "lips": true, "slim": true})
			k.on(ModelKit.Part.CLOTH).tube([Vector3(0, 0.056, 0), Vector3(0, 0.0595, 0), Vector3(0, 0.085, 0), Vector3(0, 0.105, 0), Vector3(0, 0.122, 0)], [0.05, 0.0505, 0.0445, 0.0375, 0.0305], [light, suit.darkened(0.08), suit, suit, suit], 16, 0.86)
			k.on(body).tube([Vector3(0, 0.1185, 0), Vector3(0, 0.1235, 0)], [0.0336, 0.0334], [light], 16, 0.86)
			k.look(0.8).bead(Vector3(0, 0.121, -0.0265), 0.0034, Color("ffd76a"))
			for i in 7:
				var a := PI * (0.18 + 0.64 * i / 6.0)
				k.bead(Vector3(cos(a) * 0.0135, 0.1735 - 0.0085 * sin(a), -0.0085 - 0.0115 * sin(a)), 0.0018, Color("fff2d0"))
			k.look().tube([Vector3(-0.022, 0.172, 0), Vector3(0.012, 0.14, -0.0305), Vector3(0.037, 0.108, -0.006)], [0.0017], [LEATHER], 5)
			k.box(Vector3(0.0425, 0.098, -0.002), Vector3(0.011, 0.02, 0.026), LEATHER.lightened(0.1))
			cut = [1, 2, 5][look % 3]
		2:
			# Hoodie with a pocket, two cords and a print. White trainers.
			_figure(k, {"top": suit, "sleeve": suit, "legs": Color("6b7382"), "shoes": Color("f0ece2"), "skin": skin, "eyes": look, "cuffs": dark, "loose": true})
			k.on(body).tube([Vector3(-0.019, 0.172, 0.006), Vector3(-0.0125, 0.168, 0.022), Vector3(0, 0.164, 0.0285), Vector3(0.0125, 0.168, 0.022), Vector3(0.019, 0.172, 0.006)], [0.0075, 0.0115, 0.0145, 0.0115, 0.0075], [suit.darkened(0.12)], 8)
			k.tube([Vector3(-0.015, 0.1145, -0.0265), Vector3(0, 0.1155, -0.0285), Vector3(0.015, 0.1145, -0.0265)], [0.0075, 0.009, 0.0075], [suit.darkened(0.14)], 7, 1.0)
			k.tube([Vector3(0, 0.1, 0), Vector3(0, 0.1055, 0)], [0.0355, 0.036], [dark], 12, 0.82)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.007 * side, 0.168, -0.0235), Vector3(0.0085 * side, 0.146, -0.0325)], [0.0014], [Color.WHITE], 5)
			k.look(0, 0.15).box(Vector3(0, 0.137, -0.0308), Vector3(0.016, 0.009, 0.0022), light)
			k.look()
		3:
			# T-shirt with stripes, and a backpack with straps.
			_figure(k, {"top": light, "sleeve": light, "short": true, "legs": trousers, "shoes": Color("7a4a2a"), "skin": skin, "eyes": look, "lips": look % 3 == 0})
			k.on(body)
			for i in 3:
				k.tube([Vector3(0, 0.1195 + 0.0125 * i, 0), Vector3(0, 0.1235 + 0.0125 * i, 0)], [0.0336 + 0.0021 * i, 0.0345 + 0.0021 * i], [suit], 14, 0.76)
			k.tube([Vector3(0, 0.113, 0.039), Vector3(0, 0.135, 0.041), Vector3(0, 0.156, 0.037)], [0.0215, 0.0225, 0.0175], [suit], 10, 0.75)
			k.tube([Vector3(0, 0.1175, 0.055), Vector3(0, 0.13, 0.0555)], [0.013, 0.013], [suit.darkened(0.2)], 7, 0.5)
			k.look(0.8).bead(Vector3(0, 0.1305, 0.0625), 0.0022, Color("ffd76a"))
			k.look()
			for side: int in [-1, 1]:
				k.tube([Vector3(0.019 * side, 0.163, 0.024), Vector3(0.0215 * side, 0.1735, 0), Vector3(0.0225 * side, 0.155, -0.0275), Vector3(0.03 * side, 0.126, -0.014)], [0.0036], [suit.darkened(0.25)], 6)
		4:
			# On the way to a meeting: a suit, a tie and a briefcase.
			var grey := Color("4d5a70").lerp(suit, 0.2)
			_figure(k, {"top": grey, "sleeve": grey, "legs": grey.darkened(0.12), "shoes": Color("2a211c"), "skin": skin, "eyes": look, "cuffs": Color.WHITE})
			k.on(body).tube([Vector3(0, 0.122, -0.024), Vector3(0, 0.167, -0.0195)], [0.0065, 0.0125], [Color("f7f7f4")], 8, 0.45)
			k.tube([Vector3(0, 0.124, -0.0282), Vector3(0, 0.132, -0.0288), Vector3(0, 0.162, -0.0255), Vector3(0, 0.1665, -0.0242)], [0.0018, 0.0048, 0.0028, 0.004], [suit.lightened(0.1)], 6, 0.5)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.003 * side, 0.124, -0.0295), Vector3(0.0135 * side, 0.15, -0.0288), Vector3(0.0145 * side, 0.172, -0.017), Vector3(0.0125 * side, 0.1755, 0.008)], [0.0022, 0.0054, 0.0043, 0.0033], [grey.darkened(0.22)], 6, 0.6)
			_buttons(k, 0.111, 0.119, 2, Color("1e242e"))
			k.box(Vector3(0.0225, 0.1525, -0.0275), Vector3(0.009, 0.0045, 0.0025), Color.WHITE)
			k.on(ModelKit.Part.RIGHT_ARM, true).look(0.2).box(Vector3(0.047, 0.069, 0), Vector3(0.0125, 0.027, 0.043), LEATHER.darkened(0.15))
			k.tube([Vector3(0.047, 0.083, -0.008), Vector3(0.047, 0.0895, -0.005), Vector3(0.047, 0.0895, 0.005), Vector3(0.047, 0.083, 0.008)], [0.0017], [Color("2f2620")], 5)
			for z: float in [-0.012, 0.012]:
				k.look(0.8).box(Vector3(0.0538, 0.077, z), Vector3(0.0015, 0.005, 0.0045), Color("ffd76a"))
			k.look()
			cut = [0, 4][look % 2]
		5:
			# A farmer: checked shirt, overalls, a straw hat and a red scarf.
			var denim := Color("4a6f9e")
			_figure(k, {"top": suit, "sleeve": suit, "short": true, "legs": denim, "shoes": Color("5a4026"), "boots": true, "skin": skin, "eyes": look, "belly": 1.06})
			k.on(body)
			for i in 4:
				k.tube([Vector3(0, 0.124 + 0.0095 * i, 0), Vector3(0, 0.1265 + 0.0095 * i, 0)], [0.0352 + 0.0011 * i, 0.0356 + 0.0011 * i], [light], 14, 0.77)
			k.tube([Vector3(0, 0.096, 0), Vector3(0, 0.119, 0)], [0.036, 0.0362], [denim], 12, 0.8)
			k.tube([Vector3(0, 0.12, -0.025), Vector3(0, 0.148, -0.0265)], [0.02, 0.017], [denim], 9, 0.42)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.0145 * side, 0.147, -0.031), Vector3(0.0185 * side, 0.171, -0.012), Vector3(0.018 * side, 0.171, 0.012), Vector3(0.011 * side, 0.12, 0.0305)], [0.0038], [denim.darkened(0.12)], 5)
				k.look(0.8).bead(Vector3(0.0145 * side, 0.1475, -0.0348), 0.0029, Color("ffd76a"))
				k.look()
			k.tube([Vector3(0, 0.1665, 0), Vector3(0, 0.1745, 0)], [0.0195, 0.0165], [Color("d43a30")], 10, 0.95)
			k.on(ModelKit.Part.HEAD)
			_straw_hat(k)
			if look % 2 == 1:
				_beard(k, hair)
			k.tube([Vector3(0, 0.187, 0.0135), Vector3(0, 0.207, 0.0115)], [0.0195, 0.0225], [hair], 10)
			return
		6:
			# Dressed for bad weather: a long yellow coat, a woollen hat and a scarf.
			var coat := Color("f2bd2e").lerp(suit, 0.25)
			_figure(k, {"top": coat, "sleeve": coat, "legs": trousers.darkened(0.15), "shoes": Color("35614a"), "boots": true, "skin": skin, "eyes": look, "lips": look % 3 != 0, "loose": true})
			k.on(ModelKit.Part.CLOTH).tube([Vector3(0, 0.068, 0), Vector3(0, 0.071, 0), Vector3(0, 0.1, 0), Vector3(0, 0.122, 0)], [0.0465, 0.047, 0.0395, 0.035], [coat.darkened(0.2), coat, coat, coat], 14, 0.84)
			k.on(body).box(Vector3(0, 0.137, -0.0305), Vector3(0.0045, 0.05, 0.003), coat.darkened(0.18))
			_buttons(k, 0.119, 0.158, 4, Color("6a4a1a"))
			k.tube([Vector3(0, 0.1655, 0), Vector3(0, 0.1755, 0)], [0.0225, 0.0195], [suit.darkened(0.05)], 10, 0.95)
			k.tube([Vector3(0.008, 0.166, -0.0215), Vector3(0.011, 0.148, -0.0325), Vector3(0.01, 0.128, -0.0335)], [0.0055, 0.0058, 0.005], [suit.darkened(0.05)], 6, 0.6)
			k.on(ModelKit.Part.HEAD)
			_hair(k, hair, 1 if look % 3 != 0 else -1)
			k.ball(Vector3(0, 0.2085, 0.001), 0.0382, suit, 1.0, 0.5, 5, 12)
			k.tube([Vector3(0, 0.2085, 0.002), Vector3(0, 0.2165, 0.002)], [0.0398, 0.0392], [light], 14)
			k.ball(Vector3(0, 0.2495, 0.002), 0.0088, light, 1.0, 1.0, 4, 8)
			return
		_:
			# Out for a run: shorts, a sleeveless shirt with a number and a cap.
			_figure(k, {"top": suit, "sleeve": suit, "short": true, "legs": skin, "shoes": Color("f4f4f4"), "skin": skin, "eyes": look, "lips": look % 2 == 0, "slim": look % 2 == 0, "socks": true})
			for side: int in [-1, 1]:
				k.on(ModelKit.Part.LEFT_LEG if side < 0 else ModelKit.Part.RIGHT_LEG)
				k.tube([Vector3(0.0165 * side, 0.069, 0), Vector3(0.0165 * side, 0.098, 0)], [0.019, 0.0195], [dark], 9)
				k.tube([Vector3(0.0345 * side, 0.07, 0), Vector3(0.0345 * side, 0.095, 0)], [0.0022], [Color.WHITE], 5)
			k.on(body).tube([Vector3(0, 0.087, 0), Vector3(0, 0.094, 0), Vector3(0, 0.1095, 0)], [0.0325, 0.0352, 0.0348], [dark], 14, 0.8)
			k.box(Vector3(0, 0.1385, -0.0285), Vector3(0.017, 0.013, 0.002), Color.WHITE)
			k.box(Vector3(-0.003, 0.1385, -0.0298), Vector3(0.0022, 0.009, 0.001), dark)
			k.box(Vector3(0.0035, 0.1385, -0.0298), Vector3(0.0045, 0.009, 0.001), dark)
			k.on(ModelKit.Part.HEAD)
			_hair(k, hair, 5 if look % 2 == 0 else -1)
			_cap(k, light.lerp(suit, 0.4))
			return
	k.on(ModelKit.Part.HEAD)
	_hair(k, hair, cut)
	if look % 8 != 1 and look % 5 == 0:
		_beard(k, hair)
	if look % 6 == 2:
		_glasses(k)


# --- Things to wear and to hold ---

static func _buttons(k: ModelKit, low: float, high: float, amount: int, color: Color) -> void:
	for i in amount:
		var y := lerpf(low, high, float(i) / maxi(1, amount - 1))
		k.bead(Vector3(0, y, -0.0265 - 0.0045 * sin(clampf((y - 0.1) / 0.06, 0.0, 1.0) * PI * 0.75)), 0.0021, color, 1.0)


static func _hard_hat(k: ModelKit, color: Color) -> void:
	k.look(0.3).ball(Vector3(0, 0.2095, 0), 0.0348, color, 0.92, 0.5, 5, 14)
	k.tube([Vector3(0, 0.209, -0.004), Vector3(0, 0.2105, -0.004)], [0.0415, 0.0395], [color.darkened(0.08)], 16)
	for x: float in [-0.0095, 0.0, 0.0095]:
		k.tube([Vector3(x, 0.2235, -0.0305), Vector3(x, 0.24 - absf(x) * 0.12, -0.0125), Vector3(x, 0.24 - absf(x) * 0.12, 0.0125), Vector3(x, 0.2235, 0.0305)], [0.0034 if x == 0.0 else 0.0024], [color.lightened(0.15)], 5)
	k.look(0, 0.5).bead(Vector3(0, 0.2235, -0.0345), 0.0042, Color("fff6cf"))
	k.look()


static func _straw_hat(k: ModelKit) -> void:
	var straw := Color("e6c26a")
	k.tube([Vector3(0, 0.2145, 0), Vector3(0, 0.2165, 0)], [0.0575, 0.056], [straw.darkened(0.06)], 18)
	k.tube([Vector3(0, 0.217, 0), Vector3(0, 0.236, 0), Vector3(0, 0.2435, 0)], [0.0335, 0.031, 0.022], [straw, straw, straw.lightened(0.1)], 14)
	k.tube([Vector3(0, 0.2175, 0), Vector3(0, 0.2235, 0)], [0.0348, 0.034], [Color("b5402e")], 14)


static func _cap(k: ModelKit, color: Color) -> void:
	k.ball(Vector3(0, 0.2085, 0.0015), 0.0362, color, 1.06, 0.5, 5, 14)
	k.tube([Vector3(0, 0.2125, -0.022), Vector3(0, 0.2115, -0.04), Vector3(0, 0.2085, -0.05)], [0.0215, 0.0215, 0.014], [color.darkened(0.2)], 9, 0.16)
	k.bead(Vector3(0, 0.247, 0.0015), 0.0036, color.darkened(0.2), 0.7)
	k.box(Vector3(0, 0.2235, -0.032), Vector3(0.012, 0.008, 0.003), Color.WHITE)


## Six haircuts: short, long, in a bun, curly, combed to the side and a ponytail. -1 is what fits under a hat.
static func _hair(k: ModelKit, color: Color, style: int) -> void:
	var shine := color.lightened(0.09)
	k.ball(Vector3(0, 0.2075, 0.0045), 0.0332, color, 1.06, 0.5, 5, 14)
	k.tube([Vector3(0, 0.185, 0.0145), Vector3(0, 0.197, 0.0135), Vector3(0, 0.209, 0.0105)], [0.0165, 0.0215, 0.0232], [color], 10)
	for side: int in [-1, 1]:
		# Sideburns in front of the ears.
		k.tube([Vector3(0.0282 * side, 0.211, -0.006), Vector3(0.0278 * side, 0.199, -0.0075)], [0.0042, 0.0022], [color], 5)
	match style:
		-1:
			pass
		0:
			for i in 6:
				var x := -0.021 + 0.0085 * i
				k.tube([Vector3(x * 0.8, 0.236, 0.001), Vector3(x, 0.2305, -0.0205), Vector3(x + 0.004, 0.2175, -0.0275 + absf(x) * 0.25)], [0.0062, 0.0074, 0.0026], [color, color if i % 2 else shine, shine], 6)
		1:
			k.tube([Vector3(0, 0.214, 0.0175), Vector3(0, 0.19, 0.0235), Vector3(0, 0.166, 0.0265), Vector3(0, 0.146, 0.0265)], [0.025, 0.0268, 0.0245, 0.0105], [color, color, color, shine], 11, 0.6)
			for side: int in [-1, 1]:
				k.tube([Vector3(0.0045 * side, 0.2385, -0.008), Vector3(0.0215 * side, 0.2255, -0.0195), Vector3(0.0292 * side, 0.2015, -0.0085), Vector3(0.0275 * side, 0.171, 0.001)], [0.0058, 0.008, 0.0076, 0.0036], [color, shine, color, shine], 7)
		2:
			k.ball(Vector3(0, 0.236, 0.0225), 0.0152, shine, 1.0, 1.0, 5, 10)
			k.tube([Vector3(0, 0.226, 0.0165), Vector3(0, 0.2295, 0.0185)], [0.0118, 0.0112], [Color("d9566e")], 9)
			k.tube([Vector3(-0.0235, 0.215, -0.0145), Vector3(-0.0105, 0.2265, -0.0225), Vector3(0.0105, 0.2265, -0.0225), Vector3(0.0235, 0.215, -0.0145)], [0.0042, 0.0062, 0.0062, 0.0042], [color, shine, shine, color], 7)
		3:
			for i in 17:
				var ring := 9 if i < 9 else (7 if i < 16 else 1)
				var a := TAU * (i if i < 9 else i - 9) / ring + (0.35 if i >= 9 else 0.0)
				var wide := 0.0285 if i < 9 else (0.0175 if i < 16 else 0.0)
				var at := Vector3(sin(a) * wide, (0.2185 if i < 9 else 0.2325) if i < 16 else 0.2395, cos(a) * wide + 0.003)
				if i < 9 and at.z < -0.018:
					at.y += 0.006
				k.ball(at, 0.0104, color.lightened(0.04 * (i % 4)), 1.0, 1.0, 3, 6)
		4:
			for i in 5:
				var y := 0.0025 * i
				k.tube([Vector3(0.0195 - 0.003 * i, 0.2315 + y * 0.6, -0.013 + 0.005 * i), Vector3(-0.004, 0.2325 + y, -0.0225 + 0.0055 * i), Vector3(-0.0275, 0.2125 + y, -0.0135 + 0.005 * i)], [0.0038, 0.0066, 0.003], [color if i % 2 else shine], 6)
		_:
			k.tube([Vector3(-0.0235, 0.2165, -0.0145), Vector3(-0.0095, 0.2285, -0.0215), Vector3(0.0095, 0.2285, -0.0215), Vector3(0.0235, 0.2165, -0.0145)], [0.0035, 0.0055, 0.0055, 0.0035], [color, shine, shine, color], 7)
			k.tube([Vector3(0, 0.2255, 0.0295), Vector3(0, 0.228, 0.035)], [0.0075, 0.0072], [Color("4aa3d8")], 8)
			k.tube([Vector3(0, 0.2275, 0.034), Vector3(0, 0.222, 0.0485), Vector3(0, 0.1985, 0.0515), Vector3(0, 0.176, 0.0445)], [0.007, 0.0115, 0.0105, 0.003], [color, shine, color, shine], 8)


static func _beard(k: ModelKit, color: Color) -> void:
	k.tube([Vector3(-0.0275, 0.2, -0.006), Vector3(-0.0235, 0.186, -0.0135), Vector3(-0.0125, 0.1775, -0.0215), Vector3(0, 0.1745, -0.0245), Vector3(0.0125, 0.1775, -0.0215), Vector3(0.0235, 0.186, -0.0135), Vector3(0.0275, 0.2, -0.006)],
		[0.0028, 0.0062, 0.0082, 0.0095, 0.0082, 0.0062, 0.0028], [color], 8)
	_moustache(k, color, 0.8)


static func _moustache(k: ModelKit, color: Color, size := 1.0) -> void:
	for side: int in [-1, 1]:
		k.tube([Vector3(0.0005 * side, 0.1922, -0.0302), Vector3(0.007 * side, 0.1912, -0.0298), Vector3(0.0145 * side, 0.1882, -0.0255)], [0.0036 * size, 0.0038 * size, 0.0012], [color], 6)


static func _glasses(k: ModelKit) -> void:
	k.look(0.5)
	for side: int in [-1, 1]:
		var front := Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, 0.18 * side), Vector3(0.0108 * side, 0.2045, -0.0318))
		k.ring(Vector3.ZERO, 0.0076, 0.0015, 0.002, Color("23262b"), front, 12)
		k.tube([Vector3(0.0182 * side, 0.206, -0.0285), Vector3(0.0282 * side, 0.2065, -0.004)], [0.0011], [Color("23262b")], 4)
	k.tube([Vector3(-0.0034, 0.206, -0.033), Vector3(0.0034, 0.206, -0.033)], [0.0011], [Color("23262b")], 4)
	k.look()


static func _belt(k: ModelKit) -> void:
	k.on(ModelKit.Part.BODY).tube([Vector3(0, 0.1035, 0), Vector3(0, 0.1095, 0)], [0.038, 0.038], [LEATHER], 12, 0.82)
	for side: int in [-1, 1]:
		k.tube([Vector3(0.0325 * side, 0.0885, -0.008), Vector3(0.0325 * side, 0.103, -0.008)], [0.0085, 0.009], [LEATHER.lightened(0.12)], 7, 0.8)
		k.box(Vector3(0.0385 * side, 0.1015, -0.009), Vector3(0.004, 0.004, 0.013), LEATHER.darkened(0.15))
	k.tube([Vector3(0.0325, 0.1, -0.0095), Vector3(0.033, 0.1175, -0.0105)], [0.0023], [Color("d43a30")], 5)
	k.look(0.6).tube([Vector3(-0.0325, 0.1, -0.0095), Vector3(-0.0325, 0.1165, -0.0095)], [0.0017], [STEEL], 5)
	k.look(0.8).box(Vector3(0, 0.1065, -0.0315), Vector3(0.0095, 0.0078, 0.003), Color("ffd76a"))
	k.look()


static func _hammer(k: ModelKit) -> void:
	k.on(ModelKit.Part.RIGHT_ARM, true)
	k.tube([Vector3(0.0465, 0.0895, 0.015), Vector3(0.0465, 0.0895, -0.037)], [0.0028, 0.0026], [Color("b07a42")], 6)
	k.look(0.8).tube([Vector3(0.0465, 0.1005, -0.0375), Vector3(0.0465, 0.0785, -0.0375)], [0.0042, 0.0055], [STEEL], 7)
	k.look()


static func _wrench(k: ModelKit) -> void:
	k.on(ModelKit.Part.RIGHT_ARM, true)
	k.look(0.8).tube([Vector3(0.0465, 0.0895, 0.012), Vector3(0.0465, 0.0895, -0.032)], [0.003, 0.003], [STEEL], 6)
	k.ring(Vector3.ZERO, 0.007, 0.0045, 0.0045, STEEL.lightened(0.1), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.0465, 0.0895, -0.0385)), 10)
	k.look()


## Held across the chest.
static func _rifle(k: ModelKit) -> void:
	var dark := Color("2e3338")
	var back := Vector3(0.043, 0.103, -0.038)
	var tip := Vector3(-0.052, 0.163, -0.052)
	var way := (tip - back).normalized()
	k.on(ModelKit.Part.BODY).look(0.1).tube([back - way * 0.012, back + way * 0.016], [0.0082, 0.0055], [Color("7a5230")], 7, 0.7)
	k.look(0.5).tube([back + way * 0.014, back + way * 0.062], [0.0058, 0.0052], [dark], 7)
	k.tube([back + way * 0.045, back + way * 0.068], [0.0068, 0.006], [Color("6a4a2c")], 7)
	k.tube([back + way * 0.06, back + way * 0.108], [0.0024, 0.0024], [dark.lightened(0.15)], 6)
	k.tube([back + way * 0.102, back + way * 0.11], [0.0034, 0.0034], [dark], 6)
	# Magazine and scope.
	k.tube([back + way * 0.034, back + way * 0.036 + Vector3(-0.004, -0.02, 0)], [0.0042, 0.0038], [dark.lightened(0.05)], 6, 0.6)
	k.tube([back + way * 0.028 + Vector3(0.004, 0.0085, 0), back + way * 0.05 + Vector3(0.004, 0.0085, 0)], [0.0031, 0.0037], [dark], 6)
	k.look()


# --- The body ---

## A whole figure, standing straight with the arms down.
## `wear` has the colours top, sleeve, legs, shoes and skin. Optional: gloves, cuffs, short sleeves,
## boots, socks, slim, loose, belly, lips, eyes, and `left` or `right`: a place in front of the body
## where that hand holds something still.
static func _figure(k: ModelKit, wear: Dictionary) -> void:
	k.look()
	var skin: Color = wear.skin
	var top: Color = wear.top
	var legs: Color = wear.legs
	for side: int in [-1, 1]:
		_leg(k, wear, side)
		_arm(k, wear, side)
	k.on(ModelKit.Part.BODY)
	var wide: float = (0.93 if wear.get("slim", false) else 1.0) * (1.04 if wear.get("loose", false) else 1.0)
	var belly: float = wear.get("belly", 1.0)
	# Hips, waist, chest and shoulders in one smooth shape.
	k.tube([Vector3(0, 0.092, 0), Vector3(0, 0.1, 0), Vector3(0, 0.107, 0), Vector3(0, 0.1085, 0), Vector3(0, 0.12, -0.0005), Vector3(0, 0.135, -0.001), Vector3(0, 0.15, 0), Vector3(0, 0.161, 0.0005), Vector3(0, 0.1685, 0.001)],
		[0.029, 0.033, 0.0325, 0.0332 * belly, 0.0312 * wide * belly, 0.034 * wide, 0.0372, 0.0335, 0.0215], [legs, legs, legs, top.darkened(0.12), top, top, top, top.lightened(0.04), top.lightened(0.04)], 14, 0.75)
	k.tube([Vector3(0, 0.1655, 0.001), Vector3(0, 0.172, 0.0005)], [0.0162, 0.0142], [top.darkened(0.15)], 10, 0.95)
	k.tube([Vector3(0, 0.167, 0.001), Vector3(0, 0.183, 0)], [0.0128, 0.0118], [skin.darkened(0.08)], 9)
	_head(k, wear)


static func _leg(k: ModelKit, wear: Dictionary, side: int) -> void:
	var legs: Color = wear.legs
	var shoes: Color = wear.shoes
	var x := 0.0165 * side
	k.on(ModelKit.Part.LEFT_LEG if side < 0 else ModelKit.Part.RIGHT_LEG)
	k.tube([Vector3(x, 0.099, 0), Vector3(x, 0.08, 0), Vector3(x, 0.0615, -0.0005), Vector3(x, 0.054, -0.0008), Vector3(x, 0.047, 0.0002), Vector3(x, 0.034, 0.0018), Vector3(x, 0.014, 0)],
		[0.0172, 0.0165, 0.0143, 0.0138, 0.0137, 0.0135, 0.0112], [legs, legs, legs.darkened(0.03), legs.darkened(0.1), legs.darkened(0.03), legs, legs.darkened(0.08)], 9)
	if legs != wear.skin:
		# The turned up edge of the trousers.
		k.tube([Vector3(x, 0.0125, 0), Vector3(x, 0.018, 0)], [0.0128, 0.0126], [legs.darkened(0.18)], 9)
	elif wear.get("socks", false):
		k.tube([Vector3(x, 0.012, 0), Vector3(x, 0.0235, 0.0005)], [0.0118, 0.0124], [Color.WHITE], 9)
	if wear.get("boots", false):
		k.tube([Vector3(x, 0.01, 0.0005), Vector3(x, 0.0255, 0.0005)], [0.0132, 0.0136], [shoes], 9)
		k.tube([Vector3(x, 0.0235, 0.0005), Vector3(x, 0.0265, 0.0005)], [0.0143, 0.0143], [shoes.lightened(0.15)], 9)
	# Shoe with a sole, a round toe and laces.
	var sole := Color("e8e2d4") if shoes.get_luminance() > 0.6 else shoes.darkened(0.45)
	k.tube([Vector3(x, 0.0025, 0.0125), Vector3(x, 0.0025, 0.002), Vector3(x, 0.0025, -0.014), Vector3(x + 0.0006 * side, 0.0025, -0.0255)], [0.0108, 0.0118, 0.013, 0.0088], [sole], 8, 0.24)
	k.tube([Vector3(x, 0.0088, 0.0105), Vector3(x, 0.0092, 0), Vector3(x, 0.0073, -0.0135), Vector3(x + 0.0006 * side, 0.0062, -0.0235)], [0.0095, 0.0115, 0.0112, 0.0078], [shoes, shoes, shoes, shoes.lightened(0.06)], 8, 0.72)
	for i in 3:
		k.box(Vector3(x, 0.0166 - 0.0018 * i, -0.0075 - 0.0038 * i), Vector3(0.0088, 0.0011, 0.0013), sole.lightened(0.35))


static func _arm(k: ModelKit, wear: Dictionary, side: int) -> void:
	var skin: Color = wear.skin
	var sleeve: Color = wear.sleeve
	var glove: Color = wear.get("gloves", skin)
	var still: Variant = wear.get("left" if side < 0 else "right")
	var shoulder := Vector3(0.0375 * side, 0.1605, 0)
	var elbow := Vector3(0.045 * side, 0.1265, 0)
	var hand := Vector3(0.0465 * side, 0.0925, 0)
	if still == null:
		k.on(ModelKit.Part.LEFT_ARM if side < 0 else ModelKit.Part.RIGHT_ARM)
	else:
		# This arm is bent and keeps still.
		k.on(ModelKit.Part.BODY)
		hand = still
		elbow = Vector3(0.0515 * side, 0.1265, 0.004)
	var fore := (hand - elbow).normalized()
	if wear.get("short", false):
		k.tube([shoulder + Vector3(-0.003 * side, 0.002, 0), shoulder.lerp(elbow, 0.3), shoulder.lerp(elbow, 0.62)], [0.0128, 0.0142, 0.0132], [sleeve], 9)
		k.tube([shoulder.lerp(elbow, 0.55), shoulder.lerp(elbow, 0.62)], [0.0137, 0.0139], [sleeve.darkened(0.12)], 9)
		k.tube([shoulder.lerp(elbow, 0.5), elbow, elbow.lerp(hand, 0.35), hand], [0.0097, 0.0088, 0.0092, 0.0066], [skin], 8)
	else:
		k.tube([shoulder + Vector3(-0.003 * side, 0.002, 0), shoulder.lerp(elbow, 0.35), elbow, elbow.lerp(hand, 0.4), elbow.lerp(hand, 0.86)], [0.0126, 0.0138, 0.0114, 0.0112, 0.0096], [sleeve, sleeve, sleeve.darkened(0.08), sleeve, sleeve], 9)
		k.tube([elbow.lerp(hand, 0.78), elbow.lerp(hand, 0.9)], [0.0106, 0.0104], [wear.get("cuffs", sleeve.darkened(0.15))], 9)
	# A palm, fingers that are slightly bent and a thumb.
	var across := Vector3.BACK if still == null else fore.cross(Vector3.UP).normalized()
	var front := across.cross(fore).normalized() * (1.0 if still == null else 0.6) * -side
	k.tube([hand - fore * 0.004, hand + fore * 0.0035, hand + fore * 0.0095], [0.0064, 0.0088, 0.0076], [glove], 8, 0.75)
	for i in 4:
		var base := hand + fore * 0.0085 + across * (0.0048 - 0.0032 * i)
		var long := 0.0085 if i in [1, 2] else 0.0068
		k.tube([base, base + fore * long * 0.6 - front * 0.0012, base + fore * long - front * 0.0042], [0.0021, 0.002, 0.0015], [glove.lightened(0.03)], 5)
	k.tube([hand - across * 0.0062, hand - across * 0.0095 + fore * 0.0052 - front * 0.002, hand - across * 0.0085 + fore * 0.0098 - front * 0.0034], [0.0027, 0.0024, 0.0016], [glove], 5)
	if still == null and side < 0 and wear.get("short", false) and not wear.has("gloves"):
		k.look(0.6).tube([elbow.lerp(hand, 0.82), elbow.lerp(hand, 0.9)], [0.0078, 0.0078], [Color("2f3338")], 8)
		k.bead(elbow.lerp(hand, 0.86) + Vector3(-0.0072, 0, 0), 0.0038, Color("dfe8ee"))
		k.look()


static func _head(k: ModelKit, wear: Dictionary) -> void:
	var skin: Color = wear.skin
	var warm := skin.lerp(Color("d9604a"), 0.2)
	var brow := Color("4a3020")
	k.on(ModelKit.Part.HEAD)
	# Skull, jaw, chin and cheeks.
	k.ball(Vector3(0, 0.205, 0), 0.0295, skin, 1.08, 1.0, 9, 14)
	k.ball(Vector3(0, 0.1905, -0.0058), 0.0222, skin, 0.88, 1.0, 6, 12)
	k.ball(Vector3(0, 0.1795, -0.0165), 0.0078, skin, 0.8, 1.0, 4, 8)
	for side: int in [-1, 1]:
		k.ball(Vector3(0.0148 * side, 0.1945, -0.0188), 0.0088, skin.lerp(warm, 0.45), 0.85, 1.0, 4, 8)
		# Ears with a darker inside.
		k.ball(Vector3(0.0292 * side, 0.2025, 0.002), 0.0068, skin.darkened(0.04), 1.3, 1.0, 4, 8)
		k.bead(Vector3(0.0332 * side, 0.2025, 0.0005), 0.0034, warm.darkened(0.12), 1.35)
		# Eyes: white, a coloured iris, a pupil, a spark of light and an eyelid.
		var eye := Vector3(0.0107 * side, 0.205, -0.0248)
		k.look(0.7).ball(eye, 0.0064, Color("fbfaf6"), 1.05, 1.0, 5, 9)
		k.ball(eye + Vector3(-0.0003 * side, 0, -0.0042), 0.0034, EYES[int(wear.get("eyes", 0)) % EYES.size()], 1.05, 1.0, 4, 8)
		k.bead(eye + Vector3(-0.0003 * side, 0, -0.0061), 0.0018, Color("14100d"))
		k.look(0, 0.7).bead(eye + Vector3(0.0009, 0.0016, -0.0069), 0.0008, Color.WHITE)
		k.look().ball(eye + Vector3(0, 0.0006, 0.0002), 0.0069, skin.darkened(0.07), 1.08, 0.34, 3, 9)
		if wear.get("lips", false):
			k.tube([eye + Vector3(-0.0055 * side, 0.0028, -0.0046), eye + Vector3(0, 0.0048, -0.0052), eye + Vector3(0.0068 * side, 0.0032, -0.0022)], [0.0007, 0.001, 0.0005], [Color("201612")], 4)
		k.tube([Vector3(0.0045 * side, 0.2142, -0.0292), Vector3(0.0105 * side, 0.2158, -0.0282), Vector3(0.0172 * side, 0.2138, -0.0243)], [0.0013, 0.0016, 0.0007], [brow], 5)
	# Nose with a bridge and nostrils.
	k.tube([Vector3(0, 0.2085, -0.0287), Vector3(0, 0.2025, -0.0315), Vector3(0, 0.1975, -0.0347)], [0.0021, 0.0027, 0.0041], [skin, skin, warm], 7)
	for side: int in [-1, 1]:
		k.bead(Vector3(0.0033 * side, 0.1964, -0.0325), 0.0025, warm)
	# A mouth with two lips and a small smile.
	var lips := Color("c4453f") if wear.get("lips", false) else skin.lerp(Color("a83a34"), 0.45)
	k.tube([Vector3(-0.0078, 0.1884, -0.0268), Vector3(-0.0028, 0.1874, -0.0292), Vector3(0, 0.187, -0.0294), Vector3(0.0028, 0.1874, -0.0292), Vector3(0.0078, 0.1884, -0.0268)], [0.0007, 0.0016, 0.0013, 0.0016, 0.0007], [lips.darkened(0.12)], 5)
	k.tube([Vector3(-0.0062, 0.187, -0.0268), Vector3(0, 0.1852, -0.0286), Vector3(0.0062, 0.187, -0.0268)], [0.0008, 0.002, 0.0008], [lips], 5)
