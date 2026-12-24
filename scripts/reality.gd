class_name Reality
extends RefCounted
## Every planet comes from its own reality, with its own ground, sea, sky and building style.

const ALL := [
	{
		"name": "Terra", "accent": Color("5cc8ff"),
		"shore": Color("b9a57c"), "low": Color("5f7a3a"), "wild": Color("34562f"),
		"rock": Color("6d655c"), "snow": Color("dfe5ea"), "scorch": Color("1d1917"),
		"sea": Color("0c3a5e"), "lava": 0.0, "caps": 1.0,
		"cloud": Color(1, 1, 1), "clouds": 0.75, "air": Color("5aa9ff"),
		"wall": Color("c9cdd1"), "wall2": Color("8b949c"), "dark": Color("30363d"),
		"steel": Color("7d868f"), "stripe": Color("e08a2e"), "window": Color("ffd890"),
		"panel": Color("14294d"), "trunk": Color("4d3b2a"), "leaf": Color("2e4d2a"), "tree": "pine",
		"skin": Color("c99b78"), "suits": [Color("3f5f86"), Color("8a8f94"), Color("7a5a3c"), Color("4c6b4a")],
		"shot": Color("ffb45a"), "laser": Color("58d0ff"),
	},
	{
		"name": "Ember", "accent": Color("ff7a45"),
		"shore": Color("3a302c"), "low": Color("5a4038"), "wild": Color("41302d"),
		"rock": Color("292425"), "snow": Color("8d7c74"), "scorch": Color("0f0c0c"),
		"sea": Color("ff5a14"), "lava": 1.0, "caps": 0.0,
		"cloud": Color(0.42, 0.34, 0.32), "clouds": 0.55, "air": Color("ff7038"),
		"wall": Color("84716a"), "wall2": Color("5b4a46"), "dark": Color("241d1d"),
		"steel": Color("6b5c58"), "stripe": Color("d1421f"), "window": Color("ff9a4a"),
		"panel": Color("3a1a14"), "trunk": Color("1b1615"), "leaf": Color("2a2121"), "tree": "spike",
		"skin": Color("a87a68"), "suits": [Color("7a2f22"), Color("4a3b3b"), Color("8a5a2a"), Color("5b2020")],
		"shot": Color("ff5a2a"), "laser": Color("ff3b30"),
	},
	{
		"name": "Frost", "accent": Color("a9e6e0"),
		"shore": Color("8fa5b0"), "low": Color("a9bcc4"), "wild": Color("7f97a3"),
		"rock": Color("566470"), "snow": Color("eaf2f6"), "scorch": Color("232a30"),
		"sea": Color("123a48"), "lava": 0.0, "caps": 1.6,
		"cloud": Color(0.9, 0.97, 1.0), "clouds": 0.65, "air": Color("8fe3ea"),
		"wall": Color("aebfc8"), "wall2": Color("6f8792"), "dark": Color("22313a"),
		"steel": Color("7f959f"), "stripe": Color("2aa79b"), "window": Color("bff6ff"),
		"panel": Color("0f3440"), "trunk": Color("3c4247"), "leaf": Color("4e6b72"), "tree": "pine",
		"skin": Color("d8c2b6"), "suits": [Color("2f6f78"), Color("d5dde0"), Color("50606b"), Color("3a4b7a")],
		"shot": Color("b8f4ff"), "laser": Color("62ffd8"),
	},
]
