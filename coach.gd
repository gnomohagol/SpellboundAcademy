extends Node
# Frases en inglés británico. Cada grupo se agota antes de volver a barajarlo.
const PRAISE = [
	"Brilliant work, %s!", "Well done, %s!", "Spot on, %s!",
	"Beautiful spelling, %s!", "You've mastered that spell, %s!",
	"Excellent, %s! Keep it up!", "That's right, %s!", "You nailed it, %s!"
]
const SUPPORT = [
	"Keep going, %s!", "Take your time, %s.", "Don't give up, %s!",
	"Every wizard practises, %s.", "You'll get there, %s!",
	"One letter at a time, %s.", "Keep trying, %s!", "I believe in you, %s!"
]
var bags := {true: [], false: []}
var last := {true: "", false: ""}
var remaining := {}
var worker := Thread.new()
var pending := ""
var ready_to_speak := false
var job := ""
var cache := {}

func draw(success: bool) -> String:
	var bag: Array = bags[success]
	if bag.is_empty():
		bag.assign(PRAISE if success else SUPPORT)
		bag.shuffle()
		if bag.back() == last[success]:
			bag.push_front(bag.pop_back())
	last[success] = bag.pop_back()
	return last[success]

func cancel():
	ready_to_speak = false
	pending = ""

func plan(success: bool):
	cancel()
	var game = get_parent()
	var nickname = game.stat("alias","")
	if nickname.is_empty(): return
	var key = game.profile
	remaining[key] = remaining.get(key,2)-1
	if remaining[key] > 0: return
	remaining[key] = randi_range(3,5)
	pending = draw(success) % nickname

func _process(_dt):
	if worker.is_started():
		if worker.is_alive(): return
		var bytes = worker.wait_to_finish()
		if bytes.size()>44:
			if cache.size()>=48: cache.erase(cache.keys()[0])
			cache[job] = AudioStreamWAV.load_from_buffer(bytes)
		elif pending == job:
			cancel()
	if pending.is_empty(): return
	var game = get_parent()
	if not game.answered or game.menu.visible or game.shop.visible:
		cancel()
		return
	if not cache.has(pending) and not game.menu.can_synthesise():
		cancel()
		return
	if not cache.has(pending):
		job = pending
		var python = OS.get_environment("HOME")+"/.local/opt/spellbound/voice/v/bin/python"
		var script = ProjectSettings.globalize_path("res://tools/welcome.py")
		if worker.start(game.menu.synthesise.bind(python,script,job,true)) != OK: cancel()
		return
	if not ready_to_speak or game.voice.playing or game.student.playing or not game.spelling.is_empty(): return
	var clip = cache[pending]
	cancel()
	if clip: game.menu.say(clip)

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()
