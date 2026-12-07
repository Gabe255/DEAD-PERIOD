class_name Stash
extends Node3D
## Something that opens: a car door, a trunk, a glovebox, a drawer, a fridge, a cabinet.
## `mover` swings (rotates around its own origin), slides (moves out along +z) or lifts (tips up on x).
## The things inside (Grab children of `inside`) only become takeable once it's open.

var label := "drawer"
var mover: Node3D
var mode := "swing"      # swing / slide / lift
var amount := 1.3        # radians for swing/lift, metres for slide
var sound := "drawer"
var opened := false
var enabled := true
var grabs: Array = []
var on_open: Callable
var goodies := false     # Bella can smell it: something good inside
var hidden := false      # a loose floorboard / a stash behind a vent: no prompt until Bella sniffs it out
var sniffed := false
var _paw: Label3D


func _ready() -> void:
	add_to_group("interact")
	add_to_group("stash")


func prompt() -> String:
	if opened or not enabled or hidden:
		return ""
	return "E  Open the " + label


func interact(_p: Node) -> void:
	if opened or not enabled:
		return
	open()


func open() -> void:
	opened = true
	remove_from_group("interact")
	if _paw:
		_paw.queue_free()
		_paw = null
	Sfx.play(sound, global_position, -4.0)
	if mover:
		var tw := mover.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		match mode:
			"swing": tw.tween_property(mover, "rotation:y", mover.rotation.y + amount, 0.45)
			"lift": tw.tween_property(mover, "rotation:x", mover.rotation.x - amount, 0.55)
			"slide": tw.tween_property(mover, "position", mover.position + mover.transform.basis.z * amount, 0.3)
	for g in grabs:
		if is_instance_valid(g):
			g.enabled = true
	if on_open.is_valid():
		on_open.call()
	Game.stat("opened", 1)


## Put `n` random things (or exactly `kinds`) at these local spots under `parent`.
func fill(parent: Node3D, spots: Array, n: int, kinds: Array = []) -> void:
	spots = spots.duplicate()
	spots.shuffle()
	for i in mini(n, spots.size()):
		var g: Grab
		if i < kinds.size():
			g = Grab.make(parent, spots[i], kinds[i][0], kinds[i][1])
		else:
			g = Grab.make(parent, spots[i])
		g.enabled = opened
		grabs.append(g)
		if g.kind in ["rifle", "shells", "bandage", "part", "battery"]:
			goodies = true


func has_loot() -> bool:
	for g in grabs:
		if is_instance_valid(g) and g.visible:
			return true
	return false


## Bella found it: show it (if it was hidden) and put a paw marker over it.
func reveal() -> void:
	hidden = false
	sniffed = true
	if _paw == null:
		_paw = Label3D.new()
		_paw.text = "BELLA FOUND THIS"
		_paw.font_size = 36; _paw.outline_size = 10; _paw.pixel_size = 0.008
		_paw.modulate = Color("ffd060"); _paw.outline_modulate = Color("402000")
		_paw.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_paw.no_depth_test = true
		_paw.position.y = 0.9
		add_child(_paw)
