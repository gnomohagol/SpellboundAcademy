extends Control
# Campus explorable: el héroe camina entre los edificios y abre cada pantalla.
# No guarda nada; solo lleva a las pantallas que ya existen.

const H = preload("res://heraldry.gd")
const Chain = preload("res://chain.gd")
const ART = "res://art/campus.png"
# Fila superior: 0-2. Fila inferior: 3-5.
const PLACES = ["Library","Tower","Nursery","Equipment","My Room","Adventure Gate"]
const NOTES = ["Grimoire","Chain hints and spell shop","Your companions","Gear, jewels and relics","Rest and decorate","Set out on a quest"]
const COLUMNS = 3
const PLAQUE = Vector2(390,86)
const SPOTS = [Vector2(125,340),Vector2(641,340),Vector2(1157,340),Vector2(125,690),Vector2(641,690),Vector2(1157,690)]
const HERO_SCALE = 0.3

var game
var map = Control.new()
var tower
var hero = preload("res://hero.gd").new()
var buttons = []
var extras = []
var back_button
var music_button
var shop_button
var status
var tween
var selected = 0
var entering = false

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	mouse_filter = MOUSE_FILTER_STOP
	_background()
	game.place(map,0,0,1672,941,self)
	map.mouse_filter = MOUSE_FILTER_IGNORE
	var title = game.place(Label.new(),486,28,700,82,map)
	_banner(title,"Academy Campus",40)
	for i in PLACES.size():
		var b = _button(PLACES[i]+"\n"+NOTES[i],SPOTS[i].x,SPOTS[i].y,PLAQUE.x,PLAQUE.y,go.bind(i),map)
		b.focus_entered.connect(select.bind(i))
		buttons.append(b)
	back_button = _button("‹  Classroom",34,34,270,66,close,map)
	music_button = _button("",1368,34,270,66,toggle_music,map)
	status = game.place(Label.new(),336,128,1000,46,map)
	_banner(status,"",22)
	map.add_child(hero)
	var shortcuts = ["Bestiary","Trophies","Backpack","Alchemy","Word Trials"]
	for i in shortcuts.size():
		var tab = _button(shortcuts[i],61+i*312,852,300,67,open_extra.bind(i),map)
		tab.focus_neighbor_top = buttons[3+mini(2,roundi(i*.5))].get_path()
		extras.append(tab)
	hero.scale = Vector2.ONE*HERO_SCALE
	_build_tower()
	_link_focus()
	for i in 3:
		buttons[3+i].focus_neighbor_bottom = extras[i*2].get_path()
	hide()

func open_extra(i):
	if entering or not visible: return
	_leave()
	if i<2: game.codexbook.open(i)
	elif i<4: game.satchel.open(i-2)
	else: game.trials.open()

func _background():
	if ResourceLoader.exists(ART):
		var art = game.place(TextureRect.new(),0,0,1672,941,self)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.size = size
		art.texture = load(ART)
		art.mouse_filter = MOUSE_FILTER_IGNORE
	else:
		var drawn = Backdrop.new()
		drawn.mouse_filter = MOUSE_FILTER_IGNORE
		game.place(drawn,0,0,1672,941,self)

func _banner(label,content,font_size):
	H.ink(label)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_stylebox_override("normal",H.paper(H.SCROLL,34))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = content

func _button(content,x,y,w,h,action,parent):
	var b = game.place(Button.new(),x,y,w,h,parent)
	H.plaque(b,"225650")
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.text = content
	b.pressed.connect(action)
	return b

func _build_tower():
	tower = game.place(Panel.new(),336,160,1000,640,self)
	H.banner(tower,tower.size)
	var title = game.place(Label.new(),100,34,800,70,tower)
	_banner(title,"The Tower",38)
	var lines = ["Chain lore: cast these in order"]
	for first in Chain.COMBOS:
		for second in Chain.COMBOS[first]:
			var combo = Chain.COMBOS[first][second]
			lines.append("%s → %s   ·   %s +%d" % [first.capitalize(),second.capitalize(),combo[0],combo[1]])
	lines.append("%d correct in a row ready a critical hit: +%d" % [Chain.CRITICAL_STREAK,Chain.CRITICAL_BONUS])
	var hints = game.place(Label.new(),60,130,880,370,tower)
	H.ink(hints)
	hints.add_theme_font_size_override("font_size",28)
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hints.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hints.text = "\n".join(lines)
	shop_button = _button("Spell Shop",140,530,340,72,open_shop,tower)
	var leave_tower = _button("‹  Campus",520,530,340,72,close_tower,tower)
	for pair in [[shop_button,leave_tower],[leave_tower,shop_button]]:
		var path = pair[0].get_path_to(pair[1])
		for property in ["focus_next","focus_previous","focus_neighbor_left","focus_neighbor_right"]:
			pair[0].set(property,path)
		for property in ["focus_neighbor_top","focus_neighbor_bottom"]:
			pair[0].set(property,NodePath("."))
	tower.hide()

# El foco no debe salir del campus hacia el aula que queda debajo.
func _link_focus():
	var order = [back_button,music_button]+buttons+extras
	for i in order.size():
		var b = order[i]
		b.focus_previous = b.get_path_to(order[i-1])
		b.focus_next = b.get_path_to(order[(i+1)%order.size()])
	for i in buttons.size():
		var b = buttons[i]
		var row = i/COLUMNS
		var column = i%COLUMNS
		var above = buttons[i-COLUMNS] if row>0 else (music_button if column==COLUMNS-1 else back_button)
		var below = buttons[i+COLUMNS] if row==0 else b
		b.focus_neighbor_left = b.get_path_to(buttons[i-1] if column>0 else b)
		b.focus_neighbor_right = b.get_path_to(buttons[i+1] if column<COLUMNS-1 else b)
		b.focus_neighbor_top = b.get_path_to(above)
		b.focus_neighbor_bottom = b.get_path_to(below)
	for pair in [[back_button,buttons[0],music_button],[music_button,buttons[COLUMNS-1],back_button]]:
		var b = pair[0]
		b.focus_neighbor_bottom = b.get_path_to(pair[1])
		b.focus_neighbor_left = b.get_path_to(pair[2])
		b.focus_neighbor_right = b.get_path_to(pair[2])
		b.focus_neighbor_top = NodePath(".")

# ---------- Apertura y cierre ----------

func open():
	if visible or game.overlay_open() or game.menu.visible or game.forest.visible or game.nursery.visible or game.hatch_pending!="": return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	entering = false
	tower.hide()
	map.show()
	var title = game.codexbook.title_text()
	status.text = (title+"   ·   " if title!=game.codexbook.DEFAULT_TITLE else "")+"Arrows to walk · Enter or click to go in"
	_music_label()
	hero.setup(game,game.progress.loadout(game.profile))
	hero.position = _doorstep(selected)
	hero.scale = Vector2.ONE*HERO_SCALE
	show()
	buttons[selected].grab_focus()

# Sale del campus sin tocar el aula; la pantalla de destino toma el control.
func _leave():
	if tween: tween.kill()
	entering = false
	tower.hide()
	hide()

func close():
	if not visible: return
	_leave()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if tower.visible: close_tower()
		else: close()

# ---------- Paseo y destinos ----------

func _doorstep(index) -> Vector2:
	return SPOTS[index]+Vector2(PLAQUE.x*.5,PLAQUE.y+148)

func select(index):
	if entering: return
	_walk(index)

func _walk(index):
	selected = index
	if tween: tween.kill()
	var from = hero.position
	var to = _doorstep(index)
	var distance = from.distance_to(to)
	if absf(to.x-from.x)>1: hero.scale.x = HERO_SCALE*signf(to.x-from.x)
	tween = create_tween()
	tween.tween_method(_step.bind(from,to),0.0,1.0,clampf(distance/1100.0,.05,.7))

# Posición del paseo, con un pequeño salto en cada paso.
func _step(t,from,to):
	var bob = absf(sin(t*from.distance_to(to)/45.0))*9
	hero.position = from.lerp(to,t)-Vector2(0,bob)

func go(index):
	if not visible or entering: return
	_walk(index)
	entering = true
	tween.tween_callback(enter.bind(index))

func enter(index):
	if not visible: return
	entering = false
	match index:
		0:
			_leave()
			game.grimoire.open()
		1:
			map.hide()
			tower.show()
			shop_button.grab_focus()
		2:
			_leave()
			game.nursery.open()
		3:
			_leave()
			game.spoils.open()
		4:
			_leave()
			game.forest.adventure.room()
		5:
			if game.stat("xp")<45:
				status.text = "Get three words right to open the gate"
				return
			_leave()
			game.enter_forest()

func close_tower():
	tower.hide()
	map.show()
	buttons[1].grab_focus()

func open_shop():
	_leave()
	game.toggle_shop()

# ---------- Música ----------

func _music_label():
	music_button.text = "Music: On" if game.soundtrack.enabled else "Music: Off"

func toggle_music():
	game.soundtrack.toggle()
	_music_label()
	status.text = "Music plays in the adventure regions" if game.soundtrack.enabled else "Music is off"

# Fondo provisional mientras no exista art/campus.png.
class Backdrop extends Control:
	func _draw():
		draw_rect(Rect2(0,0,1672,941),Color("1b2440"))
		draw_rect(Rect2(0,250,1672,691),Color("2f5138"))
		var path = Color("8d7550")
		draw_rect(Rect2(220,545,1232,40),path)
		draw_rect(Rect2(220,885,1232,40),path)
		draw_rect(Rect2(816,545,40,380),path)
		for i in 6:
			var origin = Vector2(190+516*(i%3),210 if i<3 else 610)
			draw_rect(Rect2(origin,Vector2(260,150)),Color("6b5a78"))
			draw_colored_polygon(PackedVector2Array([origin+Vector2(-20,0),origin+Vector2(130,-80),origin+Vector2(280,0)]),Color("8a3b2e"))
		for i in 60:
			draw_circle(Vector2(fmod(i*277.0,1672),fmod(i*97.0,230)),2,Color("ffe9a8"))
