extends Node2D
const DUEL = preload("res://art/duel.png")
const GEAR = preload("res://art/gear.png")
var model = -1
var kit = {}
var original
var clock := 0.0

func setup(game, equipment):
	model = game.menu.appearance(game.profile)
	original = game.actors.joints.Apprentice
	kit = equipment.duplicate()
	queue_redraw()

func _process(dt):
	if is_visible_in_tree():
		clock += dt
		queue_redraw()

func cut(coords, tint=Color.WHITE):
	var pts = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in range(0,coords.size(),2):
		var v = Vector2(coords[i],coords[i+1])
		pts.append(v)
		uv.append(v/Vector2(1000,500))
	draw_polygon(pts,PackedColorArray([tint]),uv,DUEL)

func _draw():
	if not original: return
	var base = Vector2(-250,-490)
	draw_set_transform(base)
	var weapon = kit.weapon
	var armor = kit.armor
	if weapon=="":
		cut([359,194,324,49,492,0,500,0,500,176,348,356,322,345,353,245])
	cut([0,151,108,161,142,188,183,190,224,202,268,187,309,194,369,180,377,216,312,272,283,265,280,288,319,327,326,349,365,393,411,488,0,493])
	if kit.cape!="":
		var progress = preload("res://progress.gd")
		var index = progress.CLOAKS.find(kit.cape)
		var tint = Color("665aff") if index<0 else Color(progress.CLOAK_COLOURS[index])
		cut([0,260,116,227,150,246,112,265,126,299,104,371,66,407,0,379],tint)
		if index>=0:
			var centre = Vector2(63,312)
			for j in range(5+index):
				var angle = TAU*j/(5+index)+clock*.25
				var ray = Vector2.from_angle(angle)
				draw_line(centre+ray*10,centre+ray*28,tint.lightened(.55),3,true)
			draw_circle(centre,7,Color.WHITE)
		for i in 12:
			var p = Vector2(30+i*7,320+35*sin(i*2.7)-i*3)
			var r = 3+sin(clock*3+i)
			draw_line(p-Vector2(r,0),p+Vector2(r,0),Color.GOLD,2)
			draw_line(p-Vector2(0,r*1.6),p+Vector2(0,r*1.6),Color.GOLD,2)
	if armor!="":
		draw_texture_rect_region(GEAR,Rect2(125,161,205,158),Rect2(640 if armor.ends_with("bronce") else 0,640,640,640))
	if model == 0:
		draw_set_transform(base+Vector2(232,108+2*sin(clock*2)),0,Vector2(-.88,.88))
		var uv = PackedVector2Array()
		for p in original.uv: uv.append(p/original.texture.get_size())
		draw_polygon(Transform2D(0,-Vector2(1300,300))*original.polygon,PackedColorArray([Color.WHITE]),uv,original.texture)
	else:
		draw_set_transform(base+Vector2(232,108+2*sin(clock*2)),0,Vector2(-1,1))
		draw_texture_rect(preload("res://enrolment.gd").portrait(model),Rect2(-112,-108,224,224),false)
	draw_set_transform(base)
	cut([130,189,159,191,217,201,246,199,279,187,288,190,249,223,227,234,137,215])
	if weapon!="":
		draw_set_transform(base+Vector2(383,200),.36)
		if weapon.begins_with("Bastón de "):
			var gem = Color.WHITE
			for info in preload("res://battle.gd").ELEMENTS.values():
				if weapon=="Bastón de "+info[0]: gem = Color(info[3])
			draw_line(Vector2(0,151),Vector2(0,-153),Color("452a27"),17,true)
			draw_line(Vector2(-3,149),Vector2(-3,-152),Color("d99a51"),5,true)
			for y in [-133,-120,132,142]:
				draw_line(Vector2(-10,y),Vector2(10,y),Color("ffd785"),6,true)
			var c = Vector2(0,-169)
			draw_circle(c,40,Color(gem,.18))
			draw_arc(c,29,0,TAU,48,Color("ffcf78"),5,true)
			draw_colored_polygon(PackedVector2Array([c+Vector2.UP*37,c+Vector2.RIGHT*20,c+Vector2.DOWN*32,c+Vector2.LEFT*20]),gem)
			draw_line(c+Vector2(-10,0),c+Vector2(0,-22),Color.WHITE,4,true)
		elif weapon=="Bastón lunar":
			draw_texture_rect_region(GEAR,Rect2(-162,-204,324,371),Rect2(0,0,640,640))
		else:
			draw_texture_rect_region(GEAR,Rect2(-144,-241,288,295),Rect2(640,0,640,640))
	draw_set_transform(base)
	cut([361,189,379,179,401,186,403,195,392,216,378,218,360,209])
