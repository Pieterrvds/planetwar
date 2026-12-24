class_name Reality
extends RefCounted
## Every planet comes from its own reality, with its own ground, sea, sky, plants and building style.
## You always live on the first one. Each match two of the others break through.
##
## Colours: shore to snow go from low to high ground. lava = how much the sea glows.
## water = more or less sea, size = bigger or smaller continents, peaks = height of the mountains.
## The last lines of each entry are what makes it different to fight against:
## gift adds to the planet's totals, the others are explained in BASE.

const BASE := {
	"caps": 0.0, "lava": 0.0, "water": 0.0, "size": 1.0, "peaks": 1.0, "clouds": 0.6, "cloud": Color(1, 1, 1),
	"dunes": 0.0, "ice": 0.0, "glitter": 0.0, "strata": 1.0, "rivers": 7, "road": Color("b59a72"), "birds": Color(0, 0, 0, 0),
	"veins": 0.0, "vein": Color.BLACK, "plates": 0.0, "lightning": 0.0,
	"trees": 1.0, "tree_size": 1.0, "rings": [], "moons": [],
	"wall": Color("f2efe6"), "wall2": Color("b9c4cd"), "dark": Color("4a5561"), "steel": Color("a3b0bb"),
	"window": Color("ffe08a"), "skin": Color("e0ae88"),
	"trait": "", "warning": "", "gift": {}, "likes": {},
	"shells": 1.0,  # damage of cannons and warships
	"beams": 1.0,  # damage of lasers
	"burn": 1.0,  # extra damage to buildings
	"domes": 1.0,  # strength of shields
	"poison": 0.0,  # energy lost with every hit
	"rage": 0.0,  # extra damage when nearly destroyed
	"fleet": 0,  # extra warships
}

static var ALL: Array[Dictionary] = [
	_make({
		"name": "Terra", "accent": Color("5cc8ff"),
		"birds": Color("f4f6f8"),
		"shore": Color("dcc698"), "low": Color("83a84f"), "wild": Color("4c8542"),
		"rock": Color("a8947c"), "snow": Color("e6edf3"), "scorch": Color("40342c"),
		"sea": Color("11608f"), "caps": 1.0, "clouds": 0.75, "air": Color("5aa9ff"),
		"roof": Color("c9573f"), "roof2": Color("3d8fc9"), "stripe": Color("f0962e"),
		"panel": Color("1f4f9e"), "trunk": Color("7a5636"), "leaf": Color("3f8a3a"), "tree": "pine",
		"suits": [Color("3d7fd1"), Color("e0633f"), Color("e8b23a"), Color("4fa866")],
		"shot": Color("ffb45a"), "laser": Color("58d0ff"),
	}),
	_make({
		"name": "Ember", "accent": Color("ff7a45"),
		"road": Color("4a3a36"), "rivers": 9,
		"shore": Color("8a5c48"), "low": Color("a8654c"), "wild": Color("8f4a3c"),
		"rock": Color("6e5552"), "snow": Color("d8b8a4"), "scorch": Color("2c2222"),
		"sea": Color("ff6a1c"), "lava": 1.0, "veins": 0.8, "vein": Color("ff5a14"),
		"cloud": Color(0.78, 0.56, 0.48), "clouds": 0.55, "air": Color("ff7038"),
		"roof": Color("a8322a"), "roof2": Color("d9822e"),
		"wall": Color("e0c4b0"), "wall2": Color("a37a6a"), "dark": Color("4c3535"),
		"steel": Color("9c8078"), "stripe": Color("ff7a2e"), "window": Color("ffc060"),
		"panel": Color("6b2430"), "trunk": Color("4a2c28"), "leaf": Color("c23a4a"), "tree": "spike",
		"skin": Color("c98d72"), "suits": [Color("d14a30"), Color("7d5a8a"), Color("e39a3a"), Color("a83248")],
		"shot": Color("ff5a2a"), "laser": Color("ff3b30"),
		"trait": "Fire shells: buildings burn 30% harder", "burn": 1.3,
		"warning": "Ember is a world of fire. Its shells set buildings ablaze, so keep a handyman ready!",
	}),
	_make({
		"name": "Frost", "accent": Color("a9e6e0"),
		"ice": 1.0, "strata": 0.6, "rivers": 5, "road": Color("8fa9b8"),
		"shore": Color("c2dbe4"), "low": Color("cfe6ee"), "wild": Color("a3cbdc"),
		"rock": Color("8a9fb4"), "snow": Color("e8f1f7"), "scorch": Color("3c4854"),
		"sea": Color("13707f"), "caps": 1.6, "moons": [[Color("cfe4ee"), 0.42]],
		"cloud": Color(0.9, 0.97, 1.0), "clouds": 0.65, "air": Color("8fe3ea"),
		"roof": Color("3f8fb0"), "roof2": Color("6a6fc4"),
		"wall": Color("f4fafc"), "wall2": Color("b4cbd8"), "dark": Color("45586a"),
		"steel": Color("98aebd"), "stripe": Color("35b8b0"), "window": Color("ffeeb0"),
		"panel": Color("1c6a86"), "trunk": Color("6a6e78"), "leaf": Color("3aa39c"), "tree": "pine",
		"skin": Color("ecd0c0"), "suits": [Color("2fa3ad"), Color("e8eef2"), Color("7a6fd0"), Color("3f74c4")],
		"shot": Color("b8f4ff"), "laser": Color("62ffd8"),
		"trait": "Thick ice: takes 10% less damage", "gift": {"armour": 0.1},
		"warning": "Frost is covered in ice, metres thick. We will need heavy weapons to crack it.",
	}),
	_make({
		"name": "Verdis", "accent": Color("8be04e"),
		"rivers": 9, "road": Color("9a7a4e"), "birds": Color("ff5a3a"),
		"shore": Color("b7c06a"), "low": Color("4fae3c"), "wild": Color("1f7d3a"),
		"rock": Color("6f7f52"), "snow": Color("b6d97a"), "scorch": Color("33301f"),
		"sea": Color("0f7d63"), "clouds": 0.7, "cloud": Color(0.93, 1.0, 0.9), "air": Color("a6f27a"), "size": 0.85,
		"roof": Color("7a4fa0"), "roof2": Color("d98f2b"), "stripe": Color("c9e23a"),
		"wall": Color("e8ecd2"), "wall2": Color("a9b98a"), "dark": Color("3d4a34"),
		"panel": Color("1d6b4a"), "trunk": Color("6a4a30"), "leaf": Color("2f9a34"), "tree": "jungle", "trees": 1.7,
		"tree_size": 1.25, "suits": [Color("c4622d"), Color("8bbf3f"), Color("e6d05a"), Color("5a7fc0")],
		"shot": Color("c8ff5a"), "laser": Color("7dff6a"),
		"trait": "Living planet: heals itself", "gift": {"repair": 1.4},
		"warning": "Verdis is one giant living jungle. It heals its own wounds, so don't give it time to rest.",
	}),
	_make({
		"name": "Zahara", "accent": Color("ffcf5a"),
		"dunes": 1.0, "rivers": 3, "road": Color("8f6238"),
		"shore": Color("f0d9a0"), "low": Color("e3b566"), "wild": Color("cf8f45"),
		"rock": Color("b0683c"), "snow": Color("f3d7a8"), "scorch": Color("4d3322"),
		"sea": Color("1f9c9a"), "water": -0.13, "peaks": 1.25, "clouds": 0.25, "cloud": Color(1.0, 0.92, 0.78),
		"air": Color("ffd08a"), "rings": [Color("e8c48a"), Color("b98a55"), Color("f4e2bc")],
		"roof": Color("2f8f9c"), "roof2": Color("c4552f"), "stripe": Color("d9a22e"),
		"wall": Color("f5e2bd"), "wall2": Color("d3ab78"), "dark": Color("5b4334"),
		"panel": Color("264f8a"), "trunk": Color("5d8a45"), "leaf": Color("4f9a4a"), "tree": "cactus", "trees": 0.6,
		"skin": Color("b57a52"), "suits": [Color("f0ead8"), Color("c4552f"), Color("2f8f9c"), Color("e0b04a")],
		"shot": Color("ffd25a"), "laser": Color("ffb02e"),
		"trait": "Rich mines: earns 20% more ore", "gift": {"ore_share": 0.2}, "likes": {Balance.Kind.MINE: 1.5},
		"warning": "Zahara looks empty, but the sand is full of ore. It will out-build us if we wait too long.",
	}),
	_make({
		"name": "Thalassa", "accent": Color("35e0d0"),
		"rivers": 6, "road": Color("e8d3a0"), "birds": Color("ffffff"),
		"shore": Color("f6e7bf"), "low": Color("7ccf72"), "wild": Color("3fa86a"),
		"rock": Color("d9a08c"), "snow": Color("fff3dc"), "scorch": Color("4a4038"),
		"sea": Color("0a93b8"), "water": 0.075, "size": 1.35, "peaks": 0.7, "clouds": 0.55, "air": Color("6ff0ff"),
		"moons": [[Color("f0e6d2"), 0.3], [Color("9fd8e0"), 0.2]],
		"roof": Color("ff7f6a"), "roof2": Color("2fb5c4"), "stripe": Color("ffd24a"),
		"wall": Color("fdf6e8"), "wall2": Color("bfe0dc"), "dark": Color("2f5966"),
		"panel": Color("0f6f9a"), "trunk": Color("9a744a"), "leaf": Color("38b05a"), "tree": "palm",
		"suits": [Color("ff7f6a"), Color("2fb5c4"), Color("ffd24a"), Color("fdf6e8")],
		"shot": Color("7affea"), "laser": Color("4affd8"),
		"trait": "Sea power: a much larger fleet", "fleet": 3, "likes": {Balance.Kind.SHIP: 2.6},
		"warning": "Thalassa is all ocean. Look out for its warships, they keep moving and are hard to hit!",
	}),
	_make({
		"name": "Toxis", "accent": Color("b6ff2e"),
		"rivers": 8, "road": Color("4a3a52"),
		"shore": Color("8f7a9a"), "low": Color("7a5a8c"), "wild": Color("5d3f78"),
		"rock": Color("6b6470"), "snow": Color("cdb6d8"), "scorch": Color("2a2430"),
		"sea": Color("8fe01e"), "lava": 0.75, "veins": 0.35, "vein": Color("a6ff2e"),
		"clouds": 0.7, "cloud": Color(0.82, 0.95, 0.5), "air": Color("b4ff4a"),
		"roof": Color("7dbb2c"), "roof2": Color("a04fc4"), "stripe": Color("f0e02e"),
		"wall": Color("dcd3e2"), "wall2": Color("9f8fb0"), "dark": Color("41364d"), "steel": Color("93a08a"),
		"window": Color("d8ff6a"), "panel": Color("4d2f86"), "trunk": Color("d9cfc0"), "leaf": Color("c43fae"),
		"tree": "mushroom", "tree_size": 1.2, "skin": Color("b9c795"),
		"suits": [Color("f0e02e"), Color("7dbb2c"), Color("a04fc4"), Color("e07a2e")],
		"shot": Color("b6ff2e"), "laser": Color("d06aff"),
		"trait": "Poison: every hit drains energy", "poison": 1.6,
		"warning": "Toxis fires poison. Every hit eats away our energy, so build more power than you need!",
	}),
	_make({
		"name": "Prisma", "accent": Color("ff8af0"),
		"glitter": 1.0, "rivers": 5, "road": Color("6a4fa0"),
		"shore": Color("e6c8ee"), "low": Color("c79be0"), "wild": Color("9a78d6"),
		"rock": Color("7a70b8"), "snow": Color("fbe6ff"), "scorch": Color("3a2f52"),
		"sea": Color("3d56d8"), "peaks": 1.3, "veins": 0.5, "vein": Color("ff7af0"),
		"clouds": 0.4, "cloud": Color(1.0, 0.88, 1.0), "air": Color("e49aff"),
		"rings": [Color("ff9af2"), Color("8fb4ff"), Color("ffe0ff")],
		"roof": Color("5a62e0"), "roof2": Color("e85ac0"), "stripe": Color("6af0ff"),
		"wall": Color("faf0ff"), "wall2": Color("c6b8ea"), "dark": Color("453d70"),
		"panel": Color("5a2fb0"), "trunk": Color("8f8ae0"), "leaf": Color("ff7ae0"), "tree": "crystal",
		"skin": Color("d9b8e8"), "suits": [Color("6af0ff"), Color("e85ac0"), Color("faf0ff"), Color("5a62e0")],
		"shot": Color("ff9af2"), "laser": Color("ff5af0"),
		"trait": "Crystal lenses: lasers hit 35% harder", "beams": 1.35, "likes": {Balance.Kind.LASER: 1.8},
		"warning": "Prisma is made of crystal, a perfect lens. Its lasers are the strongest I have ever measured.",
	}),
	_make({
		"name": "Umbra", "accent": Color("9a7bff"),
		"glitter": 0.35, "rivers": 8, "road": Color("7a86c8"),
		"shore": Color("4b4a72"), "low": Color("3d4270"), "wild": Color("2c3560"),
		"rock": Color("5a5f86"), "snow": Color("8f9ad0"), "scorch": Color("14121f"),
		"sea": Color("18d0e8"), "lava": 0.85, "veins": 1.0, "vein": Color("2ee8ff"),
		"clouds": 0.3, "cloud": Color(0.6, 0.62, 0.95), "air": Color("7f6bff"),
		"moons": [[Color("8f7bff"), 0.5]],
		"roof": Color("7a3fe0"), "roof2": Color("1fb0c8"), "stripe": Color("ff4ad0"),
		"wall": Color("a8aed0"), "wall2": Color("6f77a6"), "dark": Color("2a2c48"), "steel": Color("7f88b0"),
		"window": Color("7af6ff"), "panel": Color("3a1f9a"), "trunk": Color("6a5fb0"), "leaf": Color("3af0ff"),
		"tree": "lantern", "tree_size": 1.15, "skin": Color("9aa0c8"),
		"suits": [Color("ff4ad0"), Color("7af6ff"), Color("7a3fe0"), Color("d8dcf0")],
		"shot": Color("a67bff"), "laser": Color("4af0ff"),
		"trait": "Shadow shields: domes are 60% stronger", "domes": 1.6, "likes": {Balance.Kind.SHIELD: 1.6},
		"warning": "Umbra hides behind very strong shields. Lasers with the Phase upgrade slip right through.",
	}),
	_make({
		"name": "Ferrum", "accent": Color("ff9d4a"),
		"rivers": 0, "strata": 0.3, "road": Color("3f4348"),
		"shore": Color("8d8a86"), "low": Color("a77b56"), "wild": Color("7d8690"),
		"rock": Color("6c7178"), "snow": Color("c9ced2"), "scorch": Color("26262a"),
		"sea": Color("26303c"), "peaks": 0.6, "plates": 1.0, "veins": 0.3, "vein": Color("ff8a2e"),
		"clouds": 0.45, "cloud": Color(0.72, 0.68, 0.64), "air": Color("ffb27a"),
		"rings": [Color("8f959c"), Color("5f666e"), Color("c98a4a")],
		"roof": Color("b5652c"), "roof2": Color("55707f"), "stripe": Color("ffc02e"),
		"wall": Color("c9cbcc"), "wall2": Color("8d949a"), "dark": Color("3a3f45"), "steel": Color("8f9aa2"),
		"window": Color("ffb04a"), "panel": Color("24485c"), "trunk": Color("7d868e"), "leaf": Color("ff8a2e"),
		"tree": "mast", "skin": Color("b0b8bd"),
		"suits": [Color("b5652c"), Color("55707f"), Color("ffc02e"), Color("6a7178")],
		"shot": Color("ffa23a"), "laser": Color("ff6a3a"),
		"trait": "Steel world: buildings are 30% tougher", "gift": {"tough": 0.3}, "likes": {Balance.Kind.CANNON: 1.3},
		"warning": "Ferrum is one huge machine. Its buildings are plated with steel. Aim for one target at a time.",
	}),
	_make({
		"name": "Sakura", "accent": Color("ff9ec4"),
		"rivers": 7, "road": Color("cdb49a"), "birds": Color("fff4f8"),
		"shore": Color("f2e2c8"), "low": Color("9ccf86"), "wild": Color("e79abb"),
		"rock": Color("9c97a0"), "snow": Color("fff0f5"), "scorch": Color("453338"),
		"sea": Color("2f8fae"), "clouds": 0.7, "cloud": Color(1.0, 0.95, 0.97), "air": Color("ffc0d8"),
		"moons": [[Color("ffe6c4"), 0.38]],
		"roof": Color("3a4a6a"), "roof2": Color("c8384a"), "stripe": Color("e8485e"),
		"wall": Color("fff8ef"), "wall2": Color("d8c3b0"), "dark": Color("4a3a3c"),
		"panel": Color("2f5a8a"), "trunk": Color("6a4638"), "leaf": Color("ff9ec4"), "tree": "blossom", "trees": 1.35,
		"tree_size": 1.1, "skin": Color("f0c8a4"),
		"suits": [Color("c8384a"), Color("3a4a6a"), Color("fff8ef"), Color("e79abb")],
		"shot": Color("ffc0d8"), "laser": Color("ff5a8a"),
		"trait": "Perfect aim: hits its target more often", "gift": {"accuracy_share": 0.14},
		"warning": "Don't let the blossoms fool you. The gunners of Sakura hardly ever miss.",
	}),
	_make({
		"name": "Tempest", "accent": Color("7fb0ff"),
		"rivers": 9, "road": Color("6a6258"), "birds": Color("3a4450"),
		"shore": Color("8f9a9c"), "low": Color("5f8a80"), "wild": Color("456f78"),
		"rock": Color("6a7684"), "snow": Color("d6e0ea"), "scorch": Color("2b3036"),
		"sea": Color("1d4676"), "peaks": 1.35, "caps": 0.6, "clouds": 1.0, "cloud": Color(0.7, 0.77, 0.88),
		"air": Color("86b4ff"), "lightning": 1.0,
		"roof": Color("2c5fa8"), "roof2": Color("e0b52e"), "stripe": Color("ffe14a"),
		"wall": Color("dfe6ec"), "wall2": Color("94a6b6"), "dark": Color("36424f"),
		"panel": Color("1a3f8a"), "trunk": Color("54483e"), "leaf": Color("3f7f6a"), "tree": "bent",
		"suits": [Color("ffe14a"), Color("2c5fa8"), Color("dfe6ec"), Color("4f8f86")],
		"shot": Color("9fd0ff"), "laser": Color("fff06a"),
		"trait": "Endless storm: weapons reload 12% faster", "gift": {"reload_cut": 0.12},
		"likes": {Balance.Kind.WIND: 2.0},
		"warning": "Tempest is one endless thunderstorm. It charges its weapons with lightning and fires faster.",
	}),
	_make({
		"name": "Ossia", "accent": Color("ff5a6a"),
		"dunes": 0.45, "rivers": 6, "road": Color("8a7a66"),
		"shore": Color("d9cbb0"), "low": Color("cfc0a4"), "wild": Color("a89a84"),
		"rock": Color("857a6e"), "snow": Color("f4ecda"), "scorch": Color("3a2626"),
		"sea": Color("a3162a"), "lava": 0.25, "peaks": 1.2, "clouds": 0.35, "cloud": Color(0.95, 0.8, 0.76),
		"air": Color("ff8a80"), "rings": [Color("d9cbb0"), Color("a33a40")],
		"roof": Color("7d1f2c"), "roof2": Color("4a4a56"), "stripe": Color("ff5a4a"),
		"wall": Color("efe6d2"), "wall2": Color("b5a88e"), "dark": Color("3d2f30"),
		"window": Color("ff9a6a"), "panel": Color("5a1c34"), "trunk": Color("e8dcc2"), "leaf": Color("f2e8d0"),
		"tree": "rib", "trees": 0.8, "tree_size": 1.3, "skin": Color("cbb8a4"),
		"suits": [Color("7d1f2c"), Color("efe6d2"), Color("4a4a56"), Color("c4483a")],
		"shot": Color("ff6a5a"), "laser": Color("ff2a4a"),
		"trait": "Rage: hits harder the more it is hurt", "rage": 0.6,
		"warning": "Ossia is a graveyard that fights back. The closer it is to the end, the harder it hits.",
	}),
]


static func _make(own: Dictionary) -> Dictionary:
	return own.merged(BASE)


## Two different enemies, and not the ones from last time when it can be helped.
static func draw_enemies(last: Array = []) -> Array[int]:
	var pool: Array[int] = []
	for i in range(1, ALL.size()):
		if not float(i) in last and not i in last:
			pool.append(i)
	pool.shuffle()
	return [pool[0], pool[1]]
