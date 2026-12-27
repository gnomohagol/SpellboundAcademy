extends Control

const Progress = preload("res://progress.gd")
const SAVE = "user://apprentices.cfg"
const Heraldry = preload("res://heraldry.gd")
const CATALOG = {"Bastón lunar":30, "Espada de ámbar":75, "Armadura de bronce":35, "Armadura de plata":60, "Capa de estrellas":50, "Hechizo de hielo":40, "Insignia solar":20, "Búho de nieve":80,
	"Hechizo de tierra":40,
	"Hechizo de agua":40,
	"Hechizo de luz":40,
	"Hechizo de rayo":40,
	"Hechizo de naturaleza":40,
	"Bastón de fuego":55,
	"Bastón de hielo":55,
	"Bastón de tierra":55,
	"Bastón de agua":55,
	"Bastón de luz":55,
	"Bastón de rayo":55,
	"Bastón de naturaleza":55}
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
var shop = preload("res://outfit.gd").new()
var forest = preload("res://forest.gd").new()
var quest = Button.new()
var nursery = preload("res://nursery.gd").new()
var pet_button = Button.new()
var pet_icon = TextureRect.new()
var hatch_pending = ""
var grimoire = preload("res://grimoire.gd").new()
var spoils = preload("res://spoils.gd").new()
var events = preload("res://events.gd").new()
var soundtrack = preload("res://soundtrack.gd").new()
var codexbook = preload("res://codexbook.gd").new()
var satchel = preload("res://satchel.gd").new()
var trials = preload("res://trials.gd").new()
var campus = preload("res://campus.gd").new()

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
	return b

func listening_button(x,txt,action):
	var b = hot(x,638,330 if x>800 else 304,76,action,txt)
	b.flat = false
	b.text = txt
	b.add_theme_font_size_override("font_size",26)
	for state in ["normal","hover","pressed","focus"]:
		var bg = box("ffedc5" if state=="normal" else "ffd58e",36)
		bg.set_border_width_all(4)
		bg.border_color = Color("7c4120")
		b.add_theme_stylebox_override(state,bg)
		b.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("3a2218"))

func _ready():
	get_window().title = "Spellbound Academy · Beta 0.3.0"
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
	hot(20,14,140,140,edit_profile,"Customise apprentice")
	badge(level,163,32,151,47)
	badge(coin,1405,41,108,49)
	place(xp,174,86,286,29)
	xp.show_percentage = false
	xp.add_theme_stylebox_override("background",box("352222"))
	xp.add_theme_stylebox_override("fill",box("30cfce"))
	badge(info,480,555,712,54)
	listening_button(488,"Repeat",play_word)
	listening_button(860,"Hear a sentence",func(): speak("sentence"))
	hot(1211,728,131,112,submit,"Check or continue")
	hot(1540,12,126,126,toggle_shop,"Shop and equipment")
	place(profile_button,28,155,250,51)
	profile_button.add_theme_font_size_override("font_size",22)
	Heraldry.plaque(profile_button,"225650")
	profile_button.pressed.connect(func():
		if overlay_open(): return
		shop.hide()
		menu.start())
	var group = place(OptionButton.new(),1420,160,215,54)
	group.add_item("Grade 6")
	group.add_item("Grade 7")
	Heraldry.plaque(group,"225650")
	group.alignment = HORIZONTAL_ALIGNMENT_CENTER
	group.add_theme_constant_override("arrow_margin",36)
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
	field.placeholder_text = "Type the word"
	field.text_submitted.connect(func(_value): submit())
	place(quest,30,225,290,64)
	quest.text = "Adventure Map"
	quest.add_theme_font_size_override("font_size",24)
	Heraldry.plaque(quest,"225650")
	quest.pressed.connect(enter_forest)
	place(pet_button,30,301,290,92)
	Heraldry.plaque(pet_button,"225650")
	Heraldry.indent(pet_button,100)
	pet_button.add_theme_font_size_override("font_size",19)
	pet_button.pressed.connect(nursery.open)
	place(pet_icon,26,9,74,74,pet_button)
	pet_icon.mouse_filter = MOUSE_FILTER_IGNORE
	pet_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pet_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for i in 2:
		var access = place(Button.new(),30,405+70*i,290,60)
		access.text = ["My Room","Quest Journal"][i]
		access.add_theme_font_size_override("font_size",23)
		Heraldry.plaque(access,"225650")
		access.pressed.connect(forest.adventure.room if i==0 else forest.adventure.journal)
	var explore = place(Button.new(),30,545,290,60)
	explore.text = "Explore Academy"
	explore.add_theme_font_size_override("font_size",23)
	Heraldry.plaque(explore,"225650")
	explore.pressed.connect(campus.open)
	var equipment = place(Button.new(),30,615,290,60)
	equipment.text = "Equipment"
	equipment.add_theme_font_size_override("font_size",23)
	Heraldry.plaque(equipment,"225650")
	equipment.pressed.connect(spoils.open)
	place(shop,190,92,1292,757)
	shop.add_theme_stylebox_override("panel",box("211933"))
	shop.hide()
	field.max_length = 32
	add_child(nursery)
	add_child(menu)
	add_child(forest)
	for node in [grimoire,spoils,events,soundtrack,campus,codexbook,satchel,trials]:
		add_child(node)
		node.setup(self)
	refresh()
	menu.start()

func overlay() -> Control:
	for node in [trials,satchel,codexbook,events,spoils,grimoire,campus]:
		if node.visible: return node
	return null

func overlay_open() -> bool:
	return overlay()!=null

func enter_forest():
	if overlay_open() or menu.visible or shop.visible or forest.visible: return
	if stat("xp")<45:
		info.text = "Map · Get three words right to enter"
	elif stat("alias","")=="":
		menu.customise()
	else:
		forest.world()

func edit_profile():
	if not overlay_open() and not shop.visible and not menu.visible:
		if menu.trial_complete(profile): menu.customise()
		else: info.text = "Trial · %d of 3 correct" % int(stat("xp")/15)

func stat(key, default_value=0):
	return progress.get_stat(profile,key,default_value)

func put(key,value):
	progress.set_stat(profile,key,value)

func refresh():
	var id = progress.active_pet(profile)
	actors.show_pet(id,progress.pet_stage(profile,id))
	pet_icon.texture = nursery.icon(id if id!="" else "dragon",progress.pet_stage(profile,id))
	pet_button.text = "Pet Nursery\nFree first egg" if id=="" else nursery.display_name(id)+"\n"+nursery.progress_text(id)
	quest.text = "Adventure Map" if stat("xp")>=45 else "Map · %d/3 correct" % int(stat("xp")/15)
	profile_button.text = stat("alias",profile.replace("Aprendiz","Apprentice")) + "  ▼"
	var title = codexbook.title_text()
	var titled = title!=codexbook.DEFAULT_TITLE
	if titled: profile_button.text += "\n"+title
	profile_button.add_theme_font_size_override("font_size",15 if titled else 22)
	var appearance = menu.appearance(profile)
	avatar.texture = menu.portrait(appearance)
	avatar.visible = appearance != 0
	disk.visible = avatar.visible
	actors.set_model(appearance)
	level.text = "Level %d" % progress.level(profile)
	coin.text = str(stat("gold"))
	xp.value = progress.xp_in_level(profile)

func persist():
	refresh()
	if progress.save() != OK:
		info.text = "Could not save your progress"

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
	var warmup = groups[0].filter(func(row): return row.word.length()<=grade-3).slice(0,4)
	for row in warmup: groups[0].erase(row)
	var earned = int(stat("xp")/15.0)
	var unlocked = 1 if earned<16 else (2 if earned<32 else (3 if earned<48 else 4))
	var mixed = []
	for i in unlocked: mixed.append_array(groups[i])
	mixed.shuffle()
	for i in range(3,unlocked-1,-1): deck.append_array(groups[i])
	mixed.append_array(warmup)
	grimoire.prioritise(mixed)
	deck.append_array(mixed)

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
	info.text = "Listen and type · Press Enter to check"
	if stat("xp")<45:
		info.text = "Trial · %d/3 correct · Press Enter" % int(stat("xp")/15)
	play_word()

func speak(kind):
	if hatch_pending!="": return
	coach.cancel()
	if menu.visible or overlay_open(): return
	spelling.clear()
	student.stop()
	voice.stream = load("res://voice/%s_%s.wav" % [current.word,kind])
	voice.play()
	field.grab_focus()

func play_word():
	speak("word")

func submit():
	if shop.visible or menu.visible or nursery.visible or overlay_open(): return
	if answered:
		if hatch_pending!="":
			begin_hatch()
			return
		if unlock:
			unlock = false
			menu.customise()
			return
		next_word()
		return
	var guess = field.text.strip_edges().to_lower()
	for ch in guess:
		if ch < "a" or ch > "z":
			info.text = "Use letters A to Z only"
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
		var pet = progress.active_pet(profile)
		var before = progress.pet_stage(profile,pet)
		progress.train_pet(profile)
		info.text = "Correct!   +10 gold   +15 XP   ·   Enter to continue"
		if progress.pet_stage(profile,pet)>before:
			hatch_pending = pet
			info.text = nursery.display_name(pet)+" hatched!   ·   Enter to continue"
		elif progress.ready_to_evolve(profile,pet):
			info.text = "Ready to evolve!   ·   Visit the Pet Nursery"
		if unlock: info.text = "Trial complete! · Choose your character"
		persist()
	else:
		deck.insert(maxi(0,deck.size()-3),current)
		info.text = "Correct spelling: %s · Press Enter" % current.word
	grimoire.record(current,correct)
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

func begin_hatch():
	var id = hatch_pending
	hatch_pending = ""
	student.stop()
	nursery.celebrate(id,0)

func after_response():
	if not spelling.is_empty():
		student.stream = load("res://letters/%s.wav" % spelling.pop_front())
		student.play()
		return
	if not answered or menu.visible: return
	if hatch_pending!="":
		begin_hatch()
		return
	if unlock and not shop.visible and not nursery.visible:
		unlock = false
		menu.customise()
	elif not correct:
		# La corrección precede siempre al mensaje de ánimo.
		voice.stream = load("res://voice/%s_word.wav" % current.word)
		voice.play()
	else:
		coach.ready_to_speak = true

func _input(event):
	if hatch_pending!="" and (event is InputEventMouseButton or event is InputEventKey):
		get_viewport().set_input_as_handled()
		return
	var front = overlay()
	if front:
		# Los botones tapados por una capa no deben responder al teclado.
		var focus = get_viewport().gui_get_focus_owner()
		if focus and not front.is_ancestor_of(focus) and event.is_action_pressed("ui_accept"):
			focus.release_focus()
			get_viewport().set_input_as_handled()
		return
	if forest.visible or nursery.visible: return
	if answered and not menu.visible and not shop.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		submit()

func toggle_shop():
	coach.cancel()
	if menu.visible or overlay_open(): return
	shop.visible = not shop.visible
	if not shop.visible:
		field.grab_focus()
		return
	render_shop()

# La música acompaña solo a la región en curso; mapa, cuarto y aula callan.
func _process(_delta):
	var zone = -1
	if forest.visible:
		var route = forest.adventure
		if route.visible:
			if route.mode not in ["journal","room"] or (route.mode=="journal" and route.return_to=="trail"):
				zone = route.z
		elif forest.phase!="map":
			zone = forest.zone
	if zone==soundtrack.region: return
	if zone<0: soundtrack.stop_music()
	else: soundtrack.play_region(zone)

func render_shop():
	shop.just_removed = false
	shop.status = ""
	shop.render()

func buy(item):
	if progress.buy(profile,item,CATALOG[item]):
		persist()
		render_shop()
