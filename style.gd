extends RefCounted

const BG := Color("141a2e")
const ACCENT := Color("ff8a3d")

static func box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(22)
	s.set_content_margin_all(16)
	return s

static func apply(root: Window) -> void:
	RenderingServer.set_default_clear_color(BG)
	var t := Theme.new()
	t.default_font_size = 28
	t.set_stylebox("normal", "Button", box(Color("2b3556")))
	t.set_stylebox("hover", "Button", box(Color("2b3556")))
	t.set_stylebox("pressed", "Button", box(ACCENT))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", box(Color("0c1120")))
	root.theme = t
