extends Node

const THEMES := [
	preload("res://audio/score/quay.ogg"),
	preload("res://audio/score/watch.ogg"),
]
const DEFAULT_SCORE := 0.72
const CROSSFADE_SECONDS := 1.2

var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			_stop_players()

var score_gain := DEFAULT_SCORE
var scene_theme := -1
var behind_page := false
var music_parts: Array[AudioStreamPlayer] = []
var envelopes := [0.0, 0.0]
var page_gain := 1.0

func _ready() -> void:
	for theme in THEMES:
		var part := AudioStreamPlayer.new()
		part.stream = theme
		part.volume_db = -80.0
		add_child(part)
		music_parts.append(part)

func set_score_gain(value: float) -> void:
	score_gain = clampf(value, 0.0, 1.0)
	if score_gain == 0.0:
		_stop_players()

func set_scene_theme(on_watch: bool) -> void:
	scene_theme = 1 if on_watch else 0

func stop_score() -> void:
	scene_theme = -1
	_stop_players()

func _stop_players() -> void:
	for part in music_parts:
		part.stop()
	envelopes.fill(0.0)

func suspend_dialogue(open_page: bool, _pause_recording: bool) -> void:
	behind_page = open_page

func _process(delta: float) -> void:
	if not enabled or scene_theme < 0 or score_gain <= 0.0:
		return
	var target := 0.67 if behind_page else 1.0
	page_gain = move_toward(page_gain, target, delta * (5.2 if target < page_gain else 0.95))
	for i in music_parts.size():
		var part := music_parts[i]
		var active := i == scene_theme
		envelopes[i] = move_toward(envelopes[i], 1.0 if active else 0.0, delta / CROSSFADE_SECONDS)
		var gain := score_gain * page_gain * sin(float(envelopes[i]) * PI * 0.5)
		part.volume_db = linear_to_db(maxf(gain, 0.0001))
		if active and not part.playing:
			part.play()
		elif not active and envelopes[i] == 0.0 and part.playing:
			part.stop()

# Story, battle, and animation scripts still issue these cues as their scenes advance.
# The two score players above are the game's only audio outputs.
func play(_cue: String) -> void:
	pass

func play_turn(_style: String) -> void:
	pass

func play_gate_recording(_route: String, _at_gate: bool = false) -> void:
	pass

func play_homeward_step(_route: String, _strength: float, _side: int = 0) -> void:
	pass

func quiet_field() -> void:
	pass

func say(_speaker: String, _words: String) -> void:
	pass

func stop_voice() -> void:
	pass

func voice_busy() -> bool:
	return false

func preview_sample(_dialogue: AudioStream = null) -> void:
	pass

func set_mix(score: float, _speech: float = 0.0, _effects: float = 0.0) -> void:
	set_score_gain(score)
