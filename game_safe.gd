extends "res://game_world.gd"

var load_code := -1  # GDExtension yuklash natijasi

func _ready() -> void:
	if not ClassDB.class_exists("QBot"):
		load_code = GDExtensionManager.load_extension("res://qbot.gdextension")
	super()
	timer.add_theme_font_size_override("font_size", 28)
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _status() -> String:
	var s: String = super()
	if ai == null:
		s += " [kod %d]" % load_code
	return s

# Devor qurilmasi yoqiq paytda rulga tegib ketish odamni yurgizmaydi
func _unhandled_input(e: InputEvent) -> void:
	if use3d and device and (get_global_mouse_position() - WHEEL).length() < R + 25.0:
		return
	super(e)
