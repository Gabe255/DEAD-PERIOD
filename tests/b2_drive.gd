extends SceneTree
## Batch 2 check: prologue TV + hallway posters, then in the open world: eat, bandage, shotgun
## shell-by-shell reload, door kick, vault, crew idle (Jordan dancing), camp life.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _initialize() -> void:
	change_scene_to_file("res://scenes/Prologue.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	var cs = current_scene
	if cs == null: return false
	var G = root.get_node("/root/Game")
	match step:
		0:
			if t > 2.0:
				cs.player.global_position = cs.HOME + Vector3(1.8, 0.2, -2.2); cs.player.yaw = 0.0; cs.player.pitch = 0.0
				step = 1; t = 0
		1:
			if t > 6.0:
				shot("b2_tv"); cs._check("pack", ""); cs._check("feed", ""); cs._stage = "hall"
				cs.player.global_position = cs.HALL + Vector3(-8.4, 0.2, -0.4); cs.player.yaw = 0.1
				step = 2; t = 0
		2:
			if t > 1.0:
				shot("b2_locker"); cs.player.global_position = cs.HALL + Vector3(-1.5, 0.2, 0.8); cs.player.yaw = 0.0
				step = 3; t = 0
		3:
			if t > 1.0:
				shot("b2_trophy")
				G.new_game(); G.settings["tutorial"] = 0.0
				change_scene_to_file("res://scenes/Main.tscn"); step = 4; t = 0
		4:
			if cs.name == "Main" and t > 3.0:
				var p = cs.player
				for e in get_nodes_in_group("enemies"):
					if e.global_position.distance_to(p.global_position) < 40.0: e.take_hit(9999.0, Vector3.ZERO, null)
				G.inventory["fruit"] = 3; G.inventory["bandage"] = 2; G.inventory["shells"] = 10
				p._eat(); step = 5; t = 0
		5:
			if t > 0.6: shot("b2_eat"); cs.player._bandage(); step = 6; t = 0
		6:
			if t > 2.5:
				cs.player.act = ""; cs.player._bandage(); step = 61; t = 0
		61:
			if t > 0.9:
				shot("b2_bandage"); var p = cs.player
				cs.player.act = ""; p.give_gun("shotgun"); p.mag["shotgun"] = 1; p._start_reload(); step = 7; t = 0
		7:
			if t > 0.25: shot("b2_shell"); step = 8; t = 0
		8:
			if t > 3.0:
				print("shotgun mag after reload: ", cs.player.mag["shotgun"])
				cs.player.begin_act("kick", 0.5); step = 9; t = 0
		9:
			if t > 0.2: shot("b2_kick"); cs.player.winded = 4.0; step = 10; t = 0
		10:
			if t > 1.0:
				# vault test: drop a 1 m wall in front of the player
				var p = cs.player
				var wall := StaticBody3D.new(); var cs2 := CollisionShape3D.new(); var bx := BoxShape3D.new()
				bx.size = Vector3(4, 1.0, 0.4); cs2.shape = bx; wall.add_child(cs2)
				var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = bx.size; mi.mesh = bm; wall.add_child(mi)
				cs.add_child(wall)
				wall.global_position = p.global_position + p.facing_vec() * 0.9 + Vector3(0, 0.5, 0)
				wall.rotation.y = p.yaw
				print("before vault ", p.global_position)
				step = 11; t = 0
		11:
			if t > 0.2:
				print("vault ok: ", cs.player._try_vault()); step = 12; t = 0
		12:
			if t > 0.25: shot("b2_vault"); step = 13; t = 0
		13:
			if t > 1.0:
				print("after vault ", cs.player.global_position, " act=", cs.player.act)
				# camp: go to the fire with two saved survivors
				G.saved = ["rosa", "dev", "tyler"]
				cs._arrive_camp()
				cs.player.global_position = Vector3(9, cs.height_at(9, 9) + 0.5, 9); cs.player.yaw = PI * 0.25
				for c in get_nodes_in_group("crew"):
					c.global_position = cs.player.global_position + Vector3(-2.5, 0.5, -2.5)
				step = 14; t = 0
		14:
			if t > 12.0:
				shot("b2_camp")
				for c in get_nodes_in_group("crew"): print(c.id, " dance=", c.rig.dance, " idle_t=", c._idle_t)
				for s in get_nodes_in_group("survivors"): print(s.id, " ", s.state, " ", s._act)
				print("quality ", G.quality)
				quit()
	return false
