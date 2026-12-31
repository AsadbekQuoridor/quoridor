extends "res://wall_ui.gd"

# Ovoz qoidalari: duck har yurishda, snore yumshoq boshlanib yurganda o'chadi,
# botga atalgan ovozlar chalinmaydi, vine boom = devor, fart = mumkin bo'lmagan devor
var snore_player: AudioStreamPlayer

func play(n: String, who := 0, loop := false) -> void:
	if bot and who == 2:
		return
	if n == "duck":
		return  # duck endi act() ichida, har yurishda bir marta
	if n == "snore":
		_snore()
		return
	super(n, who, loop)

func dexter(who: int) -> void:
	if bot and who == 2:
		return
	super(who)

func _snore() -> void:
	for ext in ["ogg", "mp3", "wav"]:
		var path: String = "res://sounds/snore." + ext
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer.new()
			p.stream = load(path)
			p.volume_db = -30.0
			add_child(p)
			p.finished.connect(p.queue_free)
			p.play()
			p.create_tween().tween_property(p, "volume_db", -4.0, 4.0)
			snore_player = p
			return

func _fart_if_bad() -> void:
	if aim.x >= 0 and (left[turn] == 0 or not can_wall(aim, aim_kind == 1)):
		super.play("fart")

func _unhandled_input(e: InputEvent) -> void:
	super(e)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _my_turn():
		_fart_if_bad()

func _rotate() -> void:
	super()
	_fart_if_bad()

func act(k: int, c: Vector2i) -> bool:
	var ok: bool = super(k, c)
	if ok:
		if is_instance_valid(snore_player):
			snore_player.queue_free()
		snore_player = null
		super.play("duck")
		if k != 0:
			super.play("vine_boom")
	return ok
