extends RefCounted

const ART = preload("res://art/bodies.png")
const REGIONS = [Rect2(184,80,617,787),Rect2(1040,276,585,585)]
const COLLARS = [Vector2(252,53),Vector2(247,51)]
const HANDS = [Vector2(575,63),Vector2(531,53)]

static func body(index):
	var tex = AtlasTexture.new()
	tex.atlas = ART
	tex.region = REGIONS[index-4]
	tex.filter_clip = true
	return tex
