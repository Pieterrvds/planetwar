extends SceneTree
## Checks that a finished match can be played again.
## Run: godot --headless --path . -s tests/restart_test.gd


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	var first := current_scene
	first.start()
	first.enemy.hp = 1.0
	first.enemy.take_hit(Vector3.UP)
	var ended: bool = first.state == 2
	first.restart()
	await process_frame
	await process_frame
	var fresh: bool = current_scene != null and current_scene.state == 1 \
		and current_scene.enemy.hp == Balance.PLANET_HP
	print("ALL OK" if ended and fresh else "FAILED")
	quit(0 if ended and fresh else 1)
