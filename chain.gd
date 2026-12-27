extends RefCounted

# Combos y críticos, sin dependencias de la escena.
# COMBOS[acción anterior][acción actual] = [nombre, bonus]. El orden importa.
const COMBOS = {
	"water": {"lightning": ["Storm Surge", 12]},
	"ice": {"earth": ["Glacier Crush", 10]},
	"nature": {"fire": ["Wildfire", 8]},
	"light": {"water": ["Rainbow Tide", 8]},
	"earth": {"nature": ["Wild Growth", 8]},
}
const CRITICAL_STREAK = 3
const CRITICAL_BONUS = 10

var streak = 0
var previous = ""
var event = ""

func reset():
	streak = 0
	previous = ""
	event = ""

# Bonus total si el próximo golpe acierta. No muta el estado.
func preview(action) -> int:
	if action == "heal":
		return 0
	var total = 0
	var combo = _combo(action)
	if not combo.is_empty():
		total += combo[1]
	if streak >= CRITICAL_STREAK:
		total += CRITICAL_BONUS
	return total

# Texto para el menú de turno; vacío si no hay bonus.
func hint(action) -> String:
	if action == "heal":
		return ""
	var parts = []
	var combo = _combo(action)
	if not combo.is_empty():
		parts.append("%s +%d" % [combo[0], combo[1]])
	if streak >= CRITICAL_STREAK:
		parts.append("Critical +%d" % CRITICAL_BONUS)
	return " · ".join(parts)

func resolve(action, correct) -> int:
	if not correct:
		event = "Chain broken!" if streak > 0 or previous != "" else ""
		streak = 0
		previous = ""
		return 0
	# Curar corta el combo, pero conserva la racha y el crítico pendiente.
	if action == "heal":
		event = ""
		previous = ""
		return 0
	var bonus = preview(action)
	var text = hint(action)
	# El golpe que consume el crítico es el primero de la nueva cuenta.
	streak = 1 if streak >= CRITICAL_STREAK else streak + 1
	previous = action
	if text != "":
		event = text + "!"
	elif streak == CRITICAL_STREAK:
		event = "Critical ready!"
	else:
		event = ""
	return bonus

func _combo(action) -> Array:
	return COMBOS.get(previous, {}).get(action, [])
