extends SceneTree

const Game := preload("res://game.gd")
var checks := 0
var failures := 0
var app := preload("res://main.tscn").instantiate()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run.call_deferred()


func finish_delay(g: Game) -> void:
	for i in g.delay:
		g.tick(0,false)


func setup_well(g: Game, count: int) -> void:
	g.start()
	g.piece = Game.I
	g.turn(1)
	for y in range(20-count,20):
		g.board[y].fill(Game.O)
		g.board[y][5] = Game.EMPTY


func test_wall_turns() -> void:
	var g := Game.new()
	g.start()
	for id in 7:
		for angle in 4:
			for side in [-1, 1]:
				for step in [-1, 1]:
					g.piece = id
					g.rotation = angle
					g.pivot = Vector2i(5,8)
					for i in Game.WIDTH:
						g.slide(side)
					var old := g.pivot
					var next := posmod(angle + step, 4)
					var expected := old
					while not g.fits(expected, next) and absi(expected.x-old.x) < 2:
						expected.x -= side
					g.turn(step)
					check(g.rotation == next and g.pivot == expected and g.fits(g.pivot,next),
						"Wall rotation %d/%d/%d/%d" % [id, angle, side, step])
	g.piece = Game.I
	g.pivot = Vector2i(0, 8)
	g.rotation = 1
	g.board[8][3] = Game.O
	g.turn(-1)
	check(g.pivot == Vector2i(0,8) and g.rotation == 1, "Stack blocks wall kick")


func test_hold() -> void:
	var g := Game.new()
	g.start()
	check(g.can_hold() and g.reserve == Game.EMPTY, "Empty hold at start")
	g.piece = Game.I
	g.preview = Game.O
	g.turn(1)
	g.slide(-1)
	for i in 8:
		g.tick(0,true)
	g.hold()
	check(g.piece == Game.O and g.reserve == Game.I, "First hold consumes NEXT")
	check(g.rotation == 0 and g.pivot == Vector2i(5,0) and g.soft_rows == 0, "Reset spawn state")
	check(g.score == 0 and g.board[4].count(Game.EMPTY) == 10, "No points or locked cells")
	var next := g.preview
	g.hold()
	check(g.piece == Game.O and g.preview == next and not g.can_hold(), "Ignore repeated holds")
	g.hard_drop()
	g.hold()
	check(g.reserve == Game.I and g.delay > 0, "Ignore hold during entry delay")
	finish_delay(g)
	check(g.can_hold() and g.piece == next, "Hold unlocks on next piece")
	g.piece = Game.Z
	g.preview = Game.S
	var seed_state := g.rng.state
	g.hold()
	check(g.piece == Game.I and g.reserve == Game.Z, "Swap with reserved piece")
	check(g.preview == Game.S and g.rng.state == seed_state, "Swap preserves queue")
	g.start()
	check(g.reserve == Game.EMPTY and g.can_hold(), "Restart clears hold")
	g.pivot.y = 8
	g.reserve = Game.I
	g.board[0][3] = Game.O
	g.hold()
	check(g.over and not g.can_hold(), "Blocked swap tops out")
	setup_well(g,4)
	g.hard_drop()
	g.hold()
	check(g.reserve == Game.EMPTY, "Ignore hold during line clear")
	finish_delay(g)
	check(g.can_hold(), "Hold after clear")


func test_lock_delay() -> void:
	var g := Game.new()
	var durations := {0:30, 9:30, 19:30, 20:27, 21:24, 22:21, 23:18, 24:15,
		25:12, 26:12, 27:11, 28:11, 29:10, 30:9, 60:9}
	for lv in durations:
		for soft in [false,true]:
			g.start()
			g.piece = Game.O
			g.level = lv
			g.pivot.y = 17
			while g.pivot.y == 17:
				g.tick(0,soft)
			for i in durations[lv] - 1:
				g.tick(0,soft)
			check(g.delay == 0 and g.board[19][5] == Game.EMPTY, "Still adjustable at level %d" % lv)
			g.tick(0,soft)
			check(g.delay > 0 and g.board[19][5] == Game.O, "Lock time at level %d" % lv)

	g.start()
	g.piece = Game.I
	g.pivot.y = 19
	for i in 29:
		g.tick(0,false)
	g.slide(-1)
	check(g.pivot.x == 4 and g.lock_ticks == 0 and g.adjustments == 1, "Last moment slide")
	for i in 29:
		g.tick(0,false)
	g.turn(1)
	check(g.pivot == Vector2i(4,18) and g.rotation == 1 and g.lock_ticks == 0, "Floor rotation resets timer")
	g.turn(-1)
	g.tick(0,true)
	g.tick(0,true)
	check(g.pivot.y == 19 and g.adjustments == 3, "Returning to the same height keeps the adjustment count")
	for i in 11:
		g.slide(1 if i%2==0 else -1)
	check(g.delay == 0 and g.adjustments == 14, "Fourteen moves still playable")
	g.slide(-1)
	check(g.delay > 0 and g.board[19][4] == Game.I, "Fifteenth move locks on the floor")
	finish_delay(g)
	check(g.adjustments == 0 and g.lock_ticks == 0, "Fresh timer on next spawn")

	g.start()
	g.piece = Game.I
	g.pivot = Vector2i(2,19)
	g.board[17][2] = Game.Z
	for i in 29:
		g.tick(0,false)
	g.turn(1)
	g.slide(-1)
	check(g.rotation == 0 and g.lock_ticks == 29 and g.adjustments == 0, "Blocked inputs do not extend time")
	g.tick(0,false)
	check(g.delay > 0, "Blocked piece locks on schedule")

	g.start()
	g.piece = Game.O
	g.board[17][4] = Game.Z
	g.pivot.y = 15
	for i in 29:
		g.tick(0,false)
	g.slide(1)
	for i in 6:
		g.tick(0,true)
	check(g.pivot.y == 18 and g.adjustments == 0 and g.delay == 0, "Slide off ledge gets new delay below")
	g.tick(0,false)
	g.hold()
	check(g.lock_ticks == 0 and g.contact_y == -1, "Hold clears contact")
	g.piece = Game.O
	g.pivot = Vector2i(7,18)
	g.tick(0,false)
	g.hard_drop()
	check(g.delay > 0 and g.board[19][7] == Game.O, "Grounded hard drop locks immediately")


func test_game() -> void:
	test_lock_delay()
	test_hold()
	test_wall_turns()
	var g := Game.new()
	g.start()
	for id in 7:
		g.piece = id
		for angle in 4:
			var shape := Game.cells(id,Vector2i(5,10),angle)
			var distinct := {}
			for p in shape:
				distinct[p] = true
			check(distinct.size()==4, "Four distinct cells")
			g.rotation = angle
			var d := g.distance_to_floor()
			check(g.fits(g.pivot+Vector2i(0,d),angle) and not g.fits(g.pivot+Vector2i(0,d+1),angle), "Landing position")
	g.start()
	for i in 47:
		g.tick(0,false)
	check(g.pivot.y == 0, "Level zero gravity delay")
	g.tick(0,false)
	check(g.pivot.y == 1, "Level zero gravity step")
	g.piece = Game.I
	g.turn(1)
	for i in 8:
		g.slide(-1)
	g.turn(1)
	check(g.pivot.x == 2 and g.rotation == 2, "I piece kicks two cells inward")
	g.start()
	g.piece = Game.O
	g.hard_drop()
	check(g.score == 36 and g.delay > 0 and g.board[19][5] == Game.O, "Hard drop and score")
	g.hard_drop()
	check(g.score == 36, "Ignore input between pieces")
	finish_delay(g)
	g.piece = Game.O
	for i in 32:
		g.tick(0,true)
	check(g.score == 36 and g.delay == 0, "Soft drop waits for lock")
	for i in 30:
		g.tick(0,false)
	check(g.score == 52, "Releasing down on contact preserves soft drop points")
	for n in range(1,5):
		setup_well(g,n)
		g.board[15][0] = Game.Z
		g.hard_drop()
		check(g.lines == n and g.clearing.size() == n and g.score == 36+Game.REWARD[n], "Reward for %d" % n)
		finish_delay(g)
		check(g.board[15+n][0] == Game.Z and g.board.size() == 20, "Collapse %d" % n)
	setup_well(g,2)
	g.lines = 9
	g.hard_drop()
	check(g.level == 1 and g.lines == 11 and g.score == 236,"Level transition")
	g.start()
	g.preview = Game.O
	g.hard_drop()
	g.board[0][4] = Game.Z
	finish_delay(g)
	check(g.over, "Blocked spawn")


func key(code: int, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	app._input(event)


func touch(action: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = app.Display.PADS[action].get_center()
	event.index = action
	event.pressed = pressed
	app._input(event)


func run() -> void:
	test_game()
	app.save_path = "res://.godot/test-%d.cfg" % Time.get_ticks_usec()
	var legacy := ConfigFile.new()
	legacy.set_value("game","keys",[KEY_C,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_Z,KEY_SPACE,KEY_P])
	legacy.save(app.save_path)
	root.add_child(app)
	check(app.keys[0] == KEY_C and app.keys[app.PAUSE] == KEY_P and app.keys[app.HOLD] == KEY_H, "Preserve legacy bindings")
	check(app.language == "ko" and app.view.localize("START GAME") == "게임 시작", "Korean for legacy saves")
	key(KEY_UP)
	key(KEY_ENTER)
	check(app.language == "en" and app.mode == "title" and app.view.localize("SCORE") == "SCORE", "Switch to English")
	app.language = "ko"
	app._load_prefs()
	check(app.language == "en" and app.keys[0] == KEY_C, "Restore language and migrated bindings")
	var language_click := InputEventMouseButton.new()
	language_click.position = app.view.button_rect(app.OPTIONS.title.find("Language")).get_center()
	language_click.button_index = MOUSE_BUTTON_LEFT
	language_click.pressed = true
	app._input(language_click)
	app._load_prefs()
	check(app.language == "ko" and app.view.localize("SCORE") == "점수", "Switch back with pointer")
	key(KEY_DOWN)
	app.keys = app.DEFAULT_KEYS.duplicate()
	app.set_physics_process(false)
	check(app.track == 0 and app.music.stream.get_length()>1, "Title music")
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_ENTER)
	key(KEY_ENTER)
	key(KEY_A)
	check(app.keys[0] == KEY_A, "Rebind")
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_DOWN)
	key(KEY_LEFT)
	check(app.shake == 75, "Shake control")
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(app.volume == 70, "Volume")
	key(KEY_DOWN)
	key(KEY_LEFT)
	var voices = app.sounds.players
	check(app.sfx_volume == 70 and voices.rotate.playing, "Audible SFX preview")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	check(app.sfx_volume == 80 and is_equal_approx(app.music.volume_linear,0.70), "Independent BGM gain")
	for player in voices.values():
		check(is_equal_approx(player.volume_linear,0.80) and player.stream.get_length() > 0.05, "Effect gain and sample")
	key(KEY_UP)
	key(KEY_UP)
	key(KEY_RIGHT)
	check(app.muted and is_zero_approx(app.music.volume_linear) and is_equal_approx(voices.move.volume_linear,0.8), "Mute BGM only")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	key(KEY_DOWN)
	for i in 16:
		key(KEY_LEFT)
	check(app.sfx_volume == 0 and not voices.rotate.playing and is_equal_approx(app.music.volume_linear,0.70), "Mute SFX only")
	app.sounds.play("drop")
	check(not voices.drop.playing, "Zero gain blocks new sounds")
	for i in 16:
		key(KEY_RIGHT)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_UP)
	key(KEY_ENTER)
	check(app.mode == "play" and app.track == 1, "Start")
	var original: int = app.game.piece
	key(KEY_C)
	check(app.game.reserve == original and app.game.hold_used, "C triggers hold")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(not app.game.can_hold(), "Pause preserves lockout")
	app.game.start()
	for id in [2,3,4,5,1]:
		app._advance_music()
		check(app.track == id and app.music.stream.get_length() > 1,"Playlist")
	key(KEY_A)
	check(app.game.pivot.x == 4,"Movement")
	check(voices.move.playing, "Move sound")
	voices.move.stop()
	for i in 16:
		app.game.tick(-1,false)
	check(voices.move.playing, "Held movement sound")
	key(KEY_A,false)
	app.game.piece = Game.I
	key(KEY_UP)
	check(voices.rotate.playing, "Rotation sound")
	for i in 4:
		app.game.slide(-1)
	app.sounds.stop_all()
	app.game.slide(-1)
	app.game.board[0][3] = Game.O
	key(KEY_Z)
	app.game.tick(0,false)
	check(not voices.move.playing and not voices.rotate.playing, "Blocked actions and key release are silent")
	app.game.board[0][3] = Game.EMPTY
	key(KEY_Z)
	check(voices.rotate.playing and not voices.move.playing, "Wall kick plays only rotation sound")
	app.game.start()
	app.game.piece = Game.O
	app.game.pivot.y = 18
	app.game.tick(0,true)
	app.game.tick(0,true)
	key(KEY_ESCAPE)
	for i in 40:
		app._physics_process(1.0/60)
	check(app.mode == "pause" and app.game.lock_ticks == 2,"Pause freezes lock timer")
	key(KEY_ESCAPE)
	check(app.mode == "play","Resume")
	for i in 28:
		app._physics_process(1.0/60)
	check(app.game.delay > 0 and not voices.drop.playing, "Normal landing is silent")
	for n in range(1,5):
		setup_well(app.game,n)
		app.sounds.stop_all()
		key(KEY_SPACE)
		check(voices.drop.playing and voices.clear.playing, "Concurrent hard drop and clear")
		check(is_equal_approx(voices.clear.pitch_scale,0.94 + (n-1)*0.1), "Line count feedback")
		check(app.view.rows.size() == n and app.view.shake_power > 0, "Clear feedback")
		finish_delay(app.game)
	check(app.high == 1236,"High score")
	app.high = 0
	app.sfx_volume = 0
	app.volume = 0
	app.keys = app.DEFAULT_KEYS.duplicate()
	app._load_prefs()
	check(app.sfx_volume == 80 and app.volume == 70, "Save both audio levels")
	check(app.high == 1236 and app.keys[0] == KEY_A and app.shake == 75 and app.volume == 70, "Save and load")
	for i in 20:
		key(KEY_SPACE)
		finish_delay(app.game)
		if app.mode == "over":
			break
	check(app.mode == "over" and app.view.over_time == 0, "Game over")
	check(voices.over.playing, "Game over sound")
	app.view.over_time = 1
	key(KEY_ENTER)
	check(not voices.over.playing, "Retry stops game over sound")
	check(app.mode == "play" and app.game.score == 0 and app.high >= 1236, "Retry")
	app.touch_controls = true
	touch(app.HOLD,true)
	touch(app.HOLD,false)
	check(app.game.reserve != Game.EMPTY and not app.game.can_hold(), "Touch hold")
	app.game.start()
	app.game.piece = Game.I
	touch(3,true)
	touch(3,false)
	touch(0,true)
	for tick in 39:
		app._physics_process(1.0/60)
	touch(0,false)
	check(app.game.pivot.x == 0 and not app.held[0], "Touch hold and release at wall")
	touch(4,true)
	touch(4,false)
	check(app.game.rotation == 0 and app.game.pivot.x == 2, "Touch wall kick")
	touch(5,true)
	touch(5,false)
	check(app.game.delay > 0 and app.game.board[19][0] == Game.I, "Touch drop")
	finish_delay(app.game)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = app.Display.HOLD_RECT.get_center()
	click.pressed = true
	app._input(click)
	check(app.game.hold_used, "Click HOLD panel")
	app._open("controls",app.HOLD)
	key(KEY_ENTER)
	key(KEY_Q)
	app._load_prefs()
	check(app.keys[app.HOLD] == KEY_Q, "Rebind and save hold")
	app._open("play")
	app.touch_controls = false
	app._focus_lost()
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(app.mode == "title" and app.track == 0, "Return to menu")
	DirAccess.remove_absolute(app.save_path)
	app.music.stop()
	await create_timer(1.1).timeout
	print("Cybertris checks: ", checks, ", failed: ", failures)
	quit(1 if failures else 0)
