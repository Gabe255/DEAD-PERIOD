class_name Sfx
extends RefCounted
## One-shot positional sounds. Names map onto the original game effects.

const MAP := {
	"dash": "dash", "slam": "explosion", "land": "land", "block": "kick", "parry": "break_crystal",
	"hurt": "hurt", "die": "mite_die", "roar": "tree_fall", "spit": "mite_leap",
	"bark": "bark", "clear": "build_ok", "chitter": "mite_chitter", "wall": "break_hard",
}
## Real recorded sounds (Kenney, CC0). A name picks one of its files at random.
const K := {
	"whoosh": ["woosh1", "woosh2", "woosh3"],
	"hit": ["impactPunch_medium_000", "impactPunch_medium_001", "impactPunch_medium_002"],
	"punch": ["impactPunch_heavy_000", "impactPunch_heavy_001", "impactPunch_heavy_002"],
	"hit_heavy": ["impactPunch_heavy_000", "impactPunch_heavy_001", "impactPunch_heavy_002"],
	"punch_heavy": ["impactWood_heavy_000", "impactWood_heavy_002"],
	"bat": ["impactWood_heavy_000", "impactWood_heavy_002"],
	"crowbar": ["impactMetal_heavy_000", "impactMetal_heavy_001"],
	"machete": ["knifeSlice", "knifeSlice2"],
	"splat": ["impactSoft_heavy_000", "impactSoft_heavy_001", "impactSoft_heavy_002"],
	"door_kick": ["impactWood_heavy_001", "impactPlank_medium_000"],
	"door_open": ["doorOpen_1"], "creak": ["creak1"],
	"reload": ["metalLatch"], "dryfire": ["metalClick"],
	"pickup": ["handleSmallLeather", "cloth1", "pickup1"], "eat": ["chop"],
	"step_grass": ["footstep_grass_000", "footstep_grass_001", "footstep_grass_002", "footstep_grass_003", "footstep_grass_004"],
	"step_wood": ["footstep_wood_000", "footstep_wood_001", "footstep_wood_002", "footstep_wood_003"],
	"step_road": ["footstep_concrete_000", "footstep_concrete_001", "footstep_concrete_002", "footstep_concrete_003"],
	"ui_click": ["click_001"], "ui_select": ["select_001"], "ui_ok": ["confirmation_001"], "drop": ["drop_002"],
}
static var _cache := {}


static func play(n: String, pos: Vector3, vol := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var s := stream(n)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = vol
	p.unit_size = 12.0
	p.pitch_scale = randf_range(0.93, 1.07)
	p.max_db = 6.0
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


static func stream(n: String) -> AudioStream:
	var path: String
	if K.has(n):
		var opts: Array = K[n]
		path = "res://assets/sfx/k/%s.ogg" % opts[randi() % opts.size()]
	else:
		path = "res://assets/sfx/%s.wav" % MAP.get(n, n)
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## A looping copy of a .wav (car alarm, rain, radio static).
static func looped(n: String) -> AudioStream:
	var key := "loop:" + n
	if not _cache.has(key):
		var s = stream(n)
		if s is AudioStreamWAV:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = s.data.size() / (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1) / (2 if s.stereo else 1)
		_cache[key] = s
	return _cache[key]


## Non-positional (menus, the player's own footsteps).
static func ui(n: String, vol := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var s := stream(n)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol
	p.pitch_scale = randf_range(0.95, 1.05)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.current_scene.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
