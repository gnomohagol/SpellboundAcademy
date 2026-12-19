extends Control
const FACES = preload("res://pupils.png")
const ART = preload("res://art/academy.png")
const IVORY = Color("fff0cb")
const GOLD = Color("ffcb73")
var game
var panel := Panel.new()
var nickname: LineEdit
var chosen := 0
var choices := []
var heading: Label

const HOODED = -1

func appearance(key):
	if game.progress.get_stat(key,"alias","").is_empty():
		return HOODED
	return game.progress.get_stat(key,"model",0)

static func portrait(index):
	if index == HOODED:
		return preload("res://art/hood.svg")
	var tex = AtlasTexture.new()
	tex.atlas = ART if index == 0 else FACES
	tex.region = Rect2(31,25,120,121) if index == 0 else Rect2((index-1)*724,0,724,724)
	return tex

func _ready():
	game = get_parent()
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("1011279a")
	game.place(panel,326,218,1020,518,self)
	var style = game.box("1b1933",32)
	style.set_border_width_all(3)
	style.border_color = Color("dbad63")
	panel.add_theme_stylebox_override("panel",style)

func clear_panel():
	game.actors.stop_reveal()
	show()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	choices.clear()

func label_at(text,y,sz,color=IVORY):
	var l = game.place(Label.new(),15,y,990,56,panel)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.modulate = color
	return l

func button_at(text,x,y,w,h):
	var b = game.place(Button.new(),x,y,w,h,panel)
	b.text = text
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:
		var style = game.box("323051" if state=="normal" else "215960",18)
		style.set_border_width_all(2)
		style.border_color = Color("756083") if state=="normal" else GOLD
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",IVORY)
	return b

func picture(parent,index,x,y,w):
	var pic = game.place(TextureRect.new(),x,y,w,w,parent)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.texture = portrait(index)
	if index==0:
		var shader = Shader.new()
		shader.code = "shader_type canvas_item; void fragment(){vec2 uv=(UV*vec2(1672.,941.)-vec2(91.,85.5))/60.; COLOR.a*=1.-smoothstep(.95,.99,length(uv));}"
		pic.material = ShaderMaterial.new()
		pic.material.shader = shader

func start():
	clear_panel()
	label_at("¿Quién entra en la academia?",34,42,GOLD)
	if game.progress.load_error != OK:
		label_at("Partida dañada. Puedes practicar, pero no se guardarán los cambios.",93,22)
	else:
		label_at("Consigue tres aciertos para elegir tu nombre y tu personaje.",93,24)
	for i in 3:
		var key = "Aprendiz "+str(i+1)
		var xp = game.progress.xp(key)
		var name_text = game.progress.get_stat(key,"alias",key)
		var model = appearance(key)
		var b = button_at("",45+i*316,173,298,288)
		picture(b,model,71,16,156)
		for j in 2:
			var l = game.place(Label.new(),6,172+j*47,286,45,b)
			l.mouse_filter = MOUSE_FILTER_IGNORE
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.text = name_text if j==0 else ("Nivel %d" % game.progress.level(key) if xp>=45 else "Prueba · %d/3" % int(xp/15))
			l.add_theme_font_size_override("font_size",24 if j==0 else 21)
			l.modulate = IVORY if j==0 else Color("8fe5da")
		b.pressed.connect(enter.bind(i))
		if i==0: b.grab_focus()

func enter(index):
	game.profile = "Aprendiz "+str(index+1)
	hide()
	game.reset_round()
	if game.stat("xp")>=45 and game.stat("alias","")=="":
		customise()

func customise():
	if game.stat("xp")<45: return
	clear_panel()
	heading = label_at("Elige tu personaje",22,40,GOLD)
	label_at("Prueba superada · Puedes cambiar de aspecto desde tu retrato.",78,23)
	for i in 4:
		var b = button_at("",60+i*230,149,210,187)
		picture(b,i,26,10,158)
		b.pressed.connect(select_model.bind(i))
		choices.append(b)
	select_model(game.stat("model"))
	nickname = game.place(LineEdit.new(),62,378,525,76,panel)
	nickname.max_length = 14
	nickname.placeholder_text = "Tu apodo"
	nickname.text = game.stat("alias","")
	nickname.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nickname.text_submitted.connect(func(_s): confirm())
	button_at("Guardar",606,378,183,76).pressed.connect(confirm)
	button_at("Después",802,378,156,76).pressed.connect(resume)
	nickname.grab_focus()

func select_model(index):
	chosen = index
	for i in choices.size():
		var style = game.box("15545c" if i==index else "323051",18)
		style.set_border_width_all(4 if i==index else 1)
		style.border_color = GOLD if i==index else Color("766091")
		choices[i].add_theme_stylebox_override("normal",style)

func confirm():
	var value = nickname.text.strip_edges()
	if value.is_empty():
		heading.text = "Escribe un apodo para continuar"
		return
	var first_choice = appearance(game.profile) == HOODED
	game.put("model",chosen)
	game.put("alias",value)
	game.persist()
	if first_choice:
		game.actors.unveil()
		if game.answered and game.info.text.begins_with("¡Prueba superada!"):
			game.info.text = "¡Ya eres aprendiz, %s! · Intro para seguir" % value
	resume()

func resume():
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()
