class_name Grab
extends Node3D
## One thing sitting somewhere you can reach in and take with your hand: a can on a car seat,
## ammo in a glovebox, a water bottle in a fridge. Hidden from the prompt until its container is open.

const LOOK := {   # kind -> [size, color, shape]
	"ammo": [Vector3(0.16, 0.08, 0.1), Color("e8c060"), "box"], "shells": [Vector3(0.14, 0.08, 0.1), Color("c83a2a"), "box"],
	"rifle": [Vector3(0.18, 0.08, 0.1), Color("6a8a3a"), "box"], "fruit": [Vector3(0.07, 0.11, 0.07), Color("c83a2a"), "can"],
	"water": [Vector3(0.06, 0.24, 0.06), Color("6ab0e8"), "can"], "bandage": [Vector3(0.07, 0.07, 0.07), Color("f4f0e8"), "can"],
	"scrap": [Vector3(0.16, 0.06, 0.12), Color("9aa0aa"), "box"], "fiber": [Vector3(0.22, 0.04, 0.16), Color("8a6ab0"), "box"],
	"part": [Vector3(0.14, 0.1, 0.1), Color("2a8a4a"), "box"], "berries": [Vector3(0.1, 0.05, 0.1), Color("5a2a8a"), "box"],
	"note": [Vector3(0.2, 0.01, 0.26), Color("f4f0dc"), "box"], "battery": [Vector3(0.05, 0.1, 0.05), Color("2a2a2e"), "can"],
	"firecracker": [Vector3(0.04, 0.14, 0.04), Color("d83a2a"), "can"], "smoke": [Vector3(0.07, 0.16, 0.07), Color("8a8e90"), "can"],
	"bottle": [Vector3(0.06, 0.26, 0.06), Color("3a7a4a"), "can"], "rock": [Vector3(0.11, 0.08, 0.1), Color("7a7468"), "box"],
	"photo": [Vector3(0.03, 0.26, 0.2), Color("e8e0d0"), "box"],
	"badge": [Vector3(0.09, 0.012, 0.06), Color("3a7ac8"), "box"],
	"suppressor": [Vector3(0.04, 0.16, 0.04), Color("2a2a30"), "can"],
}
const TABLE := [["ammo", 4, 9], ["ammo", 4, 9], ["shells", 2, 4], ["rifle", 6, 12], ["fruit", 1, 1], ["fruit", 1, 1],
	["water", 1, 1], ["water", 1, 1], ["bandage", 1, 1], ["scrap", 1, 3], ["fiber", 1, 2], ["berries", 2, 4],
	["bottle", 1, 1], ["bottle", 1, 1], ["battery", 2, 2], ["firecracker", 1, 2], ["smoke", 1, 1], ["suppressor", 1, 1]]

var kind := "ammo"
var amt := 1
var enabled := false
var note_id := -1       # kind "note": which story note
var on_take: Callable   # optional extra (a story note, an achievement)


static func make(parent: Node3D, pos: Vector3, k := "", n := 0) -> Grab:
	var g := Grab.new()
	if k == "":
		var r: Array = TABLE[randi() % TABLE.size()]
		k = r[0]; n = randi_range(int(r[1]), int(r[2]))
	g.kind = k
	g.amt = maxi(n, 1)
	g.position = pos
	g.rotation.y = randf() * TAU
	parent.add_child(g)
	return g


func _ready() -> void:
	add_to_group("interact")
	var lk: Array = LOOK.get(kind, LOOK["scrap"])
	var mi := MeshInstance3D.new()
	if lk[2] == "can":
		var c := CylinderMesh.new(); c.top_radius = lk[0].x; c.bottom_radius = lk[0].x; c.height = lk[0].y; c.radial_segments = 8
		mi.mesh = c
	else:
		var b := BoxMesh.new(); b.size = lk[0]
		mi.mesh = b
	mi.position.y = lk[0].y * 0.5
	var m := StandardMaterial3D.new(); m.albedo_color = lk[1]; m.roughness = 0.6
	m.emission_enabled = true; m.emission = lk[1]; m.emission_energy_multiplier = 0.25   # a little pop so you spot it in a dark car
	mi.material_override = m
	mi.visibility_range_end = 30.0
	add_child(mi)
	if kind == "photo":   # a real frame: dark border, the picture on the front, a little stand behind
		m.albedo_color = Color("3a2a1e"); m.emission = Color("3a2a1e"); m.emission_energy_multiplier = 0.1
		var pic := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.006, 0.2, 0.15)
		pic.mesh = pb; pic.position = Vector3(-0.016, lk[0].y * 0.5, 0)
		var pm := StandardMaterial3D.new(); pm.albedo_texture = _photo_tex(); pm.emission_enabled = true
		pm.emission_texture = pm.albedo_texture; pm.emission = Color.WHITE; pm.emission_energy_multiplier = 0.2
		pic.material_override = pm
		add_child(pic)
		var st := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(0.12, 0.01, 0.04)
		st.mesh = sb; st.position = Vector3(0.06, 0.01, 0); st.material_override = m
		add_child(st)
	if kind == "water":   # cap
		var cap := MeshInstance3D.new(); var cb := CylinderMesh.new(); cb.top_radius = 0.03; cb.bottom_radius = 0.03; cb.height = 0.04
		cap.mesh = cb; cap.position.y = lk[0].y + 0.02
		var cm := StandardMaterial3D.new(); cm.albedo_color = Color("2a5ab0"); cap.material_override = cm
		add_child(cap)


func prompt() -> String:
	if not enabled or not visible:
		return ""
	if kind == "note":
		return "E  Read the note"
	return "E  Grab " + (Game.ITEM_NAMES.get(kind, kind) as String).to_lower() + ("" if amt <= 1 else " x%d" % amt)


func interact(p: Node) -> void:
	if not enabled or not visible:
		return
	if p.has_method("begin_act") and not p.begin_act("grab", 0.55, func(): _take(p)):
		return
	p.set("grab_item", kind)


func _take(p: Node) -> void:
	if not visible:
		return
	visible = false
	remove_from_group("interact")
	if p and p.get("focus") == self:
		p.focus = null
	Sfx.ui("pickup", -4.0)
	if kind == "note":
		if note_id != -2:   # -2: a special note that shows itself (on_take)
			Notes.read(note_id)
	elif kind == "photo":
		var who: String = get_meta("owner", "Jordan")
		Game.photos[who] = true
		Game.stat("photos", 1)
		Game.toast.emit("Found %s's family photo - put it on the memory wall at camp" % who)
		var b = get_tree().current_scene.get("banter")
		if b:
			b.say("Elijah", "%s's gonna want this." % who)
	elif kind != "":
		Game.add_item(kind, amt + (1 if Game.has_skill("scavenger") and kind != "part" else 0))
		Game.stat("looted", 1)
	if on_take.is_valid():
		on_take.call()


## A tiny made-up family snapshot: sky, grass, three little people. Drawn once, shared by every frame.
static var _ptex: ImageTexture
static func _photo_tex() -> ImageTexture:
	if _ptex:
		return _ptex
	var im := Image.create(24, 32, false, Image.FORMAT_RGB8)
	im.fill(Color("8ab8d8"))
	im.fill_rect(Rect2i(0, 20, 24, 12), Color("6a9a4a"))
	var cols := [Color("c84a3a"), Color("3a6ab0"), Color("e0b040")]
	for i in 3:
		var x := 3 + i * 7
		var h: int = [14, 16, 10][i]
		im.fill_rect(Rect2i(x, 30 - h, 5, h - 4), cols[i])
		im.fill_rect(Rect2i(x + 1, 30 - h - 4, 3, 4), Color("a87a5a"))
	_ptex = ImageTexture.create_from_image(im)
	return _ptex
