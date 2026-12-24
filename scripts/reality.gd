class_name Reality
extends RefCounted
## Each planet comes from its own reality, with its own colours.

const EARTH := {
	"name": "Your planet",
	"water": Color("3aa7e0"), "sand": Color("f2d98b"), "grass": Color("6fcf4c"),
	"hill": Color("4aa83f"), "peak": Color("dfe8f2"), "scorch": Color("4a3428"),
	"wall": Color("fff1d6"), "roof": Color("ef5b45"), "door": Color("7a4a2b"),
	"metal": Color("59667f"), "trim": Color("ffcf3f"), "panel": Color("2450a8"),
	"trunk": Color("8a5a34"), "leaf": Color("2f8f3a"), "skin": Color("ffcf9e"),
	"shirts": [Color("ff6b4a"), Color("ffd23f"), Color("4f7bff"), Color("ffffff")],
	"air": Color(0.45, 0.8, 1.0), "shot": Color("ffd34d"),
}

const EMBER := {
	"name": "Enemy planet",
	"water": Color("ff8a2b"), "sand": Color("5b3a66"), "grass": Color("a14ad0"),
	"hill": Color("7a33ad"), "peak": Color("ffb3f0"), "scorch": Color("22122e"),
	"wall": Color("d9c6ff"), "roof": Color("2fc7b0"), "door": Color("3a2150"),
	"metal": Color("3f3355"), "trim": Color("ff5f8a"), "panel": Color("12877f"),
	"trunk": Color("40294f"), "leaf": Color("ff5f8a"), "skin": Color("9df2a0"),
	"shirts": [Color("2b1b3d"), Color("ff5f8a"), Color("2fc7b0"), Color("f0e6ff")],
	"air": Color(1.0, 0.45, 0.85), "shot": Color("ff5fb0"),
}
