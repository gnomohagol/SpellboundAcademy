extends Panel
const Battle = preload("res://battle.gd")
const SLOTS = preload("res://progress.gd").EQUIPMENT_SLOTS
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
	for state in ["normal","hover","focus","pressed"]:
		var style = game.box("216462" if active or state!="normal" else "302d47",13)
		style.set_border_width_all(2)
		style.border_color = Color("efbd62" if active or state!="normal" else "55516b")
		b.add_theme_stylebox_override(state,style)
	b.pressed.connect(cb)
	return b

func select(item):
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
	caption("Tienda y equipo",20,15,440,64,39,"ffda87")
	caption("%d de oro" % gold,840,23,238,49,27,"ffda87")
	button("Volver",1102,22,157,52,game.toggle_shop)
	var y = 104
	for item in game.CATALOG:
		var b = button("   "+item,33,y,454,60,select.bind(item),item==selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var text = "%d oro" % game.CATALOG[item]
		if p.owns(key,item):
			text = "En uso" if p.equipped(key,SLOTS.get(item,""))==item else "En bolsa"
		var cost = caption(text,355,y,122,60,20,"ffda87")
		cost.mouse_filter = MOUSE_FILTER_IGNORE
		y+=70
	var slot = SLOTS.get(selected,"")
	var worn = p.loadout(key)
	var preview = worn.duplicate()
	var active = slot!="" and worn.get(slot)==selected
	if slot!="" and not just_removed: preview[slot] = selected
	var a = Battle.new()
	var b = Battle.new()
	a.apply_kit(worn)
	b.apply_kit(preview)
	var bg = game.place(Panel.new(),516,103,737,402,self)
	bg.add_theme_stylebox_override("panel",game.box("151c32",24))
	doll = preload("res://hero.gd").new()
	add_child(doll)
	doll.position = Vector2(704,482)
	doll.scale = Vector2(.73,.73)
	doll.setup(game,preview)
	caption("Equipo actual" if just_removed else ("Equipado" if active else ("Probador" if slot!="" else "Colección")),878,119,355,50,24,"8edccc")
	caption(selected,854,167,395,53,28)
	comparison = [[a.attack_damage,b.attack_damage],[a.protection,b.protection],[a.max_mana,b.max_mana]]
	for i in 3:
		var row = comparison[i]
		caption(["Daño","Protección","Maná"][i],873,239+i*58,152,52,22)
		caption("%d   →   %d" % row,1034,239+i*58,194,52,26,"80ebbc" if row[1]>row[0] else ("ffa69a" if row[1]<row[0] else "c3c4dd"))
	var note = {"armor":"Menos daño por cada golpe recibido","weapon":"Daño del ataque básico","cape":"Maná al empezar cada combate"}.get(slot,"Coleccionable sin efecto en combate")
	caption(note,834,419,424,56,19,"e3c18d")
	var owned = p.owns(key,selected)
	var price = game.CATALOG[selected]
	var title = "Comprar por %d de oro" % price
	if owned: title = ("Quitar" if active else "Equipar") if slot!="" else "En tu colección"
	elif gold<price: title = "Te faltan %d de oro" % (price-gold)
	var action = button(title,582,529,604,68,apply_item,true)
	action.disabled = (owned and slot=="") or (not owned and gold<price)
	caption(status if status!="" else "Probar una pieza no gasta oro.",513,608,738,46,22,"a9dfd4")
	var loot = []
	for item in ["Bastón de aprendiz","Insignia del bosque"]:
		if p.owns(key,item): loot.append(item)
	caption("   ·   ".join(loot),60,676,1160,52,23,"ffda87")

func apply_item():
	var p = game.progress
	if not p.owns(game.profile,selected):
		if not p.buy(game.profile,selected,game.CATALOG[selected]): return
		status = "Compra guardada. Pulsa Equipar para usarla." if SLOTS.has(selected) else "Añadido a tu colección."
	elif p.equip(game.profile,selected):
		just_removed = p.equipped(game.profile,SLOTS[selected]) != selected
		status = "Equipo actualizado."
	else: return
	game.persist()
	if p.load_error!=OK: status = "No se pudo guardar el cambio."
	render()
