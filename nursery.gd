extends Control
const ATLAS = preload("res://art/pets.png")
const IDS = ["dragon","owl","fox"]
const NAMES = {"dragon":"Emerald Dragon","owl":"Snowy Owl","fox":"Ember Fox"}
const STAGES = ["Egg","Baby","Young","Adult"]
const COLOURS = ["78e9b5","94d9ff","ffb771"]
const REGIONS = [
	[Rect2(20,50,266,299),Rect2(327,74,291,264),Rect2(633,20,371,320),Rect2(1007,0,441,342)],
	[Rect2(29,391,254,307),Rect2(328,423,258,271),Rect2(594,393,367,300),Rect2(965,344,483,351)],
	[Rect2(24,747,258,318),Rect2(296,755,301,302),Rect2(601,732,381,330),Rect2(984,697,464,369)]]
var game
var panel
var status = ""

static func icon(id,stage):
	var tex = AtlasTexture.new()
	tex.atlas = ATLAS
	tex.region = REGIONS[IDS.find(id)][maxi(stage,0)]
	tex.filter_clip = true
	return tex

static func perk(id,stage):
	var n = maxi(1,stage)
	return {"dragon":"+%d attack damage" % (2*n),"owl":"Blocks %d damage" % n,"fox":"+%d HP on a correct spell" % (2*n)}[id]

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
	hide()

func caption(txt,x,y,w,sz,colour="fff3d4"):
	var l = game.place(Label.new(),x,y,w,50,panel)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.modulate = Color(colour)
	l.text = txt

func button(txt,x,y,w,callable):
	var b = game.place(Button.new(),x,y,w,61,panel)
	b.text = txt
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s = game.box("265951" if state=="normal" else ("292a42" if state=="disabled" else "317b70"),16)
		s.set_border_width_all(2)
		s.border_color = Color("dcb86c" if state!="disabled" else "545473")
		b.add_theme_stylebox_override(state,s)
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
	show()
	render()

func close():
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func choose(id):
	var p = game.progress
	var key = game.profile
	var new_egg = p.pet_points(key,id)<0
	if not (p.adopt(key,id) if new_egg else p.select_pet(key,id)): return
	game.refresh()
	status = "Your %s is now active!" % NAMES[id]
	if p.save()!=OK: status = "Could not save your companion."
	render()

func render():
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var p = game.progress
	var key = game.profile
	var active = p.active_pet(key)
	caption("Pet Nursery",330,25,688,42,"ffdb8d")
	caption("%d gold" % p.gold(key),42,25,205,27,"ffdb8d")
	button("Back",1148,23,160,close).grab_focus()
	caption("Each correct Academy answer helps your active companion grow.",40,89,1268,25)
	for i in 3:
		var id = IDS[i]
		var x = 40+430*i
		var stage = p.pet_stage(key,id)
		var points = p.pet_points(key,id)
		var card = game.place(Panel.new(),x,159,406,487,panel)
		var style = game.box("213949" if active==id else "262644",22)
		style.set_border_width_all(3 if active==id else 1)
		style.border_color = Color(COLOURS[i] if active==id else "575478")
		card.add_theme_stylebox_override("panel",style)
		caption(NAMES[id],x,172,406,29,COLOURS[i])
		var pic = game.place(TextureRect.new(),x+65,237,276,188,panel)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = icon(id,stage)
		caption(STAGES[maxi(stage,0)]+"   ·   "+growth(maxi(points,0)),x,432,406,22)
		caption(("At hatch: " if stage<1 else "")+perk(id,stage),x,483,406,20,COLOURS[i])
		var price = p.egg_price(key,id)
		var text = "Get free egg" if price==0 else "Get egg  ·  %d gold" % price
		if stage>=0: text = "Active" if active==id else "Make active"
		var b = button(text,x+34,556,338,choose.bind(id))
		b.disabled = active==id or (stage<0 and p.gold(key)<price)
	caption(status if status!="" else "Hatch at 5 correct answers. Evolve at 15 and 30. Switching pets keeps their progress.",22,665,1304,23,"f9d895")
