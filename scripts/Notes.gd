class_name Notes
extends RefCounted
## Story notes left in cars and houses. Each one is somebody's last hours in Hollowbrook.
## Found notes are saved between runs (Game.notes_found) - find them all.

const ALL := [
	# 0-5: in cars
	["Sticky note on the dash", "Gas. Diapers. Call Dad back. ...I never called Dad back."],
	["Receipt, writing on the back", "Traffic hasn't moved in 3 hours. Guy two cars up got out and walked into the trees. He never came back. Honking stopped an hour ago. Why did the honking stop."],
	["Folded map", "Route 9 bridge - CLOSED (army). Hwy north - CLOSED. Water tower?? Somebody on the CB said water tower. Circled it twice."],
	["Kid's drawing", "A crayon house, a crayon dog, and a lot of tall red people. 'MY FAMLY' across the top. The red people are not part of the family."],
	["Note under the wiper", "If you're reading this, the keys are in the visor. Take it. We went on foot toward the school. - the Okafors"],
	["Hospital wristband + note", "They sent us home. 'Just the flu,' they said. Mom is so cold. Mom keeps biting her own lip until it bleeds and doesn't notice."],
	# 6-13: in houses
	["Fridge calendar", "Tues: Dentist 4pm. Wed: Bake sale. Thurs: (crossed out so hard the pen tore through)"],
	["Letter on the kitchen table", "Marcus - I took the kids to my sister's. Don't come after us, the roads are a mess. Lock the door. I love you. I'm sorry about everything I said. - Dee"],
	["Diary, last page", "Day 3. The neighbors stopped screaming. That's worse. Dad boarded the windows with my bed. I'm writing this under the stairs."],
	["Sticky note on a bedroom door", "DO NOT OPEN. HE'S NOT GRANDPA ANYMORE."],
	["Shopping list", "Water (ALL of it). Batteries. Bleach. Ammo?? (does Walmart even- doesn't matter, it's gone). Dog food for Biscuit."],
	["Phone bill, writing on the back", "911 is busy. 911 is BUSY. How is 911 BUSY. The lady who finally answered was so calm. She told me exactly what to do. I wish I knew her name."],
	["Teacher's grade book", "Period 3: 31 students. Wednesday: 24. Thursday: 9. Friday I came in and the hallway was dark and I could hear them in the gym."],
	["Note pinned to a crib", "We got out. Took the back way past the water tower. If you're with Ray's people in the woods - we're coming. Save us a spot by the fire."],
]
const CAR := [0, 1, 2, 3, 4, 5]
const HOUSE := [6, 7, 8, 9, 10, 11, 12, 13]


static func next_car_note() -> int:
	return _pick(CAR)


static func next_house_note() -> int:
	return _pick(HOUSE)


static func _pick(pool: Array) -> int:
	var fresh := pool.filter(func(i): return not Game.notes_found.has(i))
	return (fresh if not fresh.is_empty() else pool)[randi() % (fresh if not fresh.is_empty() else pool).size()]


static func read(id: int) -> void:
	if id < 0 or id >= ALL.size():
		id = randi() % ALL.size()
	var n: Array = ALL[id]
	var first := not Game.notes_found.has(id)
	Game.notes_found[id] = true
	if first:
		Game.stat("notes", 1)
	var hud := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("hud")
	var lines := ["NOTE: %s   (%d / %d found)\n\"%s\"" % [n[0], Game.notes_found.size(), ALL.size(), n[1]]]
	if hud:
		hud.dialogue(lines, func():
			var bt = (Engine.get_main_loop() as SceneTree).current_scene.get("banter")
			if bt and first: bt.react("note"))
