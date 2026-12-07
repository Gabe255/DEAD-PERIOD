class_name TypeText
extends Node
## Types a Label's text out letter by letter (like Nintendo dialogue boxes), blipping as it goes.
## Each speaker gets their own blip pitch, so you can "hear" who's talking without voice acting.

const CPS := 38.0      # letters per second
const PITCH := {"Elijah": 1.0, "Jordan": 0.88, "Mina": 1.35, "Anna": 1.2, "Ray": 0.72, "Bella": 1.8, "TV": 0.9, "Mom": 1.15, "PA": 0.8}
var label: Label
var _t := 0.0
var _n := 0
var _pitch := 1.0
var _blip: AudioStreamPlayer


func _init(l: Label) -> void:
	label = l


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_blip = AudioStreamPlayer.new()
	_blip.stream = load("res://assets/sfx/blip.wav")
	_blip.volume_db = -5.0
	add_child(_blip)


## Show text, typed out. speaker picks the blip pitch ("" = guess from "Name: ..." at the start).
func show(text: String, speaker := "") -> void:
	if speaker == "":
		speaker = text.get_slice(":", 0).get_slice(" ", 0) if text.contains(":") else ""
	_pitch = float(PITCH.get(speaker, 1.0))
	label.text = text
	label.visible_characters = 0
	_t = 0.0
	_n = 0


func typing() -> bool:
	return label.visible_characters >= 0 and label.visible_characters < label.get_total_character_count()


## Skip to the whole line.
func finish() -> void:
	label.visible_characters = -1


func _process(delta: float) -> void:
	if label == null or not typing():
		return
	_t += delta
	var n := int(_t * CPS)
	if n != _n:
		_n = n
		label.visible_characters = n
		var ch := label.text.substr(clampi(n - 1, 0, label.text.length() - 1), 1)
		if n % 2 == 0 and ch != " " and ch != "\n":
			_blip.pitch_scale = _pitch * randf_range(0.92, 1.1)
			_blip.play()
		if not typing():
			label.visible_characters = -1
