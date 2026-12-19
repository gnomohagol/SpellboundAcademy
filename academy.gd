extends Control

const Progress = preload("res://progress.gd")
const SAVE = "user://apprentices.cfg"
const CATALOG = {"Bastón lunar":30, "Hechizo de hielo":40, "Armadura de plata":60, "Capa de estrellas":50, "Insignia solar":20, "Búho de nieve":80}
var db = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var progress = Progress.new(SAVE)
var profile = "Aprendiz 1"
var grade = 6
var deck = []
var current = {}
var answered = false
var actors = preload("res://actors.gd").new()
var spelling := []
var student = AudioStreamPlayer.new()
var menu = preload("res://enrolment.gd").new()
var profile_button = Button.new()
var disk
var avatar = TextureRect.new()
var correct := false
var unlock := false
var voice = AudioStreamPlayer.new()
var field = LineEdit.new()
var info = Label.new()
var coin = Label.new()
var level = Label.new()
var xp = ProgressBar.new()
var shop = Panel.new()

func place(n, x, y, w, h, parent=self):
	parent.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)
	n.add_theme_font_size_override("font_size", 28)
	return n

func box(color, radius=12):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(radius)
	return style

func badge(n,x,y,w,h):
	place(n,x,y,w,h)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_theme_stylebox_override("normal",box("301d1a"))
	n.add_theme_color_override("font_color",Color("ffe5a0"))

func hot(x,y,w,h,action,tip):
	var b = place(Button.new(),x,y,w,h)
	b.flat = true
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.tooltip_text = tip
	b.add_theme_stylebox_override("hover",box("fff0ad33"))
	b.pressed.connect(action)

func _ready():
	var art = TextureRect.new()
	art.texture = preload("res://art/academy.png")
	place(art,0,0,1672,941)
	add_child(voice)
	add_child(actors)
	add_child(student)
	student.finished.connect(after_response)
	disk = place(Panel.new(),27,20,127,129)
	disk.add_theme_stylebox_override("panel",box("292139",64))
	place(avatar,33,26,115,115)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hot(20,14,140,140,edit_profile,"Personalizar aprendiz")
	badge(level,163,32,151,47)
	badge(coin,1405,41,108,49)
	place(xp,174,86,286,29)
	xp.show_percentage = false
	xp.add_theme_stylebox_override("background",box("352222"))
	xp.add_theme_stylebox_override("fill",box("30cfce"))
	badge(info,480,555,712,54)
	hot(490,640,296,73,play_word,"Escuchar la palabra")
	hot(866,640,323,73,func(): speak("sentence"),"Escuchar el ejemplo")
	hot(1211,728,131,112,submit,"Comprobar o continuar")
	hot(1540,12,126,126,toggle_shop,"Tienda e inventario")
	place(profile_button,28,155,250,51)
	profile_button.add_theme_font_size_override("font_size",22)
	profile_button.add_theme_stylebox_override("normal",box("301d1a"))
	profile_button.pressed.connect(func(): shop.hide(); menu.start())
	var group = place(OptionButton.new(),1420,160,215,54)
	group.add_item("Grade 6")
	group.add_item("Grade 7")
	group.item_selected.connect(func(i): grade=6+i; reset_round())
	place(field,351,744,834,81)
	field.add_theme_stylebox_override("normal",box("fff0d6"))
	field.add_theme_stylebox_override("read_only",box("fff0d6"))
	field.add_theme_color_override("font_uneditable_color",Color("34201a"))
	field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	field.add_theme_font_size_override("font_size",40)
	field.add_theme_color_override("font_color",Color("34201a"))
	field.add_theme_color_override("caret_color",Color("34201a"))
	field.add_theme_color_override("font_placeholder_color",Color("84654b"))
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.placeholder_text = "Escribe la palabra"
	field.text_submitted.connect(func(_value): submit())
	place(shop,489,116,694,489)
	shop.add_theme_stylebox_override("panel",box("211933"))
	shop.hide()
	field.max_length = 32
	add_child(menu)
	refresh()
	menu.start()

func edit_profile():
	if not shop.visible and not menu.visible:
		if stat("xp")>=45: menu.customise()
		else: info.text = "Prueba de acceso · %d de 3 aciertos" % int(stat("xp")/15)

func stat(key, default_value=0):
	return progress.get_stat(profile,key,default_value)

func put(key,value):
	progress.set_stat(profile,key,value)

func refresh():
	profile_button.text = stat("alias",profile) + "  ▾"
	var appearance = menu.appearance(profile)
	avatar.texture = menu.portrait(appearance)
	avatar.visible = appearance != 0
	disk.visible = avatar.visible
	actors.set_model(appearance)
	level.text = "Nivel %d" % progress.level(profile)
	coin.text = str(stat("gold"))
	xp.value = progress.xp_in_level(profile)

func persist():
	refresh()
	if progress.save() != OK:
		info.text = "Error al guardar el progreso"

func reset_round():
	shop.hide()
	deck.clear()
	refresh()
	next_word()

func next_word():
	unlock = false
	field.editable = true
	spelling.clear()
	student.stop()
	if deck.is_empty():
		deck = db.filter(func(item): return item.grade == grade)
		deck.shuffle()
	current = deck.pop_back()
	answered = false
	field.clear()
	field.grab_focus()
	info.text = "Escucha y escribe · Pulsa Intro para comprobar"
	if stat("xp")<45:
		info.text = "Prueba de acceso · %d/3 aciertos · Pulsa Intro" % int(stat("xp")/15)
	play_word()

func speak(kind):
	if menu.visible: return
	spelling.clear()
	student.stop()
	voice.stream = load("res://voice/%s_%s.wav" % [current.word,kind])
	voice.play()
	field.grab_focus()

func play_word():
	speak("word")

func submit():
	if shop.visible or menu.visible: return
	if answered:
		if unlock:
			unlock = false
			menu.customise()
			return
		next_word()
		return
	var guess = field.text.strip_edges().to_lower()
	for ch in guess:
		if ch < "a" or ch > "z":
			info.text = "Escribe solo letras de la A a la Z"
			field.grab_focus()
			return
	if guess.is_empty():
		play_word()
		return
	answered = true
	field.editable = false
	voice.stop()
	correct = guess == current.word.to_lower()
	if correct:
		unlock = stat("xp") < 45 and stat("xp")+15 >= 45
		actors.celebrate()
		progress.reward(profile,10,15)
		info.text = "¡Correcto!   +10 oro   +15 XP   ·   Intro para seguir"
		if unlock: info.text = "¡Prueba superada! · Elige tu personaje"
		persist()
	else:
		deck.insert(maxi(0,deck.size()-3),current)
		info.text = "%s · %s · Pulsa Intro" % [current.word,current.meaning]
	read_answer(guess)
	field.grab_focus()

func read_answer(guess):
	for row in db:
		if row.word.to_lower() == guess:
			student.stream = load("res://student/%s.wav" % row.word)
			student.play()
			return
	for ch in guess:
		if ch >= "a" and ch <= "z": spelling.append(ch)
	after_response()

func after_response():
	if not spelling.is_empty():
		student.stream = load("res://letters/%s.wav" % spelling.pop_front())
		student.play()
		return
	if not answered or menu.visible: return
	if unlock and not shop.visible:
		unlock = false
		menu.customise()
	elif not correct:
		play_word()

func _input(event):
	if answered and not menu.visible and not shop.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		submit()

func toggle_shop():
	if menu.visible: return
	shop.visible = not shop.visible
	if not shop.visible:
		field.grab_focus()
		return
	render_shop()

func render_shop():
	for child in shop.get_children():
		shop.remove_child(child)
		child.queue_free()
	place(Label.new(),28,15,440,48,shop).text = "Colección · %d de oro" % stat("gold")
	var close = place(Button.new(),515,14,150,48,shop)
	close.text = "Volver"
	close.pressed.connect(toggle_shop)
	var y = 78
	for item in CATALOG:
		var b = place(Button.new(),24,y,646,55,shop)
		var owned = progress.owns(profile,item)
		b.text = item + ("   ·   En la mochila" if owned else "   ·   %d oro" % CATALOG[item])
		b.disabled = owned or stat("gold") < CATALOG[item]
		b.pressed.connect(buy.bind(item))
		y += 65

func buy(item):
	if progress.buy(profile,item,CATALOG[item]):
		persist()
		render_shop()
