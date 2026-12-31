extends "res://main.gd"

const SNORE_AFTER := 12.0  # soniya

func _process(delta: float) -> void:
	if over:
		return
	idle += delta
	if idle >= SNORE_AFTER and not snored:
		snored = true
		play("snore")

# G'alabada faqat takrorlanuvchi (run vine) ovoz to'xtaydi, qolganlari oxirigacha eshitiladi
func stop_all() -> void:
	if not over:
		super()
		return
	for c in get_children():
		if c is AudioStreamPlayer and c.finished.is_connected(c.play):
			c.queue_free()
	run_on = false
