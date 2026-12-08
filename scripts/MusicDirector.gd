class_name MusicDirector
extends Node
## Picks the soundtrack from what's going on: chase music when something is hunting you, the camp
## guitar near Ray's fire, the night theme after dark, the day theme otherwise. Two players crossfade
## so changes never cut. Near a playing boombox or car radio it ducks out so Octave's beats come through.

const TRACKS := {
	"day": ["res://assets/music/perimeter_day.wav", -8.0],
	"night": ["res://assets/music/night.ogg", -9.0],
	"chase": ["res://assets/music/chase.ogg", -7.0],
	"camp": ["res://assets/music/camp.ogg", -10.0],
	"arcade": ["res://assets/music/arcade_a.ogg", -11.0],
	"dream": ["res://assets/music/dream.ogg", -8.0],
}
const OCTAVE := ["res://assets/music/octave_808_weather.ogg", "res://assets/music/octave_northside.ogg", "res://assets/music/octave_overdrive.ogg"]

var world: Node
var override := ""          # set by anything that wants a specific track (arcade, cutscenes)
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _cur := ""
var _t := 0.0
var _chase_hold := 0.0      # keep chase music a few seconds after losing them
var _cache := {}


static func stream(path: String) -> AudioStream:
	var s = load(path)
	if s is AudioStreamOggVorbis:
		s = s.duplicate(); s.loop = true
	elif s is AudioStreamWAV:
		s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0
		s.loop_end = s.data.size() / (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1) / (2 if s.stereo else 1)
	return s


## A looping Octave beat on a 3D speaker (car radio, boombox). Starts at a random point in the loop.
static func octave_speaker(parent: Node3D, pos: Vector3, vol := -6.0, which := -1) -> AudioStreamPlayer3D:
	var sp := AudioStreamPlayer3D.new()
	sp.stream = stream(OCTAVE[which if which >= 0 else randi() % OCTAVE.size()])
	sp.volume_db = vol; sp.unit_size = 3.0; sp.max_distance = 22.0; sp.bus = "Music"
	sp.add_to_group("music_speakers")
	parent.add_child(sp); sp.position = pos
	sp.play(randf() * 20.0)
	return sp


func _ready() -> void:
	_a = AudioStreamPlayer.new(); _b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.bus = "Music"; p.volume_db = -80.0
		add_child(p)
	_switch("day")


func _track_for() -> String:
	if override != "":
		return override
	var pl = world.get("player") if world else null
	if pl == null:
		return "day"
	var p: Vector3 = pl.global_position
	var hunted := false
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("dead") or z.global_position.distance_squared_to(p) > 900.0:
			continue
		if z.get("ai") == "chase" and z.get("player") == pl:
			hunted = true
			break
	if hunted:
		_chase_hold = 5.0
	if _chase_hold > 0.0:
		return "chase"
	for sp in get_tree().get_nodes_in_group("music_speakers"):
		if sp.playing and sp.global_position.distance_to(p) < 12.0:
			return ""          # let the radio / boombox have it
	if Vector2(p.x, p.z).length() < 14.0:
		return "camp"
	var dn = world.get("daynight")
	if dn and dn.is_night():
		return "night"
	return "day"


func _process(delta: float) -> void:
	_chase_hold -= delta
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var want := _track_for()
		if want != _cur:
			_switch(want)


func _switch(name: String) -> void:
	_cur = name
	# the old track fades out on _a, the new one fades in on _b, then they trade places
	var old := _a
	_a = _b; _b = old
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_b, "volume_db", -60.0, 1.2 if name != "chase" else 0.5)
	tw.chain().tween_callback(_b.stop)
	if name == "":
		return
	if not _cache.has(name):
		_cache[name] = stream(TRACKS[name][0])
	_a.stream = _cache[name]
	_a.volume_db = -40.0
	_a.play()
	create_tween().tween_property(_a, "volume_db", float(TRACKS[name][1]), 0.6 if name == "chase" else 2.5)
