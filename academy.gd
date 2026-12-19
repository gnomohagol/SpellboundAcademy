extends Control

const SAVE = "user://apprentices.cfg"
const CATALOG = {"Bastón lunar":30, "Hechizo de hielo":40, "Armadura de plata":60, "Capa de estrellas":50, "Insignia solar":20, "Búho de nieve":80}
var db = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var profiles = ConfigFile.new()
var profile = "Aprendiz 1"
var grade = 6
var deck = []
var current = {}
var answered = false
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
	if FileAccess.file_exists(SAVE):
		profiles.load(SAVE)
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
	var who = place(OptionButton.new(),30,160,230,54)
	for i in range(1,4):
		who.add_item("Aprendiz "+str(i))
	who.item_selected.connect(func(i): profile=who.get_item_text(i); reset_round())
	var group = place(OptionButton.new(),1420,160,215,54)
	group.add_item("Grade 6")
	group.add_item("Grade 7")
	group.item_selected.connect(func(i): grade=6+i; reset_round())
	place(field,351,744,834,81)
	field.add_theme_stylebox_override("normal",box("fff0d6"))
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
	reset_round()

func stat(key, default_value=0):
	return profiles.get_value(profile,key,default_value)

func put(key,value):
	profiles.set_value(profile,key,value)

func refresh():
	level.text = "Nivel %d" % (1+int(stat("xp")/100.0))
	coin.text = str(stat("gold"))
	xp.value = stat("xp") % 100

func persist():
	refresh()
	if profiles.save(SAVE) != OK:
		info.text = "Error al guardar el progreso"

func reset_round():
	shop.hide()
	deck.clear()
	refresh()
	next_word()

func next_word():
	if deck.is_empty():
		deck = db.filter(func(item): return item.grade == grade)
		deck.shuffle()
	current = deck.pop_back()
	answered = false
	field.clear()
	field.grab_focus()
	info.text = "Escucha y escribe · Pulsa Intro para comprobar"
	play_word()

func speak(kind):
	voice.stream = load("res://voice/%s_%s.wav" % [current.word,kind])
	voice.play()
	field.grab_focus()

func play_word():
	speak("word")

func submit():
	if shop.visible: return
	if answered:
		next_word()
		return
	var guess = field.text.strip_edges().to_lower()
	if guess.is_empty():
		play_word()
		return
	answered = true
	if guess == current.word.to_lower():
		put("gold",stat("gold")+10)
		put("xp",stat("xp")+15)
		info.text = "¡Correcto!   +10 oro   +15 XP   ·   Intro para seguir"
		persist()
	else:
		deck.insert(maxi(0,deck.size()-3),current)
		info.text = "%s · %s · Pulsa Intro" % [current.word,current.meaning]
		play_word()
	field.grab_focus()

func toggle_shop():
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
		var owned = item in stat("items",[])
		b.text = item + ("   ·   En la mochila" if owned else "   ·   %d oro" % CATALOG[item])
		b.disabled = owned or stat("gold") < CATALOG[item]
		b.pressed.connect(buy.bind(item))
		y += 65

func buy(item):
	var bag = stat("items",[]).duplicate()
	if item in bag or stat("gold") < CATALOG[item]: return
	bag.append(item)
	put("items",bag)
	put("gold",stat("gold")-CATALOG[item])
	persist()
	render_shop()
