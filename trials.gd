extends Control
# Pruebas del campus: seis retos con el banco de palabras y las grabaciones del juego.
# Guardado por perfil en la clave "trials_v1": {"solved": {"tipo:palabra": true}}
# Cada reto paga una sola vez por aprendiz; repetirlo es práctica sin premio.

const Heraldry = preload("res://heraldry.gd")
const KEY = "trials_v1"
const FULL_REWARD = Vector2i(3,5)    # oro, XP: acierto a la primera
const RETRY_REWARD = Vector2i(1,2)   # oro, XP: acierto tras reintentar
const GOOD = Color("1d5236")
const BAD = Color("8a2a12")

const TYPES = {
	"order": ["Sentence Weaver","Put the words in order"],
	"letters": ["Missing Letters","Complete the word"],
	"picture": ["Picture Match","Choose the right picture"],
	"spot": ["Spot the Slip","Find the misspelt word"],
	"meaning": ["Story Listener","Listen and choose the meaning"],
	"sound": ["Echo Twins","Tell similar sounds apart"],
}

# palabra: [traducción de su frase, distractor, distractor]
const SENTENCES = {
	"sun": ["El sol calienta hoy.","El sol brilla poco hoy.","La sopa está caliente hoy."],
	"cat": ["El gato duerme junto al fuego.","El gato juega junto a la puerta.","El perro duerme junto al fuego."],
	"hat": ["El mago lleva un sombrero alto.","El mago tiene una torre alta.","La bruja lleva un sombrero pequeño."],
	"coin": ["Encontré una moneda de oro debajo del sofá.","Perdí una moneda de oro detrás del sofá.","Encontré un anillo de oro debajo de la cama."],
	"torch": ["Lleva una linterna porque el túnel está oscuro.","Lleva un abrigo porque el túnel está frío.","Apaga la linterna porque el túnel está iluminado."],
	"castle": ["El caballero cabalgó hasta la puerta del castillo.","El caballero se alejó de la puerta del castillo.","El rey caminó hasta la torre del castillo."],
	"ticket": ["¿Tienes tu billete de tren?","¿Has perdido tu tren?","¿Tienes tu entrada del museo?"],
	"treasure": ["El mapa nos llevó hasta el tesoro escondido.","Escondimos el mapa junto al tesoro.","El tesoro nos ayudó a encontrar el mapa."],
	"key": ["Esta llave abre el cofre de madera.","Esta llave cierra la puerta de madera.","Este cofre guarda una llave de madera."],
	"harbour": ["Nuestro barco entró en el puerto.","Nuestro barco salió del puerto.","Nuestro coche entró en el pueblo."],
	"bell": ["La campana suena al mediodía.","La campana suena a medianoche.","El reloj se para al mediodía."],
	"king": ["El rey vive en un castillo.","El rey visita una cueva.","La reina vive en una torre."],
	"sword": ["El caballero levantó su espada en alto.","El caballero dejó caer su espada.","El caballero levantó su escudo en alto."],
	"ghost": ["Dicen que un fantasma vive en la vieja torre.","Dicen que un fantasma huyó de la vieja torre.","Dicen que un lobo vive en la vieja cueva."],
	"riddle": ["¿Puedes resolver este acertijo?","¿Puedes inventar un acertijo?","¿Puedes repetir este hechizo?"],
	"sorcerer": ["El hechicero lanzó un hechizo sobre la puerta.","El hechicero rompió la puerta.","El aprendiz borró un hechizo de la puerta."],
	"window": ["Abre la ventana, por favor.","Cierra la ventana, por favor.","Limpia la puerta, por favor."],
	"silver": ["La llave está hecha de plata.","La llave está hecha de oro.","La copa está llena de plata."],
	"anchor": ["Los marineros echaron el ancla.","Los marineros levaron el ancla.","Los marineros izaron la vela."],
	"rescue": ["Debemos rescatar al zorro atrapado.","Debemos seguir al zorro veloz.","Podemos alimentar al lobo atrapado."],
}

# Errores frecuentes escritos a mano: nunca forman otra palabra de la frase.
const SLIPS = {
	"cake":"caik","coin":"coyn","cloud":"clowd","torch":"torsh","sleep":"sleap","lake":"laik",
	"achieve":"acheive","believe":"beleive","calendar":"calender","ceiling":"cieling","daughter":"daugter",
	"different":"diffrent","disappear":"dissapear","February":"Febuary","friendship":"freindship",
	"government":"goverment","height":"hieght","island":"iland","knowledge":"knowlege","library":"libary",
	"neighbour":"nieghbour","receive":"recieve","weight":"wieght","castle":"casle","bridge":"brige",
	"kitchen":"kichen","feather":"fether","pumpkin":"pumkin","chimney":"chimny","treasure":"tresure",
	"mountain":"mountin","whisper":"wisper","beautiful":"beatiful","chocolate":"choclate",
	"scissors":"sissors","restaurant":"restarant","suddenly":"sudenly",
	"accommodate":"accomodate","acquaintance":"aquaintance","apparent":"apparant","argument":"arguement",
	"committee":"commitee","conscience":"concience","definitely":"definately","embarrass":"embarass",
	"environment":"enviroment","necessary":"neccessary","occasionally":"occassionally",
	"parliament":"parliment","queue":"qeue","rhythm":"rythm","separate":"seperate","sword":"sord",
	"witch":"wich","ghost":"gost","tower":"towr","shield":"sheild","crown":"croun","cloak":"cloke",
	"quest":"qwest","flame":"flaim","phoenix":"pheonix","riddle":"ridle","sorcerer":"sorcerrer",
	"guardian":"gaurdian",
}

# Palabras con icono dibujado (ver la clase Icon).
const PICTURES = ["sun","cup","hat","box","gem","key","kite","drum","moon","star","tree","fish","mushroom",
	"bell","ring","sword","crown","shield","flame","apple","banner"]

const SOUNDS = [
	["cat","hat","bat","rat"],["box","fox"],["bed","red"],["cake","lake"],["dog","fog","frog"],["sun","run"],
	["crest","quest"],["desk","dusk"],["king","ring"],["flame","blade"],["storm","thorn"],["conscious","conscience"],
]

var game
var panel
var audio = AudioStreamPlayer.new()
var rng = RandomNumberGenerator.new()
var grade = 6
var kind = ""          # "" es el menú de retos
var challenge = {}
var last_word = {}
var solved = false
var revealed = false
var mistakes = 0
var feedback
var editor
var answer_line
var picked = []        # índices de las fichas elegidas en "order"
var tiles = []
var choices = []
var check_button
var next_button
var reveal_button
var back_button

func setup(owner_game):
	game = owner_game
	rng.randomize()
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("0d0a20cc")
	panel = game.place(Panel.new(),136,40,1400,861,self)
	Heraldry.banner(panel,Vector2(1400,861))
	add_child(audio)
	hide()

# ---------- Apertura y cierre ----------

func open():
	if visible or game.overlay_open() or game.menu.visible or game.forest.visible or game.nursery.visible or game.hatch_pending!="": return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	grade = game.grade
	last_word = {}
	show()
	show_menu()

func close():
	if not visible: return
	audio.stop()
	kind = ""
	challenge = {}
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if kind=="": close()
		else: show_menu()

# ---------- Datos ----------

func _solved_book() -> Dictionary:
	var saved = game.stat(KEY,{})
	if saved is Dictionary and saved.get("solved") is Dictionary:
		return saved.solved.duplicate()
	return {}

func is_rewarded(id) -> bool:
	return _solved_book().has(id)

func row_for(word) -> Dictionary:
	for row in game.db:
		if row.word==word: return row
	return {}

# Misma progresión por etapas que el mazo del aula.
func _unlocked_stage() -> int:
	var earned = int(game.stat("xp")/15.0)
	return 1 if earned<16 else (2 if earned<32 else (3 if earned<48 else 4))

func _stage(row) -> int:
	return int(row.get("stage",3 if row.word.length()<=int(row.grade)+1 else 4))

# Filas válidas para un tipo de reto. Si la etapa abierta da menos de "minimum",
# se amplía a todo el curso.
func pool(type,minimum=4) -> Array:
	var rows = game.db.filter(func(row):
		if int(row.grade)!=grade: return false
		match type:
			"order","meaning": return SENTENCES.has(row.word)
			"letters": return row.word.length()>=4
			"picture": return row.word in PICTURES
			"spot": return SLIPS.has(row.word)
			"sound": return not sound_group(row.word).is_empty()
		return false)
	var open_rows = rows.filter(func(row): return _stage(row)<=_unlocked_stage())
	return open_rows if open_rows.size()>=minimum else rows

func sound_group(word) -> Array:
	for group in SOUNDS:
		if word in group: return group
	return []

func _shuffled(values) -> Array:
	var copy = values.duplicate()
	for i in range(copy.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var held = copy[i]
		copy[i] = copy[j]
		copy[j] = held
	return copy

# Prioriza retos sin premiar y evita repetir la palabra anterior.
func _pick(type) -> Dictionary:
	var rows = pool(type)
	var done = _solved_book()
	var fresh = rows.filter(func(row): return not done.has(type+":"+row.word))
	if not fresh.is_empty(): rows = fresh
	if rows.size()>1: rows = rows.filter(func(row): return row.word!=last_word.get(type,""))
	return rows[rng.randi_range(0,rows.size()-1)]

func tokens(sentence) -> Array:
	return Array(sentence.split(" ",false))

func bare(token) -> String:
	return token.lstrip("\"'“‘(").rstrip(".,;:!?\"'”’)")

func gapped(word) -> String:
	var letters = word.split("")
	var inner = range(1,word.length())
	var missing = _shuffled(inner).slice(0,clampi(int(word.length()/3.0),1,4))
	for i in missing: letters[i] = "_"
	return " ".join(letters)

# ---------- Interfaz ----------

func _clear():
	audio.stop()
	feedback = null
	editor = null
	answer_line = null
	check_button = null
	next_button = null
	reveal_button = null
	picked = []
	tiles = []
	choices = []
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()

func _caption(txt,x,y,w,h,font_size,colour=Heraldry.INK,parent=panel):
	var label = game.place(Label.new(),x,y,w,h,parent)
	Heraldry.ink(label)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.text = txt
	return label

func _button(txt,x,y,w,h,callable,scroll=false):
	var b = game.place(Button.new(),x,y,w,h,panel)
	b.text = txt
	b.add_theme_font_size_override("font_size",23)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if scroll: Heraldry.scroll(b)
	else: Heraldry.plaque(b,"225650")
	b.pressed.connect(callable)
	return b

func show_menu():
	_clear()
	kind = ""
	challenge = {}
	_caption("Campus Trials",350,24,700,70,48)
	back_button = _button("‹  Back",1190,30,170,56,close)
	_caption("Six ways to practise. Each new challenge pays a small reward once.\nCada reto nuevo da un pequeño premio una sola vez.",150,105,1100,90,25)
	var done = _solved_book()
	var i = 0
	for type in TYPES:
		var rows = pool(type)
		var count = rows.filter(func(row): return done.has(type+":"+row.word)).size()
		var b = _button("%s\n%s\n%d of %d rewarded" % [TYPES[type][0],TYPES[type][1],count,rows.size()],
			90+420*(i%3),235+230*int(i/3.0),380,190,start.bind(type))
		b.add_theme_font_size_override("font_size",27)
		choices.append(b)
		i += 1
	_caption("Grade %d" % grade,500,720,400,50,26)
	choices[0].grab_focus()

# "word" permite fijar el reto (pruebas); vacío elige uno.
func start(type,word=""):
	_clear()
	kind = type
	var row = row_for(word) if word!="" else _pick(type)
	last_word[type] = row.word
	challenge = {"id":type+":"+row.word,"row":row}
	solved = false
	revealed = false
	mistakes = 0
	_caption(TYPES[type][0],350,20,700,64,44)
	back_button = _button("‹  All trials",1150,26,210,56,show_menu)
	_caption("Already rewarded · practice only" if is_rewarded(challenge.id) else "New challenge · +%d gold  +%d XP at the first try" % [FULL_REWARD.x,FULL_REWARD.y],250,86,900,36,22)
	feedback = _caption("",150,630,1100,90,29)
	next_button = _button("Another one  ›",860,745,300,64,start.bind(type))
	reveal_button = _button("Show answer",240,745,300,64,reveal)
	reveal_button.hide()
	call("_build_"+type,row)

func _listen_button(txt,x,y,w,word,sound):
	return _button(txt,x,y,w,60,listen.bind(word,sound))

func listen(word,sound):
	audio.stream = load("res://voice/%s_%s.wav" % [word,sound])
	audio.play()
	if editor and editor.editable: editor.grab_focus()

func _check_button():
	check_button = _button("Check",550,745,300,64,check)

# Ordenar frase: se pulsa una ficha para añadirla y otra vez para retirarla.
func _build_order(row):
	_caption("Build the English sentence:",200,135,1000,46,29)
	_caption(SENTENCES[row.word][0],150,190,1100,70,31,GOOD)
	var words = tokens(row.sentence)
	var order = _shuffled(range(words.size()))
	while order.map(func(i): return words[i])==words: order = _shuffled(order)
	challenge.words = order.map(func(i): return words[i])
	answer_line = _caption("…",100,285,1200,100,38)
	for i in challenge.words.size():
		var b = _button(challenge.words[i],110+240*(i%5),415+78*int(i/5.0),220,64,toggle_tile.bind(i),true)
		b.add_theme_font_size_override("font_size",28)
		tiles.append(b)
	_check_button()
	tiles[0].grab_focus()

func toggle_tile(i):
	if solved or revealed: return
	if i in picked: picked.erase(i)
	else: picked.append(i)
	for n in tiles.size():
		tiles[n].modulate.a = .45 if n in picked else 1.0
	answer_line.text = "…" if picked.is_empty() else _sentence_from_tiles()
	feedback.text = ""

func _sentence_from_tiles() -> String:
	return " ".join(picked.map(func(i): return challenge.words[i]))

func _build_letters(row):
	_caption("Type the whole word",200,140,1000,46,30)
	challenge.gaps = gapped(row.word)
	_caption(challenge.gaps,150,210,1100,110,66)
	_caption("Meaning: "+row.meaning,200,330,1000,50,31,GOOD)
	_listen_button("Hear word",550,400,300,row.word,"word")
	editor = game.place(LineEdit.new(),350,500,700,80,panel)
	Heraldry.field(editor)
	editor.add_theme_font_size_override("font_size",40)
	editor.alignment = HORIZONTAL_ALIGNMENT_CENTER
	editor.max_length = 32
	editor.placeholder_text = "Type the word"
	editor.text_submitted.connect(func(_value): check())
	_check_button()
	editor.grab_focus()

func _build_picture(row):
	_caption("Which picture shows this word?",200,135,1000,46,30)
	_caption(row.word,300,190,800,90,60)
	_listen_button("Hear word",550,290,300,row.word,"word")
	var others = _shuffled(pool("picture").filter(func(r): return r.word!=row.word)).slice(0,3)
	var options = _shuffled(others.map(func(r): return r.word)+[row.word])
	for i in options.size():
		var b = _button("",170+275*i,385,235,235,choose.bind(options[i],i),true)
		var icon = Icon.new()
		icon.word = options[i]
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.position = Vector2(27,27)
		icon.size = Vector2(180,180)
		b.add_child(icon)
		b.set_meta("answer",options[i])
		choices.append(b)
	challenge.answer = row.word
	choices[0].grab_focus()

func _build_spot(row):
	_caption("One word is misspelt. Press it.",200,140,1000,46,30)
	_caption("Meaning of the key word: "+row.meaning,200,200,1000,50,28,GOOD)
	var words = tokens(row.sentence)
	var wrong = -1
	for i in words.size():
		if bare(words[i]).to_lower()==row.word.to_lower():
			words[i] = words[i].replace(bare(words[i]),SLIPS[row.word])
			wrong = i
			break
	challenge.answer = wrong
	for i in words.size():
		var b = _button(words[i],115+236*(i%5),300+90*int(i/5.0),220,70,choose.bind(i,i),true)
		b.add_theme_font_size_override("font_size",29)
		b.set_meta("answer",i)
		choices.append(b)
	_listen_button("Hear sentence",550,555,300,row.word,"sentence")
	choices[0].grab_focus()

func _build_meaning(row):
	_caption("Listen, then choose what the sentence means.\nEscucha y elige el significado.",200,135,1000,90,29)
	_listen_button("Hear sentence",550,245,300,row.word,"sentence")
	var options = _shuffled(SENTENCES[row.word])
	challenge.answer = SENTENCES[row.word][0]
	for i in options.size():
		var b = _button(options[i],200,345+90*i,1000,72,choose.bind(options[i],i),true)
		b.add_theme_font_size_override("font_size",28)
		b.set_meta("answer",options[i])
		choices.append(b)
	listen(row.word,"sentence")
	choices[0].grab_focus()

func _build_sound(row):
	_caption("These words sound alike. Which one do you hear?",200,145,1000,60,30)
	_listen_button("Hear word",550,260,300,row.word,"word")
	var options = _shuffled(sound_group(row.word))
	challenge.answer = row.word
	var left = 700-(options.size()*270-30)/2.0
	for i in options.size():
		var b = _button(options[i],left+270*i,420,240,100,choose.bind(options[i],i),true)
		b.add_theme_font_size_override("font_size",36)
		b.set_meta("answer",options[i])
		choices.append(b)
	listen(row.word,"word")
	choices[0].grab_focus()

# ---------- Respuestas ----------

func choose(value,index):
	if solved or revealed: return
	if value==challenge.answer:
		_succeed()
		return
	choices[index].disabled = true
	_fail()
	for b in choices:
		if not b.disabled:
			b.grab_focus()
			break

# Solo para los retos con botón "Check".
func check():
	if solved or revealed: return
	var row = challenge.row
	var right = false
	if kind=="order":
		if picked.size()<challenge.words.size():
			feedback.text = "Use every word first. · Usa todas las palabras."
			return
		right = _sentence_from_tiles()==row.sentence
	elif kind=="letters":
		var guess = editor.text.strip_edges().to_lower()
		if guess.is_empty():
			listen(row.word,"word")
			return
		right = guess==row.word.to_lower()
	else: return
	if right: _succeed()
	else:
		_fail()
		if editor:
			editor.select_all()
			editor.grab_focus()

func _fail():
	mistakes += 1
	var hints = {
		"order": "Look for the capital letter and the full stop.",
		"letters": "Listen again and check each gap.",
		"picture": "Think about what “%s” names." % challenge.row.word,
		"spot": "Read each word slowly, letter by letter.",
		"meaning": "Listen once more for the details.",
		"sound": "Listen for the sounds that change.",
	}
	feedback.add_theme_color_override("font_color",BAD)
	feedback.text = "Not quite. Try again! · ¡Inténtalo otra vez!\n"+hints[kind]
	reveal_button.visible = mistakes>=2

func _succeed():
	solved = true
	var prize = _award(challenge.id,FULL_REWARD if mistakes==0 else RETRY_REWARD)
	feedback.add_theme_color_override("font_color",GOOD)
	var message = "Brilliant! · ¡Muy bien!   "
	if prize==null: message += "Could not save your reward. Please try again."
	elif prize==Vector2i.ZERO: message += "Practice complete."
	else: message += "+%d gold   +%d XP" % [prize.x,prize.y]
	_finish(message)

func reveal():
	if solved or revealed or mistakes<2: return
	revealed = true
	feedback.add_theme_color_override("font_color",Heraldry.INK)
	_finish("Here is the answer. No reward this time.")

func _finish(message):
	var row = challenge.row
	var explanation = "%s — %s" % [row.word,row.meaning]
	if kind in ["order","spot"]: explanation = row.sentence+"  ·  "+explanation
	elif kind=="meaning": explanation = row.sentence
	feedback.text = message+"\n"+explanation
	reveal_button.hide()
	if check_button: check_button.disabled = true
	if editor:
		editor.editable = false
		if revealed: editor.text = row.word
	for b in tiles: b.disabled = true
	if answer_line and revealed: answer_line.text = row.sentence
	for b in choices:
		b.disabled = true
		if b.get_meta("answer")==challenge.answer: b.text = "✓ "+b.text
	next_button.grab_focus()

# Devuelve el premio pagado (cero si ya estaba cobrado) o null si no se pudo guardar.
func _award(id,prize):
	var done = _solved_book()
	if done.has(id): return Vector2i.ZERO
	# Before enrolment only classroom spelling counts towards the three-word trial.
	if not game.menu.trial_complete(game.profile): prize = Vector2i(prize.x,0)
	var before = {"gold":game.stat("gold"),"xp":game.stat("xp"),KEY:game.stat(KEY,{})}
	done[id] = true
	game.put(KEY,{"solved":done})
	game.progress.reward(game.profile,prize.x,prize.y)
	if game.progress.save()!=OK:
		for key in before: game.put(key,before[key])
		return null
	game.refresh()
	return prize

# ---------- Iconos dibujados (lienzo de 100 × 100) ----------

class Icon extends Control:
	const LINE = Color("3b2112")
	var word = ""

	func _shape(points,colour):
		var outline = PackedVector2Array()
		for i in range(0,points.size(),2): outline.append(Vector2(points[i],points[i+1]))
		draw_colored_polygon(outline,Color(colour))
		outline.append(outline[0])
		draw_polyline(outline,LINE,2,true)

	func _disc(x,y,radius,colour):
		draw_circle(Vector2(x,y),radius,Color(colour))
		draw_arc(Vector2(x,y),radius,0,TAU,48,LINE,2,true)

	func _line(x,y,x2,y2,colour=LINE,width=3.0):
		draw_line(Vector2(x,y),Vector2(x2,y2),Color(colour),width,true)

	func _star(radius,inner,count,colour):
		var points = []
		for i in count*2:
			var p = Vector2(50,52)+Vector2.from_angle(-PI/2+i*PI/count)*(radius if i%2==0 else inner)
			points.append_array([p.x,p.y])
		_shape(points,colour)

	func _draw():
		draw_set_transform(Vector2.ZERO,0,size/100.0)
		match word:
			"sun":
				_star(46,30,12,"f5a623")
				_disc(50,52,24,"ffd84a")
			"star": _star(46,19,5,"ffd84a")
			"moon":
				var points = []
				for i in 21:
					var p = Vector2(52,50)+Vector2.from_angle(PI*.5+PI*i/20.0)*40
					points.append_array([p.x,p.y])
				for i in range(19,0,-1):
					var a = PI*.5+PI*i/20.0
					points.append_array([52+cos(a)*18,50+sin(a)*40])
				_shape(points,"e8e2b0")
			"cup":
				draw_arc(Vector2(68,50),16,-PI/2,PI/2,24,LINE,7,true)
				_shape([22,30,70,30,64,82,28,82],"4a86c5")
				_line(40,10,36,22,"8c8478")
				_line(54,10,50,22,"8c8478")
			"hat":
				_shape([50,6,72,70,28,70],"5b3f9e")
				_shape([8,70,92,70,80,86,20,86],"5b3f9e")
				_shape([33,58,67,58,71,68,29,68],"ffd84a")
			"box":
				_shape([14,40,66,40,66,88,14,88],"b97a3c")
				_shape([66,40,88,22,88,68,66,88],"8f5a2a")
				_shape([14,40,36,22,88,22,66,40],"d69a58")
			"gem":
				_shape([30,18,70,18,92,42,50,90,8,42],"34b27a")
				for x in [30,70]: _line(x,18,50,90,"1d5236",2)
				_line(8,42,92,42,"1d5236",2)
			"key":
				_line(46,50,90,50,"c7944f",9)
				_line(72,52,72,70,"c7944f",8)
				_line(86,52,86,66,"c7944f",8)
				_disc(30,50,21,"e0b45c")
				_disc(30,50,8,"fff4d6")
			"kite":
				_shape([54,6,84,36,50,68,26,34],"d8533f")
				_line(54,6,50,68)
				_line(26,34,84,36)
				draw_polyline(PackedVector2Array([Vector2(50,68),Vector2(62,78),Vector2(44,86),Vector2(56,96)]),LINE,2,true)
			"drum":
				_shape([18,42,82,42,82,80,50,90,18,80],"c0432f")
				_shape([18,42,34,32,66,32,82,42,66,52,34,52],"f3e2bd")
				for x in [18,50]:
					_line(x,46,x+16,82,"ffd84a",2)
					_line(x+32,46,x+16,82,"ffd84a",2)
				_line(20,10,48,38,"8f5a2a",5)
				_line(80,10,54,38,"8f5a2a",5)
			"tree":
				_shape([43,60,57,60,60,94,40,94],"8f5a2a")
				_disc(32,48,20,"3f8a45")
				_disc(68,48,20,"3f8a45")
				_disc(50,30,24,"4fa352")
			"fish":
				_shape([66,50,94,28,94,72],"ee8a32")
				_shape([8,50,26,32,50,28,72,50,50,72,26,68],"f5a23c")
				_disc(28,45,4,"2a1a10")
			"mushroom":
				_shape([40,50,60,50,66,90,34,90],"f3e2bd")
				_shape([8,56,18,30,38,16,62,16,82,30,92,56],"c0432f")
				for spot in [[32,40,6],[56,28,7],[72,45,5]]: _disc(spot[0],spot[1],spot[2],"fff4d6")
			"bell":
				_disc(50,82,9,"8f5a2a")
				_disc(50,16,7,"e0b45c")
				_shape([34,34,42,22,58,22,66,34,70,62,86,78,14,78,30,62],"e0b45c")
			"ring":
				draw_arc(Vector2(50,62),27,0,TAU,48,LINE,13,true)
				draw_arc(Vector2(50,62),27,0,TAU,48,Color("e0b45c"),8,true)
				_shape([38,22,44,12,56,12,62,22,50,38],"4a86c5")
			"sword":
				_shape([50,4,59,18,57,66,43,66,41,18],"c9d1d9")
				_shape([22,66,78,66,78,74,22,74],"c7944f")
				_shape([44,74,56,74,56,90,44,90],"8f5a2a")
				_disc(50,92,7,"c7944f")
			"crown":
				_shape([14,76,8,28,32,50,50,18,68,50,92,28,86,76],"ffd84a")
				_shape([14,76,86,76,86,88,14,88],"e0b45c")
				for x in [30,50,70]: _disc(x,66,5,"c0432f")
			"shield":
				_shape([14,14,86,14,84,54,50,92,16,54],"4a86c5")
				_shape([44,14,56,14,56,86,50,92,44,86],"ffd84a")
				_shape([14,38,86,38,85,50,15,50],"ffd84a")
			"flame":
				_shape([52,4,62,28,80,46,80,70,66,90,34,90,20,70,24,46,36,54,36,30],"e8612c")
				_shape([50,44,66,66,62,82,50,88,38,82,34,66],"ffd84a")
			"apple":
				_disc(36,58,26,"c0432f")
				_disc(64,58,26,"c0432f")
				draw_circle(Vector2(50,60),20,Color("c0432f"))
				_line(50,38,55,12,"8f5a2a",5)
				_shape([55,22,68,10,80,16,68,28],"4fa352")
			"banner":
				_line(20,6,20,96,"8f5a2a",6)
				_shape([22,12,90,12,74,36,90,60,22,60],"c0432f")
				_disc(46,36,11,"ffd84a")
