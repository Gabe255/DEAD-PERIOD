extends Node3D
class_name CampWalls
## Two boards at camp:
##  - the memory wall: family photos you bring back from people's old houses on Maple Street
##  - the theory wall: everyone pinning up clues (notes you've read) trying to work out what happened

const OWNERS := ["Jordan", "Anna", "Mina"]
const PHOTO_LINES := {
	"Jordan": ["Jordan: ...That's us at the lake. Ben fell in. Ava pushed him. Mama laughed so hard she cried.",
		"Jordan: Thanks, bro. For real. Don't tell nobody I got in my feelings."],
	"Anna": ["Anna: That's my mom in her scrubs. First day at the hospital. She was so nervous.",
		"Anna: ...She's still out there. Nurses don't stop. I know she's helping somebody."],
	"Mina": ["Mina: Oh my god. My dad and me under the old truck. I'm like nine. Covered in grease.",
		"Mina: He taught me every engine I know. ...Okay. I'm fine. I'm FINE. Thank you."],
}
## What the camp thinks is going on, by how many clues are on the wall.
const THEORY := [
	[0, ["Ray: Pin up anything you find out there. Notes, radio chatter, whatever.",
		"Ray: Somebody knows how this started. People write things down when they're scared."]],
	[3, ["Anna: The notes all say the same thing. Everybody got sick after the power flickered that night.",
		"Jordan: So it's the power company. I KNEW it. My granny been said that light bill was evil."]],
	[6, ["Mina: Look at the dates. It didn't start in town. It came up the highway. Something drove it here.",
		"Ray: The evac convoy went the other way. Toward wherever it started. ...Why would they do that?"]],
	[9, ["Anna: There's a gap. Six hours where nobody wrote anything, nobody called. Like everybody just... stopped.",
		"Ray: Radio folks have a name for that. A dead period. When the channel goes quiet.",
		"Elijah: Mom said dispatch went quiet too. Right before. She'd know."]],
	[12, ["Ray: That's every note in the neighborhood. Whatever it is, the answer isn't here.",
		"Mina: Then we fix up a car and go where the convoy went.",
		"Jordan: Road trip. Into the scariest place on earth. Love that for us. Not."]],
]

var _memory: Node3D
var _theory: Node3D
var _shown_photos := -1
var _shown_clues := -1
var _t := 0.0


func build(world: Node, at_mem: Vector3, at_th: Vector3) -> void:
	_memory = _board(world, at_mem, Color("6a4a30"), "MEMORY WALL")
	_theory = _board(world, at_th, Color("5a4a3a"), "WHAT HAPPENED?")
	var u := Usable.new()
	u.text = "E  Look at the memory wall"
	u.position = Vector3(0, 1.2, 0.4)
	u.on_use = _memory_talk
	_memory.add_child(u)
	var v := Usable.new()
	v.text = "E  Read the theory wall"
	v.position = Vector3(0, 1.2, 0.4)
	v.on_use = _theory_talk
	_theory.add_child(v)
	_refresh()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_refresh()


func _board(world: Node, at: Vector3, frame: Color, title: String) -> Node3D:
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = at
	root.look_at(Vector3(0, at.y, 0), Vector3.UP)   # face the campfire
	root.rotate_y(PI)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(2.4, 1.6, 0.12)
	cs.shape = sh; cs.position = Vector3(0, 1.3, 0)
	body.add_child(cs)
	_box(root, Vector3(2.4, 1.6, 0.08), Vector3(0, 1.3, 0), Color("b89a70"))   # corkboard
	for x in [-1.25, 1.25]:
		_box(root, Vector3(0.1, 2.2, 0.1), Vector3(x, 1.1, -0.02), frame)
	_box(root, Vector3(2.6, 0.1, 0.12), Vector3(0, 2.15, 0), frame)
	var l := Label3D.new()
	l.text = title
	l.font_size = 40; l.outline_size = 8; l.pixel_size = 0.006
	l.position = Vector3(0, 2.35, 0.05)
	root.add_child(l)
	var pins := Node3D.new()
	pins.name = "Pins"
	pins.position = Vector3(0, 0, 0.05)
	root.add_child(pins)
	return root


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _refresh() -> void:
	var np := Game.photos.size()
	if np != _shown_photos:
		_shown_photos = np
		var pins: Node3D = _memory.get_node("Pins")
		for c in pins.get_children():
			c.queue_free()
		var i := 0
		for o in OWNERS:
			var x := -0.75 + i * 0.75
			if Game.photos.has(o):
				_box(pins, Vector3(0.5, 0.38, 0.02), Vector3(x, 1.4, 0), Color("f4f0e8"))   # white border
				_box(pins, Vector3(0.42, 0.3, 0.025), Vector3(x, 1.4, 0), [Color("6a8ab0"), Color("8aa070"), Color("c08a5a")][i])
				for k in 3:   # little people in the picture
					_box(pins, Vector3(0.06, 0.12 - k * 0.02, 0.03), Vector3(x - 0.1 + k * 0.1, 1.33, 0), Color("3a2a2a"))
			else:
				_box(pins, Vector3(0.5, 0.38, 0.015), Vector3(x, 1.4, 0), Color("8a7a5a"))   # empty spot, waiting
			var l := Label3D.new()
			l.text = o if Game.photos.has(o) else "%s  ?" % o
			l.font_size = 24; l.outline_size = 6; l.pixel_size = 0.004
			l.position = Vector3(x, 1.08, 0.02)
			pins.add_child(l)
			i += 1
		var cand := Label3D.new()
		cand.text = "Bring back family photos from Maple St"
		cand.font_size = 20; cand.pixel_size = 0.004; cand.outline_size = 5
		cand.position = Vector3(0, 0.66, 0.02)
		pins.add_child(cand)
	var nc := Game.notes_found.size()
	if nc != _shown_clues:
		_shown_clues = nc
		var pins: Node3D = _theory.get_node("Pins")
		for c in pins.get_children():
			c.queue_free()
		var spots: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in 14:
			spots.append(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.7, 1.95), 0))
		_box(pins, Vector3(0.36, 0.26, 0.02), Vector3(0, 1.35, 0), Color("e8e0c8"))   # the town map in the middle
		_box(pins, Vector3(0.05, 0.05, 0.03), Vector3(0.05, 1.37, 0), Color("c02020"))
		for k in mini(nc, 14):
			var sp: Vector3 = spots[k]
			_box(pins, Vector3(0.2, 0.15, 0.02), sp, Color("f4f0dc"))
			_box(pins, Vector3(0.035, 0.035, 0.035), sp + Vector3(0, 0.06, 0.01), Color("d02020"))
			var to := Vector3(0, 1.35, 0) - sp   # red string to the map
			var s := _box(pins, Vector3(to.length(), 0.012, 0.012), sp + to * 0.5 + Vector3(0, 0, 0.02), Color("c01818"))
			s.rotation.z = atan2(to.y, to.x)
		var l := Label3D.new()
		l.text = "Clues: %d" % nc
		l.font_size = 24; l.pixel_size = 0.004; l.outline_size = 6
		l.position = Vector3(0, 0.6, 0.02)
		pins.add_child(l)


func _memory_talk() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var lines: Array = []
	for o in OWNERS:
		if Game.photos.has(o) and not Game.photos_seen.has(o):
			Game.photos_seen[o] = true
			lines.append_array(PHOTO_LINES[o])
	if lines.is_empty():
		if Game.photos.size() == OWNERS.size():
			lines = ["Ray: Every one of 'em. You did good, kid. People need something to hold on to."]
		else:
			lines = ["Ray: Folks left their whole lives back on Maple Street. A picture goes a long way.",
				"Ray: Check the bookshelves in the houses. People keep the family pictures there."]
	hud.dialogue(lines, func(): pass)


func _theory_talk() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var nc := Game.notes_found.size()
	var lines: Array = []
	for t in THEORY:
		if nc >= t[0]:
			lines = t[1]
	hud.dialogue(lines + ["(%d clues on the wall - read notes in houses and cars to add more)" % nc], func(): pass)
