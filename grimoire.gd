extends Control
# Grimorio coleccionable y repaso de errores.
# Guardado por perfil en la clave "grimoire_v1":
# {"words": {palabra: {"seen","wrong","streak","review","mastered"}}, "rewards": int}

const Heraldry = preload("res://heraldry.gd")
const KEY = "grimoire_v1"
const MASTERY_STREAK = 3
const REVIEW_STREAK = 2
const MILESTONE = 25
const MILESTONE_GOLD = 50
const WARMUPS = 4
const PAGE_SIZE = 16

var game
var panel
var audio = AudioStreamPlayer.new()
var grade = 6
var page = 0
var selected = {}
var reviewing = false
var queue = []
var target = {}
var checked = false
var editor
var hint
var action

func setup(owner_game):
	game = owner_game
	size = Vector2(1672,941)
	game.place(ColorRect.new(),0,0,1672,941,self).color = Color("0d0a20cc")
	panel = game.place(Panel.new(),136,40,1400,861,self)
	Heraldry.banner(panel,Vector2(1400,861))
	add_child(audio)
	hide()

# ---------- Datos ----------

func _book() -> Dictionary:
	var saved = game.stat(KEY,{})
	var book = saved.duplicate(true) if saved is Dictionary else {}
	if not book.get("words") is Dictionary: book["words"] = {}
	if not book.get("rewards") is int: book["rewards"] = 0
	return book

func entry(word) -> Dictionary:
	var found = _book().words.get(str(word).to_lower(),{})
	return found if found is Dictionary else {}

func mastered_count() -> int:
	return _count("mastered")

func review_count() -> int:
	return _review_rows().size()

func _count(flag) -> int:
	var total = 0
	for item in _book().words.values():
		if item is Dictionary and item.get(flag,false): total += 1
	return total

func _review_rows() -> Array:
	var words = _book().words
	return game.db.filter(func(row):
		var item = words.get(row.word.to_lower(),{})
		return item.get("review",false))

# Registra un intento. Guarda el perfil y paga los hitos pendientes una sola vez.
func record(row:Dictionary,correct:bool):
	var word = str(row.get("word","")).to_lower()
	if word.is_empty(): return
	if game.get("codexbook"): game.codexbook.attempt(correct)
	var book = _book()
	var item = book.words.get(word,{"seen":0,"wrong":0,"streak":0,"review":false,"mastered":false})
	item["seen"] = item.get("seen",0)+1
	if correct:
		item["streak"] = item.get("streak",0)+1
		if item.streak>=REVIEW_STREAK: item["review"] = false
		if item.streak>=MASTERY_STREAK: item["mastered"] = true
	else:
		item["wrong"] = item.get("wrong",0)+1
		item["streak"] = 0
		item["review"] = true
		item["mastered"] = false
	book.words[word] = item
	var total = 0
	for other in book.words.values():
		if other.get("mastered",false): total += 1
	var due = int(total/float(MILESTONE))
	if due>book.rewards:
		game.put("gold",game.stat("gold")+MILESTONE_GOLD*(due-book.rewards))
		book.rewards = due
	game.put(KEY,book)
	game.persist()

# Modifica el mazo en sitio (se consume desde el final). Los últimos 4 son el
# calentamiento y no se mueven. Los errores se alternan con las demás palabras.
func prioritise(deck:Array):
	var seen = {}
	var unique = []
	for i in range(deck.size()-1,-1,-1):
		var word = deck[i].word.to_lower()
		if seen.has(word): continue
		seen[word] = true
		unique.push_front(deck[i])
	var cut = maxi(0,unique.size()-WARMUPS)
	var warmup = unique.slice(cut)
	var words = _book().words
	var errors = []
	var others = []
	for row in unique.slice(0,cut):
		if words.get(row.word.to_lower(),{}).get("review",false): errors.append(row)
		else: others.append(row)
	errors.sort_custom(func(a,b):
		return words[a.word.to_lower()].get("wrong",0) > words[b.word.to_lower()].get("wrong",0))
	var served = []
	for row in errors:
		served.append(row)
		if not others.is_empty(): served.append(others.pop_back())
	served.reverse()
	deck.clear()
	deck.append_array(others)
	deck.append_array(served)
	deck.append_array(warmup)

# ---------- Apertura y cierre ----------

func open():
	if visible or game.menu.visible or game.forest.visible or game.nursery.visible or game.hatch_pending!="": return
	game.shop.hide()
	game.coach.cancel()
	game.field.release_focus()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	grade = game.grade
	page = 0
	selected = {}
	reviewing = false
	show()
	render()

func close():
	if not visible: return
	audio.stop()
	hide()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

# ---------- Interfaz ----------

func _clear():
	audio.stop()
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

func _header():
	_clear()
	_caption("The Grimoire",400,20,600,62,48)
	_button("Back",1190,24,170,56,close).grab_focus()
	var total = mastered_count()
	_caption("%d of %d words mastered" % [total,game.db.size()],300,86,800,40,28)
	var bar = game.place(ProgressBar.new(),300,132,800,22,panel)
	bar.show_percentage = false
	bar.max_value = game.db.size()
	bar.value = total
	bar.add_theme_stylebox_override("background",game.box("8a704c",10))
	bar.add_theme_stylebox_override("fill",game.box("1d5236",10))
	var next = (_book().rewards+1)*MILESTONE
	var reward = "All rewards collected!"
	if next<=game.db.size():
		reward = "Next reward: %d gold at %d mastered words" % [MILESTONE_GOLD,next]
	_caption(reward,200,162,1000,36,22)

func render():
	reviewing = false
	_header()
	for i in 2:
		var tab = _button("Grade %d" % (6+i),60+200*i,214,185,56,set_grade.bind(6+i))
		if grade==6+i: Heraldry.plaque(tab,"225650",true)
	var errors = review_count()
	_button("Review mistakes (%d)" % errors,1000,214,340,56,start_review).disabled = errors==0
	var words = _book().words
	var rows = game.db.filter(func(row): return row.grade==grade)
	rows.sort_custom(func(a,b): return a.word.naturalnocasecmp_to(b.word)<0)
	var pages = maxi(1,ceili(rows.size()/float(PAGE_SIZE)))
	page = clampi(page,0,pages-1)
	for i in PAGE_SIZE:
		var index = page*PAGE_SIZE+i
		if index>=rows.size(): break
		var row = rows[index]
		var item = words.get(row.word.to_lower(),{})
		var mark = "★ " if item.get("mastered",false) else ("• " if item.get("review",false) else "")
		var b = _button("? ? ?" if item.is_empty() else mark+row.word,60+340*(i%2),292+int(i/2.0)*58,325,52,select.bind(row))
		Heraldry.scroll(b)
		b.disabled = item.is_empty()
		if mark!="":
			var colour = Color("1d5236") if item.get("mastered",false) else Color("8a2a12")
			b.add_theme_color_override("font_color",colour)
	_button("‹ Previous",60,772,200,54,turn_page.bind(-1)).disabled = page==0
	_caption("Page %d of %d" % [page+1,pages],270,772,245,54,22)
	_button("Next ›",525,772,200,54,turn_page.bind(1)).disabled = page==pages-1
	_detail()

func _detail():
	if selected.is_empty():
		_caption("Words you practise in the Academy are collected here.\nChoose a word to read its page.\n\n★ mastered     • needs review",780,330,560,300,27)
		return
	var item = entry(selected.word)
	_caption(selected.word,780,305,560,80,52)
	_caption("Meaning: "+selected.meaning,780,395,560,60,29,Color("1d5236"))
	_caption("“%s”" % selected.sentence,800,465,520,130,28)
	var status = "Mastered" if item.get("mastered",false) else ("Needs review" if item.get("review",false) else "Learning")
	_caption("%s  ·  %d attempts  ·  %d mistakes" % [status,item.get("seen",0),item.get("wrong",0)],780,610,560,50,22)
	_button("Hear word",790,690,260,60,listen.bind(selected,"word"))
	_button("Hear sentence",1070,690,260,60,listen.bind(selected,"sentence"))

func set_grade(value):
	grade = value
	page = 0
	selected = {}
	render()

func turn_page(step):
	page += step
	render()

func select(row):
	selected = row
	render()

func listen(row,kind):
	audio.stream = load("res://voice/%s_%s.wav" % [row.word,kind])
	audio.play()
	if reviewing and not checked: editor.grab_focus()

# ---------- Repaso de errores ----------

func start_review():
	queue = _review_rows()
	if queue.is_empty(): return
	queue.shuffle()
	reviewing = true
	next_review()

func next_review():
	if queue.is_empty():
		selected = {}
		render()
		return
	target = queue.pop_front()
	checked = false
	_header()
	_caption("Listen and spell the word",300,235,800,60,36)
	_caption("Meaning: "+target.meaning,300,310,800,50,29,Color("1d5236"))
	_button("Hear word",390,390,290,64,listen.bind(target,"word"))
	_button("Hear sentence",720,390,290,64,listen.bind(target,"sentence"))
	editor = game.place(LineEdit.new(),350,495,700,80,panel)
	Heraldry.field(editor)
	editor.add_theme_font_size_override("font_size",40)
	editor.alignment = HORIZONTAL_ALIGNMENT_CENTER
	editor.max_length = 32
	editor.placeholder_text = "Type the word"
	editor.text_submitted.connect(func(_value): check())
	hint = _caption("%d more to review after this one" % queue.size(),200,600,1000,70,27)
	action = _button("Check spelling",535,700,330,64,advance)
	listen(target,"word")

func advance():
	if checked: next_review()
	else: check()

func check():
	if checked or not reviewing: return
	var guess = editor.text.strip_edges().to_lower()
	if guess.is_empty():
		listen(target,"word")
		return
	checked = true
	var correct = guess==target.word.to_lower()
	editor.editable = false
	record(target,correct)
	# La cabecera refleja la maestría y la recompensa tras este intento.
	var typed = editor.text
	var remaining = queue.size()
	_show_result(typed,correct,remaining)

func _show_result(typed,correct,remaining):
	_header()
	_caption("Well spelt!" if correct else "Not quite",300,250,800,70,44,Color("1d5236") if correct else Color("8a2a12"))
	_caption(target.word,300,340,800,80,56)
	_caption("You wrote: "+typed,300,430,800,50,27)
	var message = "This word will return for more practice."
	if correct and not entry(target.word).get("review",false): message = "You have cleared this mistake!"
	elif correct: message = "One more correct answer will clear this mistake."
	hint = _caption(message,200,500,1000,60,28)
	_button("Hear word",390,590,290,64,listen.bind(target,"word"))
	_button("Hear sentence",720,590,290,64,listen.bind(target,"sentence"))
	action = _button("Next word" if remaining>0 else "Finish review",535,700,330,64,advance)
	action.grab_focus()
	listen(target,"word")
