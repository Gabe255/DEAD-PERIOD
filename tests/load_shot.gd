extends SceneTree
## Renders the loading card for a chapter (env LOAD_CH) to scratch for a visual check.
var t := 0.0
var done := false
func _process(delta: float) -> bool:
	t += delta
	if t > 0.3 and not done:
		done = true
		root.get_node("Game").loading(true, OS.get_environment("LOAD_CH"))
	if t > 1.2:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("LOAD_OUT"))
		quit()
	return false
