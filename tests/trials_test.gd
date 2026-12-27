extends SceneTree
var game
var t
func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func check(condition,message):
	if condition: return
	printerr("FAIL: "+message)
	quit(1)

func capture(title):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+title+".png")

# Responde bien al reto visible.
func solve():
	if t.kind=="order":
		if not t.solved: t.picked = []
		for word in t.tokens(t.challenge.row.sentence):
			for i in t.challenge.words.size():
				if t.challenge.words[i]==word and not i in t.picked:
					t.toggle_tile(i)
					break
		t.check()
	elif t.kind=="letters":
		t.editor.text = t.challenge.row.word.to_upper()
		t.check()
	else:
		for i in t.choices.size():
			if t.choices[i].get_meta("answer")==t.challenge.answer:
				t.choose(t.challenge.answer,i)
				return

func miss():
	if t.kind=="order":
		t.picked = []
		for i in t.challenge.words.size(): t.toggle_tile(i)
		t.check()
	elif t.kind=="letters":
		t.editor.text = "zzz"
		t.check()
	else:
		for i in t.choices.size():
			if t.choices[i].get_meta("answer")!=t.challenge.answer and not t.choices[i].disabled:
				t.choose(t.choices[i].get_meta("answer"),i)
				return

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(2)
	game.profile = "Trials test"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.reset_round()
	t = load("res://trials.gd").new()
	game.add_child(t)
	t.setup(game)
	check(not t.visible,"hidden after setup")

	# Banco de datos: palabras reales, grabaciones y frases utilizables.
	for word in t.SENTENCES.keys()+t.SLIPS.keys()+t.PICTURES:
		check(not t.row_for(word).is_empty(),"unknown word "+word)
	for word in t.SLIPS:
		var found = t.tokens(t.row_for(word).sentence).filter(func(x): return t.bare(x).to_lower()==word.to_lower())
		check(found.size()>0,"slip word missing from its sentence: "+word)
		check(t.row_for(t.SLIPS[word]).is_empty(),"slip is a bank word: "+word)
	for group in t.SOUNDS:
		for word in group:
			check(not t.row_for(word).is_empty(),"unknown sound word "+word)
			check(t.row_for(word).grade==t.row_for(group[0]).grade,"mixed grades: "+word)
	for row in game.db:
		for sound in ["word","sentence"]:
			check(ResourceLoader.exists("res://voice/%s_%s.wav" % [row.word,sound]),"recording "+row.word)

	t.open()
	check(t.visible and t.kind=="" and t.choices.size()==6,"menu")
	await capture("menu")

	for grade in [6,7]:
		t.grade = grade
		for type in t.TYPES:
			check(t.pool(type).size()>=4,"small pool %s %d" % [type,grade])
			var gold = game.stat("gold")
			var xp = game.stat("xp")
			t.start(type)
			var word = t.challenge.row.word
			await capture(type+str(grade))
			miss()
			check(not t.solved and t.mistakes==1 and game.stat("gold")==gold,"miss pays nothing "+type)
			solve()
			check(t.solved,"retry solves "+type)
			check(game.stat("gold")==gold+1 and game.stat("xp")==xp+2,"retry reward "+type)
			solve()
			t.start(type,word)
			solve()
			check(game.stat("gold")==gold+1 and game.stat("xp")==xp+2,"no farming "+type)
			t.start(type)
			check(t.challenge.row.word!=word,"fresh challenge "+type)
			solve()
			check(game.stat("gold")==gold+4 and game.stat("xp")==xp+7,"full reward "+type)
			await capture(type+str(grade)+"_solved")

	# Mostrar la respuesta exige dos fallos y no paga.
	t.start("letters")
	var id = t.challenge.id
	var before = game.stat("gold")
	t.reveal()
	check(not t.revealed,"reveal too early")
	miss()
	miss()
	t.reveal()
	check(t.revealed and not t.is_rewarded(id) and game.stat("gold")==before,"reveal")

	# Persistencia por perfil.
	var saved = game.Progress.new(game.SAVE).get_stat("Trials test",t.KEY,{})
	check(saved.solved.size()==24,"saved ids")
	game.profile = "Another apprentice"
	check(not t.is_rewarded(saved.solved.keys()[0]),"profiles are separate")
	game.profile = "Trials test"

	t.show_menu()
	t.close()
	check(not t.visible,"closed")
	game.voice.stop()
	game.student.stop()
	await create_timer(.5).timeout
	print("PASS")
	quit()
