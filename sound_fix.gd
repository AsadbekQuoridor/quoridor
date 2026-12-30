extends "res://main.gd"

# G'alabada faqat takrorlanuvchi (run vine) ovoz to'xtaydi, qolganlari oxirigacha eshitiladi
func stop_all() -> void:
	if not over:
		super()
		return
	for c in get_children():
		if c is AudioStreamPlayer and c.finished.is_connected(c.play):
			c.queue_free()
	run_on = false
