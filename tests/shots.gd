extends SceneTree
## Capturas de pantalla en varias alturas (requiere ventana, no --headless).
## godot --path . --script res://tests/shots.gd -- <carpeta_salida>

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var lv = main.lv
	# título
	for i in 40: await process_frame
	root.get_texture().get_image().save_png(out + "/0_title.png")
	main.state = main.State.PLAY
	main.hud.mode = main.hud.Mode.PLAY
	var spots: Array = [lv.start]
	spots.append_array(lv.checkpoints)
	spots.append(lv.goal + Vector2i(-3, 0))
	for i in spots.size():
		main.respawn_cell = spots[i]
		main._respawn()
		main.cam_y = main._cam_target()
		if i > 0 and i <= lv.checkpoints.size():
			main.fx.lantern_lit(i - 1)
		for f in 50: await process_frame
		root.get_texture().get_image().save_png(out + "/%d_spot.png" % (i + 1))
	quit()
