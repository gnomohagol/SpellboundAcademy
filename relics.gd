extends RefCounted

const NAMES = ["Briar Bracer","Tower Pauldron","Glacier Pendant","Ember Belt","Midnight Crown","Tidal Pearl","Sun Sigil","Scarab Seal","Verdant Pin","Titan Gear"]
const BONUS = ["+2 attack","+1 defence","+1 mana","+3 attack","+1 defence  ·  +1 mana","+1 mana","+3 attack","+2 defence","+2 attack  ·  +1 mana","+3 attack  ·  +1 defence"]
const ART = preload("res://art/relics.png")

static func cell(i):
	return Rect2(256*(i%5),256*(i/5),256,256)

static func icon(i):
	var tex = AtlasTexture.new()
	tex.atlas = ART
	tex.region = cell(i)
	tex.filter_clip = true
	return tex

static func wear(d):
	var short = d.model==5
	var elf = d.model==4
	var poses = d.pose
	var anchors = [
		Vector2(87,-204) if short else Vector2(101,-286 if elf else -280),
		Vector2(-56,-183 if short else (-274 if elf else -264)),
		Vector2(16,-150 if short else (-241 if elf else -238)),
		Vector2(0,-112 if short else -183),
		Vector2(0,-312 if short else (-443 if elf else -437)),
		Vector2(-35,-109 if short else -174), Vector2(-28,-158 if short else -232),
		Vector2(31,-109 if short else -176), Vector2(45,-160 if short else -246),
		Vector2(-55,-147 if short else -224)]
	var sizes = [Vector2(46,46),Vector2(69,54),Vector2(46,46),Vector2(92 if elf else 116,59),
		Vector2(119,103),Vector2(32,32),Vector2(37,37),Vector2(33,33),Vector2(34,34),Vector2(39,39)]
	var angles = [-.21,-.25,0,.04,-.08,0,0,.1,.1,-.1]
	for i in d.kit.get("relics",[]):
		if i<0 or i>=NAMES.size(): continue
		var joint = poses.arm if i==0 else (poses.neck if i==4 else poses.torso)
		d.draw_set_transform_matrix(joint*Transform2D(angles[i],anchors[i]))
		if i==2:
			d.draw_polyline(PackedVector2Array([Vector2(-33,-33),Vector2.ZERO,Vector2(21,-32)]),Color("ffc957"),3,true)
		d.draw_texture_rect_region(ART,Rect2(-sizes[i]*.5,sizes[i]),cell(i))
	d.draw_set_transform(Vector2.ZERO)
