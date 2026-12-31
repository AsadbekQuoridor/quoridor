extends RefCounted

const BG := Color("101628")
const ACCENT := Color("ff8a3d")
const H := 900.0  # o'yin chizilgan balandlik

static func box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(24)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 5)
	return s

static func edged(color: Color, edge: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = box(color)
	s.set_border_width_all(2)
	s.border_color = edge
	return s

# Butun ekranni to'ldirish va o'yinni o'rtaga joylash
static func fit(root: Window) -> void:
	var height: float = root.get_visible_rect().size.y
	root.canvas_transform = Transform2D(0.0, Vector2(0, maxf(0.0, (height - H) / 2.0)))

static func apply(root: Window) -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if not root.has_meta("fit"):
		root.set_meta("fit", true)
		root.size_changed.connect(func(): fit(root))
	fit(root)
	RenderingServer.set_default_clear_color(BG)
	var t := Theme.new()
	t.default_font_size = 30
	t.set_stylebox("normal", "Button", edged(Color("273256"), Color("44548a")))
	t.set_stylebox("hover", "Button", edged(Color("273256"), Color("44548a")))
	t.set_stylebox("pressed", "Button", edged(ACCENT, Color("ffd0a8")))
	t.set_stylebox("disabled", "Button", box(Color("1b2238")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", edged(Color("0a0f1d"), Color("2c375c")))
	t.set_stylebox("focus", "LineEdit", edged(Color("0a0f1d"), ACCENT))
	root.theme = t
