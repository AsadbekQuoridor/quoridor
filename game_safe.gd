extends "res://game_world.gd"

# Devor qurilmasi yoqiq paytda rulga tegib ketish odamni yurgizmaydi
func _unhandled_input(e: InputEvent) -> void:
	if use3d and device and (get_global_mouse_position() - WHEEL).length() < R + 25.0:
		return
	super(e)
