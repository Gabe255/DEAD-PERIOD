class_name NPCGen
## Random people: a body sheet (build x top x hairstyle, 84 of them in assets/sprites/gen) plus a random
## palette for skin, hair, top, inner shirt, pants and shoes. The sheets store "which part is this pixel"
## instead of colours; a tiny shader paints them, so one sheet makes endless different people.

const BUILDS := ["slim", "mid", "big"]
const TOPS := ["tee", "hoodie", "vest", "overalls"]
const HAIRS := ["short", "bob", "long", "twists", "afro", "bun", "cap"]
const SKIN := ["f1c8a4", "e0ac84", "c68a5e", "a86e46", "8a5634", "6e4028", "5a3422", "3e2418"]
const HAIR := ["16100c", "16100c", "2a1c14", "4a3020", "6a4024", "8a5a2a", "c89a5a", "e0c890", "8a8a8a", "d8d8d8", "3a5ab0", "c04080", "a03020"]
const CLOTH := ["2e3550", "a8382a", "2a7a5a", "6a5a8a", "c8a040", "3a6a9a", "e8e4da", "26262c", "8a4a6a", "4a6a3a", "d07a30", "5a7a8a", "b03a5a", "e0d050"]
const PANTS := ["3a4a6a", "2a2a30", "5a5a4a", "a6a6aa", "6a5038", "4a6494", "1a1a22", "7a6a50"]
const SHOES := ["e8e8e8", "1a1a1a", "5a3a20", "c03030", "3a5ab0"]
const FIRST := ["Sam", "Alex", "Jamie", "Chris", "Pat", "Morgan", "Taylor", "Jordan", "Casey", "Riley", "Drew", "Quinn",
	"Andre", "Maya", "Luis", "Priya", "Omar", "Grace", "Hank", "Tasha", "Wes", "Nina", "Carlos", "June", "Reggie", "Bea"]

static var _shader: Shader

## Zombies are made the same way (assets/sprites/zgen: build x top x 5 hairstyles), with a "turned" palette:
## grey-green skin, faded dirty clothes, blood in slot 4. Every walker looks like a different person from town.
const ZHAIRS := ["short", "long", "afro", "bun", "cap"]


## Phones can't hold all 60 zombie bodies in memory at once: each game picks 16 (the colours still make
## every zombie different). Runners pick from the slim ones in the pool.
static var _zpool: Array = []


static func _pool() -> Array:
	if _zpool.is_empty():
		var all: Array = []
		for b in BUILDS:
			for t in TOPS:
				for h in ZHAIRS:
					all.append("%s_%s_%s" % [b, t, h])
		all.shuffle()
		var slim := all.filter(func(n): return n.begins_with("slim"))
		_zpool = slim.slice(0, 4)
		for n in all:
			if _zpool.size() >= 16:
				break
			if not _zpool.has(n):
				_zpool.append(n)
	return _zpool


static func zombie_look(seed := -1, runner := false) -> Dictionary:
	var lk := look(seed)
	var r := RandomNumberGenerator.new()
	r.seed = hash("z%d" % seed) if seed >= 0 else randi()
	var pool := _pool()
	var pick: Array = pool.filter(func(n): return n.begins_with("slim")) if runner and r.randf() < 0.7 else pool
	lk["sheet"] = pick[r.randi() % pick.size()]
	lk["zombie"] = true
	lk["h"] = float(lk["h"]) + r.randf_range(-0.04, 0.06)
	var grey := Color("6a6a62")
	var pal: Dictionary = lk["pal"]
	var sk := Color(str(pal[1])).lerp(Color("7a8c6a"), r.randf_range(0.5, 0.7)).darkened(r.randf_range(0.1, 0.25))
	pal[1] = sk.to_html(false)
	pal[2] = Color(str(pal[2])).lerp(grey, 0.2).darkened(0.15).to_html(false)
	for k in [3, 5, 6]:
		pal[k] = Color(str(pal[k])).lerp(grey, r.randf_range(0.45, 0.6)).darkened(r.randf_range(0.3, 0.45)).to_html(false)
	pal[7] = Color(str(pal[7])).lerp(Color("2a2420"), 0.5).to_html(false)
	pal[4] = Color("7a1410").lerp(Color("4a0a08"), r.randf()).to_html(false)
	return lk


## A random person. Same seed -> same person (so the people you saved look the same after a reload).
static func look(seed := -1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	if seed >= 0:
		r.seed = hash("npc%d" % seed)   # neighbouring seeds would give look-alike people
	else:
		r.randomize()
	var b: String = BUILDS[r.randi() % BUILDS.size()]
	var pick := func(a: Array) -> String: return a[r.randi() % a.size()]
	var name: String = FIRST[r.randi() % FIRST.size()]
	if name == "Jordan":
		name = "Jo"   # there's only one Jordan
	return {
		"sheet": "%s_%s_%s" % [b, TOPS[r.randi() % TOPS.size()], HAIRS[r.randi() % HAIRS.size()]],
		"h": r.randf_range(1.62, 1.78) + (0.08 if b == "big" else 0.0),
		"name": name,
		"pal": {1: pick.call(SKIN), 2: pick.call(HAIR), 3: pick.call(CLOTH), 5: pick.call(CLOTH), 6: pick.call(PANTS), 7: pick.call(SHOES)},
	}


static func material(lk: Dictionary, tex: Texture2D) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : filter_nearest;
uniform vec3 pal[16];
uniform bool bill = true;
void vertex() {
	if (bill) {   // stand up and face the camera (turning only round Y), keep the rig's squash/stretch
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}
void fragment() {
	vec4 t = texture(tex, UV);   // 2-channel sheet: grey = which part (slot x 16, 0 = empty), alpha = shading
	int slot = int(round(t.r * 255.0 / 16.0));
	if (slot == 0) { discard; }
	vec3 c = slot >= 15 ? vec3(t.a * 2.0) : pal[slot] * (t.a * 255.0 / 128.0);
	ALBEDO = clamp(c, 0.0, 1.0) * COLOR.rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	var pal := PackedVector3Array()
	pal.resize(16)
	for k in lk["pal"]:
		var c := Color(str(lk["pal"][k]))
		pal[int(k)] = Vector3(c.r, c.g, c.b)
	m.set_shader_parameter("pal", pal)
	m.set_shader_parameter("tex", tex)
	return m
