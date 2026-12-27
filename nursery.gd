extends Control
const ATLAS = preload("res://art/pets.png")
const IDS = ["dragon","owl","fox","otter","lynx","unicorn"]
# Filas del atlas de familiares; columnas: huevo, bebé, joven, adulto.
const FAMILIARS = ["otter","lynx","unicorn"]
const FAMILIAR_ATLAS = "res://art/familiars.png"
const PAGE_SIZE = 3
const NAMES = {"dragon":"Emerald Dragon","owl":"Snowy Owl","fox":"Ember Fox","otter":"River Otter","lynx":"Storm Lynx","unicorn":"Dawn Unicorn"}
const STAGES = ["Egg","Baby","Young","Adult"]
const COLOURS = ["78e9b5","94d9ff","ffb771","5fd6e8","cda0ff","ffe58a"]
const REGIONS = [
	[Rect2(20,50,266,299),Rect2(327,74,291,264),Rect2(633,20,371,320),Rect2(1007,0,441,342)],
	[Rect2(29,391,254,307),Rect2(328,423,258,271),Rect2(594,393,367,300),Rect2(965,344,483,351)],
	[Rect2(24,747,258,318),Rect2(296,755,301,302),Rect2(601,732,381,330),Rect2(984,697,464,369)]]
const CompanionFx = preload("res://companion_fx.gd")
const Heraldry = preload("res://heraldry.gd")
# Ramas de la fase adulta. Las bonificaciones las aplica battle.gd.
const PATHS = {
	"solar":{"name":"Solar","role":"Offence","effect":"+3 spell damage","crest":"A golden sun crown and rising embers","plaque":"8a2a12"},
	"lunar":{"name":"Lunar","role":"Defence","effect":"Take 2 less damage","crest":"A silver crescent and circling stars","plaque":"31508c"}}

# Adorno animado de la rama: aura detrás del retrato o emblema delante.
class Ornament extends Control:
	var path = ""
	var crest = false
	var clock = 0.0

	func _process(delta):
		clock += delta
		queue_redraw()

	func _draw():
		if crest: CompanionFx.draw_crest(self,path,size*.5,size.y*.5,clock)
		else: CompanionFx.draw_aura(self,path,size*.5,size.y*.5,clock)

var game
var panel
var status = ""
# Palabra para pasar a joven y a adulto. Las de ceremony tienen audio propio;
# el resto usan la voz de la academia.
const SPELLS = {"nature":["leaf","forest"],"ice":["snow","frost"],"fire":["spark","flame"],"water":["pond","river"],"lightning":["rain","lightning"],"light":["star","shimmering"]}
const CEREMONY_WORDS = ["leaf","forest","snow","frost","spark","flame"]
const ELEMENT_PAGES = [["nature","ice","fire"],["water","lightning","light"]]
var page = 0
var magic = preload("res://pet_magic.gd").new()
var audio = AudioStreamPlayer.new()
var editor
var hint
var target = ""
var element = ""
var answer = ""

func display_name(id):
	var custom = game.progress.pet_name(game.profile,id)
	return NAMES.get(id,"") if custom=="" else custom

func progress_text(id):
	if game.progress.ready_to_evolve(game.profile,id): return "Ready to evolve!"
	return growth(maxi(0,game.progress.pet_points(game.profile,id)))


# Rama elegida ("solar" o "lunar"); "" si no es adulta o aún no ha elegido.
func pet_path(id) -> String:
	if game.progress.pet_stage(game.profile,id)<3: return ""
	var paths = game.stat("pet_paths",{})
	if not paths is Dictionary: return ""
	var path = paths.get(id,"")
	return path if path is String and PATHS.has(path) else ""

# Elige o cambia la rama de una mascota adulta y guarda.
func choose_path(id,path) -> bool:
	if not PATHS.has(path) or game.progress.pet_stage(game.profile,id)<3: return false
	var paths = game.stat("pet_paths",{})
	paths = paths.duplicate() if paths is Dictionary else {}
	paths[id] = path
	game.put("pet_paths",paths)
	game.persist()
	return true

static func icon(id,stage):
	var tex = AtlasTexture.new()
	var row = FAMILIARS.find(id)
	if row>=0:
		var atlas = load(FAMILIAR_ATLAS)
		var cell = atlas.get_size()/Vector2(4,3)
		tex.atlas = atlas
		tex.region = Rect2(Vector2(maxi(stage,0),row)*cell,cell)
	else:
		tex.atlas = ATLAS
		tex.region = REGIONS[IDS.find(id)][maxi(stage,0)]
	tex.filter_clip = true
	return tex

static func perk(id,stage):
	var n = clampi(stage,1,3)
	match id:
		"dragon": return "+%d attack damage" % (2*n)
		"owl": return "Blocks %d damage" % n
		"fox": return "+%d HP on a correct spell" % (2*n)
		"otter": return ["+1 mana every 3 basic hits","+1 mana every 2 basic hits","+1 mana per basic hit"][n-1]
		"lynx": return "+%d spell damage" % (3*n)
		"unicorn": return "Survives one fatal hit (%d HP)" % [1,10,20][n-1]
	return ""

static func audio_path(word):
	if word in CEREMONY_WORDS: return "res://ceremony/spell_"+word+".wav"
	return "res://voice/"+word+"_word.wav"

static func growth(points):
	if points>=30: return "Fully grown"
	var limit = 5 if points<5 else (15 if points<15 else 30)
	return "%d / %d to %s" % [points,limit,"hatch" if limit==5 else "evolve"]

func _ready():
	game = get_parent()
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("0d0a20bb")
	panel = game.place(Panel.new(),162,98,1348,745,self)
	var bg = game.box("171831",32)
	bg.set_border_width_all(3)
	bg.border_color = Color("e7b961")
	panel.add_theme_stylebox_override("panel",bg)
	add_child(audio)
	add_child(magic)
	hide()

func caption(txt,x,y,w,sz,colour="fff3d4"):
	var l = game.place(Label.new(),x,y,w,50,panel)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.modulate = Color(colour)
	l.text = txt
	return l

func button(txt,x,y,w,callable):
	var b = game.place(Button.new(),x,y,w,61,panel)
	b.text = txt
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	preload("res://heraldry.gd").plaque(b,"225650")
	b.pressed.connect(callable)
	return b

func open():
	if game.menu.visible or game.forest.visible: return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	status = ""
	page = 0
	show()
	render()

func close():
	audio.stop()
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func choose(id):
	var p = game.progress
	var key = game.profile
	var new_egg = p.pet_points(key,id)<0
	if not (p.adopt(key,id) if new_egg else p.select_pet(key,id)): return
	game.refresh()
	status = "%s is now active!" % display_name(id)
	if p.save()!=OK: status = "Could not save your companion."
	render()

func clear():
	audio.stop()
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()

func render():
	clear()
	var p = game.progress
	var key = game.profile
	var active = p.active_pet(key)
	caption("Pet Nursery",330,25,688,42,"ffdb8d")
	caption("%d gold" % p.gold(key),42,25,205,27,"ffdb8d")
	button("Back",1148,23,160,close).grab_focus()
	caption("Each correct Academy answer helps your active companion grow.",40,89,1268,25)
	button("More pets  ›" if page==0 else "‹  First pets",925,23,205,turn_page)
	for i in PAGE_SIZE:
		var index = page*PAGE_SIZE+i
		var id = IDS[index]
		var x = 40+430*i
		var stage = p.pet_stage(key,id)
		var card = game.place(Panel.new(),x,159,406,487,panel)
		var style = game.box("213949" if active==id else "262644",22)
		style.set_border_width_all(3 if active==id else 1)
		style.border_color = Color(COLOURS[index] if active==id else "575478")
		card.add_theme_stylebox_override("panel",style)
		caption(display_name(id),x,164,406,27,COLOURS[index])
		caption(p.pet_element(id).capitalize()+"   ·   "+STAGES[maxi(stage,0)],x,207,406,20)
		var path = pet_path(id)
		portrait(id,stage,path,x+65,261,276,145)
		caption(progress_text(id),x,411,406,22)
		caption(("At hatch: " if stage<1 else "")+perk(id,stage),x,456,406,20,COLOURS[index])
		var price = p.egg_price(key,id)
		var text = "Get free egg" if price==0 else "Get egg  ·  %d gold" % price
		if stage>=0: text = "Active" if active==id else "Make active"
		if stage<0:
			button(text,x+34,535,338,choose.bind(id)).disabled = p.gold(key)<price
		else:
			var ready = p.ready_to_evolve(key,id)
			button("Name" if p.pet_name(key,id)=="" else "Rename",x+19,538,150,edit_name.bind(id))
			if ready and active!=id:
				button("Use",x+175,538,82,choose.bind(id))
				button("Evolve",x+264,538,126,begin_spell.bind(id))
			else:
				var action = button("Evolve" if ready else text,x+181,538,206,begin_spell.bind(id) if ready else choose.bind(id))
				action.disabled = active==id and not ready
		if stage>=3:
			var text_path = "Choose a path: Solar or Lunar" if path=="" else PATHS[path].name+" path  ·  "+PATHS[path].effect
			var choice = button(text_path,x+19,599,368,show_paths.bind(id))
			choice.add_theme_font_size_override("font_size",19)
			choice.size.y = 42
			if path!="": Heraldry.plaque(choice,PATHS[path].plaque)
	caption(status if status!="" else "Hatch at 5 correct answers. Cast a matching spell at 15 and 30 to evolve.",22,665,1304,23,"f9d895")

func turn_page():
	page = 1-page
	render()

func ornament(path,crest,x,y,w,h):
	var node = Ornament.new()
	node.path = path
	node.crest = crest
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return game.place(node,x,y,w,h,panel)

# Retrato de la mascota con el aura y el emblema de su rama, si tiene.
func portrait(id,stage,path,x,y,w,h):
	if path!="": ornament(path,false,x,y,w,h)
	var pic = game.place(TextureRect.new(),x,y,w,h,panel)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = icon(id,stage)
	if path!="": ornament(path,true,x+w*.5-30,y-12,60,44)

func inked(txt,x,y,w,sz):
	var l = caption(txt,x,y,w,sz,"ffffff")
	Heraldry.ink(l)
	return l

# Pergamino para elegir y consultar la rama de una mascota adulta.
func show_paths(id):
	if game.progress.pet_stage(game.profile,id)<3: return
	clear()
	var sheet = game.place(Panel.new(),30,20,1288,705,panel)
	Heraldry.banner(sheet,sheet.size)
	var current = pet_path(id)
	inked(display_name(id)+"’s path",200,48,948,38)
	inked("Its powers stay the same. A path adds one extra gift.",130,108,1088,23)
	button("Back",1130,48,150,render).grab_focus()
	var x = 100
	for path in PATHS:
		var info = PATHS[path]
		inked(info.name+" path  ·  "+info.role,x,166,548,30)
		portrait(id,3,path,x+134,236,280,210)
		inked(info.effect,x,466,548,28)
		inked(info.crest,x,512,548,21)
		var b = button("Chosen" if current==path else "Choose "+info.name,x+114,580,320,select_path.bind(id,path))
		Heraldry.plaque(b,info.plaque)
		b.disabled = current==path
		x += 600
	inked("You may change paths whenever you like." if current!="" else "Choose now, or come back later.",130,655,1088,22)

func select_path(id,path):
	if not choose_path(id,path): return
	status = "%s now follows the %s path!" % [display_name(id),PATHS[path].name]
	if game.progress.save()!=OK: status = "Could not save your companion."
	render()

func prompt(id,heading):
	clear()
	target = id
	button("Back",1150,30,158,render)
	caption(heading,110,30,1128,38,"ffda87")
	var pic = game.place(TextureRect.new(),482,108,384,215,panel)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = icon(id,game.progress.pet_stage(game.profile,id))
	caption(NAMES[id]+"   ·   "+game.progress.pet_element(id).capitalize(),200,325,948,26,COLOURS[IDS.find(id)])
	hint = caption("",42,395,1264,25)
	editor = game.place(LineEdit.new(),339,487,670,77,panel)
	editor.alignment = HORIZONTAL_ALIGNMENT_CENTER
	editor.max_length = 14
	editor.grab_focus()

func edit_name(id):
	prompt(id,"Name your companion")
	hint.text = "Choose a name of up to 14 letters."
	editor.text = game.progress.pet_name(game.profile,id)
	editor.placeholder_text = "Pet name"
	editor.select_all()
	editor.text_submitted.connect(save_name)
	button("Save name",488,612,372,func(): save_name(editor.text))

func save_name(value):
	if not game.progress.rename_pet(game.profile,target,value.strip_edges()):
		hint.text = "Use letters, spaces, apostrophes or hyphens."
		return
	game.refresh()
	status = "Meet %s!" % display_name(target)
	if game.progress.save()!=OK: status = "Could not save your companion."
	render()

func begin_spell(id):
	if not game.progress.ready_to_evolve(game.profile,id): return
	prompt(id,"Evolve "+display_name(id))
	editor.hide()
	hint.text = "Choose a spell that matches your companion’s element."
	var choices = ELEMENT_PAGES[int(IDS.find(id) >= PAGE_SIZE)]
	for i in choices.size():
		var key = choices[i]
		button(key.capitalize()+" spell",146+i*360,511,331,select_spell.bind(key))
	caption("No gold or mana needed. You can try as often as you like.",60,640,1228,23,"ffda87")

func select_spell(key):
	if key!=game.progress.pet_element(target):
		hint.text = "Try again. Use the "+game.progress.pet_element(target)+" spell for "+display_name(target)+"."
		return
	element = key
	answer = SPELLS[key][game.progress.pet_stage(game.profile,target)-1]
	prompt(target,key.capitalize()+" spell")
	hint.text = "Listen and spell the magic word."
	editor.placeholder_text = "Type the word"
	editor.text_submitted.connect(cast)
	button("Repeat",340,612,300,listen)
	button("Cast spell",707,612,300,func(): cast(editor.text))
	listen()

func listen():
	audio.stream = load(audio_path(answer))
	audio.play()
	editor.grab_focus()

func cast(value):
	if magic.visible: return
	if value.strip_edges().to_lower()!=answer:
		hint.text = "Try again! The word is “%s”. Listen and type it." % answer
		editor.select_all()
		listen()
		return
	var before = game.progress.pet_stage(game.profile,target)
	if not game.progress.evolve(game.profile,target,element): return
	game.refresh()
	status = display_name(target)+" evolved!"
	if game.progress.save()!=OK: status = "Could not save your companion."
	celebrate(target,before)

func celebrate(id,before):
	game.coach.cancel()
	audio.stop()
	game.field.release_focus()
	show()
	panel.hide()
	var after = before+1
	magic.play(icon(id,before),icon(id,after),Color(COLOURS[IDS.find(id)]),before==0,display_name(id),STAGES[after]+"   ·   "+perk(id,after))
	await magic.completed
	panel.show()
	if before==0:
		close()
	elif after==3 and pet_path(id)=="":
		show_paths(id)
	else:
		render()
