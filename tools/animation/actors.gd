extends "res://rig.gd"
# Capa ilustrada independiente, bajo los controles de la academia.
var energy = JSON.parse_string(FileAccess.get_file_as_string("res://speech.json"))
var clock := 0.0
var mouth := 0.0
var cheer := 10.0
var last_gold := -1
var apprentice := ""
var last_answer := false
var wizard_skin := Color("f69865")
var ink := Color("451d17")

func _process(dt):
	var game = get_parent()
	clock += dt
	cheer += dt
	var gold = game.stat("gold")
	if apprentice != game.profile or not game.answered:
		cheer = 10.0
	elif not last_answer and gold > last_gold:
		cheer = 0.0
	last_answer = game.answered
	apprentice = game.profile
	last_gold = gold
	var target := 0.0
	if game.voice.playing:
		var track = energy.get(game.voice.stream.resource_path.get_file(), [])
		var idx := int(40 * game.voice.get_playback_position())
		if idx >= 0 and idx < track.size():
			target = track[idx]
	mouth = lerpf(mouth, target, 1.0-exp(-dt*24))
	pose(dt, clock, cheer, game.voice.playing)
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
	var happy := cheer < 0.75
	var b := maxf(blink(3.9,0.6),smoothstep(0,0.12,cheer)*(1-smoothstep(0.54,0.74,cheer)))
	lid(Vector2(1252,302),Vector2(9,12),b,Color("f7a16b"),happy)
	lid(Vector2(1302,295),Vector2(16,13),b,Color("ffb77f"),happy)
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
