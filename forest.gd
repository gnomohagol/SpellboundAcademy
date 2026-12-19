extends Control
const Battle = preload("res://battle.gd")
const BACK = preload("res://art/forest.png")
const DUEL = preload("res://art/duel.png")
const GOLD = Color("ffda85")
const INK = "10282bf5"
var game
var fight
var phase = "intro"
var move = ""
var word = {}
var bags = {}
var line = LineEdit.new()
var sound = AudioStreamPlayer.new()
var effects = AudioStreamPlayer.new()
var controls = Control.new()
var hp_text
var foe_text
var life = ProgressBar.new()
var enemy = ProgressBar.new()
var turn = 1
var clock = 0.0
var elapsed = 2.0
var success = false
var message = ""
var stored = true
var hidden_controls := []

func frame(x,y,w,h,parent=self):
	var p = game.place(Panel.new(),x,y,w,h,parent)
	var style = game.box(INK,24)
	style.set_border_width_all(3)
	style.border_color = Color("d3a453")
	p.add_theme_stylebox_override("panel",style)
	return p

func label(text,x,y,w,h,sz,parent,color=GOLD):
	var l = game.place(Label.new(),x,y,w,h,parent)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.modulate = color
	l.text = text
	return l

func button(title,x,y,w,callback,tint="225650",enabled=true):
	var b = game.place(Button.new(),x,y,w,72,controls)
	b.text = title
	b.disabled = not enabled
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",26)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style = game.box(tint if state=="normal" else ("243638" if state=="disabled" else "317b70"),16)
		style.set_border_width_all(2)
		style.border_color = Color("bd9654") if state=="normal" else GOLD
		b.add_theme_stylebox_override(state,style)
	b.pressed.connect(callback)
	return b

func _ready():
	game = get_parent()
	size = Vector2(1672,941)
	add_child(sound)
	add_child(effects)
	frame(40,34,472,119)
	frame(1160,34,472,119)
	frame(581,34,510,82)
	label("Bosque Encantado",581,34,510,82,37,self)
	hp_text = label("",48,43,456,54,26,self)
	foe_text = label("",1168,43,456,54,26,self)
	for bar in [life,enemy]:
		game.place(bar,70 if bar==life else 1190,106,412,22,self)
		bar.show_percentage = false
		bar.max_value = 60 if bar==life else 45
		bar.add_theme_stylebox_override("background",game.box("081b20"))
		bar.add_theme_stylebox_override("fill",game.box("47d9bb" if bar==life else "a0d950"))
	frame(82,644,1508,268)
	add_child(controls)
	game.place(line,377,781,567,72,self)
	line.placeholder_text = "Escribe la palabra"
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.max_length = 32
	line.text_submitted.connect(check)
	line.hide()
	hide()

func open():
	game.coach.cancel()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	game.field.release_focus()
	if not visible:
		for node in game.get_children():
			if node != self and node is Control and node.visible:
				hidden_controls.append(node)
				node.hide()
	show()
	fight = Battle.new()
	bags.clear()
	turn = 1
	elapsed = 2
	stored = true
	refresh()
	if not game.progress.owns(game.profile,"Bastón de aprendiz"):
		var items = game.progress.items(game.profile).duplicate()
		items.append("Bastón de aprendiz")
		game.put("items",items)
		game.persist()
	phase = "intro"
	sound.stream = preload("res://ceremony/forest.wav")
	sound.play()
	clear()
	label("Misión 1   ·   El guardián del puente",120,658,1432,57,38,controls)
	label("El Archimago te entrega un bastón. Deletrea las palabras para abrirte paso ante el slime.",100,718,1472,46,26,controls,Color.WHITE)
	button("Entrar en combate",576,794,520,start_turn).grab_focus()

func refresh():
	hp_text.text = "%s   ·   %d/60   ·   Maná %d/2" % [game.stat("alias","Aprendiz"),fight.hp,fight.mana]
	hp_text.add_theme_font_size_override("font_size",22 if game.stat("alias","").length()>9 else 26)
	foe_text.text = "Slime del bosque    ·    %d/45" % fight.slime_hp
	life.value = fight.hp
	enemy.value = fight.slime_hp

func clear():
	line.hide()
	for c in controls.get_children():
		controls.remove_child(c)
		c.queue_free()
	button("‹  Academia",111,659,210,leave,"314247")

func leave():
	sound.stop()
	effects.stop()
	hide()
	for node in hidden_controls: node.show()
	hidden_controls.clear()
	game.refresh()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func start_turn():
	phase = "choose"
	sound.stop()
	clear()
	label("Turno %d   ·   Elige tu acción" % turn,340,665,992,55,35,controls)
	button("Bastón   ·   15 de daño",173,753,420,choose.bind("attack")).grab_focus()
	button("Bola de fuego   ·   25 de daño",626,753,420,choose.bind("fire"),"8c3925",fight.mana>0)
	button("Curar   ·   +20 de vida",1079,753,420,choose.bind("heal"),"385483",fight.mana>0 and fight.hp<60)
	for i in 3:
		label(["Fácil   ·   Sin coste","Intermedia   ·   1 de maná","Fácil   ·   1 de maná"][i],173+453*i,834,420,48,23,controls)

func choose(action):
	if phase!="choose": return
	move = action
	var stage = 2 if move=="fire" else 1
	if not bags.has(stage) or bags[stage].is_empty():
		bags[stage] = game.db.filter(func(row): return row.grade==game.grade and row.get("stage",0)==stage)
		bags[stage].shuffle()
	word = bags[stage].pop_back()
	phase = "spell"
	clear()
	var title = {"attack":"Bastón","fire":"Bola de fuego","heal":"Curación"}[move]
	label(title+"   ·   Escucha y escribe en inglés",330,664,1012,60,34,controls)
	button("Repetir",141,781,213,listen)
	button("Oír frase",967,781,229,listen.bind("sentence"))
	button("Lanzar",1219,781,293,func(): check(line.text),"835025")
	line.clear()
	line.placeholder_text = "Escribe la palabra"
	line.show()
	listen()

func listen(kind="word"):
	sound.stream = load("res://voice/%s_%s.wav" % [word.word,kind])
	sound.play()
	line.grab_focus()

func check(value):
	if phase!="spell": return
	value = value.strip_edges().to_lower()
	if value.is_empty() or not RegEx.create_from_string("^[a-z]+$").search(value):
		line.clear()
		line.placeholder_text = "Usa solo letras de la A a la Z"
		listen()
		return
	success = value==word.word.to_lower()
	var old_hp = fight.hp
	var old_foe = fight.slime_hp
	if not fight.resolve(move,success): return
	phase = "resolve"
	elapsed = 0
	turn += 1
	if not success: bags[int(word.stage)].insert(maxi(0,bags[int(word.stage)].size()-2),word)
	sound.stream = load("res://student/%s.wav" % word.word) if success else load("res://voice/%s_word.wav" % word.word)
	sound.play()
	message = "¡Correcto!   ·   Slime −%d   ·   Tu vida −%d" % [old_foe-fight.slime_hp,old_hp-fight.hp]
	if success and move=="heal": message = "¡Curación!   ·   Recuperas %d de vida" % (fight.hp-old_hp)
	if not success: message = "Escucha de nuevo   ·   %s = %s   ·   Tu vida −12" % [word.word,word.meaning]
	if fight.claim(game.progress,game.profile):
		stored = game.progress.save()==OK
	clear()
	refresh()
	label(message,325,659,1245,72,30,controls)
	label("¿Listo para otro hechizo?" if fight.status()=="playing" else "Fin del combate",160,773,1352,66,28,controls)

func outcome():
	phase = fight.status()
	clear()
	if phase=="playing":
		label(message,325,659,1245,72,30,controls)
		button("Siguiente turno",546,779,580,start_turn).grab_focus()
	else:
		var won = phase=="won"
		if won:
			effects.stream = preload("res://ceremony/chimes.wav")
			effects.play()
		label("¡Puente despejado!" if won else "¡Vuelve a intentarlo!",335,655,1002,65,38,controls)
		var detail = "+20 de oro   ·   +30 XP   ·   Insignia del bosque" if won else message
		if not stored: detail = "No se pudo guardar la recompensa en el disco."
		label(detail,104,721,1464,57,27,controls,Color.WHITE)
		button("Volver a la Academia" if won else "Reintentar",546,798,580,leave if won else open).grab_focus()

func _process(dt):
	if not visible: return
	clock += dt
	elapsed += dt
	if phase=="resolve" and elapsed>=1.12 and not sound.playing: outcome()
	queue_redraw()

func _draw():
	if not visible: return
	draw_texture_rect(BACK,Rect2(0,0,1672,941),false)
	for i in 35:
		var pt = Vector2(60+fmod(i*276.4+clock*13,1550),260+145*sin(i*8.6+clock*.7))
		draw_circle(pt,3+2*sin(clock*2+i),Color("fff1a7aa"))
	var t = clampf(elapsed/1.1,0,1)
	var counter = fight.slime_hp>0 and (not success or move!="heal")
	var leap = sin(PI*clampf((t-.47)/.53,0,1)) if counter else 0.0
	var cast = sin(PI*clampf(t*2,0,1)) if success else 0.0
	var bounce = maxf(0,sin(clock*3.8))
	var hit = sin(PI*clampf((t-.38)*4,0,1)) if success and move!="heal" else 0.0
	var hero = Vector2(408+cast*42,617)
	var slime = Vector2(1268-360*leap+hit*35,608-110*leap-20*bounce)
	for pos in [hero,slime]:
		if pos==slime and fight.slime_hp==0 and t>=1: continue
		draw_set_transform(Vector2(pos.x,588),0,Vector2(1,.17))
		draw_circle(Vector2.ZERO,178,Color("102c2280"),true,-1,true)
	var impact = sin(PI*clampf((t-.76)*4,0,1)) if counter else 0.0
	hero.x -= impact*23
	draw_set_transform(hero,-.03*cast,Vector2(1,1+.007*sin(clock*3)))
	draw_texture_rect_region(DUEL,Rect2(-223,-446,446,446),Rect2(0,0,887,887),Color(1,1-.4*impact,1-.45*impact))
	var shrink = 1.0-smoothstep(.55,1,t) if fight.slime_hp==0 else 1.0
	draw_set_transform(slime,0,Vector2(1-.055*bounce+.12*hit,1+.065*bounce-.16*hit)*shrink)
	if shrink>0.01: draw_texture_rect_region(DUEL,Rect2(-182,-364,364,364),Rect2(887,0,887,887),Color(1,1-hit*.55,1-hit*.6))
	draw_set_transform(Vector2.ZERO)
	if counter and t>.58 and t<.97:
		for i in 12:
			var u = clampf((t-.58-i*.009)/.28,0,1)
			var pos = Vector2(940,410).lerp(Vector2(442,430),u)-Vector2(0,80*sin(PI*u))
			draw_circle(pos,(22-i)*sin(PI*u),Color("b8f354"))
	if success and t<.69:
		var tint = Color("ff942b") if move=="fire" else Color("50ffe2")
		for i in 24:
			var u = clampf((t-i*.005)/.43,0,1)
			var pos = Vector2(586,241).lerp(Vector2(1192,481),u)-Vector2(0,105*sin(PI*u))
			if move=="heal": pos = hero+Vector2(115*cos(u*TAU+i),-345*u)
			draw_circle(pos,(25-i)*sin(PI*u),tint)
		for i in 24:
			var centre = Vector2(1230,465) if move!="heal" else hero-Vector2(0,180)
			draw_circle(centre+Vector2.from_angle(i*2.4)*hit*(100+i*4),6*hit,tint)
