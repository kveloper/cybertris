extends Node

const Game = preload("res://game.gd")
const CLIPS := {
	"move": preload("res://assets/sfx/move.wav"),
	"rotate": preload("res://assets/sfx/rotate.wav"),
	"drop": preload("res://assets/sfx/drop.wav"),
	"clear": preload("res://assets/sfx/clear.wav"),
	"over": preload("res://assets/sfx/over.wav")
}

var players: Dictionary[String, AudioStreamPlayer] = {}
var volume := 75


func setup(game: Game) -> void:
	# Separate voices let a hard drop and its line clear ring out together.
	for cue in CLIPS:
		var player := AudioStreamPlayer.new()
		player.name = cue
		player.stream = CLIPS[cue]
		add_child(player)
		players[cue] = player
	game.moved.connect(play.bind("move"))
	game.rotated.connect(play.bind("rotate"))
	game.held.connect(play.bind("rotate"))
	game.landed.connect(_landed)
	game.cleared.connect(_cleared)
	game.topped_out.connect(play.bind("over"))


func set_level(percent: int) -> void:
	volume = percent
	for player in players.values():
		player.volume_linear = percent * 0.01
		if percent == 0:
			player.stop()


func play(cue: String) -> void:
	if volume > 0:
		players[cue].play()


func _landed(_cells: Array[Vector2i], distance: int) -> void:
	if distance >= 0:
		play("drop")


func _cleared(rows: Array[int], _points: int) -> void:
	players["clear"].pitch_scale = 0.94 + (rows.size() - 1) * 0.10
	play("clear")


func stop_all() -> void:
	for player in players.values():
		player.stop()
