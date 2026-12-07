class_name TypeText
extends Node
## Types a Label's text out letter by letter, with muffled gibberish "babble" under it (like hearing
## someone through a wall). Each speaker has their own pitch, so you can tell who's talking.

const CPS := 38.0      # letters per second
const PITCH := {"Elijah": 0.95, "Jordan": 0.82, "Mina": 1.45, "Anna": 1.32, "Ray": 0.68, "Bella": 1.0, "TV": 1.0,
	"Mom": 1.3, "PA": 0.8, "Rosa": 1.28, "Dev": 0.92, "Mr.": 0.72, "Tyler": 1.02, "Ava": 1.75, "Ben": 1.9,
	"Kid": 1.1, "Girl": 1.4, "Teacher": 1.05}
var label: Label
var _t := 0.0
var _n := 0
var _pitch := 1.0
var _blip: AudioStreamPlayer
var _dog := false


func _init(l: Label) -> void:
	label = l


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_blip = AudioStreamPlayer.new()
	var rs := AudioStreamRandomizer.new()
	for i in 12:
		rs.add_stream(i, load("res://assets/sfx/babble%d.wav" % i))
	rs.random_pitch = 1.04
	_blip.stream = rs
	_blip.volume_db = -13.0
	add_child(_blip)


## Show text, typed out. speaker picks the blip pitch ("" = guess from "Name: ..." at the start).
func show(text: String, speaker := "") -> void:
	if speaker == "":
		speaker = text.get_slice(":", 0).get_slice(" ", 0) if text.contains(":") else ""
	_pitch = float(PITCH.get(speaker, 1.0))
	_dog = speaker == "Bella"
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
		if n % 4 == 0 and ch.is_valid_identifier() and not _dog and not _blip.playing:
			_blip.pitch_scale = _pitch
			_blip.play()
		if not typing():
			label.visible_characters = -1
