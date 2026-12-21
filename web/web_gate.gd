extends Control
# Pantalla de entrada de la exportación Web: el navegador solo activa el audio
# tras un clic o una tecla, así que el juego empieza después de ese gesto.

const GAME = "res://academy.tscn"

func _ready():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = Color("14121c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var label = Label.new()
	label.text = "Spellbound Academy\n\nClick or press a key to begin"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_color", Color("f3d98b"))
	add_child(label)
	if not OS.has_feature("web"):
		call_deferred("_start")

func _input(event):
	if (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
		_start()

func _start():
	set_process_input(false)
	get_tree().change_scene_to_file(GAME)
