extends Control
# Every opened chest maps to one fixed item. This also covers earlier saves.
const H = preload("res://heraldry.gd")
const KEY = "treasure_slots_v1"
const RARITY = ["Common","Uncommon","Rare","Epic","Legendary"]
const PALETTE = ["ebe3ce","7ee7a4","79c7ff","d3a2ff","ffb452"]
const SLOTS = ["Ring","Brooch","Pendant"]
const STATS = ["atk","def","mana"]
const LABELS = ["Attack","Defence","Mana"]
# Name, slot, rarity, attack, defence, mana. Keep the region order stable.
const ITEMS = [
	["Oak Ring",0,0,2,0,0], ["Tower Brooch",1,0,0,1,0],
	["Frost Pendant",2,1,0,0,1], ["Cinder Ring",0,1,3,0,0],
	["Moon Brooch",1,2,0,2,0], ["Tide Pendant",2,2,0,0,2],
	["Solar Ring",0,3,4,0,1], ["Scarab Brooch",1,3,2,2,0],
	["Spore Pendant",2,4,0,1,2], ["Clockwork Ring",0,4,6,1,0],
]

var game
var panel
var status = ""

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("100c23c9")
	panel = game.place(Panel.new(),116,33,1440,874,self)
	H.banner(panel,panel.size)
	hide()

func grant(zone):
	if zone<0 or zone>=ITEMS.size() or zone not in game.progress.relics(game.profile): return ""
	return RARITY[ITEMS[zone][2]]+" · "+ITEMS[zone][0]

static func equipped(progress,profile):
	var choices = progress.get_stat(profile,KEY,{})
	var result = {}
	if not choices is Dictionary: return result
	var found = progress.relics(profile)
	for slot in SLOTS:
		var id = choices.get(slot,-1)
		if id is int and id>=0 and id<ITEMS.size() and id in found and SLOTS[ITEMS[id][1]]==slot:
			result[slot] = id
	return result

static func equipped_bonus(progress,profile):
	var result = {"atk":0,"def":0,"mana":0}
	for id in equipped(progress,profile).values():
		for i in STATS.size(): result[STATS[i]] += ITEMS[id][3+i]
	return result

func bonus():
	return equipped_bonus(game.progress,game.profile)

func toggle(id):
	if id<0 or id>=ITEMS.size() or id not in game.progress.relics(game.profile): return
	var old = game.stat(KEY,{})
	var worn = equipped(game.progress,game.profile)
	var item = ITEMS[id]
	var slot = SLOTS[item[1]]
	if worn.get(slot)==id:
		worn.erase(slot)
		status = item[0]+" removed."
	else:
		worn[slot] = id
		status = item[0]+" equipped."
	game.put(KEY,worn)
	if game.progress.save()!=OK:
		game.put(KEY,old)
		status = "Could not save your equipment."
	render(id)

func open():
	if game.menu.visible or game.forest.visible or game.nursery.visible or game.hatch_pending!="": return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	status = ""
	show()
	render()

func close():
	if not visible: return
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func caption(content,x,y,w,h,sz,colour=""):
	var label = game.place(Label.new(),x,y,w,h,panel)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",sz)
	if colour.is_empty(): H.ink(label)
	else:
		H.lettering(label)
		label.add_theme_color_override("font_color",Color(colour))
	label.text = content
	return label

func button(title,x,y,w,cb,active=false):
	var b = game.place(Button.new(),x,y,w,54,panel)
	H.plaque(b,"225650",active)
	b.add_theme_font_size_override("font_size",22)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.text = title
	b.pressed.connect(cb)
	return b

func render(focus_id=-1):
	for node in panel.get_children():
		panel.remove_child(node)
		node.queue_free()
	var found = game.progress.relics(game.profile)
	var worn = equipped(game.progress,game.profile)
	var stats = bonus()
	caption("Treasure Vault",360,25,720,64,44)
	caption("%d / %d collected" % [found.size(),ITEMS.size()],30,33,286,54,24)
	var back = button("‹  Back",1214,33,190,close)
	if focus_id<0: back.grab_focus()
	caption("Open secret chests to collect equipment. Wear one ring, one brooch and one pendant.",30,88,1380,46,24)
	for i in ITEMS.size():
		var item = ITEMS[i]
		var unlocked = i in found
		var active = i in worn.values()
		var tint = PALETTE[item[2]]
		var x = 33+277*(i%5)
		var y = 149+301*floori(i/5.0)
		var card = game.place(Panel.new(),x,y,266,290,panel)
		var style = game.box("173934" if active else ("1c1c36" if unlocked else "332c36"),16)
		style.set_border_width_all(4 if active else 2)
		style.border_color = Color(tint) if unlocked else Color("664a33")
		card.add_theme_stylebox_override("panel",style)
		var symbol = Jewel.new()
		symbol.region = i
		symbol.slot = item[1]
		symbol.gem = Color(tint)
		symbol.position = Vector2(133,88)
		symbol.modulate = Color.WHITE if unlocked else Color(.82,.77,.71,.55)
		card.add_child(symbol)
		caption(RARITY[item[2]].to_upper(),x,y+8,266,34,17,tint)
		caption(item[0],x,y+140,266,36,24,"fff2d6")
		var boosts = []
		for stat in STATS.size():
			if item[3+stat]>0: boosts.append("+%d %s" % [item[3+stat],LABELS[stat]])
		caption("   ".join(boosts),x,y+177,266,37,19,tint)
		if unlocked:
			var title = "Remove" if active else ("Swap" if worn.has(SLOTS[item[1]]) else "Equip")
			var b = button(title,x+32,y+221,202,toggle.bind(i),active)
			if focus_id==i: b.grab_focus()
		else:
			caption("Chest   ·   "+game.forest.PLACES[i],x,y+218,266,55,18,"d7c7ae")
	caption("Equipped   ·   +%d Attack      +%d Defence      +%d Mana" % [stats.atk,stats.def,stats.mana],36,756,1368,51,28)
	caption(status if status!="" else "These bonuses stack with your relics and shop equipment.",36,806,1368,38,21)

	# Keep keyboard navigation inside the vault rather than the Academy underneath.
	var buttons = panel.get_children().filter(func(node): return node is Button)
	for i in buttons.size():
		var b = buttons[i]
		b.focus_previous = b.get_path_to(buttons[i-1])
		b.focus_next = b.get_path_to(buttons[(i+1)%buttons.size()])
		b.focus_neighbor_left = b.focus_previous
		b.focus_neighbor_right = b.focus_next
		b.focus_neighbor_top = b.get_path_to(buttons[i-5] if i>5 else back)
		b.focus_neighbor_bottom = b.get_path_to(buttons[1] if i==0 and buttons.size()>1 else (buttons[i+5] if i+5<buttons.size() else back))

class Jewel extends Node2D:
	var region = 0
	var slot = 0
	var gem = Color.WHITE
	func _draw():
		var gold = Color("e6ad57")
		var light = Color("ffe6a1")
		var centre = Vector2.ZERO
		draw_circle(Vector2.ZERO,49,Color(gem,.09),true,-1,true)
		if slot==0:
			for band in [[28,13,"906134"],[29,9,"ffce71"],[32,2,"ffebac"]]:
				draw_arc(Vector2(0,8),band[0],0,TAU,48,Color(band[2]),band[1],true)
			centre = Vector2(0,-18)
		elif slot==1:
			for i in 8:
				var p = Vector2.from_angle(PI*i/4)
				draw_colored_polygon(PackedVector2Array([p*42,p.rotated(.45)*18,p.rotated(-.45)*18]),gold)
				draw_circle(p*37,3,light,true,-1,true)
			draw_circle(centre,27,gold,true,-1,true)
		else:
			for side in [-1,1]:
				for i in 9:
					draw_circle(Vector2(side*(35-i*4),-38+i*4),3.7,light if i%2 else gold,true,-1,true)
			centre = Vector2(0,14)
			draw_circle(Vector2(0,-6),8,gold,false,4,true)
		# Region-specific metalwork, distinct even for players who cannot distinguish colours.
		match region:
			0,3:
				for side in [-1,1]:
					var tip = Vector2(side*35,-33 if region==0 else -43)
					var left = Vector2(side*29,-7)
					var right = Vector2(side*10,-19)
					draw_colored_polygon(PackedVector2Array([left,tip,right]),Color("99bc63" if region==0 else "ff8344"))
					draw_polyline(PackedVector2Array([left,tip,right]),light,2,true)
			1:
				for x in [-18,0,18]:
					draw_rect(Rect2(x-6,-37,12,16),gold)
			2,6:
				for i in (6 if region==2 else 12):
					var ray = Vector2.from_angle(i*TAU/(6 if region==2 else 12))
					draw_line(centre+ray*18,centre+ray*31,light,3,true)
			4:
				draw_arc(centre,35,.6,TAU-.6,24,light,6,true)
			5:
				draw_arc(centre,31,PI*.09,PI*.91,30,gem,4,true)
				for delta in [-32,32]: draw_circle(centre+Vector2(delta,0),5,light,true,-1,true)
			7:
				for side in [-1,1]:
					for row in 3:
						var start = Vector2(side*31,-21+16*row)
						draw_line(start,start+Vector2(side*12,-6),light,6,true)
			8:
				for x in [-24,0,24]:
					draw_circle(Vector2(x,-19+abs(x)*.25),8,gold,true,-1,true)
					draw_circle(Vector2(x,-19+abs(x)*.25),5,gem,true,-1,true)
			9:
				for i in 12:
					var v = Vector2.from_angle(i*PI/6)
					draw_line(Vector2(0,8)+v*31,Vector2(0,8)+v*40,gold,9,true)
		var points = PackedVector2Array()
		for i in 6:
			var angle = TAU*i/6
			points.append(centre+Vector2(18*sin(angle),-23*cos(angle)))
		for i in 6:
			draw_colored_polygon(PackedVector2Array([centre,points[i],points[(i+1)%6]]),gem.darkened([.12,.52,.33,.15,.37,.03][i]))
		points.append(points[0])
		draw_polyline(points,light,3,true)
		draw_line(centre+Vector2(-8,-9),centre+Vector2(-2,-14),Color.WHITE,4,true)
