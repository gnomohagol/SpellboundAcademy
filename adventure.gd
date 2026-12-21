extends Control

const Relics = preload("res://relics.gd")
const NPC = ["Ranger Ivy","Librarian Finn","Cartographer Ada","Smith Flint","Astronomer Luna"]
const QUEST = ["The Lost Feather","Missing Pages","Across the Ice","Light the Braziers","Fallen Stars"]
const TASK = ["Find the feather by the river, then search the oak.","Find a page in the archives and one on the stairs.","Mark the three trail signs.","Light both braziers with a spelling charm.","Collect the three star fragments."]
const CLUE = ["Follow the fireflies to the hollow oak.","Look for an upside-down rune on the stairs.","Follow the footprints to the ice cave.","Look for sparks at the lava vent.","Find the moon-shaped shadow on the balcony."]
const SPOTS = [["Riverbank","Hollow Oak","Stone Bridge"],["Archives","Spiral Stairs","Bell Tower"],["Frozen Lake","Ice Cave","Snowy Pass"],["West Brazier","Lava Vent","East Brazier"],["Observatory","Balcony","Moon Garden"]]
const NEED = [3,3,7,5,7]
const GIFTS = ["Acorn Lamp","Star Tapestry","Snowflake Rug","Obsidian Egg","Midnight Canopy","Owl Portrait","Floating Books","Framed Map","Copper Lantern","Moon Rug"]
const SLOTS = ["Bedside","Wall","Floor","Shelf","Bed"]
const SLOT = [0,1,2,3,4,1,3,1,0,2]
const PTS = [Vector2(230,455),Vector2(615,275),Vector2(600,600),Vector2(1020,455),Vector2(1400,275)]
const LINKS = [[0,1],[0,2],[1,3],[2,3],[3,4]]
var f
var g
var z = 0
var state = {}
var mode = ""
var target = {}
var entry
var quiz = ""
var tween
var selected_slot = 0
var preview = -1
var return_to = ""
var moving = false
var stops = []
const Overworld = preload("res://overworld.gd")
var walking = false
var world

func setup(parent):
	f = parent
	g = f.game
	size = f.size
	hide()

func close():
	if tween: tween.kill()
	moving = false
	stops.clear()
	world = null
	walking = false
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
	data[key] = value
	state[str(z)] = data
	return commit()

func commit():
	var old = g.stat("adventure_v1",{})
	g.put("adventure_v1",state.duplicate(true))
	if g.progress.save()==OK: return true
	g.put("adventure_v1",old)
	state = old.duplicate(true)
	if walking:
		world.save_error()
		return false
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

func _draw():
	if not visible: return
	if mode=="room":
		draw_texture_rect(preload("res://art/room.png"),Rect2(Vector2.ZERO,size),false)
		draw_decor()
		return
	if mode=="journal":
		draw_texture_rect(preload("res://art/land.png"),Rect2(Vector2.ZERO,size),false)
	else:
		if z==0: draw_texture_rect(f.BACK,Rect2(Vector2.ZERO,size),false)
		else: draw_texture_rect_region(f.SCENES,Rect2(Vector2.ZERO,size),f.region(f.SCENES))
	draw_rect(Rect2(Vector2.ZERO,size),Color("08182850"))
	if mode!="trail" or walking: return
	for link in LINKS:
		var a = PTS[link[0]]
		var b = PTS[link[1]]
		draw_line(a,b,Color("2d1f24bb"),12,true)
		draw_dashed_line(a,b,Color("ffe7a0"),5,14,true,true)
	for j in 9:
		var point = PTS[2]+Vector2.from_angle(j*2.4)*(90+j*6)
		draw_circle(point,9,Color("fff0a543"))
		draw_circle(point,4,Color("fff4b0"))

func explore(index):
	if index<0 or index>4 or index>g.progress.cleared(g.profile) or g.stat("xp")<45 or g.stat("alias","")=="": return
	z = index
	f.zone = z
	trail()

func trail():
	page("trail")
	walking = Overworld.has_map(z)
	if walking:
		world = Overworld.new()
		add_child(world)
		world.setup(self,z,region().get("pos",0))
		stops = world.stops.duplicate()
	else:
		trail_graph()
	panel(414,26,844,91)
	txt(f.PLACES[z],414,26,844,91,36)
	btn("‹  World map",42,36,236,f.world)
	btn("Quest Journal",1350,36,272,journal)
	panel(46,737,1580,164)
	txt(objective(z),72,747,1110,64,25)
	txt(CLUE[z] if not region().get("found",false) else ("Chest opened" if region().get("hits",0)==2 else "Secret chest found! Return to "+SPOTS[z][1]+"."),72,809,1110,66,23,"b8ede1")
	btn("Battle now",1210,783,365,battle,true)
	if not walking: side_battle_button()

func trail_graph():
	var here = region().get("pos",0)
	var names = [NPC[z]]+SPOTS[z]+[f.FOES[z]]
	var hero = preload("res://hero.gd").new()
	add_child(hero)
	hero.setup(g,g.progress.loadout(g.profile))
	hero.scale = Vector2(.27,.27)
	hero.position = PTS[here]-Vector2(0,39)
	var pet = g.progress.active_pet(g.profile)
	if pet!="": picture(g.nursery.icon(pet,g.progress.pet_stage(g.profile,pet)),235,-280,285,285,hero)
	for i in 5:
		var p = PTS[i]
		var b = btn(names[i],p.x-154,p.y-36,308,travel.bind(i,hero),i==here)
		stops.append(b)
		if i==here: b.grab_focus()
		if i in [1,2,3] and region().get("marks",0)&(1<<(i-1)):
			txt("✓",p.x+95,p.y-33,50,66,26,"97ffd5")

func side_battle_button():
	var wild = AtlasTexture.new()
	wild.atlas = f.REALM
	wild.region = f.WILD_RECTS[z]
	var creature = g.place(TextureButton.new(),1325,385,176,160,self)
	creature.ignore_texture_size = true
	creature.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	creature.texture_normal = wild
	creature.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	creature.focus_mode = FOCUS_NONE
	creature.tooltip_text = "Side battle · "+f.WILD[z]
	creature.pressed.connect(battle.bind(true))
	stops.append(btn(f.WILD[z],1235,552,345,battle.bind(true)))

func travel(i,hero):
	if moving: return
	var here = region().get("pos",0)
	var paths = {here:[here]}
	var todo = [here]
	while not todo.is_empty():
		var a = todo.pop_front()
		for link in LINKS:
			if a not in link: continue
			var b = link[1] if a==link[0] else link[0]
			if not paths.has(b):
				paths[b] = paths[a]+[b]
				todo.append(b)
	moving = true
	tween = create_tween()
	for step in paths[i].slice(1):
		tween.tween_property(hero,"position",PTS[step]-Vector2(0,39),.34).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(arrive.bind(i))

func battle(optional=false):
	if moving and not walking: return
	if walking and not optional and region().get("pos",0)!=4:
		if not save_change("pos",4): return
	close()
	f.visit(z,optional)

func arrive(i):
	moving = false
	if not save_change("pos",i): return
	if i==4: battle(); return
	if i==0: talk(); return
	var bit = 1<<(i-1)
	var marks = region().get("marks",0)
	if z==3 and i!=2 and not (marks&bit):
		start_quiz("brazier")
		return
	if i==2 and not save_change("found",true): return
	if z==0 and i==2 and not (marks&1): bit = 0
	if z==0 and i==1 and region().get("found",false): bit = 3
	if not save_change("marks",marks|(bit&NEED[z])): return
	if i==2: chest(); return
	trail()

func objective(index):
	var r = state.get(str(index),{})
	if r.get("done",false): return QUEST[index]+"   ·   Completed"
	if not r.get("accepted",false): return "Talk to "+NPC[index]+" to start "+QUEST[index]+"."
	if r.get("marks",0)==NEED[index]: return "Return to "+NPC[index]+" for your reward."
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
	txt("Reward   ·   "+GIFTS[z+5],300,465,1072,60,25)
	if region().get("done",false): btn("Visit my room",902,573,480,room)
	elif not region().get("accepted",false): btn("Accept quest",902,573,480,accept,true)
	elif region().get("marks",0)==NEED[z]: btn("Collect reward",902,573,480,claim,true)
	else: txt("Quest in progress",902,573,480,72)

func accept():
	if save_change("accepted",true): trail()

func claim():
	if not region().get("accepted",false) or region().get("marks",0)!=NEED[z] or region().get("done",false): return
	if save_change("done",true): reward(z+5)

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
	txt("Your bonuses stack with your other gear.",642,456,762,49,22,"e3ecff")
	txt(GIFTS[z]+" added to My Room",642,521,762,48,24)
	btn("‹  Trail",673,613,280,trail)
	btn("Visit my room",992,613,360,room,true)
	selected_slot = SLOT[z]

func reward(id):
	if id<5:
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

func start_quiz(kind):
	quiz = kind
	var first = region().get("chest_first","") if kind=="chest" else ""
	var choices = g.db.filter(func(row): return row.grade==g.grade and row.word!=target.get("word","") and row.word!=first)
	target = choices.pick_random()
	page("quiz")
	panel(196,180,1280,590)
	txt("Secret chest   ·   %d/2" % region().get("hits",0) if kind=="chest" else "Light the brazier",215,212,1240,82,37)
	txt("Listen and type the word",230,315,1210,55)
	entry = g.place(LineEdit.new(),430,390,812,80,self)
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.max_length = 32
	entry.text_submitted.connect(answer)
	btn("‹  Trail",260,607,231,trail)
	btn("Repeat",510,607,230,listen)
	btn("Hear a sentence",759,607,335,listen.bind("sentence"))
	btn("Cast",1113,607,271,func(): answer(entry.text),true)
	listen()

func listen(kind="word"):
	f.sound.stream = load("res://voice/%s_%s.wav" % [target.word,kind])
	f.sound.play()
	entry.grab_focus()

func answer(value):
	if mode!="quiz": return
	if value.strip_edges().to_lower()!=target.word.to_lower():
		entry.clear()
		entry.placeholder_text = "Try again — listen carefully"
		listen()
		return
	if quiz=="brazier":
		if save_change("marks",region().get("marks",0)|(1<<(region().pos-1))): trail()
	else:
		var n = region().get("hits",0)+1
		if n>2: return
		var data = region().duplicate()
		data["hits"] = n
		if n==1: data["chest_first"] = target.word
		else: data.erase("chest_first")
		state[str(z)] = data
		if not commit(): return
		if n==2: reward(z)
		else: start_quiz("chest")

func journal():
	page("journal")
	panel(118,38,1436,862)
	txt("Quest Journal",390,62,890,72,40)
	btn("‹  Back",162,62,202,back)
	btn("My Room",1290,62,220,room)
	for i in 5:
		var y = 163+141*i
		var r = state.get(str(i),{})
		var accessible = g.stat("xp")>=45 and g.stat("alias","")!="" and i<=g.progress.cleared(g.profile)
		panel(158,y,1356,128)
		txt(QUEST[i]+"   ·   "+f.PLACES[i],180,y+8,994,52,26)
		txt(objective(i) if accessible else ("Earn 45 XP and choose your name." if i==0 else "Defeat the "+f.FOES[i-1]+" to enter."),180,y+61,994,50,21,"d4f1e4")
		if accessible:
			var opened = r.get("hits",0)==2
			btn("Explore   ·   "+("1/1" if opened else "0/1")+" chest",1170,y+12,308,explore.bind(i))
			txt(Relics.BONUS[i] if opened else "Secret chest",1160,y+84,328,34,19,"9df5c8" if opened else "e3c18d")
		else: txt("Locked",1170,y+28,308,72)

func back():
	match mode:
		"trail": f.world()
		"dialog","quiz": trail()
		"journal":
			match return_to:
				"map": f.world()
				"trail": trail()
				_: f.leave()
		_: f.leave()

func _input(event):
	if visible and mode=="trail" and not walking and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
		var index = stops.find(get_viewport().gui_get_focus_owner())
		var step = 1 if event.keycode in [KEY_DOWN,KEY_RIGHT] else -1
		stops[posmod(index+step,stops.size())].grab_focus()
		get_viewport().set_input_as_handled()
		return
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()

func owns(id):
	var r = state.get(str(id%5),{})
	return r.get("hits",0)==2 if id<5 else r.get("done",false)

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
	panel(430,22,812,82)
	txt(g.stat("alias","Apprentice")+"'s Room",430,22,812,82,33)
	btn("‹  Academy",34,27,245,f.leave)
	btn("Wardrobe",1385,27,248,wardrobe)
	var pet = g.progress.active_pet(g.profile)
	if pet!="": picture(g.nursery.icon(pet,g.progress.pet_stage(g.profile,pet)),400,506,185,185)
	panel(25,754,1622,172)
	for i in 5:
		btn(SLOTS[i],46+205*i,766,193,choose_slot.bind(i),selected_slot==i)
	btn("Remove",1080,766,166,try_item.bind(-1))
	btn("Cancel",1257,766,164,room)
	btn("Save",1433,766,190,place_item,true)
	var x = 52
	for id in GIFTS.size():
		if SLOT[id]!=selected_slot: continue
		if owns(id): btn(GIFTS[id],x,845,490,try_item.bind(id),preview==id)
		else: txt(("Chest" if id<5 else "Quest")+" · "+f.PLACES[id%5],x,845,490,72,21,"ded2ba")
		x += 528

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
	txt("✓" if opened else "◆",725,553,50,53,24)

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
		match id:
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
			2,9:
				draw_set_transform(Vector2(874,690),0,Vector2(1,.21))
				draw_circle(Vector2.ZERO,296,dark)
				draw_circle(Vector2.ZERO,284,gold)
				draw_circle(Vector2.ZERO,275,Color("316783") if id==2 else Color("503e7a"))
				draw_arc(Vector2.ZERO,240,0,TAU,90,gold,5,true)
				if id==2: star(Vector2.ZERO,200,Color.WHITE)
				else:
					draw_circle(Vector2.ZERO,156,gold)
					draw_circle(Vector2(60,-28),141,Color("503e7a"))
				draw_set_transform(Vector2.ZERO)
			3:
				draw_set_transform(Vector2(1501,350),0,Vector2(.74,1))
				draw_circle(Vector2.ZERO,47,Color("261b39"))
				draw_arc(Vector2.ZERO,45,0,TAU,48,gold,3)
				star(Vector2.ZERO,18,Color("f896ff"))
				draw_set_transform(Vector2.ZERO)
			6:
				for k in 3:
					draw_rect(Rect2(1430+10*sin(k*4),313+28*k,139,23),[Color("236d69"),Color("a33c50"),Color("573f83")][k])
					draw_line(Vector2(1448,323+28*k),Vector2(1552,323+28*k),gold,4)
			4:
				draw_colored_polygon(PackedVector2Array([Vector2(0,323),Vector2(197,196),Vector2(398,323),Vector2(375,405),Vector2(204,347),Vector2(0,407)]),Color("452c73"))
				for k in 7: star(Vector2(31+53*k,330-52*sin(k*PI/6)),12,gold)
				draw_line(Vector2(0,323),Vector2(398,323),gold,6)
