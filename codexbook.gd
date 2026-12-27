extends Control
# Book of Legends: bestiario, logros y títulos.
# Guardado por perfil en la clave "codex_v1":
# {"kills": {id: int}, "casts": {accion: int}, "attempts": int, "correct": int,
#  "streak": int, "best": int, "paid": int, "title": id_de_logro}
# Ids de enemigo: "b0".."b9" jefes, "g0".."g9" guardianes, "p0".."p20" criaturas.

const Heraldry = preload("res://heraldry.gd")
const Battle = preload("res://battle.gd")
const Forest = preload("res://forest.gd")
const KEY = "codex_v1"
const DEFAULT_TITLE = "Apprentice"
const PAGE_SIZE = 9
const ACHIEVEMENT_PAGE = 8
# [especies descubiertas, oro]
const MILESTONES = [[5,30],[10,50],[20,80],[30,120],[41,250]]

# [id, nombre, requisito, título, contador, meta]
const ACHIEVEMENTS = [
	["fire_master","Fire Master","Cast 50 fire spells","Fire Master","fire",50],
	["dragon","Dragon Slayer","Defeat the Amethyst Dragon","Dragon Slayer","dragon",1],
	["perfect","Perfect Wizard","Spell 20 words in a row","Perfect Wizard","best",20],
	["pets","Beast Friend","Hatch all six companions","Beast Friend","pets",6],
	["treasure","Treasure Hunter","Collect all 10 chest relics","Treasure Hunter","treasure",10],
	["master","Grand Archmage","Master all 360 words","Grand Archmage","master",360],
	["first","First Steps","Win your first battle","Brave Beginner","wins",1],
	["ten","Trail Blazer","Win 10 battles","Trail Warden","wins",10],
	["fifty","Battle Hardened","Win 50 battles","Champion of the Realm","wins",50],
	["curious","Curious Mind","Discover 5 creatures","Curious Naturalist","species",5],
	["chronicler","Field Notes","Discover 20 creatures","Beast Chronicler","species",20],
	["complete","Every Last Page","Discover all 41 creatures","Grand Bestiarist","species",41],
	["bosses","Realm Defender","Defeat all 10 region bosses","Defender of the Realm","bosses",10],
	["guardians","Past the Gates","Defeat all 10 guardians","Keeper of the Gates","guardians",10],
	["mimic","Look Before You Loot","Defeat the Mimic","Chest Detective","mimic",1],
	["words","Word Weaver","Spell 25 words correctly","Word Weaver","correct",25],
	["speller","Master Speller","Spell 100 words correctly","Master Speller","correct",100],
	["streak","Silver Tongue","Spell 10 words correctly in a row","Silver Tongue","best",10],
	["spells","Spellcaster","Cast 50 elemental spells","Spellcaster","spells",50],
	["elements","Seven Elements","Cast every element at least once","Elemental Sage","elements",7],
	["healer","Gentle Hands","Heal 10 times","Gentle Healer","heals",10],
]

const BOSS_LORE = [
	"It swallowed the forest's signposts, and has been giving wobbly directions ever since.",
	"Self-appointed lord of the Ruined Tower. He collects spoons and insists they are crowns.",
	"Carved by winter itself, it takes a whole afternoon to turn round.",
	"It naps in the volcano's warm heart and sneezes sparks when disturbed.",
	"Its violet scales drink the dark. Bright light is the one thing it cannot bear.",
	"Coiled about the Sunken Temple, it hoards every bell that ever sank.",
	"Keeper of the Sky Citadel, with feathers as warm as a summer noon.",
	"A king who mislaid his name in the sand and has been cross for three thousand years.",
	"Every mushroom in the grove is her loyal subject, and a terrible gossip.",
	"Built to guard Clockwork City. Somebody forgot to tell it when to stop.",
]
const GUARDIAN_LORE = [
	"She spins silver threads across the trail to catch dew, and the odd boot.",
	"Still on watch, although the tower fell long ago.",
	"His howl brings frost to the windows of the mountain huts.",
	"A leathery flier that roosts above bubbling pools.",
	"A shadow that wandered off from its owner and never went home.",
	"It snips at passing ankles and calls it guarding the reef.",
	"It rides thunderclouds and dives faster than a dropped inkpot.",
	"Wrapped up tight and grumbling about the draught.",
	"Briars grow through its coat, so do not offer a cuddle.",
	"A knight of rivets and iron who never leaves their post.",
]
const PACK_LORE = [
	"It gnaws through roots, ropes and homework alike.",
	"Never hunts alone if it can help it.",
	"It borrowed a pot lid and a few nails, and now feels invincible.",
	"Stone by day and, annoyingly, stone by night as well.",
	"Its paws leave no print on fresh snow.",
	"Large, hungry and very cross about being woken early.",
	"It keeps its sting warm on the cooling lava.",
	"It charges first and thinks some time next week.",
	"A midnight visitor with very poor table manners.",
	"An empty suit of armour that still remembers how to fence.",
	"It grins from cracks in the coral.",
	"Eight arms, and every one of them nosy.",
	"A proud hunter that swoops from the citadel roofs.",
	"When it butts heads, the clouds rumble.",
	"It sways to a tune only the dunes can hear.",
	"It rolls the desert's treasures into tidy balls.",
	"Each hop puffs out a cloud of sleepy spores.",
	"A mischievous sprite who throws brambles and giggles.",
	"It nibbles cogs and squeaks like a rusty hinge.",
	"It weaves webs of fine steel wire between the clock hands.",
	"Not every chest holds treasure. Some hold teeth.",
]

var game
var panel
var tab = 0
var page = 0
var selected = "b0"

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("0d0a20cc")
	panel = game.place(Panel.new(),136,40,1400,861,self)
	Heraldry.banner(panel,Vector2(1400,861))
	hide()

# ---------- Datos ----------

func _book() -> Dictionary:
	var saved = game.stat(KEY,{})
	var book = saved.duplicate(true) if saved is Dictionary else {}
	for field in ["kills","casts"]:
		if not book.get(field) is Dictionary: book[field] = {}
	for field in ["attempts","correct","streak","best","paid"]:
		if not book.get(field) is int: book[field] = 0
	if not book.get("title") is String: book["title"] = ""
	return book

static func ids() -> Array:
	var found = []
	for zone in 10: found.append("b%d" % zone)
	for zone in 10: found.append("g%d" % zone)
	for beast in Battle.PACK.size(): found.append("p%d" % beast)
	return found

# Victorias contra un enemigo. Los jefes ya superados en partidas antiguas
# (clave "cleared") cuentan como al menos una.
func kills(id:String, book=null) -> int:
	if book==null: book = _book()
	var total = book.kills.get(id,0)
	if not total is int: total = 0
	if id.begins_with("b") and int(id.substr(1))<game.progress.cleared(game.profile):
		total = maxi(total,1)
	return total

func _counters(book) -> Dictionary:
	var c = {"wins":0,"species":0,"bosses":0,"guardians":0,"mimic":0,"spells":0,"elements":0,
		"heals":int(book.casts.get("heal",0)),"correct":book.correct,"best":book.best}
	c.fire = int(book.casts.get("fire",0))
	c.dragon = kills("b4",book)
	c.pets = 0
	for pet in game.Progress.PETS:
		if game.progress.pet_stage(game.profile,pet)>0: c.pets += 1
	c.treasure = game.progress.relics(game.profile).size()
	c.master = game.grimoire.mastered_count()
	for id in ids():
		var total = kills(id,book)
		if total<=0: continue
		c.wins += total
		c.species += 1
		if id.begins_with("b"): c.bosses += 1
		elif id.begins_with("g"): c.guardians += 1
		elif id=="p%d" % Battle.MIMIC: c.mimic += 1
	for element in Battle.ELEMENTS:
		var cast_total = int(book.casts.get(element,0))
		c.spells += cast_total
		if cast_total>0: c.elements += 1
	return c

func species_count() -> int:
	return _counters(_book()).species

func unlocked() -> Array:
	var counters = _counters(_book())
	var found = []
	for a in ACHIEVEMENTS:
		if counters[a[4]]>=a[5]: found.append(a[0])
	return found

# Un trofeo por logro conseguido (para el dormitorio).
func trophy_count() -> int:
	return unlocked().size()

func title_text() -> String:
	var chosen = _book().title
	if chosen!="" and chosen in unlocked():
		for a in ACHIEVEMENTS:
			if a[0]==chosen: return a[3]
	return DEFAULT_TITLE

# Elige el título de un logro conseguido; "" vuelve a "Apprentice".
func wear_title(id:String) -> bool:
	if id!="" and not id in unlocked(): return false
	var book = _book()
	book.title = id
	_commit(book)
	if visible: render()
	return true

# ---------- Sucesos de la partida ----------

# Llamar una sola vez por combate ganado y premiado.
func victory(zone:int,guardian:bool,beast:int=-1):
	var id = ""
	if beast>=0:
		if beast<Battle.PACK.size(): id = "p%d" % beast
	elif zone>=0 and zone<10:
		id = ("g%d" if guardian else "b%d") % zone
	if id=="": return
	var book = _book()
	var before = book.kills.get(id,0)
	book.kills[id] = (before if before is int else 0)+1
	_commit(book)

# Acción de combate acertada: "attack", "heal" o un elemento.
func cast(action:String):
	if action!="attack" and action!="heal" and not Battle.ELEMENTS.has(action): return
	var book = _book()
	book.casts[action] = int(book.casts.get(action,0))+1
	_commit(book)

# Cada palabra escrita, acertada o no.
func attempt(correct:bool):
	var book = _book()
	book.attempts += 1
	if correct:
		book.correct += 1
		book.streak += 1
		book.best = maxi(book.best,book.streak)
	else:
		book.streak = 0
	_commit(book)

# Guarda y paga cada recompensa de colección una sola vez.
func _commit(book):
	var species = _counters(book).species
	while book.paid<MILESTONES.size() and species>=MILESTONES[book.paid][0]:
		game.put("gold",game.stat("gold")+MILESTONES[book.paid][1])
		book.paid += 1
	game.put(KEY,book)
	game.persist()

# ---------- Fichas de enemigo ----------

func info(id:String) -> Dictionary:
	var kind = id.left(1)
	var index = int(id.substr(1))
	var zone = index
	var beast = -1
	var data = {}
	if kind=="p":
		beast = index
		var row = Battle.PACK[index]
		zone = 0 if index==Battle.MIMIC else floori(index/2.0)
		data = {"name":row[0],"rank":"Creature","weak":[row[1]],"power":row[2],
			"habit":Battle.GUARDIAN_HINTS[row[3]],"lore":PACK_LORE[index]}
	elif kind=="g":
		data = {"name":Forest.WILD[index],"rank":"Guardian","weak":Battle.WILD_WEAKNESSES[index],
			"power":Battle.GUARDIAN_POWERS[index],"habit":Battle.GUARDIAN_HINTS[index],"lore":GUARDIAN_LORE[index]}
	else:
		data = {"name":Forest.FOES[index],"rank":"Region boss","weak":Battle.WEAKNESSES[index],
			"power":Battle.ENEMY_POWERS[index],"habit":"","lore":BOSS_LORE[index]}
	data["zone"] = zone
	data["place"] = "Treasure chests on any trail" if beast==Battle.MIMIC else Forest.PLACES[zone]
	# El motor de combate es la fuente de los bonus por debilidad.
	var fight = Battle.new()
	fight.zone = zone
	fight.beast = beast
	fight.skirmish = kind!="b"
	var weak = []
	for element in data.weak:
		weak.append("%s (+%d damage)" % [element.capitalize(),fight.weakness_bonus(element)])
	data["weak_text"] = " & ".join(PackedStringArray(weak))
	return data

# Mismos atlas y recortes que forest.gd (enemy_atlas, foe_rect y beast_rect),
# sin instanciarlo: sus nodos miembro quedarían huérfanos.
func portrait(id:String) -> AtlasTexture:
	var kind = id.left(1)
	var index = int(id.substr(1))
	var atlas
	var area
	if kind=="p" and index==Battle.MIMIC:
		atlas = load("res://art/mimic.png")
		area = Rect2(Vector2.ZERO,atlas.get_size())
	elif kind=="p" and index>=14:
		atlas = Forest.REALM2
		area = Forest.REALM2_RECTS[floori(index/2.0)-7][index%2]
	elif kind=="p":
		atlas = Forest.FAUNA
		var cell = atlas.get_size()/4.0
		area = Rect2(Vector2(index%4,floori(index/4.0))*cell,cell)
	elif index>=7:
		atlas = Forest.REALM2
		area = Forest.REALM2_RECTS[index-7][2 if kind=="g" else 3]
	elif index>=5:
		atlas = Forest.EXTRA
		var cell = atlas.get_size()*.5
		area = Rect2(Vector2(index-5,0 if kind=="g" else 1)*cell,cell)
	elif kind=="g":
		atlas = Forest.REALM
		area = Forest.WILD_RECTS[index]
	elif index==0:
		atlas = Forest.DUEL
		area = Rect2(887,0,887,887)
	else:
		atlas = Forest.MONSTERS
		var half = atlas.get_size()*.5
		area = Rect2(Vector2((index-1)%2,int((index-1)/2.0))*half+Vector2(2,2),half-Vector2(4,4))
	var texture = AtlasTexture.new()
	texture.atlas = atlas
	texture.region = area
	texture.filter_clip = true
	return texture

# ---------- Apertura y cierre ----------

func open(start_tab=0):
	if game.menu.visible or game.nursery.visible or game.hatch_pending!="": return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	tab = clampi(start_tab,0,1)
	page = 0
	selected = "b0"
	move_to_front()
	show()
	render()

func close():
	game.voice.stop()
	if not visible: return
	hide()
	if game.forest.visible: return
	game.field.grab_focus()
	if not game.answered: game.play_word()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

# ---------- Interfaz ----------

func _clear():
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()

func _caption(txt,x,y,w,h,font_size,colour=Heraldry.INK):
	var label = game.place(Label.new(),x,y,w,h,panel)
	Heraldry.ink(label)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = txt
	return label

func _button(txt,x,y,w,h,callable):
	var b = game.place(Button.new(),x,y,w,h,panel)
	b.text = txt
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	Heraldry.plaque(b,"225650")
	b.pressed.connect(callable)
	return b

func _picture(id,x,y,w,h,parent,known):
	var picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = portrait(id)
	if not known: picture.modulate = Color(0,0,0,.72)
	parent.add_child(picture)
	picture.position = Vector2(x,y)
	picture.size = Vector2(w,h)
	return picture

func render():
	_clear()
	_caption("The Book of Legends",400,20,600,62,48)
	_button("Back",1190,24,170,56,close).grab_focus()
	var names = ["Bestiary","Achievements & Titles"]
	for i in 2:
		var b = _button(names[i],375+340*i,92,310,56,show_tab.bind(i))
		if tab==i: Heraldry.plaque(b,"225650",true)
	if tab==0: _bestiary()
	else: _achievements()

func _pager(pages,x,y):
	_button("‹ Previous",x,y,200,54,turn_page.bind(-1)).disabled = page==0
	_caption("Page %d of %d" % [page+1,pages],x+210,y,250,54,22)
	_button("Next ›",x+470,y,200,54,turn_page.bind(1)).disabled = page==pages-1

func _bestiary():
	var book = _book()
	var all = ids()
	var species = _counters(book).species
	var reward = "Every collection reward claimed!"
	if book.paid<MILESTONES.size():
		reward = "Next reward: %d gold at %d creatures" % [MILESTONES[book.paid][1],MILESTONES[book.paid][0]]
	_caption("%d of %d creatures discovered   ·   %s" % [species,all.size(),reward],100,152,1200,36,22)
	var pages = ceili(all.size()/float(PAGE_SIZE))
	page = clampi(page,0,pages-1)
	for i in PAGE_SIZE:
		var index = page*PAGE_SIZE+i
		if index>=all.size(): break
		var id = all[index]
		var known = kills(id,book)>0
		var card = _button("",50+240*(i%3),198+182*int(i/3.0),230,174,select.bind(id))
		card.name = "card_"+id
		Heraldry.scroll(card)
		if id==selected: card.add_theme_stylebox_override("normal",Heraldry.paper(Heraldry.SCROLL,34,Color(1.2,1.12,.85)))
		_picture(id,25,8,180,128,card,known)
		var caption = game.place(Label.new(),8,136,214,30,card)
		Heraldry.ink(caption)
		caption.add_theme_font_size_override("font_size",19)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.text = info(id).name if known else "? ? ?"
	_pager(pages,62,766)
	_detail(book)

func pronounce():
	if kills(selected)<=0: return
	game.voice.stream = load("res://bestiary/"+selected+".wav")
	game.voice.play()

func _detail(book):
	var data = info(selected)
	var total = kills(selected,book)
	var known = total>0
	_caption(data.name if known else "? ? ?",790,198,560,54,40)
	_caption("%s  ·  %s" % [data.rank,data.place],790,252,560,36,22,Color("1d5236"))
	_picture(selected,890,294,360,240,panel,known)
	if not known:
		_caption("Not yet discovered.\nDefeat this creature to reveal its page.",810,570,520,120,27)
		return
	_caption("Defeated: %d" % total,793,536,265,40,23)
	_button("Hear name",1058,531,260,50,pronounce)
	_caption(data.lore,800,578,540,84,23)
	_caption("Weak to "+data.weak_text,790,668,560,36,24,Color("8a2a12"))
	_caption("Attack: "+data.power,790,706,560,34,22)
	if data.habit!="":
		_caption(data.habit,790,744,560,60,21,Color("1d5236"))

func _achievements():
	var counters = _counters(_book())
	var chosen = _book().title
	_caption("%d of %d trophies   ·   Your title: %s" % [trophy_count(),ACHIEVEMENTS.size(),title_text()],100,152,1200,36,24)
	var pages = ceili(ACHIEVEMENTS.size()/float(ACHIEVEMENT_PAGE))
	page = clampi(page,0,pages-1)
	for i in ACHIEVEMENT_PAGE:
		var index = page*ACHIEVEMENT_PAGE+i
		if index>=ACHIEVEMENTS.size(): break
		var a = ACHIEVEMENTS[index]
		var done = counters[a[4]]>=a[5]
		var x = 60+650*(i%2)
		var y = 204+136*int(i/2.0)
		_caption(("★ " if done else "")+a[1],x,y,400,40,28,Color("1d5236") if done else Heraldry.INK)
		_caption("%s  ·  %d/%d" % [a[2],mini(counters[a[4]],a[5]),a[5]],x,y+40,400,32,19)
		_caption("Title: "+a[3],x,y+72,400,30,19,Color("8a2a12"))
		var worn = done and chosen==a[0]
		var b = _button("Wearing" if worn else ("Wear title" if done else "Locked"),x+410,y+28,200,56,wear_title.bind("" if worn else a[0]))
		b.name = "title_"+a[0]
		b.disabled = not done
		if worn: Heraldry.plaque(b,"225650",true)
	_pager(pages,365,766)

func show_tab(value):
	tab = value
	page = 0
	render()

func turn_page(step):
	page += step
	if tab==0:
		var all = ids()
		page = clampi(page,0,ceili(all.size()/float(PAGE_SIZE))-1)
		selected = all[page*PAGE_SIZE]
	render()

func select(id):
	selected = id
	render()
