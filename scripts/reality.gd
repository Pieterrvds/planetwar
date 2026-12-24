class_name Reality
extends RefCounted
## Every planet comes from its own reality, with its own ground, sea, sky and building style.

const ALL := [
	{
		"name": "Terra", "accent": Color("5cc8ff"),
		"shore": Color("dcc698"), "low": Color("83a84f"), "wild": Color("4c8542"),
		"rock": Color("a8947c"), "snow": Color("e6edf3"), "scorch": Color("40342c"),
		"sea": Color("11608f"), "lava": 0.0, "caps": 1.0,
		"cloud": Color(1, 1, 1), "clouds": 0.75, "air": Color("5aa9ff"),
		"roof": Color("c9573f"), "roof2": Color("3d8fc9"),
		"wall": Color("f2efe6"), "wall2": Color("b9c4cd"), "dark": Color("4a5561"),
		"steel": Color("a3b0bb"), "stripe": Color("f0962e"), "window": Color("ffe08a"),
		"panel": Color("1f4f9e"), "trunk": Color("7a5636"), "leaf": Color("3f8a3a"), "tree": "pine",
		"skin": Color("e0ae88"), "suits": [Color("3d7fd1"), Color("e0633f"), Color("e8b23a"), Color("4fa866")],
		"shot": Color("ffb45a"), "laser": Color("58d0ff"),
	},
	{
		"name": "Ember", "accent": Color("ff7a45"),
		"shore": Color("8a5c48"), "low": Color("a8654c"), "wild": Color("8f4a3c"),
		"rock": Color("6e5552"), "snow": Color("d8b8a4"), "scorch": Color("2c2222"),
		"sea": Color("ff6a1c"), "lava": 1.0, "caps": 0.0,
		"cloud": Color(0.78, 0.56, 0.48), "clouds": 0.55, "air": Color("ff7038"),
		"roof": Color("a8322a"), "roof2": Color("d9822e"),
		"wall": Color("e0c4b0"), "wall2": Color("a37a6a"), "dark": Color("4c3535"),
		"steel": Color("9c8078"), "stripe": Color("ff7a2e"), "window": Color("ffc060"),
		"panel": Color("6b2430"), "trunk": Color("4a2c28"), "leaf": Color("c23a4a"), "tree": "spike",
		"skin": Color("c98d72"), "suits": [Color("d14a30"), Color("7d5a8a"), Color("e39a3a"), Color("a83248")],
		"shot": Color("ff5a2a"), "laser": Color("ff3b30"),
	},
	{
		"name": "Frost", "accent": Color("a9e6e0"),
		"shore": Color("c2dbe4"), "low": Color("cfe6ee"), "wild": Color("a3cbdc"),
		"rock": Color("8a9fb4"), "snow": Color("e8f1f7"), "scorch": Color("3c4854"),
		"sea": Color("13707f"), "lava": 0.0, "caps": 1.6,
		"cloud": Color(0.9, 0.97, 1.0), "clouds": 0.65, "air": Color("8fe3ea"),
		"roof": Color("3f8fb0"), "roof2": Color("6a6fc4"),
		"wall": Color("f4fafc"), "wall2": Color("b4cbd8"), "dark": Color("45586a"),
		"steel": Color("98aebd"), "stripe": Color("35b8b0"), "window": Color("ffeeb0"),
		"panel": Color("1c6a86"), "trunk": Color("6a6e78"), "leaf": Color("3aa39c"), "tree": "pine",
		"skin": Color("ecd0c0"), "suits": [Color("2fa3ad"), Color("e8eef2"), Color("7a6fd0"), Color("3f74c4")],
		"shot": Color("b8f4ff"), "laser": Color("62ffd8"),
	},
]
