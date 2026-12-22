extends Control
signal completed
var elapsed := 0.0
var old_form
var new_form
var hatching := false
var shade := Color.WHITE
var sound := AudioStreamPlayer.new()
var title := Label.new()
var detail := Label.new()

func _ready():
	size = Vector2(1672,941)
	add_child(sound)
	for l in [title,detail]:
		add_child(l)
		l.size = Vector2(1672,98)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position.y = 95 if l==title else 735
		l.add_theme_font_size_override("font_size",52 if l==title else 32)
		l.modulate = Color("fff1bf") if l==title else Color.WHITE
	hide()

func play(from,to,colour,is_egg,pet_name,benefit):
	old_form = from
	new_form = to
	hatching = is_egg
	shade = colour
	elapsed = 0.0
	title.text = pet_name+(" is hatching!" if hatching else " is evolving!")
	detail.text = benefit
	sound.stream = preload("res://ceremony/hatch.wav") if hatching else preload("res://ceremony/evolve.wav")
	sound.play()
	show()
	queue_redraw()

func _process(dt):
	if not visible: return
	elapsed += dt
	if elapsed>=3.15:
		hide()
		completed.emit()
	else: queue_redraw()

func shell(side,amount):
	var region = old_form.region
	var pts = PackedVector2Array()
	var uv = PackedVector2Array()
	var split = [Vector2(0,.52),Vector2(.23,.41),Vector2(.39,.55),Vector2(.56,.42),Vector2(.75,.57),Vector2(1,.49)]
	var edge = 0 if side==-1 else 1
	for v in split+[Vector2(1,edge),Vector2(0,edge)]:
		pts.append((v-Vector2(.5,.5))*region.size)
		uv.append((region.position+v*region.size)/old_form.atlas.get_size())
	var shake = sin(45*elapsed)*.065*elapsed
	# Los atlas tienen celdas de distinto tamaño: el huevo se dibuja siempre a 300 px.
	var fit = 300.0/maxf(region.size.x,region.size.y)
	draw_set_transform(Vector2(836+side*amount*130,464+side*amount*147),shake+side*amount*.65,Vector2(fit,fit))
	draw_polygon(pts,PackedColorArray([Color(1,1,1,1-amount)]),uv,old_form.atlas)
	if elapsed>.45 and amount<.95:
		draw_polyline(pts.slice(0,6),Color(1,.88,.4,1-amount),4,true)

func _draw():
	if not visible: return
	var t = elapsed
	var centre = Vector2(836,460)
	draw_rect(Rect2(0,0,1672,941),Color("0b1027f2"))
	var flash = exp(-24*pow(t-1.18,2))
	for j in 17:
		draw_circle(centre,350-j*16,Color(shade,.022+flash*.024))
	for j in 2:
		var r = 220+j*45+18*sin(t*3+j)
		draw_arc(centre,r,0,TAU,120,Color(shade,.53),2,true)
		for i in 12:
			var a = TAU*i/12.0+t*(.4 if j else -.4)
			var p = centre+Vector2.from_angle(a)*r
			draw_line(p-Vector2.from_angle(a)*7,p+Vector2.from_angle(a)*7,Color("ffe397"),3,true)
	if t<1.38:
		var amount = smoothstep(.91,1.38,t)
		if hatching:
			for side in [-1,1]: shell(side,amount)
			draw_set_transform(Vector2.ZERO)
		else:
			var dims = old_form.get_size()*300/maxf(old_form.get_width(),old_form.get_height())*(1-.65*amount)
			draw_texture_rect(old_form,Rect2(centre-dims*.5,dims),false,Color(1,1,1,1-amount))
	if t>1.08:
		var u = smoothstep(1.08,1.61,t)
		var dims = new_form.get_size()*381/maxf(new_form.get_width(),new_form.get_height())*(u+.10*sin(u*PI))
		draw_texture_rect(new_form,Rect2(centre-dims*.5+Vector2(0,7*sin(t*5)),dims),false,Color(1,1,1,u))
	for i in 85:
		var a = i*2.4+t*.6
		var r = (280+sin(i*7.2)*90)*(1-smoothstep(.15,1.16,t))+smoothstep(1.1,2.4,t)*(195+i*3.7)
		var pos = centre+Vector2.from_angle(a)*r
		var radius = 2+4*(1+sin(i*2.1+t*5))
		var c = Color("ffe6a0") if i%2 else shade
		draw_line(pos-Vector2(radius,0),pos+Vector2(radius,0),c,2,true)
		draw_line(pos-Vector2(0,radius),pos+Vector2(0,radius),c,2,true)
	for j in 9: draw_circle(centre,275-j*24,Color(1,.96,.78,flash*.25))
