extends Control
# Backpack, potion laboratory and treasures.
# Potions and ingredients live in the optional key "satchel_v1"; older saves need no migration.
# Treasures share the data and the save key of the Treasure Vault (spoils.gd).

signal closed

const H = preload("res://heraldry.gd")
const Spoils = preload("res://spoils.gd")
const KEY = "satchel_v1"
const ATLAS = "res://art/alchemy.png"
const COLUMNS = 5
const ROWS = 4
const TABS = ["Backpack","Laboratory","Treasures"]
const POTIONS = ["Health Potion","Mana Potion","Strength Potion","Shield Potion","Revival Potion"]
const EFFECTS = ["Restores 25 HP","Restores 2 mana","+20 on your next hit","Blocks one hit","Revives with 25 HP"]
const IDS = ["leaf","crystal","mushroom","feather","flower"]
const INGREDIENTS = ["Leaf","Crystal","Mushroom","Feather","Flower"]
# Ingredient indices needed for one potion, in potion order.
const RECIPES = [[0,4],[1,4],[2,0],[1,2],[3,4,1]]
# Atlas cells: 0-4 potions, 5-9 ingredients, then the rest of the sheet.
const SLOT_ICON = 10
const CAULDRON_ICON = 13
const BACKPACK_ICON = 14
const CHEST_ICON = 19
# Question, correct answer, two wrong answers. Three per potion.
const CHALLENGES = [
	[["Which is the British spelling?","colour","color","coulor"],
		["Complete: She ___ a healing potion yesterday.","brewed","brew","brewing"],
		["Which word means the opposite of 'ill'?","healthy","poorly","tired"]],
	[["Which is the British spelling?","centre","center","centere"],
		["Complete: The wizard has ___ his mana.","restored","restore","restoring"],
		["Which word means 'full of magic'?","magical","magically","magician"]],
	[["Which word means the same as 'strong'?","powerful","feeble","gentle"],
		["Complete: A dragon is ___ than a fox.","stronger","strongest","more strong"],
		["Which is spelt correctly?","strength","strenght","strengh"]],
	[["Which is the British spelling?","armour","armor","armoure"],
		["Complete: The knight hid ___ the shield.","behind","between","among"],
		["Which word means 'to keep safe'?","protect","attack","neglect"]],
	[["What is the past tense of 'rise'?","rose","rised","risen"],
		["Complete: If the hero falls, we ___ help.","will","would have","did"],
		["Which is spelt correctly?","courageous","couragous","corageous"]],
]

var game
var panel
var tab = 0
var status = ""
# Active challenge: {"potion","question","answer","options"}. Empty when there is none.
var quiz = {}
var turns = [0,0,0,0,0]
var return_focus

static func icon(cell) -> Texture2D:
	if not ResourceLoader.exists(ATLAS): return null
	var sheet = load(ATLAS)
	if sheet==null: return null
	var region = AtlasTexture.new()
	region.atlas = sheet
	var tile = sheet.get_size()/Vector2(COLUMNS,ROWS)
	region.region = Rect2(Vector2(cell%COLUMNS,cell/COLUMNS)*tile,tile)
	region.filter_clip = true
	return region

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	mouse_filter = MOUSE_FILTER_STOP
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("100c23c9")
	panel = game.place(Panel.new(),116,33,1440,874,self)
	H.banner(panel,panel.size)
	hide()

func open(start_tab=0):
	if game.menu.visible or game.hatch_pending!="": return
	if not visible:
		return_focus = get_viewport().gui_get_focus_owner()
		game.shop.hide()
		game.coach.cancel()
		game.field.release_focus()
		game.voice.stop()
		game.student.stop()
		game.spelling.clear()
	tab = clampi(start_tab,0,TABS.size()-1)
	status = ""
	quiz = {}
	show()
	render()

func close():
	if not visible: return
	hide()
	quiz = {}
	if is_instance_valid(return_focus) and return_focus.is_visible_in_tree() and return_focus!=game.field:
		return_focus.grab_focus()
	elif not game.forest.visible and not game.nursery.visible and not game.overlay_open():
		game.field.grab_focus()
		if not game.answered: game.play_word()
	return_focus = null
	closed.emit()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

# ---------- Stock ----------

func _stock() -> Dictionary:
	var saved = game.stat(KEY,{})
	if not saved is Dictionary: saved = {}
	var potions = saved.get("potions",[])
	var bag = saved.get("ingredients",{})
	var result = {"potions":[],"ingredients":{}}
	for i in POTIONS.size():
		var n = potions[i] if potions is Array and i<potions.size() else 0
		result.potions.append(maxi(n,0) if n is int else 0)
	for id in IDS:
		var n = bag.get(id,0) if bag is Dictionary else 0
		result.ingredients[id] = maxi(n,0) if n is int else 0
	return result

func _write(key,value) -> bool:
	var had = game.progress.data.has_section_key(game.profile,key)
	var old = game.stat(key,null) if had else null
	game.put(key,value)
	if game.progress.save()==OK:
		game.refresh()
		return true
	# Setting null removes a key which did not exist before.
	game.put(key,old)
	return false

func count(i) -> int:
	if i<0 or i>=POTIONS.size(): return 0
	return _stock().potions[i]

func ingredient_count(i) -> int:
	if i<0 or i>=IDS.size(): return 0
	return _stock().ingredients[IDS[i]]

func consume(i) -> bool:
	if count(i)<=0: return false
	var stock = _stock()
	stock.potions[i] -= 1
	if not _write(KEY,stock): return false
	if visible: render()
	return true

# Call once for every victory. Returns the ingredient gathered, or "".
func grant(zone) -> String:
	if zone<0: return ""
	var i = zone%IDS.size()
	var stock = _stock()
	stock.ingredients[IDS[i]] += 1
	if not _write(KEY,stock): return ""
	if visible: render()
	return INGREDIENTS[i]

# ---------- Laboratory ----------

func can_brew(i) -> bool:
	if i<0 or i>=POTIONS.size(): return false
	var stock = _stock()
	for n in RECIPES[i]:
		if stock.ingredients[IDS[n]]<1: return false
	return true

# Opens an English challenge. Nothing is spent until it is answered correctly.
func brew(i) -> bool:
	if not can_brew(i):
		status = "Win battles to gather more ingredients."
		render()
		return false
	var row = CHALLENGES[i][turns[i]%CHALLENGES[i].size()]
	var options = row.slice(1)
	options.shuffle()
	quiz = {"potion":i,"question":row[0],"answer":row[1],"options":options}
	tab = 1
	status = ""
	render()
	return true

func answer(choice) -> bool:
	if quiz.is_empty(): return false
	var i = quiz.potion
	turns[i] += 1
	if choice!=quiz.answer or not can_brew(i):
		brew(i)
		status = "Not quite. Your ingredients are safe: try this one."
		render()
		return false
	var stock = _stock()
	for n in RECIPES[i]: stock.ingredients[IDS[n]] -= 1
	stock.potions[i] += 1
	quiz = {}
	var saved = _write(KEY,stock)
	status = "Well done! You brewed a %s." % POTIONS[i] if saved else "Could not save your potion."
	render()
	return saved

# ---------- Treasures ----------

func toggle(id):
	if id<0 or id>=Spoils.ITEMS.size() or id not in game.progress.relics(game.profile): return
	var worn = Spoils.equipped(game.progress,game.profile)
	var item = Spoils.ITEMS[id]
	var slot = Spoils.SLOTS[item[1]]
	if worn.get(slot)==id:
		worn.erase(slot)
		status = item[0]+" removed."
	else:
		worn[slot] = id
		status = item[0]+" equipped."
	if not _write(Spoils.KEY,worn): status = "Could not save your equipment."
	render("item%d" % id)

# Stats of an item, with the change against whatever is worn in the same slot.
func compare(id) -> String:
	var item = Spoils.ITEMS[id]
	var other = Spoils.equipped(game.progress,game.profile).get(Spoils.SLOTS[item[1]],-1)
	var lines = []
	for s in Spoils.STATS.size():
		var mine = item[3+s]
		var theirs = Spoils.ITEMS[other][3+s] if other>=0 else 0
		if mine==0 and theirs==0: continue
		var line = "+%d %s" % [mine,Spoils.LABELS[s]]
		if other!=id and mine!=theirs:
			line += "  %s%d" % ["▲" if mine>theirs else "▼",absi(mine-theirs)]
		lines.append(line)
	return "\n".join(lines)

func open_vault():
	if game.forest.visible or game.nursery.visible: return
	return_focus = null
	hide()
	quiz = {}
	game.spoils.open()

# ---------- Drawing ----------

func caption(content,x,y,w,h,sz,colour="",parent=null):
	var label = game.place(Label.new(),x,y,w,h,parent if parent else panel)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",sz)
	if colour.is_empty(): H.ink(label)
	else:
		H.lettering(label)
		label.add_theme_color_override("font_color",Color(colour))
	label.text = content
	label.size = Vector2(w,h)
	return label

func button(id,title,x,y,w,cb,active=false):
	var b = game.place(Button.new(),x,y,w,54,panel)
	H.plaque(b,"225650",active)
	b.add_theme_font_size_override("font_size",22)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.text = title
	b.name = id
	b.pressed.connect(cb)
	return b

func picture(cell,x,y,side,tint=Color.WHITE):
	var art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = cell if cell is Texture2D else icon(cell)
	art.modulate = tint
	art.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_child(art)
	art.position = Vector2(x,y)
	art.size = Vector2(side,side)

func card(x,y,h,colour="1c1c36",edge="664a33"):
	var frame = game.place(Panel.new(),x,y,266,h,panel)
	var style = game.box(colour,16)
	style.set_border_width_all(2)
	style.border_color = Color(edge)
	frame.add_theme_stylebox_override("panel",style)

func render(focus_id=""):
	var focused = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focus_id=="" and focused and panel.is_ancestor_of(focused): focus_id = String(focused.name)
	for node in panel.get_children():
		panel.remove_child(node)
		node.queue_free()
	caption(["My Backpack","Potion Laboratory","My Treasures"][tab],360,22,720,60,42)
	picture([BACKPACK_ICON,CAULDRON_ICON,CHEST_ICON][tab],36,24,110)
	button("back","‹  Back",1214,30,190,close)
	for i in TABS.size():
		button("tab%d" % i,TABS[i],390+225*i,90,210,open.bind(i),tab==i)
	match tab:
		0: _backpack()
		1: _laboratory()
		2: _treasures()
	caption(status,36,808,1368,42,22)
	_link_focus(focus_id)

func _backpack():
	var stock = _stock()
	for i in POTIONS.size():
		var x = 33+277*i
		card(x,158,300)
		picture(i,x+68,168,130)
		caption(POTIONS[i],x,300,266,34,23,"fff2d6")
		caption(EFFECTS[i],x,336,266,30,18,"d7c7ae")
		caption("× %d" % stock.potions[i],x,372,266,70,40,"ffdb88")
	for i in IDS.size():
		var x = 33+277*i
		card(x,472,300,"173934")
		picture(5+i,x+68,482,130)
		caption(INGREDIENTS[i],x,614,266,34,23,"fff2d6")
		caption("Regions %d & %d · Guardians %d & %d" % [i+1,i+6,(i+1)%5+1,(i+1)%5+6],x,650,266,30,15,"d7c7ae")
		caption("× %d" % stock.ingredients[IDS[i]],x,690,266,66,40,"ffdb88")

func _laboratory():
	var stock = _stock()
	for i in POTIONS.size():
		var x = 33+277*i
		var ready = can_brew(i)
		card(x,158,366,"173934" if ready else "332c36")
		picture(i,x+78,166,110)
		caption(POTIONS[i],x,278,266,34,23,"fff2d6")
		caption("You have %d" % stock.potions[i],x,312,266,28,18,"ffdb88")
		var needs = []
		for n in RECIPES[i]:
			needs.append("%s  %d / 1" % [INGREDIENTS[n],stock.ingredients[IDS[n]]])
		for k in RECIPES[i].size():
			picture(5+RECIPES[i][k],x+133-RECIPES[i].size()*27+54*k,342,50)
		caption("\n".join(needs),x,394,266,66,16,"d7c7ae")
		var b = button("brew%d" % i,"Brew",x+32,462,202,brew.bind(i),not quiz.is_empty() and quiz.potion==i)
		b.disabled = not ready
	if quiz.is_empty():
		picture(CAULDRON_ICON,630,540,180)
		caption("Pick a recipe, then answer an English challenge to brew it.",36,728,1368,50,27)
		return
	caption("Brewing: "+POTIONS[quiz.potion],36,546,1368,38,24)
	caption(quiz.question,36,600,1368,60,34)
	for k in quiz.options.size():
		button("answer%d" % k,quiz.options[k],264+312*k,690,288,answer.bind(quiz.options[k]))

func _treasures():
	var found = game.progress.relics(game.profile)
	var worn = Spoils.equipped(game.progress,game.profile)
	var stats = Spoils.equipped_bonus(game.progress,game.profile)
	for i in Spoils.ITEMS.size():
		var item = Spoils.ITEMS[i]
		var unlocked = i in found
		var active = i in worn.values()
		var tint = Spoils.PALETTE[item[2]]
		var x = 33+277*(i%5)
		var y = 152+299*(i/5)
		card(x,y,290,"173934" if active else ("1c1c36" if unlocked else "332c36"),tint if unlocked else "664a33")
		caption(Spoils.RARITY[item[2]].to_upper(),x,y+4,266,28,16,tint)
		picture(Spoils.jewel_icon(i),x+91,y+30,84,Color.WHITE if unlocked else Color(1,1,1,.4))
		caption(item[0],x,y+114,266,34,23,"fff2d6")
		caption(compare(i),x,y+148,266,76,18,tint)
		if unlocked:
			var title = "Remove" if active else ("Swap" if worn.has(Spoils.SLOTS[item[1]]) else "Equip")
			button("item%d" % i,title,x+32,y+228,202,toggle.bind(i),active)
		else:
			caption("Chest · "+game.forest.PLACES[i],x,y+228,266,54,17,"d7c7ae")
	caption("Equipped · +%d Attack   +%d Defence   +%d Mana" % [stats.atk,stats.def,stats.mana],36,752,1008,54,25)
	var vault = button("vault","Equipment",1074,752,310,open_vault)
	vault.disabled = game.forest.visible or game.nursery.visible

# Keeps keyboard navigation inside the satchel.
func _link_focus(focus_id):
	var buttons = panel.get_children().filter(func(node): return node is Button and not node.disabled)
	var chosen = buttons[0]
	for i in buttons.size():
		var b = buttons[i]
		if String(b.name)==focus_id: chosen = b
		b.focus_previous = b.get_path_to(buttons[i-1])
		b.focus_next = b.get_path_to(buttons[(i+1)%buttons.size()])
		b.focus_neighbor_left = b.focus_previous
		b.focus_neighbor_right = b.focus_next
		b.focus_neighbor_top = b.get_path_to(_nearest(b,buttons,-1))
		b.focus_neighbor_bottom = b.get_path_to(_nearest(b,buttons,1))
	if focus_id.begins_with("brew") and not quiz.is_empty():
		chosen = panel.get_node("answer0")
	if is_visible_in_tree(): chosen.grab_focus()

func _nearest(from,buttons,direction):
	var best = from
	var score = INF
	for b in buttons:
		var delta = b.position+b.size/2-from.position-from.size/2
		if delta.y*direction<=1: continue
		var value = absf(delta.y)*4+absf(delta.x)
		if value<score:
			score = value
			best = b
	return best
