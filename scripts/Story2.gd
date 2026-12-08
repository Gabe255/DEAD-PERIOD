class_name Story2
extends Node
## Acts 2-5, after Ray's radio is fixed:
##   6  Mom's voice on the dispatch channel -> go to the 911 center, find her note (Landmarks)
##   7  Jordan's house on Maple St: Ava and Ben hiding in the closet
##   8  the roadblock on Hospital Road: Anna's mom's badge in the ambulance
##   9  Hollowbrook General: Mom and Anna's mom barricaded in the ward (Mom survives)
##  10  back to camp: Ray says the convoy meets survivors at the Route 9 bridge
##  11  help Mina fix the box truck at the gas station (1 battery + 6 scrap)
##  12  everyone rides to the bridge: hold it until the gate opens -> ending

const HOSPITAL := Vector2(-105, -10)      # front doors face +x (toward town)
const BLOCK := Vector2(-60, -44)          # the roadblock on Hospital Road
const HOSP_RD_X := -60.0
const TRUCK := Vector2(-22, -58)          # the box truck at the gas station
const BRIDGE_X := 138.0
const HOLD_TIME := 50.0

var w: Node
var jordan_house: Node3D
var _kids: Array = []
var _family: Array = []                  # Mom + Dana in the ward
var _ward_boards: Node3D
var _ward_u: Usable
var _truck_u: Usable
var _badge: Grab
var _hold_t := -1.0
var _spawn_t := 0.0
var _gate: Node3D
var _beat := {}                          # one-shot story beats already played


## Level the ground (before the terrain is built).
static func flatten(world: Node) -> void:
	var hh: float = world._raw_height(HOSPITAL.x, HOSPITAL.y) * 0.4
	for x in range(-124, -82, 8):
		for z in range(-28, 10, 8):
			world._flatten.append([Vector2(x, z), 7.0, hh])
	for z in range(-80, -6, 6):
		world._flatten.append([Vector2(HOSP_RD_X, z), 5.0, world._raw_height(HOSP_RD_X, float(z)) * 0.4])
	for x in range(-84, -58, 6):
		world._flatten.append([Vector2(x, -10), 5.0, lerpf(hh, world._raw_height(-60.0, -10.0) * 0.4, (x + 84.0) / 26.0)])


func build() -> void:
	_hospital()
	_roadblock()
	_truck()
	_bridge()
	# Jordan's house is the one next door to Elijah's on Maple St
	var best: Node3D = null
	for h in get_tree().get_nodes_in_group("houses"):
		if h == w.home or h.get("store"):
			continue
		if best == null or h.global_position.distance_to(Vector3(58, 0, 58)) < best.global_position.distance_to(Vector3(58, 0, 58)):
			best = h
	jordan_house = best
	if jordan_house:
		jordan_house.owner_name = ""
		for k in 2:
			var sv := _person(["ava", "ben"][k], jordan_house.to_global(Vector3(-jordan_house.W * 0.5 + 0.9 + k * 0.7, 0.15, -jordan_house.D * 0.5 + 1.0)))
			sv.visible = false
			_kids.append(sv)


func _person(id: String, at: Vector3) -> Survivor:
	var sv := Survivor.new()
	sv.id = id; sv.world = w; sv.state = "story"
	w.add_child(sv)
	sv.global_position = at
	return sv


## CONTINUE: put the story world back the way it was at quest q.
func restore(q: int) -> void:
	if q >= 8:
		for k in _kids:
			if is_instance_valid(k):
				k.queue_free()
		_kids.clear()
		to_camp("ava"); to_camp("ben")
	if q >= 9:
		_beat["block"] = true
		if is_instance_valid(_badge):
			_badge.queue_free()
	elif q == 8 and _beat.has("block") and is_instance_valid(_badge):
		_badge.enabled = true
	if q >= 11:
		for f in _family:
			if is_instance_valid(f):
				f.queue_free()
		_family.clear()
		to_camp("mom"); to_camp("dana")
		if _ward_u:
			_ward_u.enabled = false
		if _ward_boards:
			_ward_boards.position.y = -3.0


## Someone joins the camp: they show up by Ray's fire.
func to_camp(id: String) -> void:
	var a := randf() * TAU
	var sv := _person(id, Vector3(cos(a) * 5.0, w.height_at(cos(a) * 5.0, sin(a) * 5.0), sin(a) * 5.0))
	sv.state = "camp"


func _say(lines: Array, done := Callable()) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.dialogue(lines, done if done.is_valid() else func(): pass)
	elif done.is_valid():
		done.call()


func _card(title: String, sub: String) -> void:
	Game.card.emit({"head": "Story", "title": title, "sub": sub, "stars": -1, "accent": Color("ff9a8a")})


# ---- the quest steps -----------------------------------------------------------------------------

## Ray's radio is fixed: first the convoy, then a voice Elijah knows.
func radio_fixed() -> void:
	w.quest = 6
	Sfx.play("clear", w.player.global_position)
	_say(["RADIO: ...this is the county evac line. Route 9 is overrun. Repeat: the convoy cannot enter Hollowbrook...",
		"RADIO: ...any survivors - make your way to the Route 9 bridge. We'll hold the east checkpoint as long as we can...",
		"Ray: The bridge. That's a long way with the little ones- wait. Something else is coming through.",
		"Mom: ...Dispatcher 4 on county channel two. Anybody at Ray's camp... if you can hear me...",
		"Mom: Elijah. Baby, if you're there... I'm okay. I left something for you at work. Go to the-  (static)",
		"Elijah: MAMA?! MAMA! ...She alive. Ray, she's ALIVE!",
		"Ray: Dispatch is out east, past the end of Maple Street. Go. We'll keep the fire going.",
		"Jordan: We rolling with you, bro. That's not even a question."], func():
			_card("MOM IS ALIVE", "Go to the 911 dispatch center")
			Game.toast.emit("NEW GOAL: Get to the 911 dispatch center (east, past Maple St)"))


## Mom's note at dispatch (Landmarks calls this when you pick it up).
func mom_note_read() -> void:
	if w.quest != 6:
		return
	w.quest = 7
	_say(["Jordan: ...Bro. The hospital on the other side of town. And my house right on the way.",
		"Jordan: Ava and Ben. My parents was both on shift. They been home alone. Since yesterday.",
		"Elijah: Then we get them first. Your house, then the hospital. Say less.",
		"Anna: ...My mom's at the hospital too. If your mom found her..."], func():
			Game.toast.emit("NEW GOAL: Find Ava and Ben at Jordan's house (Maple St, next door to yours)"))


func _found_kids() -> void:
	w.quest = 8
	for k in _kids:
		k.visible = true
	Sfx.play("door", _kids[0].global_position, -2.0)
	_say(["Jordan: AVA! BEN! It's me! It's your brother!",
		"Ava: ...Jordan? (the closet door creaks open)",
		"Ben: JORDAN! We stayed in the closet like Mommy says for tornadoes!",
		"Ava: Something was in the kitchen all night. I put my hand over Ben's mouth so he wouldn't cry.",
		"Jordan: You did so good. You did SO good. I'm here now. Big bro got you. Both of y'all.",
		"Ava: Is that Bella?! Hi Bella!",
		"Elijah: Ray's camp is safe. Bella and Anna will walk you there - stay right with them.",
		"Ben: Can Bella sleep in my tent?",
		"Jordan: ...She can sleep wherever she want, lil man."], func():
			Game.stat("kids_found", 1)
			_card("AVA & BEN", "Safe. Heading to Ray's camp.")
			for k in _kids:
				k.state = "leaving"
			to_camp("ava"); to_camp("ben")
			_say(["Anna: ...The hospital's west. The radio said they set up a roadblock on Hospital Road, off the highway."],
				func(): Game.toast.emit("NEW GOAL: Get to Hollowbrook General (west - take Hospital Road off the highway)")))


func _at_block() -> void:
	_beat["block"] = true
	_badge.enabled = true
	if w.banter:
		w.banter.say("Anna", "...That's a hospital ambulance. Wait. Wait, let me look.")


func _badge_found() -> void:
	w.quest = 9
	_say(["Anna: ...It's hers. DANA - RN - HOLLOWBROOK GENERAL. That's my mom's badge.",
		"Anna: There's no blood on it. She was working the triage tent here. She'd have gone back in with the patients.",
		"Elijah: Then she in there. Her and my mama both. We getting them out.",
		"Anna: ...Okay. Okay. Let's go."], func():
			Game.journal_note("Anna's mom's badge was in the ambulance at the Hospital Road roadblock. She went back into Hollowbrook General.")
			Game.toast.emit("NEW GOAL: Get inside Hollowbrook General - find Mom and Anna's mom"))


func _reunion() -> void:
	if w.quest != 9:
		return
	w.quest = 10
	_ward_u.enabled = false
	var tw := create_tween()
	tw.tween_property(_ward_boards, "position:y", -3.0, 0.8)
	Sfx.play("door", _ward_boards.global_position, 0.0)
	for f in _family:
		f.visible = true
	_say(["Elijah: MAMA! It's me! It's Elijah! Open the door!",
		"Mom: ...Elijah? ELIJAH!",
		"Mom: Oh my God. Oh my God, look at you. You're bleeding - are you hurt? Are you bit?",
		"Elijah: I'm okay. I'm okay. I found your note. I came as fast as I could, Mama.",
		"Mom: You came all the way across town. Of course you did. Stubborn. Just like me.",
		"Anna: ...Mom?",
		"Dana: ANNA. Baby. Come here. Come here. I've got you.",
		"Dana: Your mom saved my life, Elijah. She talked the whole ward through barricading this door. Three days.",
		"Mom: Dispatcher habits. Stay calm, give clear instructions, don't hang up. ...Bella?! Is that BELLA?",
		"Bella: *crying, spinning, licking everybody*",
		"Elijah: It's a convoy at the Route 9 bridge. Ray's camp first. Then we all go. Together.",
		"Mom: Together. I'm not letting you out of my sight again. Ever."], func():
			Game.stat("mom_found", 1)
			_card("MOM", "Found. Safe. Together.")
			for f in _family:
				f.state = "leaving"
			to_camp("mom"); to_camp("dana")
			Game.toast.emit("NEW GOAL: Get everyone back to Ray's camp"))


func _back_at_camp() -> void:
	w.quest = 11
	_say(["Ray: Well look at this. The whole family. ...Ma'am. Ray. We talked on the radio.",
		"Mom: Ray. Thank you for keeping my son's spot by the fire.",
		"Ray: The evac line says the convoy holds the Route 9 bridge till dawn. Then they're gone.",
		"Ray: That's miles. With the little ones and the old folks? We'll never walk it in time.",
		"Mina: Then we drive. There's a box truck at the gas station. Dead battery, chewed-up wiring.",
		"Mina: Bring me a battery and some scrap - six pieces - and I'll have her running in five minutes."], func():
			Game.toast.emit("NEW GOAL: Help Mina fix the box truck at the gas station (1 battery + 6 scrap)"))


func _fix_truck() -> void:
	if w.quest != 11:
		return
	if Game.count("battery") < 1 or Game.count("scrap") < 6:
		Game.toast.emit("Mina: I need 1 battery and 6 scrap. You've got %d and %d." % [Game.count("battery"), Game.count("scrap")])
		return
	Game.inventory["battery"] = Game.count("battery") - 1
	Game.inventory["scrap"] = Game.count("scrap") - 6
	_truck_u.enabled = false
	Sfx.play("engine_start", _truck_u.global_position, 2.0)
	_say(["Mina: Battery in... splice this... and THIS...",
		"Mina: (the engine coughs, catches, roars) ...SHE LIVES. Don't ask where I learned that.",
		"Ray: Everybody in the back! Kids up front with Bella. Go, go, go!",
		"Jordan: Route 9 bridge. We outside."], _ride)


## The truck ride: fade out, everyone at the bridge, the horde follows the noise.
func _ride() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new(); layer.layer = 30
	add_child(layer); layer.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.0)
	tw.tween_callback(func():
		var z: float = w._road_z(BRIDGE_X - 14.0)
		var at := Vector3(BRIDGE_X - 14.0, w.height_at(BRIDGE_X - 14.0, z) + 0.3, z)
		w.player.global_position = at
		w.player.yaw = -PI * 0.5
		var i := 0
		for c in get_tree().get_nodes_in_group("crew"):
			c.global_position = at + Vector3(2.0, 0, -2.0 + i * 1.5); i += 1
		if w.bella:
			w.bella.global_position = at + Vector3(1.5, 0, 1.5)
		# everybody from camp waits behind the checkpoint
		var ids: Array = ["mom", "dana", "ava", "ben"] + Game.saved.filter(func(s): return Survivor.PEOPLE.has(s))
		for k in ids.size():
			var p := Vector3(BRIDGE_X + 6.0 + (k % 4) * 1.4, 0, z - 2.5 + (k / 4) * 1.3)
			p.y = w.height_at(p.x, p.z)
			var sv := _person(ids[k], p)
			sv.rotation.y = PI * 0.5
		w.quest = 12
		_hold_t = HOLD_TIME
		_spawn_t = 2.0)
	tw.tween_interval(0.6)
	tw.tween_property(fade, "color:a", 0.0, 1.2)
	tw.tween_callback(layer.queue_free)
	tw.tween_callback(func():
		_say(["SOLDIER: Survivors on the bridge! Get behind the line! Gate needs a minute to open!",
			"Ray: They followed the engine. Here they come - the whole town.",
			"Elijah: Then we hold the bridge. Ain't NOBODY getting past us. Nobody."], func():
				Game.toast.emit("HOLD THE BRIDGE until the gate opens!")))


func _gate_open() -> void:
	_hold_t = -1.0
	w.quest = 13
	var tw := create_tween()
	tw.tween_property(_gate, "position:y", 4.0, 2.0)
	Sfx.play("clear", w.player.global_position)
	var ending: Node = load("res://scripts/Ending.gd").new()
	ending.world = w
	ending.at = Vector3(BRIDGE_X + 10.0, 0, w._road_z(BRIDGE_X + 10.0))
	ending.story = true
	w.add_child(ending)


# ---- every frame -----------------------------------------------------------------------------------

func tick(delta: float) -> void:
	var p: Vector3 = w.player.global_position
	match int(w.quest):
		7:
			if jordan_house and jordan_house.inside(p) and not Game.busy:
				_found_kids()
		8:
			if not _beat.has("block") and Vector2(p.x, p.z).distance_to(BLOCK) < 14.0:
				_at_block()
		10:
			if Vector2(p.x, p.z).length() < 14.0 and not Game.busy:
				_back_at_camp()
		12:
			if _hold_t > 0.0 and not Game.busy:
				_hold_t -= delta
				_spawn_t -= delta
				if _spawn_t <= 0.0:
					_spawn_t = 3.2
					var z: float = w._road_z(BRIDGE_X - 60.0)
					for i in 2 + int((HOLD_TIME - _hold_t) / 15.0):
						var e: Enemy3D = w._spawn_at(["walker", "walker", "runner"][randi() % 3], Vector2(BRIDGE_X - 55.0 - randf() * 15.0, z + randf_range(-6, 6)))
						if e and e.has_method("lure"):
							e.lure(p)
				if _hold_t <= 0.0:
					_gate_open()


func objective() -> String:
	match int(w.quest):
		4, 5, 6:
			return "Get to the 911 dispatch center - find Mom  -  " + w._point_to(Vector3(Landmarks.DISPATCH.x, 0, Landmarks.DISPATCH.y))
		7:
			return "Find Ava and Ben at Jordan's house  -  " + (w._point_to(jordan_house.global_position) if jordan_house else "")
		8:
			if _beat.has("block"):
				return "Search the ambulance at the roadblock  -  " + w._point_to(_badge.global_position)
			return "Get to Hollowbrook General (Hospital Rd)  -  " + w._point_to(Vector3(BLOCK.x, 0, BLOCK.y))
		9:
			return "Find Mom inside Hollowbrook General  -  " + w._point_to(_ward_u.global_position)
		10:
			return "Get everyone back to Ray's camp  -  " + w._point_to(Vector3.ZERO)
		11:
			return "Fix the box truck with Mina (battery %d/1, scrap %d/6)  -  %s" % [mini(Game.count("battery"), 1), mini(Game.count("scrap"), 6), w._point_to(Vector3(TRUCK.x, 0, TRUCK.y))]
		12:
			return "HOLD THE BRIDGE  -  gate opens in %d s" % int(ceil(maxf(_hold_t, 0.0)))
	return "You made it out"


# ---- places ------------------------------------------------------------------------------------------

## Hollowbrook General: lobby + reception, the ER with curtained beds, and the barricaded ward at the back.
## Local x: back -15 .. front +15, z -10 .. 10. Front doors face +x (east, toward town).
func _hospital() -> void:
	var b := Bld.new()
	w.add_child(b)
	var y: float = w.height_at(HOSPITAL.x, HOSPITAL.y)
	b.global_position = Vector3(HOSPITAL.x, y, HOSPITAL.y)
	b.add_to_group("map_bld"); b.set_meta("foot", Vector2(30, 20)); b.set_meta("label", "HOSPITAL")
	var H := 4.4
	var WALL := Color("dcdad2")
	var INNER := Color("e8ece8")
	b.box(Vector3(30, 0.15, 20), Vector3(0, 0.075, 0), Color("b8c0bc"), true)
	b.wall(Vector2(15, -10), Vector2(15, 10), H, WALL, [[0.0, 3.0, 2.6]], "rock", 0.3)        # front, wide doors
	b.wall(Vector2(-15, -10), Vector2(-15, 10), H, WALL, [], "rock", 0.3)
	b.wall(Vector2(-15, -10), Vector2(15, -10), H, WALL, [], "rock", 0.3)
	b.wall(Vector2(-15, 10), Vector2(15, 10), H, WALL, [], "rock", 0.3)
	b.wall(Vector2(5, -10), Vector2(5, 10), H, INNER, [[0.0, 2.4, 2.4]], "", 0.15)            # lobby | ER
	b.wall(Vector2(-6, -10), Vector2(-6, 10), H, INNER, [[4.0, 1.6, 2.3]], "", 0.15)          # ER | ward (ward door at z 4)
	b.box(Vector3(30.6, 0.3, 20.6), Vector3(0, H + 0.15, 0), Color("6a6e72"), true)
	b.box(Vector3(29.4, 0.05, 19.4), Vector3(0, H - 0.03, 0), Color("f0f0ec"))
	# outside: the sign, red cross, canopy, windows
	b.label("HOLLOWBROOK GENERAL", Vector3(15.2, 3.7, 0), PI * 0.5, 0.014, Color("1a4a8a"), Color("f8fafc"), 64)
	b.glow(Vector3(0.1, 1.0, 0.3), Vector3(15.2, 3.7, -6.0), Color("e82a2a"), 1.6)
	b.glow(Vector3(0.1, 0.3, 1.0), Vector3(15.2, 3.7, -6.0), Color("e82a2a"), 1.6)
	b.label("EMERGENCY", Vector3(15.2, 2.9, 0), PI * 0.5, 0.01, Color("ff4a3a"), Color(0, 0, 0, 0.8), 64)
	b.d(Vector3(4.0, 0.2, 6.0), Vector3(17.0, 3.0, 0), Color("c8ccd0"))
	for z in [-4.0, 4.0]:
		b.d(Vector3(0.2, 3.0, 0.2), Vector3(18.8, 1.5, z), Color("9aa0a8"), true)
	for z in [-8.0, -5.0, 5.0, 8.0]:
		b.d(Vector3(0.08, 1.2, 1.8), Vector3(15.16, 2.2, z), Color("2a3a4a"))
	b.d(Vector3(4.0, 0.06, 3.0), Vector3(16.5, 0.16, 0), Color("c8c0a8"))                     # door mat area
	# lobby: reception desk, chairs, a TV, the waiting-room mess
	b.d(Vector3(1.0, 1.1, 5.0), Vector3(8.0, 0.7, -4.0), Color("a8b4c0"), true)
	b.d(Vector3(1.2, 0.06, 5.2), Vector3(8.0, 1.28, -4.0), Color("e8e8e8"))
	b.label("RECEPTION", Vector3(8.52, 1.0, -4.0), PI * 0.5, 0.005, Color("2a3a5a"))
	b.glow(Vector3(0.05, 0.3, 0.45), Vector3(7.8, 1.5, -5.0), Color("4a8ab8"), 0.8)
	for k in 6:
		var cz := 2.0 + k * 1.2
		var ch := b.d(Vector3(0.6, 0.5, 0.55), Vector3(12.5 + randf_range(-0.3, 0.3), 0.4, cz), Color("3a6a9a"), randf() < 0.6, randf_range(-0.4, 0.4))
		if randf() < 0.3:
			ch.rotation = Vector3(0, randf() * TAU, PI * 0.5)
	b.label("WAITING TIME: --", Vector3(5.12, 3.0, 5.0), PI * 0.5, 0.007, Color("ff5040"))
	for i in 8:
		b.d(Vector3(0.22, 0.005, 0.3), Vector3(randf_range(6, 14), 0.16, randf_range(-9, 9)), Color("f0ece0"), false, randf() * TAU)
	b.d(Vector3(1.6, 0.01, 0.7), Vector3(10.0, 0.16, 3.0), Color(0.4, 0.04, 0.04), false, 0.5)
	# ER: curtained beds, IV poles, a crash cart
	for k in 4:
		var bz := -8.0 + k * 4.2
		b.d(Vector3(2.0, 0.6, 0.95), Vector3(0.0, 0.45, bz), Color("e8e8f0"), true)
		b.d(Vector3(0.4, 0.15, 0.8), Vector3(-0.8, 0.82, bz), Color("ffffff"))
		b.d(Vector3(3.0, 2.2, 0.03), Vector3(0.0, 1.35, bz + 1.4), Color("7ab0b0") if k % 2 else Color("8ac0a0"))
		b.d(Vector3(0.04, 1.9, 0.04), Vector3(1.2, 1.1, bz - 0.6), Color("c0c4c8"))
		b.d(Vector3(0.12, 0.2, 0.06), Vector3(1.2, 1.9, bz - 0.6), Color("d8e8f0"))
	b.d(Vector3(0.6, 1.0, 0.9), Vector3(3.8, 0.65, 8.5), Color("c83a3a"), true)
	b.label("ER", Vector3(5.12, 3.2, -3.0), PI * 0.5, 0.012, Color("2a5a9a"))
	# the ward door: boards across it, a sign taped on
	_ward_boards = Node3D.new(); _ward_boards.position = Vector3(-5.85, 0, 4.0); b.add_child(_ward_boards)
	for k in 4:
		var bd := MeshInstance3D.new(); bd.mesh = Tex.box(Vector3(0.06, 0.18, 1.9))
		bd.material_override = Tex.mat(Color("8a6a4a"), "", 1.0)
		bd.position = Vector3(0.1, 0.5 + k * 0.5, 0); bd.rotation.x = randf_range(-0.2, 0.2)
		_ward_boards.add_child(bd)
	var bcol := StaticBody3D.new(); _ward_boards.add_child(bcol)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.3, 2.4, 1.7); cs.shape = sh; cs.position.y = 1.2
	bcol.add_child(cs)
	var sign := Label3D.new(); sign.text = "PATIENTS + STAFF INSIDE\nDO NOT OPEN\nKNOCK 3 TIMES"
	sign.font_size = 40; sign.pixel_size = 0.005; sign.modulate = Color("1a1a1a"); sign.outline_size = 0
	sign.position = Vector3(0.2, 1.75, 0); sign.rotation.y = PI * 0.5
	_ward_boards.add_child(sign)
	_ward_u = b.use(Vector3(-5.4, 1.2, 4.0), "E  Knock three times", _reunion)
	# the ward: beds, the barricade they built, Mom and Dana
	for k in 3:
		b.d(Vector3(2.0, 0.6, 0.95), Vector3(-12.0, 0.45, -7.0 + k * 3.5), Color("e8e8f0"), true)
	b.d(Vector3(1.2, 1.0, 0.6), Vector3(-7.5, 0.6, 6.5), Color("6a6a70"), true)
	b.light(Vector3(-10, 3.8, 3), 0.7, 9.0, Color("fff2d8"))
	b.light(Vector3(0, 3.8, 0), 0.4, 9.0, Color("d8f0ff"))
	b.light(Vector3(10, 3.8, 0), 0.5, 10.0, Color("e8f0ff"))
	b.finish()
	_family.append(_person("mom", b.to_global(Vector3(-8.0, 0.15, 3.4))))
	_family.append(_person("dana", b.to_global(Vector3(-8.4, 0.15, 5.0))))
	for f in _family:
		f.rotation.y = -PI * 0.5
	# ambulances out front, and the dead who came for help
	for k in 2:
		_ambulance(Vector3(HOSPITAL.x + 22.0, 0, HOSPITAL.y - 5.0 + k * 9.0), PI * 0.5 + randf_range(-0.3, 0.3))
	Landmarks._road(w, Vector2(HOSP_RD_X, -84), Vector2(HOSP_RD_X, -10))
	Landmarks._road(w, Vector2(HOSP_RD_X, -10), Vector2(HOSPITAL.x + 18.0, -10))
	for i in 10:
		var a := randf() * TAU
		w._spawn_at("runner" if i % 4 == 0 else "walker", HOSPITAL + Vector2(22, 0) + Vector2(cos(a), sin(a)) * randf_range(6, 14))
	for i in 4:
		w._spawn_at("walker", HOSPITAL + Vector2(randf_range(0, 12), randf_range(-8, 8)))
	var tag := Label3D.new(); tag.text = "HOSPITAL RD"; tag.font_size = 64; tag.outline_size = 12; tag.pixel_size = 0.014
	tag.modulate = Color("ffffff"); tag.outline_modulate = Color("1a3a6a"); tag.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	w.add_child(tag); tag.global_position = Vector3(HOSP_RD_X + 4.0, w.height_at(HOSP_RD_X + 4.0, -76.0) + 3.2, -76.0)


func _ambulance(at: Vector3, rot: float) -> Node3D:
	var root := StaticBody3D.new(); root.collision_layer = 1
	w.add_child(root)
	root.global_position = Vector3(at.x, w.height_at(at.x, at.z), at.z); root.rotation.y = rot
	for p in [[Vector3(2.2, 2.2, 3.4), Vector3(0, 1.5, 0.9), Color("f2f2f0")], [Vector3(2.1, 1.4, 1.8), Vector3(0, 1.1, -1.7), Color("f2f2f0")],
			[Vector3(2.24, 0.3, 5.2), Vector3(0, 1.3, 0.0), Color("d82a2a")], [Vector3(1.9, 0.6, 0.06), Vector3(0, 1.5, -2.62), Color("2a3a4a")]]:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(p[0]); mi.material_override = Tex.mat(p[2]); mi.position = p[1]
		root.add_child(mi)
	for x in [-0.5, 0.5]:
		var l := MeshInstance3D.new(); l.mesh = Tex.box(Vector3(0.4, 0.14, 0.25))
		var lm := StandardMaterial3D.new(); lm.albedo_color = Color("ff3030") if x < 0 else Color("3060ff")
		lm.emission_enabled = true; lm.emission = lm.albedo_color; lm.emission_energy_multiplier = 2.0
		l.material_override = lm; l.position = Vector3(x, 2.68, -0.5)
		root.add_child(l)
	var lbl := Label3D.new(); lbl.text = "AMBULANCE"; lbl.font_size = 48; lbl.pixel_size = 0.008
	lbl.modulate = Color("d82a2a"); lbl.position = Vector3(1.13, 1.8, 0.9); lbl.rotation.y = PI * 0.5
	root.add_child(lbl)
	CarParts.wheels(root, 1.6, 1.0)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(2.2, 2.6, 5.2); cs.shape = sh; cs.position.y = 1.3
	root.add_child(cs)
	return root


## Police sawhorses across Hospital Road, a triage tent, the ambulance with Anna's mom's badge.
func _roadblock() -> void:
	var y: float = w.height_at(BLOCK.x, BLOCK.y)
	var root := Node3D.new(); w.add_child(root); root.global_position = Vector3(BLOCK.x, y, BLOCK.y)
	for k in 5:
		var x := -4.0 + k * 2.0
		for side in [-0.5, 0.5]:
			var leg := MeshInstance3D.new(); leg.mesh = Tex.box(Vector3(0.08, 1.0, 0.08)); leg.material_override = Tex.mat(Color("6a5a48"))
			leg.position = Vector3(x + side * 0.7, 0.5, 0); root.add_child(leg)
		var bar := MeshInstance3D.new(); bar.mesh = Tex.box(Vector3(1.8, 0.25, 0.06))
		bar.material_override = Tex.mat(Color("f0f0f0") if k % 2 else Color("e86a1a")); bar.position = Vector3(x, 0.9, 0)
		root.add_child(bar)
	var lbl := Label3D.new(); lbl.text = "ROAD CLOSED\nHOSPITAL AT CAPACITY"; lbl.font_size = 48; lbl.pixel_size = 0.008
	lbl.modulate = Color("1a1a1a"); lbl.outline_size = 8; lbl.outline_modulate = Color("f0d040")
	lbl.position = Vector3(0, 1.6, 0.1); root.add_child(lbl)
	# triage tent beside the road
	var tent := MeshInstance3D.new(); var pr := PrismMesh.new(); pr.size = Vector3(4.0, 2.4, 4.0); tent.mesh = pr
	tent.material_override = Tex.mat(Color("e8e8e0")); tent.position = Vector3(7.0, 1.2, 3.0); root.add_child(tent)
	var tl := Label3D.new(); tl.text = "TRIAGE"; tl.font_size = 64; tl.pixel_size = 0.01; tl.modulate = Color("d82a2a")
	tl.position = Vector3(7.0, 1.4, 5.02); root.add_child(tl)
	w._police_car(BLOCK + Vector2(-7, -3))
	var amb := _ambulance(Vector3(BLOCK.x + 6.0, 0, BLOCK.y - 4.0), 0.3)
	_badge = Grab.make(amb, Vector3(0.6, 0.62, 1.8), "badge", 1)
	_badge.rotation = Vector3.ZERO
	_badge.enabled = false
	_badge.on_take = _badge_found
	var floor := MeshInstance3D.new(); floor.mesh = Tex.box(Vector3(1.8, 0.05, 3.2)); floor.material_override = Tex.mat(Color("c8ccd0"))
	floor.position = Vector3(0, 0.58, 1.0); amb.add_child(floor)
	for i in 5:
		w._spawn_at("walker", BLOCK + Vector2(randf_range(-10, 10), randf_range(-10, 10)))


## The box truck at the gas station that Mina gets running.
func _truck() -> void:
	var root := StaticBody3D.new(); root.collision_layer = 1
	w.add_child(root)
	root.global_position = Vector3(TRUCK.x, w.height_at(TRUCK.x, TRUCK.y), TRUCK.y); root.rotation.y = 0.4
	for p in [[Vector3(2.4, 2.6, 4.6), Vector3(0, 1.9, 1.2), Color("e8e4d8")], [Vector3(2.3, 1.7, 1.9), Vector3(0, 1.35, -2.2), Color("3a5a8a")],
			[Vector3(2.0, 0.7, 0.06), Vector3(0, 1.75, -3.16), Color("2a3440")], [Vector3(2.5, 0.4, 7.0), Vector3(0, 0.55, 0.0), Color("2a2a2e")]]:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(p[0]); mi.material_override = Tex.mat(p[2]); mi.position = p[1]
		root.add_child(mi)
	var lbl := Label3D.new(); lbl.text = "HOLLOWBROOK\nMOVING CO."; lbl.font_size = 48; lbl.pixel_size = 0.01
	lbl.modulate = Color("3a5a8a"); lbl.position = Vector3(1.22, 2.0, 1.2); lbl.rotation.y = PI * 0.5
	root.add_child(lbl)
	CarParts.wheels(root, 1.7, 1.05)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(2.4, 3.2, 7.0); cs.shape = sh; cs.position.y = 1.6
	root.add_child(cs)
	_truck_u = Usable.new(); _truck_u.text = "E  Fix the truck with Mina"; _truck_u.on_use = _fix_truck
	root.add_child(_truck_u); _truck_u.position = Vector3(-1.6, 1.2, -2.2)


## The Route 9 bridge: concrete deck and railings over the creek, the army checkpoint and its gate.
func _bridge() -> void:
	var z: float = w._road_z(BRIDGE_X)
	var y: float = w.height_at(BRIDGE_X, z)
	var root := Node3D.new(); w.add_child(root); root.global_position = Vector3(BRIDGE_X, y, z)
	var CON := Color("a8a49c")
	var deck := MeshInstance3D.new(); deck.mesh = Tex.box(Vector3(30, 0.5, 9)); deck.material_override = Tex.mat(CON, "rock", 1.0)
	deck.position = Vector3(6, 0.05, 0); root.add_child(deck)
	for side in [-1, 1]:
		var rail := MeshInstance3D.new(); rail.mesh = Tex.box(Vector3(30, 0.9, 0.3)); rail.material_override = Tex.mat(CON)
		rail.position = Vector3(6, 0.75, side * 4.4); root.add_child(rail)
		for k in 7:
			var post := MeshInstance3D.new(); post.mesh = Tex.box(Vector3(0.4, 1.3, 0.4)); post.material_override = Tex.mat(CON.darkened(0.1))
			post.position = Vector3(-8 + k * 4.6, 0.65, side * 4.4); root.add_child(post)
		var sb := StaticBody3D.new(); root.add_child(sb)
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(30, 1.4, 0.4); cs.shape = sh
		cs.position = Vector3(6, 0.7, side * 4.4); sb.add_child(cs)
	var sign := Label3D.new(); sign.text = "ROUTE 9 BRIDGE"; sign.font_size = 64; sign.outline_size = 12; sign.pixel_size = 0.014
	sign.modulate = Color("ffffff"); sign.outline_modulate = Color("1a5a2a"); sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.position = Vector3(-10, 3.4, 5.5); root.add_child(sign)
	# the army checkpoint: sandbags, lights, and the gate
	for side in [-1, 1]:
		for k in 3:
			var bag := MeshInstance3D.new(); bag.mesh = Tex.box(Vector3(1.2, 0.45, 2.6)); bag.material_override = Tex.mat(Color("8a7a5a"))
			bag.position = Vector3(3.0, 0.45 + k * 0.42, side * 2.9); root.add_child(bag)
		var l := MeshInstance3D.new(); l.mesh = Tex.box(Vector3(0.5, 0.5, 0.5))
		var lm := StandardMaterial3D.new(); lm.albedo_color = Color("fff8d0"); lm.emission_enabled = true; lm.emission = lm.albedo_color; lm.emission_energy_multiplier = 3.0
		l.material_override = lm; l.position = Vector3(3.0, 3.2, side * 3.6); root.add_child(l)
		var pole := MeshInstance3D.new(); pole.mesh = Tex.box(Vector3(0.15, 3.0, 0.15)); pole.material_override = Tex.mat(Color("4a4e44"))
		pole.position = Vector3(3.0, 1.5, side * 3.6); root.add_child(pole)
	var light := OmniLight3D.new(); light.position = Vector3(1, 3, 0); light.omni_range = 16.0; light.light_energy = 1.2; light.light_color = Color("fff0d0")
	root.add_child(light)
	_gate = StaticBody3D.new(); root.add_child(_gate); _gate.position = Vector3(4.0, 0, 0)
	var gm := MeshInstance3D.new(); gm.mesh = Tex.box(Vector3(0.3, 2.6, 8.4)); gm.material_override = Tex.mat(Color("4a5236")); gm.position.y = 1.3
	_gate.add_child(gm)
	var gl := Label3D.new(); gl.text = "EVAC CHECKPOINT\nRT 9"; gl.font_size = 48; gl.pixel_size = 0.01; gl.modulate = Color("f0f0e0")
	gl.position = Vector3(-0.17, 1.6, 0); gl.rotation.y = -PI * 0.5; _gate.add_child(gl)
	var gcs := CollisionShape3D.new(); var gsh := BoxShape3D.new(); gsh.size = Vector3(0.4, 2.6, 8.4); gcs.shape = gsh; gcs.position.y = 1.3
	_gate.add_child(gcs)
