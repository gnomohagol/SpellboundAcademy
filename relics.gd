extends RefCounted

const NAMES = ["Briar Bracer","Tower Pauldron","Glacier Pendant","Ember Belt","Midnight Crown","Tidal Pearl","Sun Sigil","Scarab Seal","Verdant Pin","Titan Gear"]
const BONUS = ["+2 attack","+1 defence","+1 mana","+3 attack","+1 defence  ·  +1 mana","+1 mana","+3 attack","+2 defence","+2 attack  ·  +1 mana","+3 attack  ·  +1 defence"]
const GEMS = ["69f389","99bdff","51edff","ff7136","dc91ff","53ffec","ffbd41","2aefca","f6a2ff","ffae55"]
const GOLD = Color("ffc957")
const RIM = Color("51253b")

static func plate(d,points,c):
	var path = PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(Vector2(points[i],points[i+1]))
	d.draw_colored_polygon(path,c)
	path.append(path[0])
	d.draw_polyline(path,RIM,5,true)
	d.draw_polyline(path,GOLD,2.4,true)

static func jewel(d,i,r):
	var c = Color(GEMS[i])
	d.draw_circle(Vector2.ZERO,r+4,RIM)
	d.draw_circle(Vector2.ZERO,r+2,GOLD)
	d.draw_circle(Vector2.ZERO,r,c.darkened(.44))
	d.draw_circle(Vector2(0,-r*.22),r*.76,c)
	d.draw_circle(Vector2(-r*.25,-r*.48),r*.29,Color.WHITE)

static func wear(d):
	var items = d.kit.get("relics",[])
	if items.is_empty(): return
	var short = d.model==5
	var elf = d.model==4
	var pose = d.pose
	if 0 in items:
		var hand = Vector2(87,-204) if short else Vector2(101,-286 if elf else -280)
		d.draw_set_transform_matrix(pose.arm*Transform2D(-.21,hand))
		plate(d,[-15,-17,13,-21,14,19,-15,14],Color("276144"))
		jewel(d,0,7)
	if 1 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(-.25,Vector2(-56,-183 if short else (-274 if elf else -264))))
		plate(d,[-33,8,-22,-12,0,-20,23,-12,31,9,7,18,-16,18],Color("5772a3"))
		d.draw_line(Vector2(-21,6),Vector2(18,6),GOLD,3,true)
		jewel(d,1,7)
	if 2 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(0,Vector2(16,-150 if short else (-241 if elf else -238))))
		d.draw_polyline(PackedVector2Array([Vector2(-33,-33),Vector2.ZERO,Vector2(21,-32)]),GOLD,3,true)
		plate(d,[0,-17,14,0,0,23,-14,0],Color("146a9e"))
		jewel(d,2,8)
	if 3 in items:
		var w = 42 if elf else 55
		d.draw_set_transform_matrix(pose.torso*Transform2D(.04,Vector2(0,-112 if short else -183)))
		plate(d,[-w,-12,0,-7,w,-11,w,6,0,12,-w,6],Color("8b3225"))
		jewel(d,3,11)
	if 4 in items:
		var anchor = Vector2(0,-427)
		if elf: anchor = Vector2(0,-433)
		if short: anchor = Vector2(0,-302)
		d.draw_set_transform_matrix(pose.neck*Transform2D(-.08,anchor))
		plate(d,[-46,9,-53,-31,-25,-14,-19,-39,0,-19,20,-42,28,-15,52,-29,43,10,0,16],Color("bc7026"))
		d.draw_line(Vector2(-43,2),Vector2(41,2),Color("fff594"),5,true)
		jewel(d,4,10)

	if 5 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(0,Vector2(-35,-109 if short else -174)))
		d.draw_arc(Vector2(0,-2),15,0,PI,20,GOLD,3,true)
		jewel(d,5,8)
	if 6 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(0,Vector2(-28,-158 if short else -232)))
		for i in 8:
			var ray = Vector2.from_angle(i*PI/4)
			d.draw_line(ray*10,ray*18,GOLD,4,true)
		jewel(d,6,9)

	if 7 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(.1,Vector2(31,-109 if short else -176)))
		plate(d,[-15,-10,0,-6,15,-10,13,3,0,14,-13,3],Color("306862"))
		jewel(d,7,6)
	if 8 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(.1,Vector2(45,-160 if short else -246)))
		for k in 5: d.draw_circle(Vector2.from_angle(k*TAU/5)*9,6,Color("d554aa"))
		jewel(d,8,5)
	if 9 in items:
		d.draw_set_transform_matrix(pose.torso*Transform2D(-.1,Vector2(-55,-147 if short else -224)))
		for k in 8:
			var ray = Vector2.from_angle(k*TAU/8)
			d.draw_line(ray*10,ray*18,GOLD,7,true)
		jewel(d,9,10)
