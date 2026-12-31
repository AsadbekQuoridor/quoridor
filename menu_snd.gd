extends "res://menu_ui.gd"

# Menyu tugmalari bosilganda duck toy
func _ready() -> void:
	super()
	for b in find_children("*", "Button", true, false):
		b.pressed.connect(_click)

func _click() -> void:
	var path := "res://sounds/duck_toy.mp3"
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	get_tree().root.add_child(p)  # sahna almashsa ham kesilmaydi
	p.finished.connect(p.queue_free)
	p.play()
