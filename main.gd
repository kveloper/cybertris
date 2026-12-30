extends Node2D

const Game = preload("res://game.gd")
const Display = preload("res://display.gd")
const Sounds = preload("res://sounds.gd")
const TRACKS := ["Cosmic Journey", "Galactic Pulse", "Nebula Run", "Orbit Odyssey",
	"Stellar Confrontation", "Lunar Rampage"]
const HOLD := 6
const PAUSE := 7
const DEFAULT_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP, KEY_Z, KEY_SPACE, KEY_C, KEY_ESCAPE]
const CONTROLS := ["Move left", "Move right", "Soft drop", "Rotate CW", "Rotate CCW",
	"Hard drop", "Hold", "Pause"]
const OPTIONS := {
	"title": ["Start Game", "Settings", "Credits", "Exit", "Language"],
	"pause": ["Resume", "Settings", "Main Menu"],
	"over": ["Play Again", "Main Menu"],
	"settings": ["Controls", "Display", "Sound", "Back"],
	"controls": CONTROLS + ["Reset keys", "Back"],
	"display": ["Fullscreen", "Screen shake", "Ghost piece", "Back"],
	"sound": ["BGM", "BGM volume", "SFX volume", "First track", "Back"],
	"credits": ["Back"]
}
const SAVE_PATH := "user://cybertris.cfg"
var game := Game.new()
var view := Display.new()
var music := AudioStreamPlayer.new()
var sounds := Sounds.new()
var track := 0
var next_track := 1
var mode := "title"
var selection := 0
var in_run := false
var binding := false
var held := [false, false, false]
var high := 0
var previous_best := 0
var keys := DEFAULT_KEYS.duplicate()
var fullscreen := false
var shake := 100
var ghost := true
var muted := false
var volume := 65
var sfx_volume := 75
var first_track := 0
var language := "ko"
var save_path := SAVE_PATH
var touch_controls := false
var touch_actions := {}


func _ready() -> void:
	_load_prefs()
	get_window().min_size = Vector2i(640, 360)
	if OS.has_feature("web"):
		_sync_web_language()
		# Browsers require a user gesture for fullscreen. Stream long songs
		# instead of decoding each entire track to a Web Audio sample.
		fullscreen = false
		touch_controls = DisplayServer.is_touchscreen_available()
		music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		get_window().size_changed.connect(_sync_fullscreen)
	elif fullscreen:
		_set_screen()
	add_child(music)
	add_child(sounds)
	sounds.setup(game)
	music.finished.connect(_advance_music)
	_play(0)
	view.ui = self
	add_child(view)
	game.landed.connect(view.impact)
	game.cleared.connect(view.burst)
	game.topped_out.connect(_game_over)
	get_window().focus_exited.connect(_focus_lost)


func _load_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	high = maxi(0, cfg.get_value("game", "best", 0))
	language = "en" if cfg.get_value("game", "language", "ko") == "en" else "ko"
	var codes = cfg.get_value("game", "keys", keys)
	# Older saves ended with Pause. Keep custom bindings, even if C is taken.
	if codes is Array and codes.size() == DEFAULT_KEYS.size() - 1:
		for candidate in [KEY_C, KEY_H, KEY_SHIFT, KEY_V, KEY_X, KEY_B, KEY_N, KEY_M]:
			if not codes.has(candidate):
				codes.insert(HOLD, candidate)
				break
	if codes is Array and codes.size() == keys.size():
		keys = codes
	fullscreen = cfg.get_value("game", "fullscreen", false)
	shake = clampi(cfg.get_value("game", "shake", 100), 0, 100)
	ghost = cfg.get_value("game", "ghost", true)
	muted = cfg.get_value("game", "muted", false)
	volume = clampi(cfg.get_value("game", "volume", 65), 0, 100)
	sfx_volume = clampi(cfg.get_value("game", "sfx_volume", 75), 0, 100)
	first_track = clampi(cfg.get_value("game", "first_track", 0), 0, 5)


func _save() -> void:
	var cfg := ConfigFile.new()
	for field in ["keys", "fullscreen", "shake", "ghost", "muted", "volume", "sfx_volume", "first_track"]:
		cfg.set_value("game", field, get(field))
	cfg.set_value("game", "best", high)
	cfg.set_value("game", "language", language)
	if cfg.save(save_path) != OK:
		push_warning("Unable to save Cybertris preferences.")


func _sync_web_language() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.setCybertrisLanguage?.('%s')" % language)


func _set_screen() -> void:
	get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


func _sync_fullscreen() -> void:
	fullscreen = get_window().mode == Window.MODE_FULLSCREEN


func _play(id: int) -> void:
	track = id
	music.stream = load("res://assets/DavidKBD-Cosmic Journey - %02d - %s - full.ogg"
			% [id + 1, TRACKS[id]])
	_update_volume()
	music.play()
	if id > 0:
		next_track = id % 5 + 1


func _advance_music() -> void:
	_play(next_track if in_run else 0)


func _update_volume() -> void:
	var gain := volume * 0.01
	if in_run and mode != "play":
		gain *= 0.42
	music.volume_linear = 0.0 if muted else gain
	sounds.set_level(sfx_volume)


func _focus_lost() -> void:
	if mode == "play":
		_open("pause")


func _open(target: String, index := 0) -> void:
	held.fill(false)
	touch_actions.clear()
	mode = target
	selection = index
	binding = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_update_volume()


func _start() -> void:
	sounds.stop_all()
	in_run = true
	previous_best = high
	view.reset()
	game.start()
	_open("play")
	_play(first_track if first_track != 0 else next_track)


func _record() -> void:
	if game.score > high:
		high = game.score
		_save()


func _game_over() -> void:
	_record()
	view.end_run()
	_open("over")


func _home() -> void:
	sounds.stop_all()
	in_run = false
	view.reset()
	_open("title")
	_play(0)


func _back() -> void:
	match mode:
		"pause": _open("play")
		"over": _home()
		"settings": _open("pause" if in_run else "title", 1)
		"controls": _open("settings")
		"display": _open("settings", 1)
		"sound": _open("settings", 2)
		"credits": _open("title", 2)
		"title": selection = 3


func _adjust(step: int) -> void:
	match OPTIONS[mode][selection]:
		"Fullscreen":
			fullscreen = not fullscreen
			_set_screen()
		"Screen shake": shake = wrapi(shake + step * 25, 0, 125)
		"Ghost piece": ghost = not ghost
		"BGM": muted = not muted
		"BGM volume":
			volume = clampi(volume + step * 5, 0, 100)
			muted = false
		"SFX volume":
			sfx_volume = clampi(sfx_volume + step * 5, 0, 100)
		"First track":
			first_track = wrapi(first_track + step, 0, TRACKS.size())
			if in_run and first_track:
				_play(first_track)
		_: return
	_update_volume()
	if OPTIONS[mode][selection] == "SFX volume":
		sounds.play("rotate")
	_save()


func _activate(step := 1) -> void:
	match OPTIONS[mode][selection]:
		"Start Game", "Play Again": _start()
		"Resume": _open("play")
		"Main Menu": _home()
		"Exit": _exit_game()
		"Language":
			language = "en" if language == "ko" else "ko"
			_save()
			_sync_web_language()
		"Settings", "Credits", "Controls", "Display", "Sound":
			_open(OPTIONS[mode][selection].to_lower())
		"Back": _back()
		"Reset keys":
			keys = DEFAULT_KEYS.duplicate()
			_save()
		_:
			if mode == "controls":
				binding = true
			else:
				_adjust(step)


func key_name(index: int) -> String:
	var label := OS.get_keycode_string(keys[index])
	return label.replace("Escape", "Esc")


func value_at(index: int) -> String:
	if mode == "controls" and index < keys.size():
		return "Press a key" if binding and selection == index else key_name(index)
	match OPTIONS[mode][index]:
		"Fullscreen": return "On" if fullscreen else "Off"
		"Screen shake": return "%d%%" % shake
		"Ghost piece": return "On" if ghost else "Off"
		"BGM": return "Off" if muted else "On"
		"BGM volume": return "%d%%" % volume
		"SFX volume": return "%d%%" % sfx_volume
		"First track": return "Auto" if not first_track else TRACKS[first_track]
	return ""


func _bind(code: int) -> void:
	binding = false
	if code == KEY_ESCAPE:
		return
	var other := keys.find(code)
	if other >= 0:
		# Escape is always available for pausing and cancelling a rebind.
		if keys[selection] == KEY_ESCAPE:
			return
		keys[other] = keys[selection]
	keys[selection] = code
	_save()


func _exit_game() -> void:
	set_process_input(false)
	music.stop()
	sounds.stop_all()
	if OS.has_feature("web"):
		# Give the browser audio thread time to release its stream before shutdown.
		await get_tree().create_timer(0.65).timeout
	get_tree().quit()


func _action(index: int, pressed: bool) -> void:
	if index in [0, 1, 2]:
		held[index] = pressed
	if not pressed:
		return
	match index:
		0, 1: game.slide(index * 2 - 1)
		3: game.turn(1)
		4: game.turn(-1)
		5: game.hard_drop()
		HOLD: game.hold()
		PAUSE: _open("pause")
	_record()


func _input(event: InputEvent) -> void:
	if mode == "over" and view.over_time < 0.65:
		return
	if event is InputEventScreenTouch and mode == "play" and touch_controls:
		if not event.pressed:
			if touch_actions.has(event.index):
				_action(touch_actions[event.index], false)
				touch_actions.erase(event.index)
		else:
			for i in Display.PADS.size():
				if Display.PADS[i].has_point(event.position):
					touch_actions[event.index] = i
					_action(i, true)
					break
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if binding:
			return
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if mode == "play":
			var on_pause := Display.PAUSE_RECT.has_point(event.position)
			var on_hold := Display.HOLD_RECT.has_point(event.position) and game.can_hold()
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if on_pause or on_hold else Input.CURSOR_ARROW)
			if click and on_pause:
				_open("pause")
			elif click and on_hold:
				game.hold()
			return
		for i in OPTIONS[mode].size():
			if view.button_rect(i).has_point(event.position):
				selection = i
				Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
				if click:
					_activate(-1 if event.position.x < 640 else 1)
				return
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	if not event is InputEventKey or event.echo:
		return
	var code: int = event.keycode
	if not code:
		return
	if mode == "play":
		_action(PAUSE if code == KEY_ESCAPE else keys.find(code), event.pressed)
		return
	if not event.pressed:
		return
	if binding:
		_bind(code)
		return
	if mode == "pause" and code == keys[PAUSE] and code not in [KEY_UP, KEY_DOWN, KEY_ENTER, KEY_SPACE]:
		_open("play")
		return
	match code:
		KEY_ESCAPE: _back()
		KEY_DOWN, KEY_UP:
			selection = wrapi(selection + (1 if code == KEY_DOWN else -1), 0, OPTIONS[mode].size())
		KEY_LEFT, KEY_RIGHT:
			if mode in ["sound", "display"]:
				_adjust(1 if code == KEY_RIGHT else -1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _activate()


func _physics_process(_delta: float) -> void:
	if mode == "play":
		game.tick(int(held[1]) - int(held[0]), held[2])
		_record()
