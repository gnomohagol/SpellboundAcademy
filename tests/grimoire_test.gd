extends SceneTree
var game
func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func capture(title):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+title+".png")

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(2)
	game.profile = "Grimoire test"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.reset_round()
	var g = load("res://grimoire.gd").new()
	game.add_child(g)
	g.setup(game)
	assert(not g.visible)
	var rows = game.db.filter(func(row): return row.grade==6)

	# Errores, repaso y maestría.
	var row = rows[0]
	g.record(row,false)
	assert(g.entry(row.word).review and g.review_count()==1)
	g.record(row,true)
	assert(g.entry(row.word).review)
	g.record(row,true)
	assert(not g.entry(row.word).review and g.mastered_count()==0)
	g.record(row,true)
	assert(g.entry(row.word).mastered and g.mastered_count()==1)

	# Mazo: 4 calentamientos intactos, sin duplicados y errores adelantados.
	g.record(rows[1],false)
	var deck = rows.slice(1,13)
	deck.append(rows[5])
	var warmup = deck.slice(deck.size()-4)
	g.prioritise(deck)
	assert(deck.size()==12)
	assert(deck.slice(deck.size()-4)==warmup)
	assert(deck[deck.size()-5]==rows[1])
	var unique = {}
	for item in deck: unique[item.word] = true
	assert(unique.size()==deck.size())

	# Recompensa única por cada 25 palabras dominadas.
	game.put("gold",0)
	for i in range(2,26):
		for attempt in 3: g.record(rows[i],true)
	assert(g.mastered_count()==25 and game.stat("gold")==50)
	g.record(rows[2],false)
	for attempt in 3: g.record(rows[2],true)
	assert(g.mastered_count()==25 and game.stat("gold")==50)

	# Persistencia por perfil.
	var saved = game.Progress.new(game.SAVE).get_stat("Grimoire test","grimoire_v1",{})
	assert(saved.rewards==1 and saved.words[row.word.to_lower()].mastered)
	game.profile = "Another apprentice"
	assert(g.mastered_count()==0 and g.entry(row.word).is_empty())
	game.profile = "Grimoire test"

	# Interfaz y repaso interactivo.
	g.open()
	assert(g.visible)
	g.select(row)
	await capture("grimoire")
	g.start_review()
	assert(g.reviewing and g.target==rows[1])
	await capture("review")
	g.editor.text = "zzz"
	g.check()
	assert(g.checked and g.entry(rows[1].word).wrong==2)
	await capture("mistake")
	g.advance()
	assert(not g.reviewing)
	g.start_review()
	g.editor.text = g.target.word.to_upper()
	g.check()
	assert(g.entry(rows[1].word).streak==1)
	g.close()
	assert(not g.visible)
	game.voice.stop()
	game.student.stop()
	await create_timer(.5).timeout
	print("PASS")
	quit()
