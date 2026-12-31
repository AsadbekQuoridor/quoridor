extends "res://net.gd"

# Raqibning username'ini almashish
var opp := "Raqib"

func _begin(num: int, rating: int) -> void:
	super(num, rating)
	await fb.db(HTTPClient.METHOD_PUT, "games/%s/n%d" % [game_id, num], Game.nick)
	for i in 10:
		var r: Array = await fb.db(HTTPClient.METHOD_GET, "games/%s/n%d" % [game_id, 3 - num])
		if r[0] == 200 and r[1] is String:
			opp = r[1]
			var game := get_tree().current_scene
			if game and game.has_method("remote_act"):
				game._refresh()
			return
		await get_tree().create_timer(1.0).timeout
