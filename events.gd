extends Control
# One encounter per completed trial. The two encounters in a region differ.
const H = preload("res://heraldry.gd")
const KEY = "trail_events_v1"
const MIMIC = "mimic"
const SPRING = "spring"
const RIDDLE = "riddle"
const TYPES = [MIMIC,SPRING,RIDDLE]
const RIDDLES = [
	["I have a face and hands but no arms.","Clock","Mirror","Glove"],
	["I have keys but open no locks. I play tunes.","Piano","Chest","Flute"],
	["I have a neck but no head. You can fill me.","Bottle","Boot","Helmet"],
	["I have many teeth but cannot bite. I tidy hair.","Comb","Wolf","Frog"],
	["I have a spine and pages, but no bones.","Book","Snake","Tree"],
	["I get wetter as I dry you.","Towel","Cloud","Sponge cake"],
	["I have a bed but never sleep. I flow to the sea.","River","Lantern","Dragon"],
	["I have a tail and a head, but no body. Spend me!","Coin","Fox","Owl"],
	["You can catch me, but you cannot throw me. Achoo!","Cold","Ball","Star"],
	["I can fill a room but take up no space. I chase the dark away.","Light","Mist","Firewood"],
]

var game
var panel
var route
var kind = ""
var event_id = ""
var finished = false
var answer = ""
var feedback

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("0d0a2088")
	panel = game.place(Panel.new(),176,149,1320,643,self)
	H.banner(panel,panel.size)
	hide()

func trigger(adventure) -> bool:
	var stop = adventure.current_stop()
	if visible or stop not in [1,3] or not adventure.passed(stop): return false
	var seen = game.stat(KEY,{})
	if not seen is Dictionary: return false
	event_id = "%d.%d" % [adventure.z,stop]
	if seen.has(event_id):
		kind = pending(adventure.z,stop)
		if kind=="": return false
	else:
		var options = TYPES.duplicate()
		options.erase(str(seen.get("%d.%d" % [adventure.z,4-stop],"")).trim_prefix("pending:"))
		kind = options.pick_random()
		var updated = seen.duplicate()
		updated[event_id] = "pending:"+kind
		game.put(KEY,updated)
		if game.progress.save()!=OK:
			game.put(KEY,seen)
			return false
	route = adventure
	route.page("event")
	finished = false
	show()
	render()
	return true

# Earlier saves store completed encounters as plain names.
func pending(zone,stop):
	var seen = game.stat(KEY,{})
	if not seen is Dictionary: return ""
	var value = str(seen.get("%d.%d" % [zone,stop],""))
	var name_only = value.trim_prefix("pending:")
	return name_only if value.begins_with("pending:") and name_only in TYPES else ""

func complete():
	var seen = game.stat(KEY,{}).duplicate()
	if seen.get(event_id)=="pending:"+kind:
		seen[event_id] = kind
		game.put(KEY,seen)

func leave():
	if not visible: return
	hide()
	route.trail()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()

func fight():
	if not visible or finished or kind!=MIMIC: return
	hide()
	route.close()
	route.f.visit(route.z,true,20)

func choose(choice):
	if not visible or finished or kind==MIMIC: return
	var gold = 0
	var xp = 0
	if kind==RIDDLE:
		if choice!=answer:
			feedback.text = "Not quite. Try another answer!"
			return
		gold = 10 + route.z
	elif kind==SPRING:
		if choice=="gold": gold = 7+route.z
		elif choice=="xp": xp = 12+route.z
		else: return
	else: return
	var old_gold = game.stat("gold")
	var old_xp = game.stat("xp")
	var previous = game.stat(KEY,{})
	complete()
	game.progress.reward(game.profile,gold,xp)
	if game.progress.save()!=OK:
		game.put(KEY,previous)
		game.put("gold",old_gold)
		game.put("xp",old_xp)
		feedback.text = "Could not save your reward. Please try again."
		return
	finished = true
	route.f.effects.stream = preload("res://ceremony/chimes.wav")
	route.f.effects.play()
	feedback.text = "You earned %d gold!" % gold if gold>0 else "You earned %d XP!" % xp
	for child in panel.get_children():
		if child is Button: child.hide()
	button("Continue",466,486,388,leave,true).grab_focus()

func caption(content,x,y,w,h,sz,tint="3b2112"):
	var label = game.place(Label.new(),x,y,w,h,panel)
	H.ink(label)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",Color(tint))
	label.text = content
	return label

func button(title,x,y,w,cb,active=false):
	var b = game.place(Button.new(),x,y,w,72,panel)
	H.plaque(b,"225650",active)
	b.add_theme_font_size_override("font_size",24)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.text = title
	b.pressed.connect(cb)
	return b

func render():
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	caption("TRAIL ENCOUNTER     ·     "+route.f.PLACES[route.z].to_upper(),50,37,1220,49,21,"714428")
	var pic = game.place(TextureRect.new(),81,139,337,267,panel)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var title = ""
	var story = ""
	var primary
	answer = ""
	match kind:
		MIMIC:
			pic.texture = load("res://art/mimic.png")
			title = "A chest with teeth!"
			story = "That second chest is a Mimic in disguise.\nFight it for gold and XP or slip past it safely.\nYour secret chest is safe either way."
			primary = button("Fight the Mimic",697,486,405,fight,true)
		SPRING:
			pic.texture = route.illustration(4)
			title = "The wishing spring"
			story = "A river otter offers you a single wish.\nChoose a bag of gold for the shop\nor a little wisdom to help you level up."
			primary = button("+%d gold" % (7+route.z),512,486,308,choose.bind("gold"),true)
			button("+%d XP" % (12+route.z),847,486,308,choose.bind("xp"))
		RIDDLE:
			pic.texture = route.illustration(3)
			title = "The riddle keeper"
			var row = RIDDLES.pick_random()
			story = "Solve my riddle to win %d gold.\n\n%s" % [10+route.z,row[0]]
			answer = row[1]
			var options = row.slice(1)
			options.shuffle()
			for i in options.size():
				var b = button(options[i],388+284*i,486,267,choose.bind(options[i]),true)
				if i==0: primary = b
	caption(title,418,109,824,87,46)
	var story_text = caption(story,430,200,794,192,27)
	story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback = caption("",101,393,1118,71,26,"205434")
	button("‹  Trail",85,486,260,leave)
	primary.grab_focus()
