extends RefCounted

const SERIF = preload("res://art/fonts/LiberationSerif-Bold.ttf")
const BRASS = Color("c7944f")
const GOLD = Color("ffdb88")

static func lettering(node):
	node.add_theme_font_override("font",SERIF)
	node.add_theme_color_override("font_shadow_color",Color("130b08b0"))
	node.add_theme_constant_override("shadow_offset_y",2)
	node.add_theme_constant_override("shadow_offset_x",1)

const WOOD = preload("res://art/button_wood.png")
const TEAL = preload("res://art/button_teal.png")
const RUBY = preload("res://art/button_ruby.png")
const SAPPHIRE = preload("res://art/button_sapphire.png")
const AMETHYST = preload("res://art/button_amethyst.png")

# Madera para navegar; esmalte del color de la acción para lo demás.
static func finish(base,selected):
	var color = Color(base)
	if selected: return TEAL
	if base in ["225650","19464b","314247","235451","362738"]: return WOOD
	if color.h<.11 or color.h>.9: return RUBY
	if color.h<.55: return TEAL
	if color.h<.7: return SAPPHIRE
	return AMETHYST

static func plaque(node,base,selected=false):
	lettering(node)
	var texture = finish(base,selected)
	node.add_theme_stylebox_override("normal",paper(texture,46))
	node.add_theme_stylebox_override("hover",paper(texture,46,Color(1.2,1.15,1.05)))
	node.add_theme_stylebox_override("pressed",paper(texture,46,Color(.8,.76,.72)))
	node.add_theme_stylebox_override("disabled",paper(WOOD,46,Color(.62,.62,.66)))
	node.add_theme_stylebox_override("focus",glow())
	for state in ["normal","hover","pressed","disabled"]:
		var style = node.get_theme_stylebox(state)
		style.content_margin_left = 6
		style.content_margin_right = 6
	for colour in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		node.add_theme_color_override(colour,Color("fff0cb"))
	node.add_theme_color_override("font_disabled_color",Color("c0b49e"))

# Aparta el texto a la derecha de la filigrana o de un icono.
static func indent(node,left):
	for state in ["normal","hover","pressed","disabled"]:
		var style = node.get_theme_stylebox(state).duplicate()
		style.content_margin_left = left
		node.add_theme_stylebox_override(state,style)

static func glow():
	var style = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color("ffe27a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	return style

const SCROLL = preload("res://art/scroll.png")
const TAG = preload("res://art/tag.png")
const SEAL_RED = preload("res://art/seal_red.png")
const SEAL_GREEN = preload("res://art/seal_green.png")
const INK = Color("3b2112")
const SHEET = preload("res://art/sheet.png")

# Cartel: banda enrollada si es baja, hoja rasgada si es grande.
static func banner(panel,size):
	if size.y<=100 and size.x<=900 and size.x>100:
		panel.add_theme_stylebox_override("panel",paper(SCROLL,34))
		return
	var style = StyleBoxTexture.new()
	style.texture = SHEET
	style.set_texture_margin_all(24)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	panel.add_theme_stylebox_override("panel",style)

# Traduce los colores claros de la interfaz a tintas legibles sobre papel.
static func inked(color):
	if color.s>.2 and color.h>.25 and color.h<.52: return Color("1d5236")
	if color.s>.3 and color.h<.095: return Color("8a2a12")
	return INK

static func paper(texture,side,tint=Color.WHITE):
	var style = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = side
	style.texture_margin_right = side
	style.modulate_color = tint
	style.set_content_margin_all(0)
	style.content_margin_left = side
	style.content_margin_right = side
	return style

static func ink(node):
	node.add_theme_font_override("font",SERIF)
	for colour in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		node.add_theme_color_override(colour,INK)
	node.add_theme_color_override("font_disabled_color",Color("4d3b2b"))
	node.add_theme_color_override("font_shadow_color",Color("fff3cf90"))
	node.add_theme_constant_override("shadow_offset_x",0)
	node.add_theme_constant_override("shadow_offset_y",1)
	node.add_theme_constant_override("outline_size",0)

# Placa de lugar: pergamino enrollado con texto en tinta.
static func scroll(button):
	ink(button)
	button.add_theme_stylebox_override("normal",paper(SCROLL,34))
	button.add_theme_stylebox_override("hover",paper(SCROLL,34,Color(1.12,1.1,1.02)))
	button.add_theme_stylebox_override("pressed",paper(SCROLL,34,Color(.86,.8,.72)))
	button.add_theme_stylebox_override("disabled",paper(SCROLL,34,Color(.74,.72,.68)))
	button.add_theme_stylebox_override("focus",glow())

# Casilla de escritura: hueco claro con borde de tinta.
static func field(entry):
	entry.add_theme_font_override("font",SERIF)
	entry.add_theme_color_override("font_color",INK)
	entry.add_theme_color_override("caret_color",INK)
	entry.add_theme_color_override("font_placeholder_color",Color("6e5234"))
	var style = StyleBoxFlat.new()
	style.bg_color = Color("fff4d6")
	style.border_color = Color("c48a35")
	style.shadow_color = Color("3a200e90")
	style.shadow_size = 3
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	entry.add_theme_stylebox_override("normal",style)
	entry.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

# Rótulo pequeño sobre el terreno.
static func tag(label):
	ink(label)
	label.add_theme_stylebox_override("normal",paper(TAG,20))

static func seal(parent,texture,position):
	var mark = TextureRect.new()
	mark.texture = texture
	mark.position = position
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mark)
