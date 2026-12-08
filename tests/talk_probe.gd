extends SceneTree
func _init() -> void:
	pass
var t := 0.0
func _process(d: float) -> bool:
	t += d
	if t < 0.3: return false
	var TK = load("res://scripts/NPCTalk.gd")
	for s in [11, 22, 33, 44, 55]:
		var id = load("res://scripts/Survivor.gd").make_generic(s)
		var i: Dictionary = root.get_node("Game").npcs[id]
		print("---- ", i["name"], " (", i["mood"], ", ", i["old_job"], ") help: ", i["help"])
		for l in i["lines"]: print("  ", l)
		for k in 3: print("  camp: ", TK.camp(i))
		print("  chat: ", TK.chat(i), "   hurt: ", TK.camp(i, false, 20.0))
	print("TALK DONE"); quit(); return false
