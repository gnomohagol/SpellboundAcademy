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
var shade := ColorRect.new()
var chimes := AudioStreamPlayer.new()
var speaker := Thread.new()
var naming := false
var busy := false

const HOODED = -1

func trial_complete(key):
	return game.progress.xp(key)>=45

func appearance(key):
	if not trial_complete(key) or game.progress.get_stat(key,"alias","").is_empty():
		return HOODED
	return game.progress.get_stat(key,"model",0)

static func portrait(index):
	if index == HOODED:
		return preload("res://art/hood.svg")
	var tex = AtlasTexture.new()
	if index in [4,5]:
		tex.atlas = preload("res://art/realm.png")
		tex.region = Rect2(46 if index==4 else 444,25,350,350)
		tex.filter_clip = true
		return tex
	tex.atlas = ART if index == 0 else FACES
	tex.region = Rect2(31,25,120,121) if index == 0 else Rect2((index-1)*724,0,724,724)
	return tex

func _ready():
	game = get_parent()
	size = Vector2(1672,941)
	game.place(shade,0,0,1672,941,self)
	add_child(chimes)
	chimes.stream = preload("res://ceremony/chimes.wav")
	game.place(panel,326,218,1020,518,self)
	var style = game.box("1b1933",32)
	style.set_border_width_all(3)
	style.border_color = Color("dbad63")
	panel.add_theme_stylebox_override("panel",style)

func clear_panel():
	game.coach.cancel()
	game.actors.stop_reveal()
	panel.show()
	panel.position = Vector2(326,218)
	panel.size = Vector2(1020,518)
	shade.color = Color("1011279a")
	naming = false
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

var slot = 0
var slots = []
var actions = {}

func key_for(i):
	return "Aprendiz "+str(i+1)

func occupied(i):
	return game.progress.data.has_section(key_for(i))

func menu_action(title,x,y,w,callback):
	var b = button_at(title,x,y,w,62)
	preload("res://heraldry.gd").plaque(b,"235451" if title in ["New game","Continue"] else "502d3b")
	b.add_theme_font_size_override("font_size",24)
	b.pressed.connect(callback)
	actions[title] = b
	return b

func start():
	clear_panel()
	slots.clear()
	actions.clear()
	panel.position = Vector2(236,161)
	panel.size = Vector2(1200,620)
	var title = label_at("Choose a save slot",22,41,GOLD)
	title.position.x = 105
	preload("res://heraldry.gd").lettering(title)
	heading = label_at("",77,23)
	heading.position.x = 105
	slot = 0
	for i in 6:
		var key = key_for(i)
		if key==game.profile: slot = i
		var b = button_at("",36+i*190,151,178,244)
		var used = occupied(i)
		picture(b,appearance(key),21,13,136)
		var nickname_text = game.progress.get_stat(key,"alias","Apprentice "+str(i+1))
		for j in 2:
			var l = game.place(Label.new(),6,151+j*39,166,39,b)
			l.mouse_filter = MOUSE_FILTER_IGNORE
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.text = (nickname_text if used else "Empty") if j==0 else ("Level %d" % game.progress.level(key) if used else "Slot %d" % (i+1))
			if j==1 and used and not trial_complete(key):
				l.text = "Trial · %d/3" % int(game.progress.xp(key)/15)
			l.add_theme_font_size_override("font_size",21 if j==0 else 19)
			l.modulate = IVORY if j==0 else Color("8fe5da")
		b.pressed.connect(select_slot.bind(i))
		slots.append(b)
	menu_action("New game",90,427,320,new_game)
	menu_action("Continue",440,427,320,continue_game)
	menu_action("Choose character",790,427,320,edit_slot)
	menu_action("Reset character",260,517,325,ask_removal.bind(false))
	menu_action("Delete save",615,517,325,ask_removal.bind(true))
	select_slot(slot)
	slots[slot].grab_focus()

func select_slot(i):
	slot = i
	for n in slots.size():
		var style = game.box("15545c" if n==i else "302942",18)
		style.set_border_width_all(4 if n==i else 1)
		style.border_color = GOLD if n==i else Color("766091")
		slots[n].add_theme_stylebox_override("normal",style)
	var used = occupied(i)
	var damaged = game.progress.load_error!=OK
	for title in actions:
		actions[title].disabled = damaged or (used if title=="New game" else not used)
	actions["Choose character"].disabled = damaged or not trial_complete(key_for(i))
	heading.text = "Slot %d   ·   " % (i+1) + ("Continue or change your character." if trial_complete(key_for(i)) else "Get three words right to choose your character.")
	if damaged: heading.text = "Could not read the save file. Changes are disabled."

func new_game():
	if occupied(slot): return
	if game.progress.load_error!=OK: return
	var key = key_for(slot)
	game.progress.set_stat(key,"xp",0)
	if game.progress.save()!=OK:
		game.progress.data.erase_section(key)
		heading.text = "Could not create your save. Please try again."
		return
	enter(slot)

func continue_game():
	if occupied(slot): enter(slot)

func edit_slot():
	if not trial_complete(key_for(slot)): return
	game.profile = key_for(slot)
	game.reset_round()
	customise()

func ask_removal(deleting):
	if not occupied(slot): return
	clear_panel()
	var key = key_for(slot)
	var who = game.progress.get_stat(key,"alias","Apprentice "+str(slot+1))
	label_at("Delete this save?" if deleting else "Reset this character?",43,40,GOLD)
	label_at("Slot %d   ·   %s" % [slot+1,who],117,29)
	label_at("All progress, gold, pets and equipment in this slot will be lost.",197,24)
	heading = label_at("The slot will be empty." if deleting else "Your name and character will stay.",249,24)
	menu_action("Cancel",120,363,350,start).grab_focus()
	menu_action("Delete" if deleting else "Reset",550,363,350,remove_slot.bind(deleting))

func remove_slot(deleting):
	var key = key_for(slot)
	if not occupied(slot): return
	if game.progress.clear_slot(key,deleting)!=OK:
		heading.text = "Could not save changes. Please try again."
		return
	game.coach.remaining.erase(key)
	game.profile = key
	game.refresh()
	start()

func enter(index):
	game.profile = "Aprendiz "+str(index+1)
	hide()
	game.reset_round()
	if trial_complete(game.profile) and game.stat("alias","")=="":
		customise()

func customise():
	if not trial_complete(game.profile): return
	clear_panel()
	heading = label_at("Choose your character",22,40,GOLD)
	label_at("Select your portrait to change your look later.",78,23)
	for i in 6:
		var b = button_at("",33+i*161,140,149,202)
		picture(b,i,6,8,137)
		var title = game.place(Label.new(),0,144,149,43,b)
		title.text = ["Apprentice","Apprentice","Apprentice","Apprentice","Elf","Gnome"][i]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter = MOUSE_FILTER_IGNORE
		title.add_theme_font_size_override("font_size",22)
		preload("res://heraldry.gd").lettering(title)
		title.modulate = GOLD
		b.pressed.connect(select_model.bind(i))
		choices.append(b)
	select_model(game.stat("model"))
	if appearance(game.profile) == HOODED:
		button_at("Choose character",244,378,330,76).pressed.connect(reveal)
		button_at("Later",600,378,190,76).pressed.connect(resume)
		choices[chosen].grab_focus()
	else:
		name_field(378)

func name_field(y):
	nickname = game.place(LineEdit.new(),62,y,525,76,panel)
	nickname.max_length = 14
	nickname.placeholder_text = "Your name" if naming else "Nickname"
	nickname.text = game.stat("alias","")
	nickname.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nickname.text_submitted.connect(func(_s): confirm())
	button_at("Save",606,y,183,76).pressed.connect(confirm)
	if naming:
		button_at("Back",802,y,156,76).pressed.connect(back)
	else:
		button_at("Later",802,y,156,76).pressed.connect(resume)
	nickname.grab_focus()

func select_model(index):
	chosen = index
	for i in choices.size():
		var style = game.box("15545c" if i==index else "323051",18)
		style.set_border_width_all(4 if i==index else 1)
		style.border_color = GOLD if i==index else Color("766091")
		choices[i].add_theme_stylebox_override("normal",style)

func reveal():
	if busy: return
	busy = true
	panel.hide()
	shade.color = Color.TRANSPARENT
	game.actors.set_model(chosen)
	game.avatar.texture = portrait(chosen)
	game.avatar.visible = chosen != 0
	game.disk.visible = game.avatar.visible
	game.actors.unveil()
	chimes.play()
	game.info.text = "The magic awakens!"
	await get_tree().create_timer(2.05).timeout
	clear_panel()
	naming = true
	busy = false
	shade.color = Color("10112732")
	panel.position = Vector2(326,568)
	panel.size = Vector2(1020,302)
	heading = label_at("What is your name, apprentice?",38,37,GOLD)
	label_at("Type the name the Archmage will call you.",97,24)
	name_field(176)
	say(preload("res://ceremony/ask.wav"))

func back():
	game.refresh()
	customise()

func say(clip: AudioStreamWAV):
	var samples := clip.data
	var step := 2 * int(clip.mix_rate / 40.0)
	var levels := []
	for i in range(0,samples.size(),step):
		var peak := 0
		for j in range(i,mini(i+step,samples.size()),10):
			peak = maxi(peak,absi(samples.decode_s16(j)))
		levels.append(clampf(peak/9000.0,0,1))
	game.actors.energy[clip.resource_path.get_file()] = levels
	game.voice.stream = clip
	game.voice.play()

static func can_synthesise():
	return not OS.has_feature("web")

# No depende de la señal finished: el navegador puede no emitirla si el audio está suspendido.
func voice_done():
	if not game.voice.playing: return
	var left: float = game.voice.stream.get_length()+1.0
	while game.voice.playing and left>0:
		await get_tree().process_frame
		left -= get_process_delta_time()

static func synthesise(python, script, value, feedback=false):
	var output := []
	var args = ["10",python,script,value]
	if feedback: args.append("--feedback")
	if FileAccess.file_exists(python) and OS.execute("timeout",args,output)==0 and output.size():
		return Marshalls.base64_to_raw(output[0].strip_edges())
	return PackedByteArray()

func _exit_tree():
	if speaker.is_started(): speaker.wait_to_finish()

func confirm():
	if busy: return
	var value = nickname.text.strip_edges()
	if value.is_empty():
		heading.text = "Enter your name to continue"
		return
	if naming:
		var valid := RegEx.create_from_string("^[\\p{L}][\\p{L}\\p{M} ’'-]*$")
		if not valid.search(value):
			heading.text = "Use letters to write your name"
			return
	game.put("model",chosen)
	game.put("alias",value)
	game.persist()
	if naming:
		busy = true
		panel.hide()
		shade.color = Color.TRANSPARENT
		var python = OS.get_environment("HOME")+"/.local/opt/spellbound/voice/v/bin/python"
		var script = ProjectSettings.globalize_path("res://tools/welcome.py")
		var data := PackedByteArray()
		# La web se exporta sin hilos: un Thread nunca terminaría y el menú quedaría bloqueado.
		var started = can_synthesise() and speaker.start(synthesise.bind(python,script,value)) == OK
		await voice_done()
		if started:
			while speaker.is_alive(): await get_tree().process_frame
			data = speaker.wait_to_finish()
		var clip = AudioStreamWAV.load_from_buffer(data) if data.size()>44 else null
		game.info.text = "Welcome to Spellbound Academy, %s!" % value
		say(clip if clip else preload("res://ceremony/fallback.wav"))
		await voice_done()
		busy = false
		naming = false
		if game.answered: game.info.text = "Welcome, %s! · Enter to continue" % value
	resume()

func resume():
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()
