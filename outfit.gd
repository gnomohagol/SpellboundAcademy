extends Panel
const Battle = preload("res://battle.gd")
const CLOAKS = preload("res://progress.gd").CLOAKS
const SLOTS = preload("res://progress.gd").EQUIPMENT_SLOTS
const NAMES = {"Bastón lunar":"Moon Staff","Espada de ámbar":"Amber Sword","Armadura de bronce":"Bronze Armour","Armadura de plata":"Silver Armour","Capa de estrellas":"Star Cloak","Hechizo de hielo":"Ice Spell","Insignia solar":"Sun Badge","Búho de nieve":"Snowy Owl","Bastón de aprendiz":"Apprentice Staff","Insignia del bosque":"Forest Badge",
	"Hechizo de tierra":"Earth Spell",
	"Hechizo de agua":"Water Spell",
	"Hechizo de luz":"Light Spell",
	"Hechizo de rayo":"Lightning Spell",
	"Hechizo de naturaleza":"Nature Spell",
	"Bastón de fuego":"Fire Staff",
	"Bastón de hielo":"Ice Staff",
	"Bastón de tierra":"Earth Staff",
	"Bastón de agua":"Water Staff",
	"Bastón de luz":"Light Staff",
	"Bastón de rayo":"Lightning Staff",
	"Bastón de naturaleza":"Nature Staff"}
var tab = 0
var game
var selected = "Bastón lunar"
var doll
var comparison = []
var status = ""
var just_removed = false

func _ready():
	game = get_parent()

func caption(txt,x,y,w,h,sz,tint="fff1d2"):
	var l = game.place(Label.new(),x,y,w,h,self)
	preload("res://heraldry.gd").lettering(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = txt
	l.modulate = Color(tint)
	l.add_theme_font_size_override("font_size",sz)
	return l

func button(txt,x,y,w,h,cb,active=false):
	var b = game.place(Button.new(),x,y,w,h,self)
	b.text = txt
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	preload("res://heraldry.gd").plaque(b,"763136" if active else "362738",active)
	b.pressed.connect(cb)
	return b

func item_icon(parent,item,x,y,side):
	var icon = preload("res://regalia.gd").icon(item)
	if not icon: return
	var image = game.place(TextureRect.new(),x,y,side,side,parent)
	image.texture = icon
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = MOUSE_FILTER_IGNORE

func category(item):
	if item.begins_with("Hechizo de "): return 1
	if item.begins_with("Bastón de ") and item!="Bastón de aprendiz": return 2
	return 0

func select(item):
	tab = category(item)
	selected = item
	just_removed = false
	status = ""
	render()

func render():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var p = game.progress
	var key = game.profile
	var gold = p.gold(key)
	caption("Shop & Equipment",20,15,440,64,39,"ffda87")
	caption("%d gold" % gold,840,23,238,49,27,"ffda87")
	button("Jewels & Relics",494,22,307,52,game.spoils.open)
	button("Back",1102,22,157,52,game.toggle_shop)
	for i in 3:
		button(["Gear","Spells","Staves"][i],33+i*153,94,146,49,select.bind(["Bastón lunar","Hechizo de hielo","Bastón de fuego"][i]),tab==i)
	var y = 156
	for item in game.CATALOG:
		if category(item)!=tab: continue
		var b = button("   "+NAMES[item],33,y,454,60,select.bind(item),item==selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		preload("res://heraldry.gd").indent(b,50)
		item_icon(b,item,13,7,46)
		var text = "%d gold" % game.CATALOG[item]
		if item=="Búho de nieve": text="Nursery"
		elif p.owns(key,item):
			text = "Worn" if p.equipped(key,SLOTS.get(item,""))==item else "Owned"
		var cost = caption(text,330,y,122,60,20,"ffda87")
		cost.mouse_filter = MOUSE_FILTER_IGNORE
		y+=70
	var slot = SLOTS.get(selected,"")
	var worn = p.loadout(key)
	var preview = worn.duplicate()
	var active = slot!="" and worn.get(slot)==selected
	if slot!="" and not just_removed: preview[slot] = selected
	var a = Battle.new()
	var b = Battle.new()
	a.configure(p,key,worn)
	b.configure(p,key,preview)
	var bg = game.place(Panel.new(),516,103,737,402,self)
	bg.add_theme_stylebox_override("panel",game.box("151c32",24))
	doll = preload("res://hero.gd").new()
	add_child(doll)
	doll.position = Vector2(704,482)
	doll.scale = Vector2(.73,.73)
	doll.setup(game,preview)
	caption("Current gear" if just_removed else ("Equipped" if active else ("Try it on" if slot!="" else "Collection")),878,119,355,50,24,"8edccc")
	caption(NAMES.get(selected,selected),854,167,395,53,28)
	comparison = [[a.attack_damage,b.attack_damage],[a.protection,b.protection],[a.max_mana,b.max_mana]]
	for i in 3:
		var row = comparison[i]
		caption(["Damage","Defence","Mana"][i],873,239+i*58,152,52,22)
		caption("%d   →   %d" % row,1034,239+i*58,194,52,26,"80ebbc" if row[1]>row[0] else ("ffa69a" if row[1]<row[0] else "c3c4dd"))
	var note = {"armor":"Less damage taken per hit","weapon":"Basic attack damage","cape":"Mana at the start of battle"}.get(slot,"Collectible · No battle bonus")
	if tab==2: note = "+6 damage with the matching spell"
	if selected=="Hechizo de tierra": note = "22 damage · Blocks 4 counter damage"
	if selected=="Hechizo de agua": note = "16 damage · Restores 10 HP before hit"
	if selected=="Hechizo de luz": note = "12 damage · +6 HP · No counterattack"
	if selected=="Hechizo de rayo": note = "30 damage · 1 mana"
	if selected=="Hechizo de hielo": note = "18 damage · Stops the counterattack"
	if selected=="Hechizo de naturaleza": note = "19 damage · Roots stop the counterattack"
	if selected=="Búho de nieve": note = "Hatch an owl to block damage."
	caption(note,834,419,424,56,19,"e3c18d")
	var owned = p.owns(key,selected)
	var price = game.CATALOG.get(selected,0)
	var title = "Buy for %d gold" % price
	if owned: title = ("Remove" if active else "Equip") if slot!="" else "In your collection"
	elif gold<price: title = "You need %d more gold" % (price-gold)
	if owned and tab==1: title = "Ready in battle · 1 mana"
	var action = button(title,582,529,604,68,apply_item,true)
	action.disabled = (owned and slot=="") or (not owned and gold<price)
	if selected in CLOAKS and not owned:
		action.text = "Perfect spelling at "+preload("res://forest.gd").PLACES[CLOAKS.find(selected)]
		action.disabled = true
	if selected=="Búho de nieve":
		action.text = "Visit Pet Nursery"
		action.disabled = false
	caption(status if status!="" else "Try items on for free.",513,608,738,46,22,"a9dfd4")
	var loot = []
	for item in ["Bastón de aprendiz","Insignia del bosque"]:
		if p.owns(key,item): loot.append(NAMES[item])
	caption("   ·   ".join(loot),33,663,454,60,20,"ffda87")
	for i in CLOAKS.size():
		var item = CLOAKS[i]
		var prefix = "√ " if p.owns(key,item) else ""
		var chip = button(prefix+item.get_slice(" ",0),500+(i%5)*153,652+floori(i/5.0)*47,148,45,select.bind(item),item==selected)
		chip.add_theme_font_size_override("font_size",17)
		preload("res://heraldry.gd").indent(chip,29)
		item_icon(chip,item,6,5,35)
		chip.add_theme_color_override("font_color",Color(game.Progress.CLOAK_COLOURS[i]))

func apply_item():
	if selected=="Búho de nieve":
		game.nursery.open()
		return
	var p = game.progress
	if not p.owns(game.profile,selected):
		if selected in CLOAKS: return
		if not p.buy(game.profile,selected,game.CATALOG[selected]): return
		status = "Purchased! Select Equip to wear it." if SLOTS.has(selected) else "Added to your collection."
		if tab==1: status = NAMES[selected]+" is now available in battle."
	elif p.equip(game.profile,selected):
		just_removed = p.equipped(game.profile,SLOTS[selected]) != selected
		status = "Equipment updated."
	else: return
	game.persist()
	if p.load_error!=OK: status = "Could not save changes."
	render()
