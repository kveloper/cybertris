extends SceneTree

var app := preload("res://main.tscn").instantiate()


func _initialize() -> void:
	run.call_deferred()


func snap(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.save_png("res://.godot/" + id + ".png")


func run() -> void:
	app.save_path = "res://.godot/preview.cfg"
	root.add_child(app)
	app.set_physics_process(false)
	app.music.stream_paused = true
	await snap("title")
	for mode in ["settings","controls","display","sound","credits"]:
		app._open(mode)
		await snap(mode)
	app._start()
	app.music.stream_paused = true
	app._open("play")
	var g = app.game
	g.piece = 4
	g.preview = 2
	g.reserve = g.I
	g.pivot.y = 7
	g.score = 5652
	g.level = 3
	g.lines = 36
	app.high = 24480
	for x in 10:
		for y in [4,3,3,2,1,2,2,3,0,5][x]:
			g.board[19-y][x] = (x/2 + y/2)%7
	await snap("game")
	for n in range(1,5):
		app.view.reset()
		g.start()
		g.piece = g.I
		g.turn(1)
		g.score = 5652
		g.lines = 36
		g.level = 3
		for i in n:
			for x in 10:
				if x != 5:
					g.board[19-i][x] = (x / 2 + i) % 7
		g.hard_drop()
		app.view.set_process(false)
		app.view._process(0.18)
		await snap("clear%d" % n)
	app.view.reset()
	app.previous_best = app.high
	app._open("over")
	app.view.queue_redraw()
	await snap("over")
	app.music.stop()
	await create_timer(1.1).timeout
	quit()
