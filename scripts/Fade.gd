class_name Fade
extends RefCounted
## Menu transitions: panels fade and grow in instead of popping, buttons arrive one after another.

## Show a panel with a quick fade + slight grow from its centre.
static func show(c: Control, dur := 0.22) -> void:
	c.visible = true
	c.modulate.a = 0.0
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.96, 0.96)
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, dur)
	tw.tween_property(c, "scale", Vector2.ONE, dur)


## Swap one panel for another: the old one fades out fast, the new one fades in.
static func swap(from: Control, to: Control) -> void:
	if from and from.visible:
		from.visible = false
	show(to)


## Children (menu buttons) slide in one after another.
static func stagger(box: Control, step := 0.05, dur := 0.25) -> void:
	var i := 0
	for ch in box.get_children():
		if not (ch is Control) or not ch.visible:
			continue
		var c := ch as Control
		c.modulate.a = 0.0
		c.pivot_offset = Vector2(0, c.size.y * 0.5)
		c.scale = Vector2(0.9, 0.9)
		var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, dur).set_delay(i * step)
		tw.tween_property(c, "scale", Vector2.ONE, dur).set_delay(i * step)
		i += 1
