class_name Sfx
extends RefCounted
## One-shot positional sounds. Names map onto the original LOST SIGNAL effects.

const MAP := {
	"whoosh": "punch_whoosh", "hit": "punch_hit", "hit_heavy": "punch_heavy", "dash": "dash",
	"slam": "explosion", "land": "land", "block": "kick", "parry": "break_crystal", "hurt": "hurt",
	"eat": "pickup", "pickup": "pickup", "die": "mite_die", "roar": "tree_fall", "spit": "mite_leap",
	"bark": "bark", "clear": "build_ok", "chitter": "mite_chitter", "wall": "break_hard",
}
static var _cache := {}


static func play(n: String, pos: Vector3, vol := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var file: String = MAP.get(n, n)
	if not _cache.has(file):
		_cache[file] = load("res://assets/sfx/%s.wav" % file)
	var s: AudioStream = _cache[file]
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = vol
	p.unit_size = 12.0
	p.pitch_scale = randf_range(0.93, 1.07)
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)
