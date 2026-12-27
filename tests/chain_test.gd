extends SceneTree

const Chain = preload("res://chain.gd")

var failures = 0

func check(condition, label):
	if not condition:
		failures += 1
		printerr("FAIL: " + label)

func _initialize():
	var chain = Chain.new()

	# Todos los combos aplican su bonus.
	for first in Chain.COMBOS:
		for second in Chain.COMBOS[first]:
			chain.reset()
			chain.resolve(first, true)
			var expected = Chain.COMBOS[first][second][1]
			check(chain.preview(second) == expected, "preview %s+%s" % [first, second])
			check(chain.resolve(second, true) == expected, "resolve %s+%s" % [first, second])

	# Todos los elementos aparecen en alguna pareja.
	var used = []
	for first in Chain.COMBOS:
		used.append(first)
		used.append_array(Chain.COMBOS[first].keys())
	for element in ["fire", "ice", "earth", "water", "light", "lightning", "nature"]:
		check(element in used, "element " + element)

	# El cuarto ataque recibe el crítico y la cuenta vuelve a empezar en él.
	chain.reset()
	for i in 3:
		check(chain.resolve("attack", true) == 0, "no early critical")
	check(chain.event == "Critical ready!", "ready event")
	check(chain.preview("attack") == 10, "critical preview")
	check(chain.streak == 3, "preview does not mutate")
	check(chain.hint("attack") == "Critical +10", "critical hint")
	check(chain.resolve("attack", true) == 10, "critical applied")
	check(chain.streak == 1, "count restarts")
	for i in 2:
		check(chain.resolve("attack", true) == 0, "charging again")
	check(chain.resolve("attack", true) == 10, "second critical")

	# Combo y crítico se suman.
	chain.reset()
	for action in ["attack", "attack", "water"]:
		chain.resolve(action, true)
	check(chain.preview("lightning") == 22, "combo plus critical preview")
	check(chain.resolve("lightning", true) == 22, "combo plus critical")

	# Curar no recibe ni consume el crítico, y corta el combo.
	chain.reset()
	for action in ["attack", "attack", "water"]:
		chain.resolve(action, true)
	check(chain.preview("heal") == 0 and chain.hint("heal") == "", "heal preview")
	check(chain.resolve("heal", true) == 0, "heal bonus")
	check(chain.streak == 3, "heal keeps charge")
	check(chain.preview("lightning") == 10, "heal breaks combo")

	# Un fallo, incluso al curar, rompe todo.
	for action in ["fire", "heal"]:
		chain.reset()
		for step in ["attack", "attack", "water"]:
			chain.resolve(step, true)
		check(chain.resolve(action, false) == 0, "miss bonus")
		check(chain.streak == 0 and chain.previous == "", "miss state")
		check(chain.preview("lightning") == 0, "miss clears bonus")
		check(chain.event == "Chain broken!", "miss event")

	chain.reset()
	check(chain.streak == 0 and chain.previous == "" and chain.event == "", "reset")

	if failures == 0:
		print("PASS")
	quit(1 if failures else 0)
