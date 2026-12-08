class_name HomeSet
extends RefCounted
## Elijah's house, inside: one layout shared by the opening (morning) and the open world (after the outbreak).
## Built in the house's local space: 12 x 9 room, front door on +z at x = 3, bedroom on the west side.

const W := 12.0
const D := 9.0
const DOOR_X := 3.0


static func build(r: Node3D, after: bool) -> void:
	HomeSet.new()._build(r, after)


func _build(r: Node3D, after: bool) -> void:
	# daylight through the windows (glowing panes, no extra lights)
	for wx in [-4.4, 1.0, 4.2]:
		_box(r, Vector3(1.6, 1.2, 0.05), Vector3(wx, 1.7, -4.42), Color("cfe6ff"), false, 0.9)
		_box(r, Vector3(1.8, 0.1, 0.12), Vector3(wx, 1.05, -4.38), Color("f0ece0"), false)
	_box(r, Vector3(0.05, 1.2, 1.6), Vector3(-5.92, 1.7, -1.0), Color("cfe6ff"), false, 0.9)
	# bedroom wall with a doorway
	var lav := Color("c8b8e0")
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, -2.85), lav)
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, 2.85), lav)
	_box(r, Vector3(0.15, 0.7, 2.4), Vector3(-1.5, 2.65, 0), lav)
	# ---- Elijah's room
	_box(r, Vector3(1.6, 0.45, 2.2), Vector3(-4.8, 0.22, -3.2), Color("5a3a22"))            # bed frame
	_box(r, Vector3(1.5, 0.15, 2.1), Vector3(-4.8, 0.52, -3.2), Color("3a4a8a"), false)     # blanket
	_box(r, Vector3(1.0, 0.16, 0.45), Vector3(-4.8, 0.66, -4.0), Color("e8e8f0"), false)    # pillow
	_box(r, Vector3(0.5, 0.55, 0.45), Vector3(-3.7, 0.27, -4.1), Color("6a4a30"))           # nightstand
	_box(r, Vector3(0.18, 0.3, 0.18), Vector3(-3.7, 0.7, -4.1), Color("ffe0a0"), false, 1.2) # lamp
	_box(r, Vector3(1.4, 0.8, 0.7), Vector3(-2.5, 0.4, -4.0), Color("6a4a30"))              # desk
	_box(r, Vector3(0.7, 0.45, 0.05), Vector3(-2.5, 1.12, -4.25), Color("202028"), false)
	_box(r, Vector3(0.62, 0.36, 0.02), Vector3(-2.5, 1.12, -4.22), Color("5ab0ff"), false, 1.0)   # monitor glow
	var chair := _box(r, Vector3(0.5, 0.5, 0.5), Vector3(-2.5, 0.25, -3.3), Color("2a2a30"))       # chair
	if after: chair.position = Vector3(-2.2, 0.25, -2.6); chair.rotation = Vector3(0.0, 0.7, 1.4)   # knocked over
	_box(r, Vector3(1.0, 1.0, 0.5), Vector3(-5.6, 0.5, 1.5), Color("7a5a3a"))               # dresser
	_box(r, Vector3(0.9, 0.12, 0.7), Vector3(-4.2, 0.06, -0.6), Color("4a5a3a"), false)     # clothes on the floor
	_box(r, Vector3(0.35, 0.08, 0.25), Vector3(-3.6, 0.05, 0.3), Color("e0e0e0"), false)    # sneakers
	_box(r, Vector3(2.2, 0.02, 1.6), Vector3(-3.8, 0.01, -1.6), Color("2a6a8a"), false)     # rug
	_poster(r, "hawks", Vector3(-5.9, 1.75, -3.2), Vector2(1.2, 0.9), PI * 0.5)   # side wall over the bed (the window has the back wall)
	_poster(r, "space_raiders", Vector3(-5.9, 1.7, 2.6), Vector2(0.8, 1.0), PI * 0.5)
	_poster(r, "neon_rally", Vector3(-1.585, 1.75, -2.7), Vector2(0.8, 1.0), -PI * 0.5)     # his favorite game, right over the desk
	_poster(r, "octave_beats", Vector3(-1.585, 1.8, 2.9), Vector2(0.7, 0.7), -PI * 0.5)     # OCTAVE - 808 WEATHER (the beat tape)
	_poster(r, "octave", Vector3(-4.6, 1.85, 4.41), Vector2(0.62, 0.9), PI)                # the tour poster too
	# ---- living room
	_box(r, Vector3(4.0, 0.02, 3.0), Vector3(1.8, 0.01, -1.6), Color("8a3a3a"), false)      # rug
	_box(r, Vector3(2.4, 0.45, 0.9), Vector3(1.8, 0.22, -0.4), Color("6a4a6a"))             # couch
	_box(r, Vector3(2.4, 0.5, 0.25), Vector3(1.8, 0.7, -0.0), Color("5a3a5a"), false)       # couch back
	for cx in [0.75, 2.85]:
		_box(r, Vector3(0.3, 0.55, 0.9), Vector3(cx, 0.4, -0.4), Color("5a3a5a"), false)    # arms
	_box(r, Vector3(1.2, 0.4, 0.6), Vector3(1.8, 0.2, -1.8), Color("7a5a3a"))               # coffee table
	_box(r, Vector3(0.3, 0.1, 0.2), Vector3(1.6, 0.45, -1.8), Color("202020"), false)       # remote
	_box(r, Vector3(1.8, 0.5, 0.5), Vector3(1.8, 0.25, -4.1), Color("5a4030"))              # TV stand
	_box(r, Vector3(1.8, 1.0, 0.1), Vector3(1.8, 1.35, -4.2), Color("101014"), false)       # TV
	_box(r, Vector3(1.0, 2.0, 0.4), Vector3(-0.8, 1.0, -4.2), Color("6a4a30"))              # bookshelf
	for i in 8:
		_box(r, Vector3(0.1, 0.32, 0.25), Vector3(-1.2 + i * 0.11, 0.62 + (i % 2) * 0.7, -4.05),
			[Color("a03030"), Color("3050a0"), Color("d0a030"), Color("308050")][i % 4], false)
	_box(r, Vector3(0.35, 0.4, 0.35), Vector3(-0.9, 0.2, 3.9), Color("8a5a3a"))             # plant pot
	_box(r, Vector3(0.6, 0.7, 0.6), Vector3(-0.9, 0.75, 3.9), Color("3a7a3a"), false)
	_box(r, Vector3(0.08, 1.6, 0.08), Vector3(3.6, 0.8, -0.2), Color("2a2a2a"), false)     # floor lamp
	_box(r, Vector3(0.4, 0.3, 0.4), Vector3(3.6, 1.7, -0.2), Color("ffe8c0"), false, 1.0)
	for i in 3:   # family photos
		_box(r, Vector3(0.03, 0.35, 0.45), Vector3(-1.41, 1.8 + (i % 2) * 0.3, 1.2 + i * 0.6), Color("d0b070"), false)
		_box(r, Vector3(0.02, 0.27, 0.37), Vector3(-1.39, 1.8 + (i % 2) * 0.3, 1.2 + i * 0.6), Color("8aa0c0"), false)
	# ---- kitchen
	_box(r, Vector3(3.0, 0.95, 0.8), Vector3(4.4, 0.47, -4.0), Color("e8e0d0"))             # counter
	_box(r, Vector3(3.0, 0.06, 0.82), Vector3(4.4, 0.97, -4.0), Color("4a4a50"), false)     # countertop
	_box(r, Vector3(3.0, 0.8, 0.45), Vector3(4.4, 2.2, -4.2), Color("d8d0c0"), false)       # cabinets
	_box(r, Vector3(0.6, 0.05, 0.5), Vector3(4.0, 1.0, -4.0), Color("a0a8b0"), false)       # sink
	_box(r, Vector3(0.7, 0.04, 0.6), Vector3(5.4, 1.0, -4.0), Color("1a1a1a"), false)       # stove top
	_box(r, Vector3(0.12, 0.14, 0.12), Vector3(3.3, 1.07, -3.9), Color("c83a3a"), false)    # Mom's coffee mug
	_box(r, Vector3(0.9, 1.9, 0.8), Vector3(5.4, 0.95, -1.6), Color("dcdcdc"))              # fridge
	_label(r, "Dentist Tues 4pm\nBUY DOG FOOD", Vector3(4.92, 1.3, -1.6), 22, Color("202020"), -PI * 0.5)
	_box(r, Vector3(0.02, 0.5, 0.6), Vector3(4.94, 1.3, -1.6), Color("fff8c0"), false)
	_box(r, Vector3(1.2, 0.06, 0.9), Vector3(4.2, 0.75, 1.2), Color("8a6a46"), false)       # kitchen table
	_box(r, Vector3(0.1, 0.72, 0.1), Vector3(4.2, 0.36, 1.2), Color("6a4a30"))
	for cz in [0.4, 2.0]:
		_box(r, Vector3(0.45, 0.45, 0.45), Vector3(4.2, 0.22, cz), Color("6a4a30"))
	_box(r, Vector3(0.3, 0.02, 0.22), Vector3(4.0, 0.79, 1.3), Color("f4f0e0"), false)     # mail
	# ---- front door corner: shoes, coat hooks, mat
	_box(r, Vector3(1.2, 0.02, 0.7), Vector3(3.0, 0.01, 3.9), Color("6a5a3a"), false)
	_box(r, Vector3(0.9, 0.08, 0.06), Vector3(4.6, 1.7, 4.42), Color("3a2a1a"), false)
	if not after: _box(r, Vector3(0.5, 0.8, 0.12), Vector3(4.4, 1.3, 4.36), Color("3a5a8a"), false)   # Mom's jacket
	_box(r, Vector3(0.4, 0.12, 0.4), Vector3(3.6, 0.06, -2.6), Color("c83030"), false)
	# ---- more of Elijah's room
	_box(r, Vector3(1.4, 1.8, 0.35), Vector3(-3.4, 0.9, 4.25), Color("6a4a30"))            # shelf on the south wall
	for i in 3:
		_box(r, Vector3(1.3, 0.03, 0.3), Vector3(-3.4, 0.5 + i * 0.5, 4.05), Color("4a3020"), false)
	_box(r, Vector3(0.12, 0.3, 0.12), Vector3(-3.8, 1.17, 4.05), Color("e8c040"), false, 0.3)        # little league trophy
	_box(r, Vector3(0.35, 0.22, 0.25), Vector3(-3.0, 1.62, 4.08), Color("ffffff"), false)            # sneaker box
	_box(r, Vector3(0.2, 0.15, 0.03), Vector3(-3.3, 0.6, 4.0), Color("d0b070"), false)               # photo: Elijah + Jordan, age 3
	_box(r, Vector3(0.5, 0.08, 0.3), Vector3(-2.8, 0.84, -3.75), Color("1a1a1a"), false)             # game console
	_box(r, Vector3(0.16, 0.05, 0.1), Vector3(-2.2, 0.83, -3.7), Color("2a2a2a"), false)             # controller
	_box(r, Vector3(0.22, 0.2, 0.08), Vector3(-3.05, 0.92, -4.1), Color("c83030"), false)            # headphones
	_box(r, Vector3(0.3, 0.3, 0.04), Vector3(-3.2, 2.35, -4.42), Color("f0f0f0"), false)             # wall clock
	_box(r, Vector3(0.02, 0.12, 0.02), Vector3(-3.2, 2.38, -4.39), Color("101010"), false)
	_box(r, Vector3(1.2, 1.0, 0.03), Vector3(-1.95, 2.0, -4.43), Color("2a3a6a"), false)            # corkboard + photos
	for i in 5:
		_box(r, Vector3(0.18, 0.13, 0.01), Vector3(-2.4 + (i % 3) * 0.4, 2.2 - (i / 3) * 0.35, -4.41),
			[Color("e8d8b0"), Color("a0c8e8"), Color("e8a0a0")][i % 3], false)
	for i in 9:   # string lights along the top of the wall
		_box(r, Vector3(0.07, 0.07, 0.07), Vector3(-5.6 + i * 0.5, 2.78 - (i % 2) * 0.06, -4.38),
			[Color("ffd080"), Color("ff80a0"), Color("80d0ff")][i % 3], false, 2.0)
	_box(r, Vector3(1.2, 0.18, 0.8), Vector3(-4.7, 0.09, -0.2), Color("8a6a4a"), false)              # Bella's dog bed
	_box(r, Vector3(1.0, 0.1, 0.6), Vector3(-4.7, 0.2, -0.2), Color("c84a4a"), false)
	_box(r, Vector3(0.24, 0.24, 0.24), Vector3(-2.2, 0.12, 1.9), Color("e07020"), false)            # basketball
	_box(r, Vector3(0.5, 0.5, 0.4), Vector3(-5.6, 0.25, 3.6), Color("a09070"))                      # laundry basket
	_box(r, Vector3(0.45, 0.2, 0.35), Vector3(-5.6, 0.55, 3.6), Color("4a6a9a"), false)
	_box(r, Vector3(0.08, 2.1, 1.0), Vector3(-5.9, 1.05, 0.5), Color("e8e0d0"), false)               # closet door
	_box(r, Vector3(0.04, 0.1, 0.04), Vector3(-5.84, 1.0, 0.15), Color("c0c0c0"), false)
	for cz in [-1.95, -0.05]:   # curtains on the side window
		_box(r, Vector3(0.05, 1.5, 0.3), Vector3(-5.88, 1.75, cz), Color("3a4a8a"), false)
	_box(r, Vector3(0.4, 0.12, 0.4), Vector3(3.6, 0.06, -2.6), Color("c83030"), false)          # Bella's bowl
	_details(r, after)
	if after:
		_box(r, Vector3(1.66, 0.86, 0.01), Vector3(1.8, 1.35, -4.14), Color("1a2030"), false, 0.4)   # TV left on, no signal
		_box(r, Vector3(0.3, 0.02, 0.22), Vector3(3.9, 0.79, 1.0), Color("fff8c0"), false)        # Mom's note
		_label(r, "ELIJAH -\nread me", Vector3(3.9, 0.805, 1.0), 14, Color("202060"), 0.0).rotation.x = -PI * 0.5
		_box(r, Vector3(0.5, 0.04, 0.4), Vector3(0.6, 0.02, 1.4), Color("e8e8e8"), false)         # spilled laundry
		_box(r, Vector3(0.9, 0.12, 0.6), Vector3(2.6, 0.06, 2.4), Color("6a6a70"), false)         # blanket dragged out
	if _deco != null:
		MeshBake.bake(_deco, Tex.vc_mat())


var _deco: Node3D


## The little things people notice: trim, switches, a kitchen that's lived in, a bedroom that's a kid's.
func _details(r: Node3D, after: bool) -> void:
	var trim := Color("f0ece0")
	# baseboards + crown moulding around the whole room and on both sides of the bedroom wall
	for wl in [[Vector3(W - 0.3, 0.12, 0.03), Vector3(0, 0.06, -4.42)], [Vector3(W - 0.3, 0.12, 0.03), Vector3(0, 0.06, 4.42)],
			[Vector3(0.03, 0.12, D - 0.3), Vector3(-5.92, 0.06, 0)], [Vector3(0.03, 0.12, D - 0.3), Vector3(5.92, 0.06, 0)]]:
		_box(r, wl[0], wl[1], trim, false)
		_box(r, wl[0] * Vector3(1, 0.7, 1), wl[1] + Vector3(0, 2.88, 0), trim, false)
	for sx in [-1.58, -1.42]:
		for zz in [-2.85, 2.85]:
			_box(r, Vector3(0.02, 0.12, 3.3), Vector3(sx, 0.06, zz), trim, false)
	for dz in [-1.22, 1.22]:   # bedroom door frame
		_box(r, Vector3(0.22, 2.3, 0.08), Vector3(-1.5, 1.15, dz), trim, false)
	_box(r, Vector3(0.22, 0.08, 2.5), Vector3(-1.5, 2.3, 0), trim, false)
	for sp in [Vector3(-1.42, 1.2, 1.45), Vector3(-1.58, 1.2, -1.45), Vector3(5.9, 1.2, 3.5)]:   # light switches
		_box(r, Vector3(0.02, 0.12, 0.08), sp, Color("f8f6f0"), false)
	for op in [Vector3(-5.9, 0.3, -2.0), Vector3(0.6, 0.3, -4.4), Vector3(5.9, 0.3, 0.6), Vector3(-3.0, 0.3, -4.4)]:   # outlets
		_box(r, Vector3(0.07 if absf(op.x) < 5 else 0.02, 0.1, 0.02 if absf(op.x) < 5 else 0.07), op, Color("f8f6f0"), false)
	# ---- living room: cushions, pillows, a throw, magazines, a speaker, a plant on the shelf
	for cx in [1.3, 2.3]:
		_box(r, Vector3(0.95, 0.12, 0.75), Vector3(cx, 0.5, -0.45), Color("7a5a7a"), false)
		_box(r, Vector3(0.95, 0.42, 0.14), Vector3(cx, 0.78, -0.08), Color("6e4e6e"), false)
	_box(r, Vector3(0.36, 0.32, 0.1), Vector3(1.0, 0.72, -0.2), Color("e8c860"), false)
	_box(r, Vector3(0.34, 0.3, 0.1), Vector3(2.6, 0.72, -0.2), Color("3a7a8a"), false)
	_box(r, Vector3(0.6, 0.04, 0.9), Vector3(2.5, 0.58, -0.5), Color("c8b8a0"), false)          # throw blanket
	_box(r, Vector3(0.28, 0.02, 0.2), Vector3(2.0, 0.41, -1.75), Color("d84a4a"), false)        # magazines
	_box(r, Vector3(0.26, 0.02, 0.2), Vector3(2.05, 0.43, -1.72), Color("4a8ad8"), false)
	_box(r, Vector3(0.09, 0.1, 0.09), Vector3(2.2, 0.45, -1.9), Color("f0f0e8"), false)         # mug
	_box(r, Vector3(1.0, 0.08, 0.12), Vector3(1.8, 0.56, -4.0), Color("202024"), false)         # sound bar
	_box(r, Vector3(0.3, 0.06, 0.2), Vector3(1.0, 0.53, -4.0), Color("2a2a2e"), false)          # cable box
	_box(r, Vector3(0.02, 0.02, 0.02), Vector3(1.1, 0.53, -3.9), Color("40ff60"), false)
	_box(r, Vector3(0.18, 0.18, 0.18), Vector3(-0.6, 2.1, -4.15), Color("8a5a3a"), false)       # plant on top of the shelf
	_box(r, Vector3(0.36, 0.24, 0.3), Vector3(-0.6, 2.3, -4.15), Color("4a8a3a"), false)
	for i in 8:   # more books, the bottom shelf too
		_box(r, Vector3(0.1, 0.28, 0.24), Vector3(-1.2 + i * 0.11, 0.2, -4.05),
			[Color("6a3a7a"), Color("d0d0c0"), Color("3a7a5a"), Color("a05a30")][i % 4], false)
	_box(r, Vector3(0.4, 0.5, 0.03), Vector3(0.0, 1.9, -4.42), Color("c0a060"), false)          # framed picture
	_box(r, Vector3(0.34, 0.44, 0.02), Vector3(0.0, 1.9, -4.4), Color("7a9ab8"), false)
	# ---- kitchen: burners, kettle, toaster, microwave, paper towels, cabinet handles, a fruit bowl
	for bx in [5.25, 5.55]:
		for bz in [-4.15, -3.85]:
			_box(r, Vector3(0.2, 0.012, 0.2), Vector3(bx, 1.03, bz), Color("3a3a3a"), false)
	_box(r, Vector3(0.18, 0.18, 0.16), Vector3(5.55, 1.13, -3.85), Color("c0c4c8"), false)      # kettle
	_box(r, Vector3(0.26, 0.18, 0.16), Vector3(3.2, 1.1, -4.2), Color("b8b8c0"), false)         # toaster
	_box(r, Vector3(0.5, 0.3, 0.36), Vector3(4.7, 1.16, -4.18), Color("2a2a2e"), false)         # microwave
	_box(r, Vector3(0.3, 0.2, 0.01), Vector3(4.65, 1.16, -3.99), Color("101418"), false)
	_box(r, Vector3(0.05, 0.03, 0.01), Vector3(4.88, 1.24, -3.99), Color("40ff80"), false)
	_box(r, Vector3(0.1, 0.25, 0.1), Vector3(3.6, 1.13, -4.25), Color("f4f4f0"), false)         # paper towels
	_box(r, Vector3(0.2, 0.25, 0.12), Vector3(5.75, 1.13, -4.25), Color("6a4a30"), false)       # knife block
	_box(r, Vector3(0.32, 0.1, 0.24), Vector3(4.05, 1.06, -4.0), Color("c8c8cc"), false)        # dishes in the sink
	for k in 6:   # cabinet handles
		_box(r, Vector3(0.12, 0.02, 0.02), Vector3(3.2 + k * 0.48, 0.85, -3.59), Color("909498"), false)
		_box(r, Vector3(0.02, 0.12, 0.02), Vector3(3.2 + k * 0.48, 1.95, -3.97), Color("909498"), false)
	_box(r, Vector3(0.36, 0.08, 0.36), Vector3(4.3, 0.82, 1.0), Color("e8e0d0"), false)         # fruit bowl
	for k in 4:
		_box(r, Vector3(0.09, 0.09, 0.09), Vector3(4.22 + (k % 2) * 0.14, 0.89, 0.94 + (k / 2) * 0.12),
			[Color("d83030"), Color("f0c030"), Color("e88020"), Color("60a030")][k], false)
	for pz in [0.75, 1.65]:
		_box(r, Vector3(0.4, 0.01, 0.3), Vector3(4.2, 0.785, pz), Color("6a8aa8"), false)        # placemats
	_box(r, Vector3(0.35, 0.55, 0.35), Vector3(3.0, 0.27, -2.9), Color("8a8a90"), false)        # trash can
	_box(r, Vector3(0.6, 0.06, 0.4), Vector3(5.9, 1.95, -2.4), Color("f0f0e8"), false)          # kitchen calendar
	_box(r, Vector3(0.02, 0.5, 0.4), Vector3(5.92, 1.6, -2.4), Color("f4f0e4"), false)
	# fridge magnets + Ava's drawing
	for k in 4:
		_box(r, Vector3(0.02, 0.06, 0.06), Vector3(4.93, 1.65 + (k % 2) * 0.2, -1.95 + k * 0.22),
			[Color("d83030"), Color("3080d8"), Color("40b040"), Color("f0c030")][k], false)
	_box(r, Vector3(0.015, 0.34, 0.26), Vector3(4.935, 1.0, -1.35), Color("fafaf4"), false)
	_box(r, Vector3(0.016, 0.1, 0.14), Vector3(4.93, 0.98, -1.35), Color("a06a3a"), false)     # a brown "dog"
	# ---- Elijah's room: second pillow, folded hoodie, alarm clock, books and a cup on the desk, cables
	_box(r, Vector3(0.5, 0.12, 0.35), Vector3(-4.55, 0.78, -3.95), Color("d8d8e8"), false)
	_box(r, Vector3(1.5, 0.05, 0.5), Vector3(-4.8, 0.62, -2.4), Color("2a3a6a"), false)          # blanket fold
	_box(r, Vector3(0.14, 0.08, 0.06), Vector3(-3.7, 0.59, -4.0), Color("1a1a1a"), false)        # alarm clock
	_box(r, Vector3(0.1, 0.04, 0.01), Vector3(-3.7, 0.6, -3.97), Color("ff4030"), false)
	_box(r, Vector3(0.3, 0.06, 0.22), Vector3(-2.0, 0.83, -3.9), Color("e8e0c0"), false)         # homework
	_box(r, Vector3(0.24, 0.1, 0.18), Vector3(-2.95, 0.85, -3.8), Color("3a6a3a"), false)         # textbook
	_box(r, Vector3(0.08, 0.11, 0.08), Vector3(-1.95, 0.86, -4.15), Color("e86a20"), false)       # sports drink
	_box(r, Vector3(0.6, 0.02, 0.02), Vector3(-2.6, 0.75, -4.35), Color("101010"), false)         # cables
	_box(r, Vector3(0.4, 0.3, 0.1), Vector3(-5.2, 1.15, 1.5), Color("1a1a1a"), false)            # speaker on the dresser
	_box(r, Vector3(0.12, 0.2, 0.12), Vector3(-5.8, 1.1, 1.3), Color("d0b070"), false)           # photo frame
	_box(r, Vector3(0.5, 0.06, 0.5), Vector3(-2.5, 0.53, -3.3), Color("3a5a8a"), false)          # hoodie on the chair
	if not after:
		_box(r, Vector3(0.6, 0.02, 0.02), Vector3(-4.9, 0.6, -2.9), Color("101010"), false)      # phone charger by the bed


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, solid := true, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	mi.position = pos
	if glow > 0.0:
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
		mi.material_override = m
	else:
		mi.material_override = Tex.mat(c, "", 1.0, 0.9)
	if not solid and glow <= 0.0:   # merged into one mesh at the end
		if _deco == null:
			_deco = Node3D.new(); parent.add_child(_deco)
		_deco.add_child(mi)
		return mi
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _label(parent: Node3D, text: String, pos: Vector3, size := 32, c := Color("202020"), rot := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font_size = size; l.pixel_size = 0.005
	l.modulate = c; l.outline_size = 0
	l.position = pos; l.rotation.y = rot
	parent.add_child(l)
	return l


func _poster(parent: Node3D, n: String, pos: Vector3, sz: Vector2, rot: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = sz
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/posters/%s.png" % n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 0.8
	q.material_override = m
	q.position = pos; q.rotation.y = rot
	parent.add_child(q)
