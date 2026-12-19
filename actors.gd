extends "res://rig.gd"
# Capa ilustrada independiente, bajo los controles de la academia.
var energy = JSON.parse_string(FileAccess.get_file_as_string("res://speech.json"))
var clock := 0.0
var mouth := 0.0
var cheer := 10.0
var response := 0.0
var student_mouth := 0.0
var companion: Texture2D
var pet_size = 0
func show_pet(id,stage):
	for part in ["Dragon","Wing","PetBody"]:
		joints[part].visible = id==""
	companion = null if id=="" else preload("res://nursery.gd").icon(id,stage)
	pet_size = [99,128,154,177][maxi(0,stage)]

const GNOME_OFFSET = Vector2(10,25)
var model := 0
var face := Sprite2D.new()
var costume := Sprite2D.new()
var backdrop: Polygon2D
var desk: Polygon2D
var wand := Node2D.new()
var veil: Sprite2D
var reveal_time := 0.0

func unveil():
	veil = face.duplicate()
	veil.scale = Vector2(.35,.35)
	veil.texture = preload("res://art/hood.svg")
	veil.position = Vector2(1185,168)
	veil.visible = true
	for layer in [veil, face, joints.Apprentice]:
		layer.material = ShaderMaterial.new()
		layer.material.shader = preload("res://art/unveil.gdshader")
		layer.material.set_shader_parameter("reveal", layer != veil)
		layer.material.set_shader_parameter("offset", layer.position - veil.position if layer != joints.Apprentice else -veil.position)
		layer.material.set_shader_parameter("scale_factor", 1.0 if layer == joints.Apprentice else layer.scale.x)
	joints.Apprentice.add_child(veil)
	reveal_time = 0.0

func stop_reveal():
	if veil:
		face.material = null
		joints.Apprentice.material = null
		veil.queue_free()
		veil = null

func draw_magic():
	var t := reveal_time
	draw_set_transform_matrix(joints.Apprentice.transform)
	# Chispas que salen del borde de la tela y ascienden en espiral.
	for i in 115:
		var birth := 0.12 + 0.87 * i / 115.0
		var age := (t-birth)/(0.68+0.27*sin(i*3.1))
		if age <= 0 or age >= 1: continue
		var angle := i*2.4 + age*1.7
		var pos := Vector2(1304 + (85+age*86)*cos(angle), 393-202*birth-110*age+27*sin(angle))
		var intensity := sin(PI*age)
		var gold := Color("ffbe37") if i%3 else Color("fff5bf")
		gold.a = intensity
		if i%4 == 0:
			star(pos, (7+i%7)*intensity, gold)
		else:
			draw_circle(pos, 3.2*intensity, gold, true, -1, true)
	for i in 2:
		var u := clampf((t-0.09*i)/1.22,0,1)
		var a := u*TAU*1.6+i*PI
		var pt := Vector2(1304+114*cos(a),390-202*u+25*sin(a))
		star(pt, 21*sin(PI*u),Color("fff1a3"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _ready():
	super()
	backdrop = layer("CostumeRoom",[1130,156,1580,156,1626,565,1600,751,1378,751,1358,682,1122,613],ROOM)
	move_child(backdrop,joints.RoomRight.get_index()+1)
	costume.centered = false
	costume.show_behind_parent = true
	add_child(costume)
	move_child(costume,joints.Apprentice.get_index())
	wand.show_behind_parent = true
	add_child(wand)
	move_child(wand,costume.get_index())
	wand.draw.connect(draw_wand)
	desk = layer("DeskFront",[1080,620,1201,618,1233,623,1262,635,1284,654,1306,651,1327,659,1330,676,1354,688,1398,697,1433,712,1455,741,1457,763,1440,798,1422,858,1080,837],ROOM)
	move_child(desk,joints.Apprentice.get_index())
	joints.Apprentice.add_child(face)
	face.centered = false
	face.scale = Vector2(0.35,0.35)
	face.position = Vector2(1185,168)
	face.hide()

func draw_wand():
	wand.draw_line(Vector2(0,-95),Vector2(0,57),Color("492a1a"),13,true)
	wand.draw_line(Vector2(-2,-95),Vector2(-2,56),Color("df9a41"),4,true)
	wand.draw_arc(Vector2(0,-101),16,0,TAU,32,Color("ffd478"),4,true)
	preload("res://spell_fx.gd").crystal(wand,Vector2(0,-101),Vector2.UP*22,11,Color("6fffff"))

func set_model(index):
	if index != model: stop_reveal()
	model = index
	costume.visible = index>=4
	backdrop.visible = index>=4
	desk.visible = index>=4
	wand.visible = index>=4
	joints.Scarf.visible = index<4
	if index>=4:
		var bodies = preload("res://lineage.gd")
		var factor = .56 if index==4 else .68
		costume.texture = bodies.body(index)
		costume.scale = Vector2(-factor,factor)
		costume.position = Vector2(1320,364)-bodies.COLLARS[index-4]*costume.scale
		wand.position = costume.position+bodies.HANDS[index-4]*costume.scale
		wand.rotation = -.31
	joints.Apprentice.self_modulate.a = 0 if index else 1
	face.visible = index != 0
	if index:
		face.texture = preload("res://enrolment.gd").portrait(index)
		face.scale = Vector2.ONE*(.67 if index>=4 else .35)
		face.position = Vector2(1185 if index < 0 else [0,1185,1197,1183,1190,1192][index],168)
		if index==5: face.position += GNOME_OFFSET

func celebrate():
	cheer = 0.0

var wizard_skin := Color("f69865")
var ink := Color("451d17")

func _process(dt):
	var game = get_parent()
	clock += dt
	if veil:
		reveal_time += dt
		for layer in [veil, face, joints.Apprentice]:
			layer.material.set_shader_parameter("progress", smoothstep(0.07,1.14,reveal_time))
		if reveal_time >= 2.0: stop_reveal()
	cheer += dt
	if not game.answered:
		cheer = 10.0
	var opening := 0.0
	if game.student.playing:
		var track = energy.get(game.student.stream.resource_path.get_file(), [])
		var idx := int(40 * game.student.get_playback_position())
		if idx >= 0 and idx < track.size():
			opening = track[idx]
	student_mouth = lerpf(student_mouth,opening,1-exp(-dt*30))
	var target := 0.0
	if game.voice.playing:
		var track = energy.get(game.voice.stream.resource_path.get_file(), [])
		var idx := int(40 * game.voice.get_playback_position())
		if idx >= 0 and idx < track.size():
			target = track[idx]
	mouth = lerpf(mouth, target, 1.0-exp(-dt*24))
	pose(dt, clock, cheer, game.voice.playing)
	response = lerpf(response,float(game.student.playing),1.0-exp(-dt*8))
	var pivot := Vector2(1330,384)
	var angle := response*(0.03+0.022*sin(clock*5.2))
	var gesture := Transform2D(angle,Vector2.ZERO)
	gesture.origin = pivot-gesture*pivot + Vector2(-3*response,student_mouth*1.4)
	if model==5:
		# La barba descansa en el cuello. Los gestos pivotan desde ahí.
		var neck = costume.position + preload("res://lineage.gd").COLLARS[1]*costume.scale
		turn("Apprentice",neck,.46*(joints.Apprentice.rotation+angle),Vector2.ZERO)
	else:
		joints.Apprentice.transform = joints.Apprentice.transform*gesture
	queue_redraw()

func blink(period: float, offset: float) -> float:
	var t := fmod(clock + offset, period)
	return smoothstep(0.0,0.07,t)*(1.0-smoothstep(0.095,0.19,t))

func oval(center: Vector2, radii: Vector2, color: Color):
	draw_set_transform_matrix(joints.Wizard.transform * Transform2D(0,radii,0,center))
	draw_circle(Vector2.ZERO,1.0,color,true,-1,true)
	draw_set_transform_matrix(joints.Wizard.transform)

func lid(center: Vector2, size: Vector2, amount: float, skin: Color, happy=false):
	if amount < 0.03: return
	var edge := PackedVector2Array()
	var patch := PackedVector2Array()
	for i in 25:
		var x := i/12.0-1.0
		var h := sqrt(maxf(0,1.0-x*x))
		var top := -size.y*h
		var bottom := lerpf(top,size.y*h,amount)
		patch.append(center+Vector2(x*size.x,top))
		edge.append(center+Vector2(x*size.x,bottom))
	edge.reverse()
	patch.append_array(edge.slice(1,edge.size()-1))
	draw_colored_polygon(patch,skin)
	if amount > 0.75:
		edge.clear()
		for i in 21:
			var x := i/10.0-1.0
			edge.append(center+Vector2(x*size.x,(-4 if happy else 3)*(1-x*x)+2))
	draw_polyline(edge,ink,2.4,true)

func smile():
	# El labio inferior sube hasta el bigote entre sílabas.
	if mouth > 0.88: return
	var seam := PackedVector2Array()
	for i in 41:
		var u := i/40.0
		seam.append(Vector2(405+43*u,350-18*u+(35+36*mouth)*u*(1-u)))
	var chin := seam.duplicate()
	chin.append_array(PackedVector2Array([Vector2(449,355),Vector2(445,360),Vector2(434,364),Vector2(420,362),Vector2(410,358)]))
	draw_colored_polygon(chin,wizard_skin)
	draw_polyline(seam,ink,2.3,true)
	if mouth > 0.49:
		var pt := seam[24]
		oval(pt+Vector2(-1,-3),Vector2(7,1.9),Color("e47972"))
	draw_line(seam[21]+Vector2(0,4),seam[29]+Vector2(0,4),Color("ffcca0"),1.8,true)

func star(pt: Vector2, radius: float, color: Color):
	if radius < 0.8: return
	draw_circle(pt,radius*1.6,Color(color,0.12*color.a))
	var points := PackedVector2Array()
	for i in 8:
		points.append(pt+Vector2.from_angle(i*PI/4)*radius*(1.0 if i%2==0 else 0.29))
	draw_colored_polygon(points,color)

func _draw():
	draw_set_transform_matrix(joints.Wizard.transform)
	smile()
	var w := blink(4.7,1.8)
	lid(Vector2(399,294),Vector2(10,12),w,wizard_skin)
	lid(Vector2(432,280),Vector2(8,11),w,wizard_skin)
	if w>0.2:
		draw_line(Vector2(387,302),Vector2(406,292),Color("92511c"),2,true)
		draw_line(Vector2(430,289),Vector2(443,282),Color("92511c"),2,true)
	draw_set_transform_matrix(joints.Apprentice.transform)
	if model >= 0 and (not veil or reveal_time > 0.8):
		var happy := cheer < 0.75
		var b := maxf(blink(3.9,0.6),smoothstep(0,0.12,cheer)*(1-smoothstep(0.54,0.74,cheer)))
		var eye_l = [Vector2(1252,302),Vector2(1258,296),Vector2(1259,294),Vector2(1250,297),Vector2(1251,279),Vector2(1254,273)][model]
		var eye_r = [Vector2(1302,295),Vector2(1306,287),Vector2(1307,284),Vector2(1302,288),Vector2(1293,278),Vector2(1289,280)][model]
		var skin = [Color("ffb77f"),Color("dc844f"),Color("ffb686"),Color("ed9b62"),Color("f7b578"),Color("ee9b61")][model]
		if model==5:
			eye_l += GNOME_OFFSET
			eye_r += GNOME_OFFSET
		lid(eye_l,Vector2(9,12),b,skin,happy)
		lid(eye_r,Vector2(16,13),b,skin,happy)
		if student_mouth>0.09:
			var lip = [Vector2(1274,334),Vector2(1279,328),Vector2(1280,326),Vector2(1275,329),Vector2(1265,311),Vector2(1267,309)][model]
			if model==5: lip += GNOME_OFFSET
			var radius := 2+student_mouth*7

			draw_set_transform_matrix(joints.Apprentice.transform*Transform2D(-0.2,Vector2(16,radius),0,lip))
			draw_circle(Vector2.ZERO,1.0,Color("551e24"),true,-1,true)
			draw_set_transform_matrix(joints.Apprentice.transform*Transform2D(-0.2,Vector2(9,radius*0.26),0,lip+Vector2(1,radius*0.58)))
			draw_circle(Vector2.ZERO,1.0,Color("ed8880"),true,-1,true)
	if companion:
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# A leather perch covers the feet painted into the original scarf.
		var perch = points([1370,414,1376,394,1398,382,1442,388,1475,407,1496,463,1462,445,1413,432,1385,432])
		draw_colored_polygon(perch,Color("422129"))
		draw_colored_polygon(points([1374,412,1381,396,1402,386,1440,392,1472,410,1490,455,1455,438,1411,428,1383,428]),Color("954229"))
		draw_colored_polygon(points([1374,412,1381,396,1402,386,1440,392,1472,410,1480,429,1448,412,1412,403,1390,404]),Color("cc7336"))
		draw_polyline(points([1375,414,1401,409,1444,418,1472,431,1490,454]),Color("f7c55b"),3,true)
		for stud in [Vector2(1388,421),Vector2(1450,431),Vector2(1470,440)]:
			draw_circle(stud,4,Color("f6c367"))
			draw_circle(stud-Vector2(1,1),2,Color("fff3af"))
		var dims = companion.get_size()*pet_size/maxf(companion.get_width(),companion.get_height())
		var hop = 32*sin(PI*clampf(cheer/.58,0,1))
		draw_set_transform(Vector2(1432,410-hop+2*sin(clock*2.7)),.032*sin(clock*2.8),Vector2(-1,1))
		draw_texture_rect(companion,Rect2(Vector2(-dims.x*.5,-dims.y),dims),false)
	else:
		draw_set_transform_matrix(joints.Dragon.transform)
		lid(Vector2(1416,345),Vector2(12,9),blink(3.3,1.6),Color("b8da83"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if mouth>0.04:
		for i in 12:
			var u := fmod(clock*0.68+i/12.0,1.0)
			star((joints.Arm.transform*Vector2(700,307)).lerp(Vector2(841,449),u)-Vector2(0,45*sin(PI*u)),(3+mouth*7)*sin(PI*u),Color("fff6ad"))
		draw_circle(Vector2(412,497),15+mouth*18,Color(0.1,1,1,mouth*0.28))
	if cheer<1.6:
		for i in 36:
			var t := cheer-i*0.018
			if t<=0 or t>=0.95: continue
			var speed := 160.0+95.0*sin(i*7.0)
			var pos: Vector2 = joints.Dragon.transform*Vector2(1384,366)+Vector2(-speed*t,(-12+80*cos(i*3.4))*t+115*t*t)
			star(pos,(5+i%8)*sin(PI*t),Color("ffe38b") if i%3 else Color("8cfff8"))
	if veil: draw_magic()
