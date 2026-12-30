class_name SiteSounds
extends Node
## Plays the site's sounds. The files are made by tools/make_sounds.py.

const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"place": preload("res://sounds/place.wav"),
	&"pull": preload("res://sounds/pull.wav"),
	&"roof": preload("res://sounds/roof.wav"),
	&"creak": preload("res://sounds/creak.wav"),
	&"glass": preload("res://sounds/glass.wav"),
	&"rewind": preload("res://sounds/rewind.wav"),
	&"hammer": preload("res://sounds/hammer.wav"),
	&"hit": preload("res://sounds/hit.wav"),
	&"bend": preload("res://sounds/bend.wav"),
	&"split": preload("res://sounds/split.wav"),
	&"gun": preload("res://sounds/gun.wav"),
	&"wind": preload("res://sounds/wind.wav"),
	&"right": preload("res://sounds/right.wav"),
	&"wrong": preload("res://sounds/wrong.wav"),
	&"goal": preload("res://sounds/goal.wav"),
	&"passed": preload("res://sounds/passed.wav"),
}
const PLAYERS := 6

var muted := false
## The last sound asked for, so tests can tell without listening.
var last_played: StringName

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for index in PLAYERS:
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)


func play(sound: StringName, pitch := 1.0) -> void:
	last_played = sound
	if muted:
		return
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = SOUNDS[sound]
	player.pitch_scale = pitch
	player.play()
