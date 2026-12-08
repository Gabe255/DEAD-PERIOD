class_name BuildMode
extends Node
## Build mode (N on keyboard, hold Create on the controller, BUILD on touch).
## A see-through preview snaps to a 1 m grid in front of you. Pick a piece, or a whole preset, and place it:
## that puts down a BLUEPRINT and takes the materials. Your crew and the camp survivors walk over and build
## it (hammering, progress bar), or hold E on it and build it yourself.
##   next piece: Tab / L1 / SWAP      rotate: R / R1 / RELOAD      place: click / R2 / FIRE
##   pieces <-> presets: V / square / PUNCH      leave: N / hold Create / BUILD

const PIECES := {
	"wall": {"name": "Wall", "cost": {"wood": 3}, "time": 6.0},
	"door": {"name": "Wall with door", "cost": {"wood": 3}, "time": 6.0},
	"window": {"name": "Wall with window", "cost": {"wood": 3}, "time": 6.0},
	"floor": {"name": "Floor", "cost": {"wood": 2}, "time": 4.0},
	"stairs": {"name": "Stairs", "cost": {"wood": 4}, "time": 7.0},
	"roof": {"name": "Roof", "cost": {"wood": 3}, "time": 6.0},
	"tower": {"name": "Watchtower", "cost": {"wood": 10, "stone": 4}, "time": 18.0},
	"sandbags": {"name": "Sandbags", "cost": {"stone": 3, "fiber": 2}, "time": 5.0},
	"spikes": {"name": "Spike barricade", "cost": {"wood": 4, "fiber": 2}, "time": 4.0},
	"bed": {"name": "Bed", "cost": {"wood": 2, "fiber": 3}, "time": 5.0},
	"crate": {"name": "Storage crate", "cost": {"wood": 3}, "time": 4.0},
	"garden": {"name": "Garden plot", "cost": {"wood": 2, "fiber": 1}, "time": 5.0},
	"light": {"name": "Light pole", "cost": {"scrap": 2, "battery": 1}, "time": 5.0},
	"bench": {"name": "Workbench", "cost": {"wood": 3, "scrap": 3}, "time": 7.0},
	"campfire": {"name": "Campfire", "cost": {"wood": 5, "stone": 4}, "time": 4.0},
}
const ORDER := ["wall", "door", "window", "floor", "stairs", "roof", "tower", "sandbags", "spikes", "bed", "crate", "garden", "light", "bench", "campfire"]

## Presets: [piece, grid offset (x, z in metres; y for stacking), rotation in quarter turns]
const PRESETS := {
	"House": [["floor", Vector3(0, 0, 0), 0], ["floor", Vector3(2, 0, 0), 0], ["floor", Vector3(4, 0, 0), 0],
		["floor", Vector3(0, 0, 2), 0], ["floor", Vector3(2, 0, 2), 0], ["floor", Vector3(4, 0, 2), 0],
		["floor", Vector3(0, 0, 4), 0], ["floor", Vector3(2, 0, 4), 0], ["floor", Vector3(4, 0, 4), 0],
		["wall", Vector3(0, 0, -1), 0], ["window", Vector3(2, 0, -1), 0], ["wall", Vector3(4, 0, -1), 0],
		["wall", Vector3(0, 0, 5), 0], ["door", Vector3(2, 0, 5), 0], ["window", Vector3(4, 0, 5), 0],
		["wall", Vector3(-1, 0, 0), 1], ["window", Vector3(-1, 0, 2), 1], ["wall", Vector3(-1, 0, 4), 1],
		["wall", Vector3(5, 0, 0), 1], ["window", Vector3(5, 0, 2), 1], ["wall", Vector3(5, 0, 4), 1],
		["roof", Vector3(0, 2.4, 0), 0], ["roof", Vector3(2, 2.4, 0), 0], ["roof", Vector3(4, 2.4, 0), 0],
		["roof", Vector3(0, 2.4, 2), 0], ["roof", Vector3(2, 2.4, 2), 0], ["roof", Vector3(4, 2.4, 2), 0],
		["roof", Vector3(0, 2.4, 4), 0], ["roof", Vector3(2, 2.4, 4), 0], ["roof", Vector3(4, 2.4, 4), 0],
		["bed", Vector3(-0.2, 0, -0.2), 0], ["bed", Vector3(4.2, 0, -0.2), 0], ["crate", Vector3(4.3, 0, 3.6), 0],
		["crate", Vector3(-0.3, 0, 3.6), 0], ["bench", Vector3(2, 0, 1.2), 0], ["light", Vector3(2, 0, 3.0), 0]],
	"Small Shelter": [["floor", Vector3(0, 0, 0), 0], ["floor", Vector3(2, 0, 0), 0], ["floor", Vector3(0, 0, 2), 0], ["floor", Vector3(2, 0, 2), 0],
		["wall", Vector3(0, 0, -1), 0], ["wall", Vector3(2, 0, -1), 0], ["window", Vector3(-1, 0, 0), 1], ["wall", Vector3(-1, 0, 2), 1],
		["wall", Vector3(3, 0, 0), 1], ["window", Vector3(3, 0, 2), 1], ["door", Vector3(0, 0, 3), 0], ["wall", Vector3(2, 0, 3), 0],
		["roof", Vector3(0, 2.4, 0), 0], ["roof", Vector3(2, 2.4, 0), 0], ["roof", Vector3(0, 2.4, 2), 0], ["roof", Vector3(2, 2.4, 2), 0],
		["bed", Vector3(0, 0, 0), 0], ["crate", Vector3(2.4, 0, -0.3), 0]],
	"Watchtower": [["tower", Vector3(0, 0, 0), 0], ["sandbags", Vector3(0, 0, 2.5), 0], ["light", Vector3(2, 0, 2), 0]],
	"Wall Ring": [["wall", Vector3(-2, 0, -3), 0], ["wall", Vector3(0, 0, -3), 0], ["wall", Vector3(2, 0, -3), 0],
		["wall", Vector3(-2, 0, 3), 0], ["door", Vector3(0, 0, 3), 0], ["wall", Vector3(2, 0, 3), 0],
		["wall", Vector3(-3, 0, -2), 1], ["wall", Vector3(-3, 0, 0), 1], ["wall", Vector3(-3, 0, 2), 1],
		["wall", Vector3(3, 0, -2), 1], ["wall", Vector3(3, 0, 0), 1], ["wall", Vector3(3, 0, 2), 1]],
	"Garden Corner": [["garden", Vector3(0, 0, 0), 0], ["garden", Vector3(2, 0, 0), 0], ["garden", Vector3(0, 0, 2), 0], ["crate", Vector3(2.2, 0, 2.2), 0],
		["light", Vector3(-1.4, 0, 1), 0]],
	"Medic Tent": [["floor", Vector3(0, 0, 0), 0], ["floor", Vector3(2, 0, 0), 0], ["bed", Vector3(-0.3, 0, 0), 0], ["bed", Vector3(2.3, 0, 0), 0],
		["crate", Vector3(1, 0, -0.6), 0], ["light", Vector3(1, 0, 1.4), 0], ["roof", Vector3(0, 2.4, 0), 0], ["roof", Vector3(2, 2.4, 0), 0]],
}

var w: Node
var on := false
var presets := false      # false: single pieces, true: presets
var idx := 0
var rot := 0
var _ghost: Node3D
var _ui: CanvasLayer
var _label: Label
var _ok_last := false


func _ready() -> void:
	_ui = CanvasLayer.new(); _ui.layer = 6; add_child(_ui)
	var pc := PanelContainer.new()
	pc.anchor_left = 0.5; pc.anchor_right = 0.5; pc.anchor_top = 0.0; pc.anchor_bottom = 0.0
	pc.offset_left = -330; pc.offset_right = 330; pc.offset_top = 118; pc.offset_bottom = 196
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.04, 0.08, 0.82); sb.set_corner_radius_all(8); sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 8; sb.border_color = Color("ffc860"); sb.border_width_bottom = 3
	pc.add_theme_stylebox_override("panel", sb)
	_ui.add_child(pc)
	_label = Label.new(); _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 17); _label.add_theme_color_override("font_color", Color("fff2d8"))
	pc.add_child(_label)
	_ui.visible = false


func _list() -> Array:
	if presets:
		var l: Array = PRESETS.keys()
		for k in Game.settings.get("my_presets", {}):
			l.append(k)
		l.append("+ SAVE WHAT'S HERE")
		return l
	return ORDER


func _layout(name: String) -> Array:
	if PRESETS.has(name):
		return PRESETS[name]
	var mine: Dictionary = Game.settings.get("my_presets", {})
	if mine.has(name):
		return mine[name].map(func(p): return [p[0], Vector3(p[1], p[2], p[3]), int(p[4])])
	return []


func _cost(layout: Array) -> Dictionary:
	var c := {}
	for p in layout:
		for k in PIECES[p[0]]["cost"]:
			c[k] = int(c.get(k, 0)) + int(PIECES[p[0]]["cost"][k])
	return c


func _afford(c: Dictionary) -> bool:
	for k in c:
		if Game.count(k) < int(c[k]):
			return false
	return true


func toggle() -> void:
	on = not on
	Game.building = on
	_ui.visible = on
	if on:
		_rebuild_ghost()
		Sfx.ui("blip", -6.0)
	elif _ghost:
		_ghost.queue_free(); _ghost = null


func _current_layout() -> Array:
	var l := _list()
	idx = wrapi(idx, 0, l.size())
	if presets:
		return _layout(l[idx])
	return [[l[idx], Vector3.ZERO, 0]]


func _rebuild_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
	_ghost = Node3D.new(); w.add_child(_ghost)
	for p in _current_layout():
		var g := Piece.make(p[0], true)
		_ghost.add_child(g)
		g.position = p[1]; g.rotation.y = p[2] * PI * 0.5


func _process(delta: float) -> void:
	var pl: Node3D = w.player if w else null
	if pl == null:
		return
	# open / close: N, or hold Create on the controller (a tap still drops spikes)
	if Input.is_action_just_pressed("build") and not Game.busy and (w.memories == null or w.memories.active == ""):
		toggle()
	if not on:
		return
	if Game.busy or get_tree().paused:
		return
	if Input.is_action_just_pressed("swap"):
		idx += 1; _rebuild_ghost(); Sfx.ui("blip", -10.0)
	if Input.is_action_just_pressed("melee"):
		presets = not presets; idx = 0; _rebuild_ghost(); Sfx.ui("blip", -8.0)
	if Input.is_action_just_pressed("reload"):
		rot = (rot + 1) % 4
	# where it goes: 4 m in front of you, snapped to the grid
	var f: Vector3 = pl.facing_vec(); f.y = 0; f = f.normalized()
	var at: Vector3 = pl.global_position + f * (4.0 if not presets else 6.5)
	at.x = roundf(at.x); at.z = roundf(at.z)
	at.y = w.height_at(at.x, at.z)
	_ghost.global_position = at
	_ghost.rotation.y = rot * PI * 0.5
	var l := _list()
	var name: String = l[wrapi(idx, 0, l.size())]
	var layout := _current_layout()
	var cost := _cost(layout)
	var ok := _afford(cost) and not layout.is_empty()
	if ok != _ok_last or _ghost.get_meta("fresh", true):
		_ok_last = ok
		_ghost.set_meta("fresh", false)
		for g in _ghost.get_children():
			Piece.tint(g, Color(0.4, 1.0, 0.5, 0.35) if ok else Color(1.0, 0.35, 0.3, 0.35))
	var have := []
	for k in cost:
		have.append("%d %s (%d)" % [cost[k], Game.ITEM_NAMES.get(k, k), Game.count(k)])
	var title: String = (name if presets else PIECES[name]["name"])
	var keys := "Tab next  ·  R rotate  ·  Click place  ·  V %s  ·  N done" % ("pieces" if presets else "presets")
	if Game.input_mode == "pad":
		keys = "L1 next  ·  R1 rotate  ·  R2 place  ·  Square %s  ·  hold Create done" % ("pieces" if presets else "presets")
	elif Game.input_mode == "touch":
		keys = "SWAP next  ·  RELOAD rotate  ·  FIRE place  ·  PUNCH %s  ·  BUILD done" % ("pieces" if presets else "presets")
	if name == "+ SAVE WHAT'S HERE":
		_label.text = "BUILD - PRESETS\nSave everything you've built around the preview as your own preset\n" + keys
	else:
		_label.text = "BUILD - %s\n%s\n%s" % [("PRESET: " if presets else "") + title.to_upper(), ", ".join(have) if not have.is_empty() else "free", keys]
	if Input.is_action_just_pressed("fire"):
		if name == "+ SAVE WHAT'S HERE":
			_save_here(at)
		elif ok:
			for k in cost:
				Game.inventory[k] = Game.count(k) - int(cost[k])
			for p in layout:
				var off: Vector3 = (p[1] as Vector3).rotated(Vector3.UP, rot * PI * 0.5)
				var bp := Blueprint.new()
				bp.kind = p[0]; bp.w = w
				w.add_child(bp)
				var gp := at + off
				gp.y = w.height_at(gp.x, gp.z) + (p[1] as Vector3).y
				bp.global_position = gp
				bp.rotation.y = (rot + int(p[2])) * PI * 0.5
			Sfx.play("build_ok", at)
			Game.toast.emit("Blueprint placed - the crew will build it (or hold E on it)")
			_send_crew()
		else:
			Sfx.ui("blip", -14.0)
			Game.toast.emit("Not enough materials")


## The nearest free crew member heads over to the oldest blueprint.
func _send_crew() -> void:
	for c in get_tree().get_nodes_in_group("crew"):
		if not c.get("recruited") or c.busy_task():
			continue
		var bp := Blueprint.next_for(c.global_position, get_tree())
		if bp == null:
			return
		bp.claimed = true
		c.do_task(bp.global_position + Vector3(1.0, 0, 0.6), PIECES[bp.kind]["time"] * 0.8, bp.finish)


## Your own preset: every finished piece within 5 m of the preview.
func _save_here(at: Vector3) -> void:
	var out := []
	for n in get_tree().get_nodes_in_group("built"):
		var d: Vector3 = n.global_position - at
		if Vector2(d.x, d.z).length() < 5.0:
			out.append([n.get_meta("kind"), snappedf(d.x, 0.5), snappedf(d.y, 0.1), snappedf(d.z, 0.5), int(roundf(n.rotation.y / (PI * 0.5))) % 4])
	if out.is_empty():
		Game.toast.emit("Nothing built here yet - build something, then save it")
		return
	var mine: Dictionary = Game.settings.get("my_presets", {})
	var nm := "My Build %d" % (mine.size() + 1)
	mine[nm] = out
	Game.settings["my_presets"] = mine
	Game.save_settings()
	Game.toast.emit("Saved \"%s\" (%d pieces) - find it in presets" % [nm, out.size()])


# =====================================================================================================
## A placed blueprint: see-through until somebody builds it.
class Blueprint extends Node3D:
	var kind := "wall"
	var w: Node
	var progress := 0.0
	var claimed := false
	var _g: Node3D
	var _bar: Label3D
	var _hammer_t := 0.0

	func _ready() -> void:
		add_to_group("blueprints"); add_to_group("interact")
		_g = Piece.make(kind, true); add_child(_g)
		Piece.tint(_g, Color(0.5, 0.8, 1.0, 0.3))
		_bar = Label3D.new(); _bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _bar.font_size = 40; _bar.pixel_size = 0.006
		_bar.position.y = 2.8; _bar.modulate = Color("bfe0ff"); _bar.outline_size = 8
		_bar.visibility_range_end = 7.0   # only the ones you're standing next to
		add_child(_bar)
		_upd()

	static func next_for(from: Vector3, tree: SceneTree) -> Blueprint:
		var best: Blueprint = null
		for b in tree.get_nodes_in_group("blueprints"):
			if b.claimed:
				continue
			if best == null or b.global_position.distance_to(from) < best.global_position.distance_to(from):
				best = b
		return best

	func work(amount: float) -> void:
		progress += amount / float(BuildMode.PIECES[kind]["time"])
		_hammer_t -= amount
		if _hammer_t <= 0.0:
			_hammer_t = 0.45
			Sfx.play("knock", global_position, -6.0)
		_upd()
		if progress >= 1.0:
			finish()

	func _upd() -> void:
		var n := int(clampf(progress, 0, 1) * 10)
		_bar.text = "%s\n[%s%s]" % [BuildMode.PIECES[kind]["name"], "■".repeat(n), "□".repeat(10 - n)]

	func prompt() -> String:
		return "E  Build it (hold)"

	func interact(_p: Node) -> void:
		work(1.2)   # each press is a few hammer swings

	func _process(delta: float) -> void:
		var p: Node3D = get_tree().get_first_node_in_group("player")
		if p and p.get("focus") == self and Input.is_action_pressed("interact"):
			work(delta * 1.5)

	func finish() -> void:
		if not is_inside_tree():
			return
		var real := Piece.make(kind, false)
		get_parent().add_child(real)
		real.global_transform = global_transform
		real.set_meta("kind", kind)
		real.add_to_group("built")
		Fx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color("ffd166"), 12, 2.5)
		Sfx.play("build_ok", global_position)
		Game.stat("built", 1)
		queue_free()
		# whoever's free takes the next one
		var bm = w.get("build") if w else null
		if bm:
			bm.call_deferred("_send_crew")


# =====================================================================================================
## The pieces themselves. ghost = no collision (preview / blueprint).
class Piece:
	const WOOD := Color("9a7650")
	const PLANK := Color("b08a5e")

	static func _b(root: Node3D, size: Vector3, pos: Vector3, c: Color, solid: bool, tex := "") -> void:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(size); mi.material_override = Tex.mat(c, tex, 1.0)
		mi.position = pos; root.add_child(mi)
		if solid:
			var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size
			cs.shape = sh; sb.add_child(cs); sb.position = pos; root.add_child(sb)

	static func make(kind: String, ghost: bool) -> Node3D:
		if not ghost and kind == "spikes":
			return Spikes.new()
		if not ghost and kind == "campfire":
			return Campfire.new()
		var r := Node3D.new()
		var s := not ghost
		match kind:
			"wall":
				_b(r, Vector3(2.0, 2.4, 0.2), Vector3(0, 1.2, 0), WOOD, s, "planks")
				for y in [0.5, 1.9]:
					_b(r, Vector3(2.0, 0.12, 0.24), Vector3(0, y, 0), PLANK, false)
			"door":
				_b(r, Vector3(0.55, 2.4, 0.2), Vector3(-0.725, 1.2, 0), WOOD, s, "planks")
				_b(r, Vector3(0.55, 2.4, 0.2), Vector3(0.725, 1.2, 0), WOOD, s, "planks")
				_b(r, Vector3(0.9, 0.35, 0.2), Vector3(0, 2.225, 0), WOOD, s, "planks")
			"window":
				_b(r, Vector3(2.0, 0.9, 0.2), Vector3(0, 0.45, 0), WOOD, s, "planks")
				_b(r, Vector3(2.0, 0.6, 0.2), Vector3(0, 2.1, 0), WOOD, s, "planks")
				_b(r, Vector3(0.5, 0.9, 0.2), Vector3(-0.75, 1.35, 0), WOOD, s, "planks")
				_b(r, Vector3(0.5, 0.9, 0.2), Vector3(0.75, 1.35, 0), WOOD, s, "planks")
				_b(r, Vector3(1.0, 0.06, 0.26), Vector3(0, 0.92, 0), PLANK, false)
			"floor":
				_b(r, Vector3(2.0, 0.15, 2.0), Vector3(0, 0.075, 0), PLANK, s, "planks")
			"stairs":
				for k in 6:
					_b(r, Vector3(1.2, 0.4 * (k + 1), 0.4), Vector3(0, 0.2 * (k + 1), 1.0 - k * 0.4), PLANK, s, "planks")
			"roof":
				_b(r, Vector3(2.1, 0.12, 2.1), Vector3(0, 0.06, 0), Color("6a5040"), s)
			"tower":
				for o in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
					_b(r, Vector3(0.2, 4.0, 0.2), o + Vector3(0, 2.0, 0), WOOD, s)
				_b(r, Vector3(2.6, 0.15, 2.6), Vector3(0, 4.0, 0), PLANK, s, "planks")
				for side in [Vector3(0, 4.5, -1.25), Vector3(0, 4.5, 1.25)]:
					_b(r, Vector3(2.6, 0.9, 0.1), side, WOOD, s)
				_b(r, Vector3(0.1, 0.9, 2.6), Vector3(1.25, 4.5, 0), WOOD, s)
				for k in 10:   # ladder up the open side
					_b(r, Vector3(0.6, 0.08, 0.08), Vector3(-1.35, 0.3 + k * 0.4, 0), PLANK, false)
				_b(r, Vector3(0.3, 4.0, 0.6), Vector3(-1.35, 2.0, 0), WOOD, false)
				if s:   # a ramp of collision so you can walk up the ladder side
					var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.6, 0.1, 5.4)
					cs.shape = sh; sb.add_child(cs); sb.position = Vector3(-1.6, 2.0, 0); sb.rotation = Vector3(0.83, PI * 0.5, 0); r.add_child(sb)
			"sandbags":
				for k in 3:
					for j in 4 - k:
						_b(r, Vector3(0.48, 0.25, 0.7), Vector3(-0.75 + j * 0.5 + k * 0.25, 0.13 + k * 0.25, 0), Color("a8946a"), false)
				if s:
					_b(r, Vector3(2.0, 0.8, 0.7), Vector3(0, 0.4, 0), Color(0, 0, 0, 0), true)
					r.get_child(r.get_child_count() - 2).visible = false
			"spikes":
				for k in 5:
					var p := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = 0.07; cm.height = 1.2
					p.mesh = cm; p.position = Vector3(-0.8 + k * 0.4, 0.5, 0); p.rotation.x = 0.5; r.add_child(p)
			"campfire":
				for k in 6:
					var a := k * TAU / 6.0
					_b(r, Vector3(0.25, 0.2, 0.25), Vector3(cos(a) * 0.5, 0.1, sin(a) * 0.5), Color("7a7468"), false)
			"bed":
				_b(r, Vector3(1.0, 0.35, 2.0), Vector3(0, 0.175, 0), WOOD, s)
				_b(r, Vector3(0.9, 0.12, 1.85), Vector3(0, 0.41, 0), Color("5a7a9a"), false)
				_b(r, Vector3(0.6, 0.12, 0.35), Vector3(0, 0.5, -0.7), Color("f0ece0"), false)
			"crate":
				_b(r, Vector3(0.9, 0.7, 0.7), Vector3(0, 0.35, 0), PLANK, s, "planks")
				for y in [0.1, 0.6]:
					_b(r, Vector3(0.94, 0.08, 0.74), Vector3(0, y, 0), WOOD, false)
			"garden":
				_b(r, Vector3(1.8, 0.25, 1.8), Vector3(0, 0.125, 0), WOOD, s)
				_b(r, Vector3(1.65, 0.05, 1.65), Vector3(0, 0.26, 0), Color("4a3428"), false)
				for i in 9:
					_b(r, Vector3(0.12, 0.25, 0.12), Vector3(-0.55 + (i % 3) * 0.55, 0.38, -0.55 + (i / 3) * 0.55), Color("5aa040"), false)
			"light":
				_b(r, Vector3(0.12, 3.0, 0.12), Vector3(0, 1.5, 0), Color("5a5a60"), s)
				_b(r, Vector3(0.5, 0.15, 0.3), Vector3(0.2, 3.0, 0), Color("2a2a2e"), false)
				if s:
					var l := OmniLight3D.new(); l.position = Vector3(0.2, 2.8, 0); l.omni_range = 9.0; l.light_energy = 1.4; l.light_color = Color("ffe8c0")
					l.distance_fade_enabled = true; l.distance_fade_begin = 40.0; l.distance_fade_length = 10.0
					r.add_child(l)
			"bench":
				_b(r, Vector3(1.8, 0.9, 0.8), Vector3(0, 0.45, 0), WOOD, s, "planks")
				_b(r, Vector3(1.9, 0.08, 0.9), Vector3(0, 0.94, 0), PLANK, false)
				_b(r, Vector3(0.25, 0.2, 0.25), Vector3(0.6, 1.08, 0), Color("4a4e54"), false)
				_b(r, Vector3(1.6, 0.9, 0.05), Vector3(0, 1.5, -0.42), Color("b89868"), false)
		return r

	static func tint(n: Node, c: Color) -> void:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = c; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_override = mat
