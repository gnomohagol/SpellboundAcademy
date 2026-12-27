extends Node2D
const Regalia = preload("res://regalia.gd")
const DUEL = preload("res://art/duel.png")
const GEAR = preload("res://art/gear.png")
var pose = preload("res://cast_pose.gd").new()
var trail = preload("res://cast_pose.gd").new()

func cast(key,t):
	pose.sample(model,key,t)
	queue_redraw()

var model = -1
var kit = {}
var original
var clock := 0.0

func setup(game, equipment):
	model = game.menu.appearance(game.profile)
	original = game.actors.joints.Apprentice
	kit = equipment.duplicate()
	pose.sample(model,"",0)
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
	if model>=4:
		draw_lineage()
		draw_flourish()
		return
	var base = Vector2(-250,-490)
	var origin = Transform2D(0,base)
	draw_set_transform(base)
	var weapon = kit.weapon
	var armor = kit.armor
	if kit.cape!="":
		draw_set_transform_matrix(pose.cape)
		Regalia.cloak(self,kit.cape,Vector2(-87,-292),Vector2(327,310))
	draw_set_transform_matrix(pose.legs*origin)
	if kit.cape=="":
		cut([112,298,245,273,319,316,413,489,42,491,57,393])
		draw_set_transform_matrix(pose.cape*origin)
		cut([0,151,108,161,142,188,183,190,224,202,160,262,102,371,65,412,0,395])
	else:
		# Follow both boots and the inner seams to exclude the painted red cape.
		cut([110,359,165,314,266,297,330,341,413,489,294,485,292,395,267,370,230,346,175,394,145,414,109,490,44,489,72,416,84,397,111,384])
	draw_set_transform_matrix(pose.torso*origin)
	if kit.cape=="":
		cut([26,209,127,166,171,193,227,201,279,188,274,247,268,277,324,326,275,348,224,321,199,390,110,346,146,295,112,265,87,328,8,307])
	else:
		cut([22,208,127,166,171,193,227,201,279,188,274,247,268,277,324,326,275,348,241,318,212,389,158,358,111,357,143,329,139,320,153,295,125,307,115,290,110,267,137,243,115,230,89,217,76,247,53,238,23,253])
	draw_set_transform_matrix(pose.arm*origin)
	cut([235,205,269,187,309,194,365,177,379,205,348,226,311,269,287,278,257,260])
	draw_set_transform_matrix(pose.torso*origin)
	if armor!="":
		draw_texture_rect_region(GEAR,Rect2(125,161,205,158),Rect2(640 if armor.ends_with("bronce") else 0,640,640,640))
	if model == 0:
		draw_set_transform_matrix(pose.neck*Transform2D(0,Vector2(-.88,.88),0,base+Vector2(232,108+2*sin(clock*2))))
		var uv = PackedVector2Array()
		for p in original.uv: uv.append(p/original.texture.get_size())
		draw_polygon(Transform2D(0,-Vector2(1300,300))*original.polygon,PackedColorArray([Color.WHITE]),uv,original.texture)
	else:
		draw_set_transform_matrix(pose.neck*Transform2D(0,Vector2(-1,1),0,base+Vector2(232,108+2*sin(clock*2))))
		draw_texture_rect(preload("res://enrolment.gd").portrait(model),Rect2(-112,-108,224,224),false)
	draw_set_transform_matrix(pose.torso*origin)
	cut([130,189,159,191,217,201,246,199,279,187,288,190,249,223,227,234,137,215])
	draw_set_transform_matrix(pose.wrist)
	if weapon!="": draw_weapon(weapon)
	else: draw_starter()
	draw_set_transform_matrix(pose.arm*origin)
	cut([361,189,379,179,401,186,403,195,392,216,378,218,360,209])
	draw_flourish()

func draw_weapon(weapon):
	if weapon in Regalia.WEAPONS:
		Regalia.staff(self,weapon,clock)
	else:
		draw_texture_rect_region(GEAR,Rect2(-144,-241,288,295),Rect2(640,0,640,640))

func draw_lineage():
	var bodies = preload("res://lineage.gd")
	var n = model-4
	var factor = .417 if n==0 else .405
	var dims = bodies.REGIONS[n].size*factor
	var origin = Vector2(-bodies.COLLARS[n].x*factor,-dims.y+4)
	var collar = origin+bodies.COLLARS[n]*factor
	draw_set_transform_matrix(pose.cape)
	if kit.cape!="":
		var dims_cape = Vector2(285,300) if n==0 else Vector2(237,219)
		Regalia.cloak(self,kit.cape,collar+Vector2(-36,18),dims_cape)
	draw_set_transform_matrix(pose.wrist)
	if kit.weapon=="": draw_starter()
	else: draw_weapon(kit.weapon)
	var local = Transform2D(0,Vector2.ONE*factor,0,origin)
	var seam = 356 if n==0 else 324
	draw_set_transform_matrix(pose.legs*local)
	draw_texture_rect_region(bodies.ART,Rect2(0,seam,bodies.REGIONS[n].size.x,bodies.REGIONS[n].size.y-seam),Rect2(bodies.REGIONS[n].position+Vector2(0,seam),Vector2(bodies.REGIONS[n].size.x,bodies.REGIONS[n].size.y-seam)))
	draw_set_transform_matrix(pose.arm*local)
	var joint = 338 if n==0 else 339
	body_part(n,[joint,0,620,0,620,240,joint,240])
	draw_set_transform_matrix(pose.torso*local)
	body_part(n,[0,0,joint+12,0,joint+12,200,joint+68,262,joint+107,seam+34,0,seam+34])
	draw_set_transform_matrix(pose.torso)
	if kit.armor!="":
		var chest = Vector2(164,125) if n==0 else Vector2(185,124)
		draw_texture_rect_region(GEAR,Rect2(collar+Vector2(-chest.x*.46,-12),chest),Rect2(640 if kit.armor.ends_with("bronce") else 0,640,640,640))
	var head = 207 if n==0 else 222
	var head_offset = Vector2(3,2*sin(clock*2)) if n==0 else Vector2(2,22)
	draw_set_transform_matrix(pose.neck*Transform2D(.012*sin(clock*2) if n==1 else 0.0,Vector2(-1,1),0,collar+head_offset))
	draw_texture_rect(preload("res://enrolment.gd").portrait(model),Rect2(-head*.5,-head*.81,head,head),false)
	draw_set_transform(Vector2.ZERO)

func body_part(n,coords):
	var bodies = preload("res://lineage.gd")
	var pts = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in range(0,coords.size(),2):
		var v = Vector2(coords[i],coords[i+1])
		pts.append(v)
		uv.append((bodies.REGIONS[n].position+v)/Vector2(bodies.ART.get_size()))
	draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,bodies.ART)

func draw_starter():
	Regalia.staff(self,"",clock)

func draw_flourish():
	preload("res://relics.gd").wear(self)
	var magic = preload("res://luminous.gd")
	if pose.action in magic.KEYS:
		draw_set_transform_matrix(transform.affine_inverse())
		var chest = Vector2(0,-153 if model==5 else -224)
		magic.draw_cast(self,pose.action,pose.time,transform*pose.tip,transform*pose.torso*chest)
		return
	if pose.action not in ["nature","earth","fire"]: return
	var t = pose.time
	var end = .38 if pose.action=="fire" else .49
	var glow = smoothstep(0,.1,t)*(1-smoothstep(end-.09,end,t))
	if glow<=0: return
	draw_set_transform(Vector2.ZERO)
	var tint = Color(preload("res://spell_fx.gd").TINT[pose.action])
	var prev = pose.tip
	for i in range(1,21):
		trail.sample(model,pose.action,maxf(0,t-i*.005))
		var strength = glow*(1-i/21.0)
		var point = trail.tip
		if point.distance_squared_to(prev)>.1:
			draw_line(prev,point,Color(tint,strength*.46),38*strength,true)
			draw_line(prev,point,Color(tint.lightened(.55),strength),11*strength,true)
		var spark = point+Vector2(sin(i*13+t*34)*24,-i*2+cos(i*9+t*42)*18)
		draw_circle(spark,5*strength,Color(tint.lightened(.4),glow))
		prev = point
	draw_circle(pose.tip,46*glow,Color(tint,.25*glow))
	draw_circle(pose.tip,13*glow,Color("ffffcf",glow))
