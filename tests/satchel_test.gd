extends SceneTree
# Run: SPELL_TEST=1 XDG_DATA_HOME=$(mktemp -d /tmp/satchel.XXXXXX) ./jugar.sh --headless --script tests/satchel_test.gd

var game
var bag
var failures = 0

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func check(condition,what):
	if condition: return
	failures += 1
	printerr("FAIL: "+what)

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
	game.profile = "Satchel"
	game.put("alias","Willow")
	game.put("xp",45)
	game.refresh()
	bag = load("res://satchel.gd").new()
	game.add_child(bag)
	bag.setup(game)

	# Empty and older saves.
	for i in 5: check(bag.count(i)==0 and not bag.consume(i),"empty potion %d" % i)
	check(bag.count(-1)==0 and bag.count(5)==0 and not bag.consume(5),"potion bounds")
	bag.open()
	check(bag.visible and bag.tab==0,"opens on the backpack")
	await capture("backpack")
	bag.open(1)
	check(not bag.brew(0) and bag.quiz.is_empty(),"brewing needs ingredients")

	# One ingredient per victory.
	check(bag.grant(-1)=="","negative zone")
	var names = []
	for zone in 5: names.append(bag.grant(zone))
	check(names==["Leaf","Crystal","Mushroom","Feather","Flower"],"ingredient names")
	check(bag.grant(9)=="Flower" and bag.ingredient_count(4)==2,"later regions repeat")

	# A wrong answer costs nothing; a right one spends the recipe.
	check(bag.brew(0),"health recipe ready")
	var first = bag.quiz.question
	var wrong = bag.quiz.options.filter(func(o): return o!=bag.quiz.answer)[0]
	check(not bag.answer(wrong),"wrong answer refused")
	check(bag.count(0)==0 and bag.ingredient_count(0)==1,"ingredients kept")
	check(bag.quiz.question!=first,"new challenge after a mistake")
	await capture("laboratory")
	check(bag.answer(bag.quiz.answer),"right answer brews")
	check(bag.count(0)==1 and bag.ingredient_count(0)==0 and bag.ingredient_count(4)==1,"recipe spent")
	check(not bag.answer("colour"),"no double brew")
	check(game.Progress.new(game.SAVE).get_stat("Satchel",bag.KEY,{}).potions[0]==1,"potion persisted")
	check(bag.consume(0) and bag.count(0)==0 and not bag.consume(0),"consume once")

	# Treasures are shared with the vault.
	bag.open(2)
	bag.toggle(0)
	check(game.spoils.bonus().atk==0,"locked treasure")
	var routes = {}
	for i in 10: routes[str(i)] = {"hits":2}
	game.put("adventure_v1",routes)
	bag.render()
	bag.toggle(0)
	check(game.spoils.bonus().atk==2,"equipped through the satchel")
	check("▲1" in bag.compare(3),"comparison against worn ring")
	bag.toggle(3)
	bag.toggle(7)
	check(game.spoils.bonus()=={"atk":5,"def":2,"mana":0},"one item per slot")
	check(game.spoils.equipped_bonus(game.Progress.new(game.SAVE),"Satchel")==game.spoils.bonus(),"equipment persisted")
	bag.toggle(3)
	check(game.spoils.bonus().atk==2,"remove")
	await capture("treasures")

	# A save which failed to load must not change.
	bag.grant(0)
	game.progress.load_error = ERR_CANT_CREATE
	check(bag.grant(0)=="" and bag.ingredient_count(0)==1,"grant rolls back")
	game.progress.load_error = OK
	var save_path = game.progress.path
	game.progress.path = save_path+"/invalid.cfg"
	check(bag.grant(0)=="" and bag.ingredient_count(0)==1,"write failure rolls back")
	game.progress.path = save_path

	bag.open_vault()
	check(not bag.visible and game.spoils.visible,"vault access")
	game.spoils.close()
	bag.open(1)
	bag.close()
	check(not bag.visible and bag.quiz.is_empty(),"closes")

	game.voice.stop()
	await create_timer(.4).timeout
	if failures==0: print("PASS")
	quit(0 if failures==0 else 1)
