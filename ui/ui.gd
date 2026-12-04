class_name UI
extends RefCounted
## Small layout helpers. Visual styling comes from res://ui/theme.tres through
## theme type variations, so screens only describe layout.

const PAPER := Color("fff0d1")
const INK := Color("292839")
const GOLD := Color("eac783")
const MUTED := Color("bac9c7")
const NIGHT := Color("162530")
const LCD_INK := Color("223a32")

## Touch devices and very small windows get larger text and taller buttons.
static var compact := false


static func place(control: Control, rect: Rect2, parent: Node) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size


static func panel(rect: Rect2, parent: Node, variation := "") -> Panel:
	var control := Panel.new()
	control.theme_type_variation = variation
	place(control, rect, parent)
	return control


static func label(text: String, rect: Rect2, parent: Node, variation := "", font_size := 0) -> Label:
	var control := Label.new()
	control.text = text
	control.theme_type_variation = variation
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font_size > 0:
		control.add_theme_font_size_override("font_size", font_size)
	place(control, rect, parent)
	return control


static func wrapped(text: String, rect: Rect2, parent: Node, variation := "", font_size := 0) -> Label:
	var control := Label.new()
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.text = text
	control.theme_type_variation = variation
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font_size > 0:
		control.add_theme_font_size_override("font_size", font_size)
	place(control, rect, parent)
	return control


static func button(text: String, rect: Rect2, parent: Node, callback: Callable, variation := "") -> Button:
	var control := Button.new()
	control.text = text
	control.theme_type_variation = variation
	if compact and variation != "LcdButton":
		control.add_theme_font_size_override("font_size", 25)
		rect.size.y = maxf(rect.size.y, 70)
	control.pressed.connect(callback)
	place(control, rect, parent)
	Juice.attach_button(control)
	return control


static func image(texture: Texture2D, rect: Rect2, parent: Node) -> TextureRect:
	var control := TextureRect.new()
	control.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	control.texture = texture
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(control, rect, parent)
	return control


static func rule(rect: Rect2, parent: Node, color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(line, rect, parent)
	return line
