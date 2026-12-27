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
var relic_tab = false
const Relics = preload("res://relics.gd")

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
	change_jewel(id)
	render(id)

func change_jewel(id):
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

func open():
	if game.menu.visible or game.forest.visible or game.nursery.visible or game.hatch_pending!="": return
	relic_tab = false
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

func show_tab(relics):
	relic_tab = relics
	status = ""
	render()

func open_gear():
	hide()
	game.toggle_shop()

func render(focus_id=-1):
	for node in panel.get_children():
		panel.remove_child(node)
		node.queue_free()
	var found = game.progress.relics(game.profile)
	var worn = equipped(game.progress,game.profile)
	var stats = bonus()
	button("Gear & Cloaks",310,33,258,open_gear)
	button("Jewels",584,33,246,show_tab.bind(false),not relic_tab)
	button("Relics",846,33,246,show_tab.bind(true),relic_tab)
	caption("%d / %d collected" % [found.size(),ITEMS.size()],30,33,286,54,24)
	var back = button("‹  Back",1214,33,190,close)
	if focus_id<0: back.grab_focus()
	caption("All collected relics are always equipped. Their bonuses stack." if relic_tab else "Equip one ring, one brooch and one pendant. Swap them whenever you like.",30,88,1380,46,24)
	for i in ITEMS.size():
		var item = ITEMS[i]
		var unlocked = i in found
		var active = unlocked if relic_tab else i in worn.values()
		var tint = PALETTE[item[2]]
		var x = 33+277*(i%5)
		var y = 149+301*floori(i/5.0)
		var card = game.place(Panel.new(),x,y,266,290,panel)
		var style = game.box("173934" if active else ("1c1c36" if unlocked else "332c36"),16)
		style.set_border_width_all(4 if active else 2)
		style.border_color = Color(tint) if unlocked else Color("664a33")
		card.add_theme_stylebox_override("panel",style)
		if relic_tab:
			var image = game.place(TextureRect.new(),73,22,120,120,card)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.texture = Relics.icon(i)
			image.modulate = Color.WHITE if unlocked else Color(.58,.55,.61,.6)
			caption(Relics.NAMES[i],x,y+141,266,36,23,"fff2d6")
			caption(Relics.BONUS[i],x,y+180,266,36,18,"ffda87")
			caption("Always equipped" if unlocked else game.forest.PLACES[i],x,y+223,266,46,19,"9df5c8" if unlocked else "d7c7ae")
			continue
		var symbol = game.place(TextureRect.new(),84,42,98,98,card)
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.texture = jewel_icon(i)
		symbol.modulate = Color.WHITE if unlocked else Color(.82,.77,.71,.55)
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
	if relic_tab:
		var base = game.shop.Battle.new()
		var total = game.shop.Battle.new()
		var kit = game.progress.loadout(game.profile)
		total.apply_kit(kit)
		kit.relics = []
		base.apply_kit(kit)
		stats = {"atk":total.attack_damage-base.attack_damage,"def":total.protection-base.protection,"mana":total.max_mana-base.max_mana}
	caption(("Relics" if relic_tab else "Jewels")+"   ·   +%d Attack      +%d Defence      +%d Mana" % [stats.atk,stats.def,stats.mana],36,756,1368,51,28)
	caption(status if status!="" else "These bonuses are added automatically." if relic_tab else "Your jewels add these bonuses to your gear and relics.",36,806,1368,38,21)

	# Keep keyboard navigation inside the vault rather than the Academy underneath.
	var buttons = panel.get_children().filter(func(node): return node is Button)
	for i in buttons.size():
		var b = buttons[i]
		b.focus_previous = b.get_path_to(buttons[i-1])
		b.focus_next = b.get_path_to(buttons[(i+1)%buttons.size()])
		b.focus_neighbor_left = b.focus_previous
		b.focus_neighbor_right = b.focus_next
		b.focus_neighbor_top = b.get_path_to(buttons[i-5] if i>=9 else back)
		b.focus_neighbor_bottom = b.get_path_to(buttons[4] if i<4 and buttons.size()>4 else (buttons[i+5] if i+5<buttons.size() else back))

static func jewel_icon(i):
	var tex = AtlasTexture.new()
	tex.atlas = preload("res://art/jewels.png")
	tex.region = Relics.cell(i)
	tex.filter_clip = true
	return tex
