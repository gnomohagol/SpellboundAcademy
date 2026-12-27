extends Control

const Relics = preload("res://relics.gd")
const Heraldry = preload("res://heraldry.gd")
const NPC = ["Ranger Ivy","Librarian Finn","Cartographer Ada","Smith Flint","Astronomer Luna","Diver Pearl","Captain Skye","Guide Zahra","Herbalist Fern","Engineer Pip"]
const QUEST = ["The Lost Feather","Missing Pages","Across the Ice","Light the Braziers","Fallen Stars","The Lost Pearl","Wings of Dawn","The Sun Key","A Cure for the Grove","The Silent Clock"]
const TASK = ["Find the feather by the river, then search the oak.","Find a page in the archives and one on the stairs.","Mark the three trail signs.","Light both braziers with a spelling charm.","Collect the three star fragments.","Recover the three pearls of the tide.","Gather three feathers of sunlight.","Find three pieces of the sun key.","Mix the three ingredients for a cure.","Recover three gears for the city clock."]
const CLUE = ["Follow the fireflies to the hollow oak.","Look for an upside-down rune on the stairs.","Follow the footprints to the ice cave.","Look for sparks at the lava vent.","Find the moon-shaped shadow on the balcony."]
const SPOTS = [["Riverbank","Hollow Oak","Stone Bridge"],["Archives","Spiral Stairs","Bell Tower"],["Frozen Lake","Ice Cave","Snowy Pass"],["West Brazier","Lava Vent","East Brazier"],["Observatory","Balcony","Moon Garden"],["Coral Arch","Pearl Vault","Tide Shrine"],["Wind Gate","Cloud Spire","Sun Altar"],["Oasis","Sun Tomb","Dune Gate"],["Fairy Ring","Glowcap Hollow","Moss Arch"],["Workshop","Gear Vault","Bell Foundry"]]
const NEED = [3,3,7,5,7,7,7,7,7,7]
const GIFTS = ["Acorn Lamp","Star Tapestry","Snowflake Rug","Obsidian Egg","Midnight Canopy","Owl Portrait","Floating Books","Framed Map","Copper Lantern","Moon Rug","Pearl Lamp","Sun Canopy","Coral Orb","Dawn Rug","Sand Timer","Mushroom Print","Brass Clock","Dune Canopy","Moss Rug","Gear Canopy"]
# Keep the original ten decoration IDs stable in saved rooms.
const CHESTS = [0,1,2,3,4,10,11,14,15,16]
const REWARDS = [5,6,7,8,9,12,13,17,18,19]
const SLOTS = ["Bedside","Wall","Floor","Shelf","Bed"]
const SLOT = [0,1,2,3,4,1,3,1,0,2,0,4,3,2,0,1,3,4,2,4]
# Keep existing stop IDs so saved journeys still point to the same places.
const PTS = [Vector2(184,612),Vector2(184,310),Vector2(836,612),Vector2(836,310),Vector2(1488,310),Vector2(1488,612),Vector2(510,310),Vector2(1162,310),Vector2(510,612),Vector2(1162,612)]
const ROUTE = [0,1,6,8,2,3,7,9,5,4]
const ENCOUNTERS = ["Echo Keeper","Rune Weaver"]
const HOSTS = ["owl","fox"]
var solution = ""
var feedback
var f
var g
var z = 0
var state = {}
var mode = ""
var target = {}
var entry
var quiz = ""
var tween
var trail_hero
var selected_slot = 0
var preview = -1
var return_to = ""
var moving = false
var stops = []

func setup(parent):
	f = parent
	g = f.game
	size = f.size
	hide()

func close():
	if tween: tween.kill()
	moving = false
	stops.clear()
	hide()
	mode = ""
	return_to = ""
	f.sound.stop()
	for c in get_children():
		remove_child(c)
		c.queue_free()

func page(kind):
	var previous = mode
	var origin = return_to
	close()
	return_to = origin
	if kind=="journal": return_to = previous if previous!="" else ("map" if f.visible else "academy")
	f.pause_academy()
	f.phase = "map"
	f.world_panel.hide()
	f.controls.hide()
	f.hero_view.hide()
	f.line.hide()
	mode = kind
	show()
	state = g.stat("adventure_v1",{}).duplicate(true)
	queue_redraw()

func region():
	return state.get(str(z),{})

func save_change(key,value):
	var data = region().duplicate()
	# Preserve legacy guardian access when the traveller leaves the stop.
	if key=="pos" and data.get("pos",0) in [5,4]:
		data["rune"] = true
		data["hunt9"] = true
	data[key] = value
	state[str(z)] = data
	return commit()

func commit():
	var old = g.stat("adventure_v1",{})
	g.put("adventure_v1",state.duplicate(true))
	if g.progress.save()==OK: return true
	g.put("adventure_v1",old)
	state = old.duplicate(true)
	panel(410,383,852,130)
	txt("Could not save. Please try again.",410,383,852,130,30)
	return false

func panel(x,y,w,h):
	return f.frame(x,y,w,h,self)

func txt(s,x,y,w,h,sz=24,col="ffdfa0"):
	var label = f.label(s,x,y,w,h,sz,self,Color(col))
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label

func btn(s,x,y,w,cb,active=false):
	var b = f.button(s,x,y,w,cb,"834822" if active else "19464b")
	b.reparent(self,false)
	b.add_theme_font_size_override("font_size",22)
	return b

func picture(tex,x,y,w,h,parent=self):
	var p = g.place(TextureRect.new(),x,y,w,h,parent)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture = tex
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p

const ROOMS = [preload("res://art/tower_room.webp"),preload("res://art/wood_room.webp"),preload("res://art/room.png")]
const THEMES = ["Moon Tower","Enchanted Wood","Classic"]
func theme():
	return clampi(int(state.get("theme",0)),0,ROOMS.size()-1)

func next_theme():
	state["theme"] = (theme()+1)%ROOMS.size()
	if commit(): render_room()

func _draw():
	if not visible: return
	if mode=="room":
		draw_texture_rect(ROOMS[theme()],Rect2(Vector2.ZERO,size),false)
		draw_decor()
		return
	if mode=="journal":
		draw_texture_rect(preload("res://art/land.png"),Rect2(Vector2.ZERO,size),false)
	else:
		f.landscape(self)
	draw_rect(Rect2(Vector2.ZERO,size),Color("08182850"))
	if mode!="trail": return
	for k in range(1,ROUTE.size()):
		var link = [ROUTE[k-1],ROUTE[k]]
		if not revealed(link[1]): continue
		var a = PTS[link[0]]
		var b = PTS[link[1]]
		draw_line(a,b,Color("2d1f24bb"),12,true)
		draw_dashed_line(a,b,Color("ffe7a0"),5,14,true,true)
	if not revealed(2): return
	for j in 9:
		var point = PTS[2]+Vector2.from_angle(j*2.4)*(90+j*6)
		draw_circle(point,9,Color("fff0a543"))
		draw_circle(point,4,Color("fff4b0"))

func explore(index):
	if index<0 or index>=QUEST.size() or index>g.progress.cleared(g.profile) or g.stat("xp")<45 or g.stat("alias","")=="": return
	z = index
	f.zone = z
	trail()

func passed(i):
	var r = region()
	match i:
		0: return r.get("accepted",false)
		6: return r.get("echo",false) or r.get("found",false) or r.get("hits",0)>0
		7: return r.get("rune",false) or r.get("guardian",false) or r.get("pos",0) in [5,4]
		8: return r.get("hunt8",false) or r.get("found",false) or r.get("hits",0)>0 or r.get("pos",0)==2
		9: return r.get("hunt9",false) or r.get("guardian",false) or r.get("pos",0) in [5,4]
		1,3: return (r.get("trials",0) & (1<<i))!=0
		2: return r.get("hits",0)==2
		5: return r.get("guardian",false)
		4: return g.progress.cleared(g.profile)>z
	return false

func frontier():
	for i in ROUTE:
		if not passed(i): return ROUTE.find(i)
	return ROUTE.size()-1

func current_stop():
	# Older saves can point beyond the first unfinished challenge.
	var index = ROUTE.find(region().get("pos",0))
	return ROUTE[clampi(index,0,frontier())]

func can_visit(i):
	var index = ROUTE.find(i)
	return index>=0 and index<=frontier() and abs(index-ROUTE.find(current_stop()))<=1

func revealed(i):
	return ROUTE.find(i)<=frontier()

func add_mist():
	if revealed(4): return
	var sheet = ColorRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = size
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = preload("res://art/trail_mist.gdshader")
	var points = PackedVector2Array()
	for i in ROUTE:
		points.append(PTS[i])
	sheet.material.set_shader_parameter("lights",points)
	sheet.material.set_shader_parameter("known",frontier()+1)
	sheet.material.set_shader_parameter("traveller",Vector2(-900,-900))
	add_child(sheet)

func next_stop():
	return ROUTE[min(frontier(),ROUTE.find(current_stop())+1)]

func advance():
	if moving: return
	stops[next_stop()].pressed.emit()

func stop_names():
	return [NPC[z]]+SPOTS[z]+[f.FOES[z],f.WILD[z]]+ENCOUNTERS+[f.Battle.PACK[z*2][0],f.Battle.PACK[z*2+1][0]]

func trail():
	page("trail")
	trail_graph()
	add_mist()
	panel(414,26,844,91)
	txt(f.PLACES[z],414,26,844,91,36)
	btn("‹  World map",42,36,236,f.world)
	btn("Quest Journal",1350,36,272,journal)
	panel(46,737,1580,164)
	for stop in [5,8,9]: side_battle_button(stop)
	var goal = next_stop()
	var names = stop_names()
	var tasks = ["Accept the quest","Spell one word","Unlock the chest  ·  %d/2" % region().get("hits",0),"Spell one word","Defeat the boss","Defeat the guardian","Choose the word you hear","Find the missing letter","Win the ambush","Win the ambush"]
	txt("Step %d/10   ·   %s" % [ROUTE.find(goal)+1,names[goal]],72,747,1080,64,28)
	var replay = current_stop() in [8,9] and passed(current_stop())
	txt(tasks[goal],72,809,400 if replay else 700,66,23,"b8ede1")
	if region().get("marks",0)==NEED[z] and not region().get("done",false) and region().get("accepted",false):
		btn("Collect reward",812,783,340,claim)
	if replay:
		btn("Challenge again",490,804,290,ambush)
	btn("Continue" if goal!=current_stop() else "Interact",1210,783,365,advance,true)

func trail_graph():
	var here = current_stop()
	var names = stop_names()
	var hero = preload("res://hero.gd").new()
	trail_hero = hero
	add_child(hero)
	hero.setup(g,g.progress.loadout(g.profile))
	hero.scale = Vector2(.27,.27)
	hero.position = PTS[here]-Vector2(0,39)
	var pet = g.progress.active_pet(g.profile)
	if pet!="": picture(g.nursery.icon(pet,g.progress.pet_stage(g.profile,pet)),235,-280,285,285,hero)
	for i in PTS.size():
		var p = PTS[i]
		if i in [6,7] and revealed(i) and i!=here:
			picture(g.nursery.icon(HOSTS[i-6],3),p.x-78,p.y-176,156,135)
		var b = btn(names[i],p.x-154,p.y-36,308,travel.bind(i,hero),i==here)
		b.visible = revealed(i)
		b.disabled = not can_visit(i)
		Heraldry.scroll(b)
		stops.append(b)
		if i==here: b.grab_focus()
		if passed(i): Heraldry.seal(b,Heraldry.SEAL_GREEN,Vector2(268,42))
		elif i==here: Heraldry.seal(b,Heraldry.SEAL_RED,Vector2(268,42))

func side_battle_button(stop):
	if not revealed(stop) or current_stop()==stop or passed(stop): return
	var id = z*2+stop-8
	var p = PTS[stop]
	var wild = AtlasTexture.new()
	wild.atlas = f.enemy_atlas(true,id if stop!=5 else -1)
	wild.region = f.beast_rect(id) if stop!=5 else f.foe_rect(true)
	var creature = g.place(TextureButton.new(),p.x-88,p.y-201,176,160,self)
	creature.ignore_texture_size = true
	creature.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	creature.texture_normal = wild
	creature.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	creature.focus_mode = FOCUS_NONE
	creature.tooltip_text = stop_names()[stop]
	creature.disabled = not can_visit(stop)
	creature.pressed.connect(travel.bind(stop,trail_hero))

func travel(i,hero):
	if moving or mode!="trail" or not can_visit(i): return
	if i==current_stop():
		arrive(i)
		return
	moving = true
	tween = create_tween()
	tween.tween_property(hero,"position",PTS[i]-Vector2(0,39),.34).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(arrive.bind(i))

func battle(optional=false):
	var stop = 5 if optional else 4
	if mode!="trail" or current_stop()!=stop or not can_visit(stop): return
	close()
	f.visit(z,optional)

func ambush():
	var stop = current_stop()
	if mode!="trail" or moving or stop not in [8,9]: return
	close()
	f.visit(z,true,z*2+stop-8)

func arrive(i):
	moving = false
	if mode!="trail" or not can_visit(i): return
	if not save_change("pos",i): return
	if i in [8,9]:
		if passed(i): trail()
		else: ambush()
		return
	if i in [4,5]:
		battle(i==5)
		return
	if i==0: talk(); return
	if i==2:
		if not save_change("found",true): return
		chest()
		return
	if i in [6,7] and not passed(i):
		encounter(i)
	elif not passed(i):
		start_quiz("trial")
	else: trail()

func objective(index):
	var r = state.get(str(index),{})
	if r.get("done",false): return QUEST[index]+"   ·   Completed"
	if not r.get("accepted",false): return "Talk to "+NPC[index]+" to start "+QUEST[index]+"."
	if r.get("marks",0)==NEED[index]: return "Collect your reward on the trail."
	var count = 0
	for bit in [1,2,4]:
		if r.get("marks",0)&bit: count += 1
	return TASK[index]+"   ·   %d/%d" % [count,3 if NEED[index]==7 else 2]

func dialog(title,detail):
	page("dialog")
	panel(196,220,1280,501)
	txt(title,220,258,1232,86,40)
	txt(detail,222,370,1228,78,26,"f5efdd")
	btn("‹  Trail",288,573,310,trail)

func talk():
	dialog(NPC[z]+"   ·   "+QUEST[z],TASK[z])
	txt("Reward   ·   "+GIFTS[REWARDS[z]],300,465,1072,60,25)
	if region().get("done",false): btn("Visit my room",902,573,480,room)
	elif not region().get("accepted",false): btn("Accept quest",902,573,480,accept,true)
	elif region().get("marks",0)==NEED[z]: btn("Collect reward",902,573,480,claim,true)
	else: txt("Quest in progress",902,573,480,72)

func accept():
	if save_change("accepted",true): trail()

func claim():
	if not region().get("accepted",false) or region().get("marks",0)!=NEED[z] or region().get("done",false): return
	if save_change("done",true): reward(REWARDS[z])

func show_treasure():
	page("dialog")
	panel(196,172,1280,590)
	var doll = preload("res://hero.gd").new()
	add_child(doll)
	doll.setup(g,g.progress.loadout(g.profile))
	doll.position = Vector2(449,624)
	doll.scale = Vector2(.76,.76)
	txt("Secret chest   ·   "+f.PLACES[z],642,212,762,65,28,"ffe3a2")
	txt(Relics.NAMES[z],642,293,762,75,44)
	txt(Relics.BONUS[z]+"   ·   Equipped",642,376,762,60,30,"9df5c8")
	txt(g.spoils.grant(z),642,448,762,58,27,"e3ecff")
	txt(GIFTS[CHESTS[z]]+" added to My Room",642,521,762,48,24)
	btn("‹  Trail",673,613,280,trail)
	btn("Visit my room",992,613,360,room,true)
	selected_slot = SLOT[CHESTS[z]]

func reward(id):
	if id in CHESTS:
		show_treasure()
		f.effects.stream = preload("res://ceremony/chimes.wav")
		f.effects.play()
		return
	dialog("You found the "+GIFTS[id]+"!","Your new decoration is ready in My Room.")
	selected_slot = SLOT[id]
	btn("Visit my room",902,573,480,room,true)
	f.effects.stream = preload("res://ceremony/chimes.wav")
	f.effects.play()

func chest():
	var hits = region().get("hits",0)
	if hits==2:
		show_treasure()
		return
	dialog("Secret chest   ·   "+SPOTS[z][1],"Spell two words to unlock the chest.   %d/2" % hits)
	btn("Unlock",902,573,480,start_quiz.bind("chest"),true)
	draw_chest(false)

func encounter(stop):
	page("encounter")
	var pool = g.db.filter(func(row): return row.grade==g.grade and row.word!=target.get("word",""))
	pool.shuffle()
	target = pool.pop_back()
	solution = target.word.to_lower()
	var prompt = "Which word did you hear?"
	var options = [solution]
	if stop==7:
		var gap = randi_range(0,solution.length()-1)
		prompt = "Find the missing letter     ·     "+solution.left(gap)+" _ "+solution.substr(gap+1)
		solution = solution[gap]
		options = [solution]
		var letters = "abcdefghijklmnopqrstuvwxyz"
		while options.size()<3:
			var letter = letters[randi_range(0,25)]
			if not letter in options: options.append(letter)
	else:
		for row in pool:
			if not row.word.to_lower() in options: options.append(row.word.to_lower())
			if options.size()==3: break
	options.shuffle()
	panel(196,180,1280,590)
	picture(g.nursery.icon(HOSTS[stop-6],3),301,219,168,143)
	txt(ENCOUNTERS[stop-6],215,211,1240,82,40)
	txt(prompt,468,305,871,70,29,"f5efdd")
	feedback = txt("",230,507,1210,62,24)
	for i in options.size():
		var choice = btn(options[i],291+i*370,400,350,respond.bind(options[i]))
		if i==0: choice.grab_focus()
	btn("‹  Trail",291,610,350,trail)
	btn("Listen again",661,610,350,play_encounter)
	btn("Hear a sentence",1031,610,350,play_encounter.bind("sentence"))
	play_encounter()

func play_encounter(kind="word"):
	f.sound.stream = load("res://voice/%s_%s.wav" % [target.word,kind])
	f.sound.play()

func respond(value):
	if mode!="encounter" or current_stop() not in [6,7]: return
	if value!=solution:
		feedback.text = "Try again — listen carefully"
		play_encounter()
		return
	if save_change("echo" if current_stop()==6 else "rune",true):
		f.effects.stream = preload("res://ceremony/chimes.wav")
		f.effects.play()
		trail()

func start_quiz(kind):
	if kind=="chest" and (current_stop()!=2 or passed(2)): return
	if kind=="trial" and current_stop() not in [1,3]: return
	quiz = kind
	var first = region().get("chest_first","") if kind=="chest" else ""
	var choices = g.db.filter(func(row): return row.grade==g.grade and row.word!=target.get("word","") and row.word!=first)
	target = choices.pick_random()
	page("quiz")
	panel(196,180,1280,590)
	txt("Secret chest   ·   %d/2" % region().get("hits",0) if kind=="chest" else SPOTS[z][current_stop()-1]+"   ·   Spelling challenge",215,212,1240,82,37)
	txt("Listen and type the word",230,315,1210,55)
	entry = g.place(LineEdit.new(),430,390,812,80,self)
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.max_length = 32
	Heraldry.field(entry)
	entry.text_submitted.connect(answer)
	var pet = g.progress.active_pet(g.profile)
	var rank = g.progress.pet_stage(g.profile,pet)
	if rank>0:
		picture(g.nursery.icon(pet,rank),286,378,120,115)
		var clue = txt("",433,484,805,54,24)
		var help = btn("Pet hint",1263,394,175,func():
			var word = target.word
			var count = mini(rank,word.length()-1)
			clue.text = game_hint(word,count)
			entry.grab_focus())
		help.tooltip_text = g.nursery.display_name(pet)
	btn("‹  Trail",260,607,231,trail)
	btn("Repeat",510,607,230,listen)
	btn("Hear a sentence",759,607,335,listen.bind("sentence"))
	btn("Cast",1113,607,271,func(): answer(entry.text),true)
	listen()

func game_hint(word,count):
	return word.left(count)+"  "+"_ ".repeat(word.length()-count)+"   ·   %d letters" % word.length()

func listen(kind="word"):
	f.sound.stream = load("res://voice/%s_%s.wav" % [target.word,kind])
	f.sound.play()
	entry.grab_focus()

func answer(value):
	if mode!="quiz": return
	if not value.strip_edges().is_empty(): g.grimoire.record(target,value.strip_edges().to_lower()==target.word.to_lower())
	if value.strip_edges().to_lower()!=target.word.to_lower():
		entry.clear()
		entry.placeholder_text = "Try again — listen carefully"
		listen()
		return
	if quiz=="trial":
		var stop = current_stop()
		if stop not in [1,3]: return
		var r = region().duplicate()
		r["trials"] = r.get("trials",0)|(1<<stop)
		r["marks"] = r.get("marks",0)|((1<<(stop-1))&NEED[z])
		state[str(z)] = r
		if commit() and not g.events.trigger(self): trail()
	else:
		var n = region().get("hits",0)+1
		if n>2: return
		var data = region().duplicate()
		data["hits"] = n
		if n==1: data["chest_first"] = target.word
		else:
			data.erase("chest_first")
			data["marks"] = data.get("marks",0)|(2&NEED[z])
		state[str(z)] = data
		if not commit(): return
		if n==2: reward(CHESTS[z])
		else: start_quiz("chest")

func journal(section=-1):
	if section<0:
		var current = z if mode=="trail" else mini(g.progress.cleared(g.profile),QUEST.size()-1)
		section = floori(current/5.0)
	var previous = return_to if mode=="journal" else ""
	page("journal")
	if previous!="": return_to = previous
	panel(118,38,1436,862)
	txt("Quest Journal",390,62,890,72,40)
	btn("‹  Back",162,62,202,back)
	btn("My Room",1290,62,220,room)
	for tab in 2:
		btn(["Regions 1 – 5","Regions 6 – 10"][tab],488+355*tab,787,337,journal.bind(tab),section==tab)
	for i in range(section*5,mini(section*5+5,QUEST.size())):
		var y = 148+124*(i%5)
		var r = state.get(str(i),{})
		var accessible = g.stat("xp")>=45 and g.stat("alias","")!="" and i<=g.progress.cleared(g.profile)
		panel(158,y,1356,115)
		txt(QUEST[i]+"   ·   "+f.PLACES[i],180,y,994,48,24)
		txt(objective(i) if accessible else ("Earn 45 XP and choose your name." if i==0 else "Defeat the "+f.FOES[i-1]+" to enter."),180,y+49,994,46,20,"d4f1e4")
		if accessible:
			var opened = r.get("hits",0)==2
			btn("Explore   ·   "+("1/1" if opened else "0/1")+" chest",1170,y+10,308,explore.bind(i)).size.y = 51
			txt(Relics.BONUS[i] if opened else "Secret chest",1160,y+64,328,34,18,"9df5c8" if opened else "e3c18d")
		else: txt("Locked",1170,y+12,308,72)

func back():
	match mode:
		"trail": f.world()
		"dialog","quiz","encounter": trail()
		"journal":
			match return_to:
				"map": f.world()
				"trail": trail()
				_: f.leave()
		_: f.leave()

func _input(event):
	if visible and mode=="trail" and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
		var index = stops.find(get_viewport().gui_get_focus_owner())
		if index<0: index = current_stop()
		var direction = {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[event.keycode]
		for step in [-1,1]:
			var next = ROUTE.find(index)+step
			if next<0 or next>=ROUTE.size(): continue
			var stop = ROUTE[next]
			if can_visit(stop) and (PTS[stop]-PTS[index]).normalized()==direction:
				stops[stop].grab_focus()
				break
		get_viewport().set_input_as_handled()
		return
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()

func gift_region(id):
	return CHESTS.find(id) if id in CHESTS else REWARDS.find(id)

func owns(id):
	var r = state.get(str(gift_region(id)),{})
	return r.get("hits",0)==2 if id in CHESTS else r.get("done",false)

func room():
	preview = state.get("room",{}).get(str(selected_slot),-1) if visible else g.stat("adventure_v1",{}).get("room",{}).get(str(selected_slot),-1)
	render_room()

func choose_slot(i):
	selected_slot = i
	room()

func try_item(id):
	if id!=-1 and (not owns(id) or SLOT[id]!=selected_slot): return
	preview = id
	render_room()

func place_item():
	var layout = state.get("room",{}).duplicate()
	layout[str(selected_slot)] = preview
	state["room"] = layout
	if commit(): room()

func wardrobe():
	f.leave()
	g.voice.stop()
	g.toggle_shop()

func render_room():
	page("room")
	btn(THEMES[theme()]+"  ›",30,116,320,next_theme)
	panel(430,22,812,82)
	txt(g.stat("alias","Apprentice")+"'s Room",430,22,812,82,33)
	btn("‹  Academy",34,27,245,f.leave)
	btn("Wardrobe",1385,27,248,wardrobe)
	var pet = g.progress.active_pet(g.profile)
	if pet!="": picture(g.nursery.icon(pet,g.progress.pet_stage(g.profile,pet)),400,506,185,185)
	var trophies = g.codexbook.trophy_count()
	if trophies>0:
		picture(g.satchel.icon(16),1360,525,118,118)
		panel(1300,643,265,54)
		txt("Trophies  × "+str(trophies),1300,643,265,54,23)
	panel(25,754,1622,172)
	for i in 5:
		btn(SLOTS[i],46+205*i,766,193,choose_slot.bind(i),selected_slot==i)
	btn("Remove",1080,766,166,try_item.bind(-1))
	btn("Cancel",1257,766,164,room)
	btn("Save",1433,766,190,place_item,true)
	var x = 52
	for id in GIFTS.size():
		if SLOT[id]!=selected_slot: continue
		if owns(id): btn(GIFTS[id],x,845,376,try_item.bind(id),preview==id)
		else: txt(("Chest" if id in CHESTS else "Quest")+" · "+f.PLACES[gift_region(id)],x,845,376,72,21,"ded2ba")
		x += 396

func draw_chest(opened):
	var box = Panel.new()
	g.place(box,659,530,182,105,self)
	var style = g.box("8f4724",14)
	style.set_border_width_all(6)
	style.border_color = Color("ffc464")
	box.add_theme_stylebox_override("panel",style)
	var band = g.place(ColorRect.new(),659,572,182,7,self)
	band.color = Color("ffc464")
	for x in [688,798]:
		var strap = g.place(ColorRect.new(),x,532,12,100,self)
		strap.color = Color("eaa449")
	panel(725,553,50,53)
	txt("√" if opened else "♦",725,553,50,53,24)

func star(c,r,colour):
	for i in 4:
		var arm = Vector2.from_angle(i*PI/4)*r
		draw_line(c-arm,c+arm,colour,3,true)

func draw_decor():
	var layout = state.get("room",{})
	var gold = Color("ffc66d")
	var dark = Color("33223b")
	for i in 5:
		var id = preview if i==selected_slot else layout.get(str(i),-1)
		if id<0 or id>=GIFTS.size() or not owns(id) or SLOT[id]!=i: continue
		var offsets = [[Vector2(133,92),Vector2(-12,10),Vector2.ZERO,Vector2(-24,17),Vector2(38,71)],
			[Vector2(112,127),Vector2(-17,5),Vector2.ZERO,Vector2(-25,15),Vector2(89,86)]]
		if theme()<2: draw_set_transform(offsets[theme()][i])
		match id:
			14:
				var p = Vector2(473,447)
				for sign_y in [-1,1]:
					draw_colored_polygon(PackedVector2Array([p,p+Vector2(-30,43*sign_y),p+Vector2(30,43*sign_y)]),Color("8ae3f4"))
					draw_line(p+Vector2(-44,48*sign_y),p+Vector2(44,48*sign_y),gold,12)
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,20),p+Vector2(-28,43),p+Vector2(28,43)]),Color("e27b24"))
				draw_line(p+Vector2(-14,-18),p+Vector2(14,-18),gold,8)
				draw_line(p,p+Vector2(0,24),gold,3)
			15:
				draw_rect(Rect2(1088,181,222,318),dark)
				draw_rect(Rect2(1096,189,206,302),gold,false,7)
				draw_texture_rect_region(f.REALM2,Rect2(1108,238,182,182),f.frontier_sprite(1,1))
				star(Vector2(1199,450),14,gold)
			16:
				var p = Vector2(1501,350)
				for k in 12:
					var v = Vector2.from_angle(k*TAU/12)
					draw_line(p+v*45,p+v*58,gold,12,true)
				draw_circle(p,48,dark)
				draw_arc(p,46,0,TAU,48,gold,6,true)
				draw_line(p,p+Vector2(2,-32),gold,5,true)
				draw_line(p,p+Vector2(21,10),gold,6,true)
				draw_circle(p,6,Color.WHITE)
			10,12:
				var p = Vector2(472,410) if id==10 else Vector2(1501,350)
				draw_circle(p,51,dark)
				draw_circle(p,42,Color("3bcdda" if id==10 else "ff8869"))
				draw_circle(p-Vector2(7,8),29,Color("ccfff6"))
				draw_arc(p,48,0,TAU,48,gold,5)
				star(p,25,Color.WHITE)
			0,8:
				var p = Vector2(472,438)
				for r in range(120,35,-4): draw_circle(p,r,Color("ffb64b07"))
				draw_line(p,p+Vector2(0,68),gold,12)
				draw_line(Vector2(433,505),Vector2(511,505),gold,10)
				draw_circle(p,41,Color("a15425"))
				draw_circle(p,33,Color("ffec94"))
				if id==0:
					draw_circle(p-Vector2(0,26),30,Color("ad6031"))
					draw_line(p-Vector2(40,18),p+Vector2(40,-18),gold,7)
				else:
					for k in [-19,0,19]: draw_line(p+Vector2(k,-32),p+Vector2(k,32),dark,5)
				star(p,14,Color.WHITE)
			1,5,7:
				var c = Vector2(1199,340)
				draw_rect(Rect2(1088,181,222,318),dark)
				draw_rect(Rect2(1096,189,206,302),gold,false,7)
				draw_rect(Rect2(1107,200,184,280),[Color("23455e"),Color("483267"),Color("bd9059")][[1,5,7].find(id)])
				if id==5: draw_texture_rect(g.nursery.icon("owl",3),Rect2(1108,248,182,182),false)
				else:
					var pts = PackedVector2Array()
					for k in 6:
						var p = c+Vector2(60*sin(4*k+1),k*40-105)
						pts.append(p)
						if id==1: star(p,12,gold)
						else: draw_circle(p,8,dark)
					draw_polyline(pts,gold if id==1 else dark,4,true)
			2,9,13,18:
				draw_set_transform(Vector2(874,690),0,Vector2(1,.21))
				draw_circle(Vector2.ZERO,296,dark)
				draw_circle(Vector2.ZERO,284,gold)
				draw_circle(Vector2.ZERO,275,Color({2:"316783",18:"276e56"}.get(id,"503e7a")))
				draw_arc(Vector2.ZERO,240,0,TAU,90,gold,5,true)
				if id==18:
					for k in 8: draw_circle(Vector2.from_angle(k*TAU/8)*143,49,Color("bade6b"))
					star(Vector2.ZERO,91,gold)
				elif id==13: star(Vector2.ZERO,218,gold)
				elif id==2: star(Vector2.ZERO,200,Color.WHITE)
				else:
					draw_circle(Vector2.ZERO,156,gold)
					draw_circle(Vector2(60,-28),141,Color("503e7a"))
				draw_set_transform(Vector2.ZERO)
			3:
				draw_set_transform(Vector2(1501,350)+(offsets[theme()][i] if theme()<2 else Vector2.ZERO),0,Vector2(.74,1))
				draw_circle(Vector2.ZERO,47,Color("261b39"))
				draw_arc(Vector2.ZERO,45,0,TAU,48,gold,3)
				star(Vector2.ZERO,18,Color("f896ff"))
				draw_set_transform(Vector2.ZERO)
			6:
				for k in 3:
					draw_rect(Rect2(1430+10*sin(k*4),313+28*k,139,23),[Color("236d69"),Color("a33c50"),Color("573f83")][k])
					draw_line(Vector2(1448,323+28*k),Vector2(1552,323+28*k),gold,4)
			4,11,17,19:
				draw_colored_polygon(PackedVector2Array([Vector2(0,323),Vector2(197,196),Vector2(398,323),Vector2(375,405),Vector2(204,347),Vector2(0,407)]),Color({4:"452c73",11:"b75d24",17:"a0442c",19:"1c5360"}[id]))
				for k in 7:
					var p = Vector2(31+53*k,330-52*sin(k*PI/6))
					if id==19: draw_arc(p,14,0,TAU,16,gold,5,true)
					elif id==17: draw_polyline(PackedVector2Array([p+Vector2(-15,8),p+Vector2(0,-12),p+Vector2(15,8)]),gold,4,true)
					else: star(p,12,gold)
				draw_line(Vector2(0,323),Vector2(398,323),gold,6)
		draw_set_transform(Vector2.ZERO)
