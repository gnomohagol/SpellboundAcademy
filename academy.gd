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
var coach = preload("res://coach.gd").new()
var voice = AudioStreamPlayer.new()
var field = LineEdit.new()
var info = Label.new()
var coin = Label.new()
var level = Label.new()
var xp = ProgressBar.new()
var shop = Panel.new()
var forest = preload("res://forest.gd").new()
var quest = Button.new()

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
	add_child(coach)
	add_child(actors)
	add_child(student)
	student.finished.connect(after_response)
	voice.finished.connect(func():
		if not correct and not coach.pending.is_empty(): coach.ready_to_speak = true)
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
	place(quest,30,225,290,64)
	quest.text = "Bosque Encantado"
	quest.add_theme_font_size_override("font_size",24)
	var style = box("123b36",18)
	style.set_border_width_all(2)
	style.border_color = Color("e2bc6d")
	quest.add_theme_stylebox_override("normal",style)
	quest.add_theme_color_override("font_color",Color("ffdf91"))
	quest.pressed.connect(enter_forest)
	place(shop,489,116,694,604)
	shop.add_theme_stylebox_override("panel",box("211933"))
	shop.hide()
	field.max_length = 32
	add_child(menu)
	add_child(forest)
	refresh()
	menu.start()

func enter_forest():
	if menu.visible or shop.visible or forest.visible: return
	if stat("xp")<45:
		info.text = "Bosque · Consigue tres aciertos para entrar"
	elif stat("alias","")=="":
		menu.customise()
	else:
		forest.open()

func edit_profile():
	if not shop.visible and not menu.visible:
		if stat("xp")>=45: menu.customise()
		else: info.text = "Prueba de acceso · %d de 3 aciertos" % int(stat("xp")/15)

func stat(key, default_value=0):
	return progress.get_stat(profile,key,default_value)

func put(key,value):
	progress.set_stat(profile,key,value)

func refresh():
	quest.text = "Bosque Encantado" if stat("xp")>=45 else "Bosque · %d/3 aciertos" % int(stat("xp")/15)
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

func build_deck():
	# El mazo se consume desde el final. Las palabras antiguas entran por longitud.
	var groups = [[],[],[],[]]
	for item in db:
		if item.grade != grade: continue
		var stage = item.get("stage",3 if item.word.length() <= grade+1 else 4)
		groups[stage-1].append(item)
	for group in groups: group.shuffle()
	var warmup = groups[0].slice(0,4)
	groups[0] = groups[0].slice(4)
	var earned = int(stat("xp")/15.0)
	var unlocked = 1 if earned<16 else (2 if earned<32 else (3 if earned<48 else 4))
	var mixed = []
	for i in unlocked: mixed.append_array(groups[i])
	mixed.shuffle()
	for i in range(3,unlocked-1,-1): deck.append_array(groups[i])
	deck.append_array(mixed)
	deck.append_array(warmup)

func next_word():
	coach.cancel()
	unlock = false
	field.editable = true
	spelling.clear()
	student.stop()
	if deck.is_empty():
		build_deck()
	current = deck.pop_back()
	answered = false
	field.clear()
	field.grab_focus()
	info.text = "Escucha y escribe · Pulsa Intro para comprobar"
	if stat("xp")<45:
		info.text = "Prueba de acceso · %d/3 aciertos · Pulsa Intro" % int(stat("xp")/15)
	play_word()

func speak(kind):
	coach.cancel()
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
	coach.plan(correct)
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
		# La corrección precede siempre al mensaje de ánimo.
		voice.stream = load("res://voice/%s_word.wav" % current.word)
		voice.play()
	else:
		coach.ready_to_speak = true

func _input(event):
	if forest.visible: return
	if answered and not menu.visible and not shop.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		submit()

func toggle_shop():
	coach.cancel()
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

	for item in ["Bastón de aprendiz","Insignia del bosque"]:
		if progress.owns(profile,item):
			place(Label.new(),36,y,640,45,shop).text = item+"   ·   Aventura"
			y += 48

func buy(item):
	if progress.buy(profile,item,CATALOG[item]):
		persist()
		render_shop()
