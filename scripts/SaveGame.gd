class_name SaveGame
extends RefCounted
## Checkpoint save for CONTINUE on the title screen. Saves at story beats, at dawn, and every
## minute or so when nothing's chasing you. Houses and loot boxes refill on load - your bag,
## crew, skills, memories, the story and the clock come back exactly.

const PATH := "user://save1.cfg"
const VERSION := 1
const GAME_KEYS := ["hp", "max_hp", "inventory", "hunger", "thirst", "warmth", "flash_batt", "photos", "photos_seen",
	"weapon_level", "xp", "lvl", "sp", "skills", "supp", "recruited", "saved", "difficulty", "npcs", "journal", "style", "throw_pick", "mods", "favors", "camp_built"]
const SAFE_QUESTS := [0, 2, 3, 6, 7, 8, 9, 11]   # beats we can rebuild cleanly; anything else saves as the nearest one


static func exists() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	var cf := ConfigFile.new()
	return cf.load(PATH) == OK and int(cf.get_value("meta", "v", 0)) == VERSION


static func summary() -> String:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return ""
	return "Day %d  -  %s" % [int(cf.get_value("w", "day", 1)), String(cf.get_value("meta", "where", ""))]


static func wipe() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


## Is right now a sensible moment to save? (not mid-fight, not in a cutscene, flashback, the arcade or a menu)
static func can_save(w: Node) -> bool:
	if w == null or w.player == null or not is_instance_valid(w.player):
		return false
	if Game.busy or Game.cutscene or Game.building or Game.hp <= 0.0 or w.get_tree().paused:
		return false
	if w.player.get("in_car") != null:
		return false
	if int(w.quest) < 0 or int(w.quest) >= 12:
		return false
	if w.memories and w.memories.active != "":
		return false
	var p: Vector3 = w.player.global_position
	for e in w.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D and (e as Node3D).global_position.distance_to(p) < 22.0:
			return false
	return true


static func save(w: Node) -> bool:
	if not can_save(w):
		return false
	var cf := ConfigFile.new()
	cf.set_value("meta", "v", VERSION)
	cf.set_value("meta", "time", Time.get_unix_time_from_system())
	cf.set_value("meta", "where", where(w))
	for k in GAME_KEYS:
		cf.set_value("g", k, Game.get(k))
	var q := int(w.quest)
	if q == 10:
		q = 9          # mid-escort: start back in the ward with Mom
	if q == 4 or q == 5:
		q = 6
	cf.set_value("w", "quest", q)
	cf.set_value("w", "kills", w.kills)
	cf.set_value("w", "day", w.daynight.day)
	cf.set_value("w", "f", w.daynight.f)
	cf.set_value("w", "pos", w.player.global_position)
	cf.set_value("w", "yaw", w.player.yaw)
	cf.set_value("w", "beats", w.story._beat if w.story else {})
	cf.set_value("w", "camp_supply", w.camp_supply)
	cf.set_value("p", "owned", w.player.owned)
	cf.set_value("p", "gun", w.player.gun)
	cf.set_value("p", "mag", w.player.mag)
	cf.set_value("p", "melee_id", w.player.melee_id)
	cf.set_value("p", "melee_uses", w.player.melee_uses)
	if w.memories:
		cf.set_value("m", "found", w.memories.found)
		cf.set_value("m", "done", w.memories.done)
		cf.set_value("m", "picked", w.memories.picked_keys)
	return cf.save(PATH) == OK


static func where(w: Node) -> String:
	match int(w.quest):
		0, 2, 3: return "Ray's camp - fixing the radio"
		4, 5, 6: return "Heading to 911 dispatch"
		7: return "Looking for Ava and Ben"
		8: return "On the way to the hospital"
		9, 10: return "Inside Hollowbrook General"
		11: return "Fixing the box truck"
	return "Hollowbrook"


## Title screen -> Main: Game.resume holds the file; World calls apply() once the town is built.
static func load_into_game() -> bool:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return false
	Game.new_game()
	for k in GAME_KEYS:
		if cf.has_section_key("g", k):
			Game.set(k, cf.get_value("g", k))
	Game.resume = cf
	return true


static func apply(w: Node) -> void:
	var cf: ConfigFile = Game.resume
	Game.resume = null
	if cf == null:
		return
	var q := int(cf.get_value("w", "quest", 0))
	w.quest = q
	w.kills = int(cf.get_value("w", "kills", 0))
	w.daynight.day = int(cf.get_value("w", "day", 1))
	w.daynight.f = float(cf.get_value("w", "f", 0.3))
	w.camp_supply = cf.get_value("w", "camp_supply", {})
	if w.story:
		w.story._beat = cf.get_value("w", "beats", {})
	# you: guns, bag, where you stood
	var p: Player = w.player
	p.owned = cf.get_value("p", "owned", p.owned)
	p.gun = String(cf.get_value("p", "gun", "pistol"))
	p.mag = cf.get_value("p", "mag", p.mag)
	p.melee_id = String(cf.get_value("p", "melee_id", ""))
	p.melee_uses = int(cf.get_value("p", "melee_uses", 0))
	var pos: Vector3 = cf.get_value("w", "pos", Vector3.ZERO)
	pos.y = w.height_at(pos.x, pos.z) + 0.3
	p.global_position = pos
	p.spawn_point = Vector3(0, w.height_at(0, 0) + 0.3, 0)
	p.yaw = float(cf.get_value("w", "yaw", 0.0))
	# Bella's with you
	if w.bella:
		w.bella.waiting = false
		w.bella.global_position = pos + Vector3(1.4, 0, 1.0)
	# the crew: everyone recruited follows, starting right beside you
	var i := 0
	for c in w.get_tree().get_nodes_in_group("crew"):
		if Game.recruited.has(c.id) and not c.recruited:
			c.start_joined()
		if c.recruited:
			c.global_position = pos + Vector3(-2.0 + (i % 3) * 1.2, 0.3, 2.0 + (i / 3) * 1.2)
			i += 1
	# camp: the folks you saved, plus whoever the story already brought home
	w.spawn_camp_survivors()
	if w.story:
		w.story.restore(q)
	# memories
	if w.memories:
		w.memories.restore(cf.get_value("m", "found", {}), cf.get_value("m", "done", {}), cf.get_value("m", "picked", []))
	Game.stats_changed.emit()
	Game.card.emit({"head": "Continue", "title": "DAY %d" % w.daynight.day, "sub": String(cf.get_value("meta", "where", "")),
		"stars": -1, "accent": Color("8fd6a0")})
