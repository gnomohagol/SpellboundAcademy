extends RefCounted
# Motor de combate sin interfaz. No guarda partidas: quien llama usa persist().

const MAX_HP = 60
const MAX_SLIME_HP = 45
const BADGE = "Insignia del bosque"
const ACTIONS = ["attack", "fire", "heal"]

var hp = 60
var slime_hp = 45
var mana = 2
var claimed = false

func status():
	if hp <= 0: return "lost"
	if slime_hp <= 0: return "won"
	return "playing"

# Devuelve true si la acción se aplicó; false si es inválida o el combate acabó.
func resolve(action: String, correct: bool) -> bool:
	if status() != "playing" or not action in ACTIONS: return false
	if action != "attack" and mana < 1: return false
	if correct:
		match action:
			"attack":
				slime_hp -= 15
			"fire":
				mana -= 1
				slime_hp -= 25
			"heal":
				mana -= 1
				hp += 20
	# El slime contraataca: 12 si fallas; 5 si aciertas, salvo al curar o si muere.
	if not correct:
		hp -= 12
	elif action != "heal" and slime_hp > 0:
		hp -= 5
	hp = clampi(hp, 0, MAX_HP)
	slime_hp = clampi(slime_hp, 0, MAX_SLIME_HP)
	mana = maxi(mana, 0)
	return true

# Recompensa única por victoria. No guarda: el llamador debe invocar persist().
func claim(progress, profile) -> bool:
	if status() != "won" or claimed: return false
	claimed = true
	progress.reward(profile, 20, 30)
	if not progress.owns(profile, BADGE):
		var bag = progress.items(profile).duplicate()
		bag.append(BADGE)
		progress.set_stat(profile, "items", bag)
	return true
