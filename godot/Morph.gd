extends Node2D
# The full transformation scene, for a form whose folder holds the large pictures (tools/cut_form_rider.py).
# Five layers over the game: backdrop, light behind him, the man, light in front, and the lettering.
# Game.gd owns the clock and the sounds (morphStep); this only draws the frame it is told to.
# Points are pixels of the large pictures.

const W := 960.0
const H := 540.0
const FULL := .62  # size of the pictures when the whole man is in view
const EYES := Vector2(285, 108)
const BELT := Vector2(250, 358)
const FACE := Vector2(317, 132)  # the half-made helmet
const VISOR := Vector2(275, 133)
const PARTS := [[Vector2(290, 512), 1.25, 377, 652, -.07], [Vector2(300, 285), 1.3, 203, 377, .06], [Vector2(282, 128), 1.75, 0, 203, -.03]]  # looked at, zoom, rows, tilt
const SHOULDER := Vector2(30, 410)  # of the wing picture

var g: Node2D
var t := 0.0
var a := 1.0
var c := Color.WHITE
var c2 := Color.WHITE
var F := {}
var tx := {}
var layers := []

func setup(game: Node2D) -> void:
	g = game
	for f in ["glow", "flare", "rays", "ring", "streak", "smoke", "vignette", "crest", "feather_0", "feather_1", "wing", "wing_glow"]:
		tx[f] = load("res://assets/morph/%s.png" % f)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 5:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if i == 0 else CanvasItem.TEXTURE_REPEAT_DISABLED
		if i == 1 or i == 3: n.material = add
		n.draw.connect([_back, _behind, _man, _front, _top][i].bind(n))
		add_child(n)
		layers.append(n)
	visible = false

func show_at(time: float, alpha: float, form: Dictionary) -> void:
	t = time
	a = alpha
	F = form
	c = Color(F.c1)
	c2 = Color(F.c2)
	visible = true
	for n in layers: n.queue_redraw()

# ---- small helpers
func sm(x0: float, x1: float, v := t) -> float:
	return smoothstep(x0, x1, v)

func out(x0: float, x1: float, p := 3.0) -> float:  # quick start, soft landing
	return 1.0 - pow(1.0 - clampf((t - x0) / (x1 - x0), 0, 1), p)

func col(k: Color, al: float) -> Color:
	return Color(k.r, k.g, k.b, clampf(al, 0, 1) * a)

func hs(i: float) -> float:
	return fposmod(sin(i * 127.1 + 11.7) * 43758.5453, 1.0)

func shake(n: float, k: float) -> Vector2:  # dies away smoothly, no jumping about
	if n < 0 or n > 26: return Vector2.ZERO
	return Vector2(sin(n * 2.3), cos(n * 2.9)) * k * exp(-n * .16)

# a light picture centred at o
func pic(L: Node2D, k: String, o: Vector2, s: Vector2, m: Color, r := 0.0) -> void:
	var x: Texture2D = tx[k]
	L.draw_set_transform_matrix(g.T * Transform2D(r, s, 0, o))
	L.draw_texture(x, -x.get_size() / 2, m)
	L.draw_set_transform_matrix(g.T)

# a large picture with its point p at o; rows y0..y1 only when given
func man(L: Node2D, k: String, p: Vector2, o: Vector2, z: float, r := 0.0, m := Color.WHITE, y0 := 0.0, y1 := 9999.0) -> void:
	var x: Texture2D = g.kit_tex(k)
	if k == "morph_h": p += Vector2(60, 60)
	y1 = minf(y1, x.get_height())
	if y1 <= y0: return
	L.draw_set_transform_matrix(g.T * Transform2D(r, Vector2(z, z), 0, o))
	L.draw_texture_rect_region(x, Rect2(-p.x, y0 - p.y, x.get_width(), y1 - y0), Rect2(0, y0, x.get_width(), y1 - y0), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

func foot0() -> Vector2:
	return Vector2(W / 2, H - 66)

# which shot is on
func shot() -> int:
	if t < g.MORPH_POSE: return 0
	if t < g.MORPH_A: return 1
	if t < g.MORPH_DARK: return 2
	if t < g.MORPH_B: return 3
	return 4

# ---- the armour cuts: number, frames into it, how far up the light has swept (0..1)
func part() -> int: return mini(2, int((t - g.MORPH_A) / g.MORPH_CUT))
func partQ() -> float: return t - g.MORPH_A - part() * g.MORPH_CUT
func sweep() -> float: return smoothstep(6.0, g.MORPH_HIT, partQ())
func partAt() -> Vector2:
	var q := partQ()
	return Vector2(W / 2 + (26 - q * 1.3) * (1 if part() % 2 else -1), H / 2 + 6 - q * .25) + shake(q - g.MORPH_HIT, 11)
func partZ() -> float:
	var q := partQ()
	return PARTS[part()][1] * (1 + .0022 * q + .09 * exp(-maxf(0, q - g.MORPH_HIT) * .2) * (1.0 if q >= g.MORPH_HIT else 0.0))
func sweepY() -> float:
	var p: Array = PARTS[part()]
	return lerpf(p[3], p[2], sweep())

func chargeZ() -> float:
	var near := pow(clampf((t - g.MORPH_BUCKLE) / (g.MORPH_A - g.MORPH_BUCKLE), 0, 1), 2.4)
	return lerpf(FULL * (1 + .0016 * (t - g.MORPH_POSE)), 3.2, near)
func chargeAt() -> Vector2:
	var f := foot0() - Vector2(0, (626 - BELT.y) * chargeZ())
	return f.lerp(Vector2(W / 2, H / 2), sm(g.MORPH_BUCKLE, g.MORPH_A - 4))

func burstFoot() -> Vector2:
	return foot0() + Vector2(185 * sm(g.MORPH_B + 10, g.MORPH_B + 34), 0) + shake(t - g.MORPH_B, 12)
func burstZ() -> float:
	return FULL * (1.05 + .0006 * (t - g.MORPH_B) + .22 * (1 - out(g.MORPH_B, g.MORPH_B + 16)))

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var base := Color(.012, .03, .035)
	if s == 3: base = Color.BLACK
	if s == 4: base = Color(.012, .03, .035).lerp(Color(c.r * .16, c.g * .2, c.b * .2), out(g.MORPH_B, g.MORPH_B + 12))
	L.draw_rect(Rect2(0, 0, W, H), col(base, 1))
	if s == 3: return
	for i in 2:  # two sheets of smoke drifting past each other
		var o := Vector2(t * (1.1 if i == 0 else -.7) * (5.0 if s == 0 or s == 2 else 1.0), t * (.25 + .2 * i) + i * 190)
		L.draw_texture_rect_region(tx.smoke, Rect2(0, 0, W, H), Rect2(o, Vector2(W, H) * (.62 - .2 * i)), col(c.lerp(Color(.1, .3, .4), .4), .13 + .06 * i))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			streaks(L, 22, 30, .5)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(4.5, 2), col(c, .28))
		1:
			var q: float = t - g.MORPH_POSE
			var z := chargeZ()
			var o: Vector2 = chargeAt()
			var in_ := out(g.MORPH_POSE, g.MORPH_POSE + 26)
			pic(L, "glow", o, Vector2(3.4, 3.4) * z / FULL, col(c, .2 + .3 * sm(0, 60, q)))
			pic(L, "rays", o, Vector2(1.1, 1.1) * z / FULL, col(c, .55 * sm(10, 60, q)), t * .004)
			pic(L, "crest", o - Vector2(0, 20), Vector2(.46, .46) * (1.35 - .35 * in_) * z / FULL, col(c.lerp(c2, .25), .75 * in_), t * .008)
		2:
			var p: Array = PARTS[part()]
			streaks(L, 30, 46, .55)
			pic(L, "glow", partAt(), Vector2(4, 3), col(c, .3))
			if part() < 2 or partQ() >= g.MORPH_HIT: man(L, "morph_h", p[0], partAt(), partZ(), p[4], Color(c.r, c.g, c.b, .75 - .4 * sweep()))
		3:
			var f := foot0()
			var g1 := sm(g.MORPH_DARK + 6, g.MORPH_DARK + 20)
			man(L, "morph_h", g.kit_ab("morph_2"), f, FULL * 1.05, 0, Color(c.r, c.g, c.b, .30 * g1))
		4:
			var q: float = t - g.MORPH_B
			var o: Vector2 = burstFoot() - Vector2(0, 220)
			var up := out(g.MORPH_B, g.MORPH_B + 14)
			pic(L, "glow", o, Vector2(6, 5) * up, col(c, .55))
			pic(L, "rays", o, Vector2(1.9, 1.9) * up, col(c, .75), t * .0035)
			pic(L, "rays", o, Vector2(-1.6, 1.6) * up, col(c2, .3), -t * .0045)
			pic(L, "crest", o, Vector2(.6, .6) * (.5 + .5 * out(g.MORPH_B + 2, g.MORPH_B + 30)), col(c.lerp(c2, .3), .5 * sm(2, 16, q)), -t * .006)
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", burstFoot() - Vector2(0, 6), Vector2(4.6, 1.25) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))
			for sd in [-1, 1]: wing(L, "wing_glow", sd, Vector2(40, 40), col(c, .75))
			man(L, "morph_h", g.kit_ab("morph_2"), burstFoot(), burstZ(), 0, Color(c.r, c.g, c.b, .8))

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			man(L, "morph_0", EYES, Vector2(W / 2 + 40 - t * .9, H / 2), 2.25 + t * .0035)
		1:
			var z := chargeZ()
			man(L, "morph_0", BELT, chargeAt(), z)
		2:
			var n := part()
			var p: Array = PARTS[n]
			var o: Vector2 = partAt()
			var z := partZ()
			var y := sweepY()
			if n == 2 and partQ() < g.MORPH_HIT:  # his own face, for a moment, behind the glass
				man(L, "morph_1", FACE + (p[0] - VISOR), o, z, p[4])
				return
			man(L, "morph_e", p[0], o, z, p[4], Color.WHITE, 0, y)
			var w := exp(-maxf(0, partQ() - g.MORPH_HIT) * .22) if partQ() >= g.MORPH_HIT else 0.0
			man(L, "morph_2", p[0], o, z, p[4], Color(1 + 1.4 * w, 1 + 1.4 * w, 1 + 1.4 * w), y)
		3:
			man(L, "morph_2", g.kit_ab("morph_2"), foot0(), FULL * 1.05, 0, Color(.035, .05, .055))
		4:
			for sd in [-1, 1]: wing(L, "wing", sd, Vector2.ZERO, col(Color.WHITE, 1))
			var f := burstFoot()
			pic(L, "glow", f, Vector2(1.5, .2), Color(0, 0, 0, .8 * a))
			man(L, "morph_2", g.kit_ab("morph_2"), f, burstZ())

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			var k := sin(clampf((t - 20) / 20.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(W / 2 + 96 - t * .9, H / 2 + 2), Vector2(1.5, 1.1) * k, col(c.lerp(c2, .5), k))
		1:
			var q: float = t - g.MORPH_POSE
			var z := chargeZ() / FULL
			var o: Vector2 = chargeAt()
			var k := sm(6, 56, q)
			var beat := 1 + .1 * sin(t * .42)
			for i in 30:  # sparks drawn in, each with its tail
				var w := fposmod(t * .02 + hs(i), 1.0)
				var an := hs(i + 40) * TAU + w * .9
				var d := Vector2(cos(an), sin(an) * .8)
				var r := 430 * pow(1 - w, 1.5) * z
				pic(L, "streak", o + d * r, Vector2(.2 + .25 * w, .5), col(c2.lerp(c, hs(i + 9)), sin(w * PI) * k), an + PI)
			pic(L, "rays", o, Vector2(.42, .42) * z * k * beat, col(c2, .9 * k), -t * .02)
			pic(L, "glow", o, Vector2(.9, .9) * z * k * beat, col(c, k))
			pic(L, "glow", o, Vector2(.38, .38) * z * k * beat, col(Color.WHITE, k))
			pic(L, "flare", o, Vector2(1.1, .8) * z * k * beat, col(c2, k * .8))
		2:
			var n := part()
			var q := partQ()
			var p: Array = PARTS[n]
			var o: Vector2 = partAt()
			var z := partZ()
			var y := sweepY()
			if n < 2 and sweep() > 0 and q < g.MORPH_HIT + 2:  # the line of light the armour comes out of
				var at := o + Vector2(0, (y - p[0].y) * z).rotated(p[4])
				pic(L, "flare", at, Vector2(1.9, .7), col(c, .9), p[4])
				pic(L, "glow", at, Vector2(3, .35), col(c2, .8), p[4])
			feathers(L, o, q)
			if q >= g.MORPH_HIT:
				var w := clampf((q - g.MORPH_HIT) / 15.0, 0, 1)
				pic(L, "ring", o, Vector2(1, 1) * (.6 + 2.6 * (1 - pow(1 - w, 2.5))), col(c2, .85 * (1 - w)))
				pic(L, "glow", o, Vector2(4, 3), col(c.lerp(c2, .5), .7 * pow(1 - w, 2)))
				for i in 18:
					var an := hs(i + n * 50) * TAU
					var r := 90 + 420 * (1 - pow(1 - w, 2)) * (.5 + .5 * hs(i + 7))
					pic(L, "streak", o + Vector2(cos(an), sin(an)) * r, Vector2(.3, .7) * (1 - w * .6), col(c2, 1 - w), an)
				if n == 2:
					var k := sin(clampf((q - g.MORPH_HIT - 3) / 17.0, 0, 1) * PI)
					var e: Vector2 = o + ((VISOR - p[0]) * z).rotated(p[4])
					man(L, "morph_v", p[0], o, z, p[4], Color(1, 1, 1, k))
					if k > 0: pic(L, "flare", e, Vector2(1.7, 1.2) * k, col(c, k))
		3:
			var q: float = t - g.MORPH_DARK
			var k := sm(7, 15, q)
			var e: Vector2 = foot0() + (VISOR - g.kit_ab("morph_2")) * FULL * 1.05
			man(L, "morph_v", g.kit_ab("morph_2"), foot0(), FULL * 1.05, 0, Color(1, 1, 1, k))
			pic(L, "glow", e, Vector2(.8, .5), col(c, .7 * k))
			var f := sin(clampf((q - 10) / 18.0, 0, 1) * PI)
			if f > 0: pic(L, "flare", e, Vector2(1.6, .9) * f, col(c, f))
		4:
			var q: float = t - g.MORPH_B
			var k := sin(clampf((q - 34) / 20.0, 0, 1) * PI)
			var e: Vector2 = burstFoot() + (VISOR - g.kit_ab("morph_2")) * burstZ()
			if k > 0: pic(L, "flare", e, Vector2(1.5, 1) * k, col(c, k))
			for i in 26:  # motes rising
				var w := fposmod(t * (.004 + .005 * hs(i)) + hs(i + 60), 1.0)
				pic(L, "glow", Vector2(hs(i + 3) * W + 16 * sin(t * .04 + i), H - w * (H + 40)), Vector2(1, 1) * (.03 + .07 * hs(i + 8)), col(c.lerp(c2, hs(i)), .8 * sin(w * PI)))

func streaks(L: Node2D, n: int, spd: float, al: float) -> void:
	for i in n:
		var x := W + 300 - fposmod(t * spd * (.6 + .8 * hs(i + 11)) + hs(i) * 1900, W + 700)
		pic(L, "streak", Vector2(x, 40 + hs(i + 21) * (H - 80)), Vector2(-.5 - .7 * hs(i + 3), .25 + .5 * hs(i + 31)), col(c.lerp(c2, .5 * hs(i + 2)), al * (.3 + .7 * hs(i + 41))))

# feathers rushing in before each piece lands (drawn on the light layer, so they glow)
func feathers(L: Node2D, o: Vector2, q: float) -> void:
	for i in 22:
		var w := clampf(q / (g.MORPH_HIT * .8) * 1.3 - hs(i) * .3, 0, 1)
		if w <= 0 or w >= 1: continue
		var an := hs(i + 70 + part() * 31) * TAU + w * 1.1
		var at := o + Vector2(cos(an) * 640, sin(an) * 430) * pow(1 - w, 1.6)
		pic(L, "feather_0", at, Vector2(.9, .9) * (.6 + .6 * hs(i + 5)), col(c2.lerp(c, .3), minf(1, (1 - w) * 5)), an + PI + .5 * sin(q * .3 + i))

# one wing of the last picture, opening with a slight overshoot
func wing(L: Node2D, k: String, sd: int, pad: Vector2, m: Color) -> void:
	var q: float = t - g.MORPH_B - 3
	if q <= 0: return
	var x := clampf(q / 30.0, 0, 1)
	var open := 1 + 2.2 * pow(x - 1, 3) + 1.2 * pow(x - 1, 2)
	var z := burstZ() / FULL
	var s := lerpf(.35, .86, open) * z
	var r := lerpf(1.5, .1, open) + .035 * sin(q * .07)
	var o: Vector2 = burstFoot() + (Vector2(300, 260) - g.kit_ab("morph_2")) * burstZ() + Vector2(sd * 16, 0)
	L.draw_set_transform_matrix(g.T * Transform2D(0, o) * Transform2D(0, Vector2(sd * s, s), 0, Vector2.ZERO) * Transform2D(r, Vector2.ZERO))
	L.draw_texture(tx[k], -SHOULDER - pad, Color(m.r, m.g, m.b, m.a * minf(1, q / 6.0)))
	L.draw_set_transform_matrix(g.T)

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	if s == 4:  # feathers falling, the near ones large and out of focus
		var q: float = t - g.MORPH_B
		for i in 15:
			var near := i >= 12
			var y := fposmod(hs(i + 13) * 640 + q * (2.6 if near else 1.0 + 1.1 * hs(i)), 660.0) - 60
			var x := hs(i + 3) * W + 34 * sin(t * .035 + i * 2)
			pic(L, "feather_%d" % (i % 2), Vector2(x, y), Vector2(1, .55 + .45 * sin(t * .05 + i)) * (2.4 if near else .35 + .4 * hs(i + 8)), col(Color.WHITE, (.28 if near else .95) * sm(4, 16, q)), sin(t * .035 + i * 2) * .7 + i)
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * (.55 if s == 4 else .9)))
	for m in [[g.MORPH_POSE, 9.0, .8], [g.MORPH_A, 12.0, 1.0], [g.MORPH_B, 22.0, 1.0]]:  # white at the cuts, fading softly
		var q: float = t - m[0]
		if q >= 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.93, 1, .97, a * m[2] * pow(1 - q / m[1], 1.7)))
	var shut: float = g.MORPH_A + 2 * g.MORPH_CUT + g.MORPH_HIT  # the helmet snaps shut
	if absf(t - shut) < 8: L.draw_rect(Rect2(0, 0, W, H), Color(.93, 1, .97, a * pow(1 - absf(t - shut) / 8.0, 1.4)))
	for m in [[g.MORPH_A, 6.0], [g.MORPH_B, 2.0]]:  # and swelling just before
		var q: float = m[0] - t
		if q > 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.93, 1, .97, a * (1 - q / m[1])))
	if s == 1:
		word(L, "แปลง", 66, 196, 78, Color.WHITE, g.MORPH_POSE + 20)
		word(L, "ร่าง!!", 66, 298, 98, c, g.MORPH_POSE + 36)
	if s == 4:
		word(L, F.nm, 54, 236, 64, c, g.MORPH_B + 26)
		var k := out(g.MORPH_B + 42, g.MORPH_B + 58)
		letters(L, String(g.SAVE.name), 58 - 30 * (1 - k), 306, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 58 - 50 * (1 - k), 346, 20, col(c2, k), 4)
	var bar := 46.0
	if s == 0: bar = H / 2 - 118 * out(2, 24)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint := "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#7f949c"), .8))

func letters(L: Node2D, s: String, x: float, y: float, size: int, m: Color, edge: int) -> void:
	L.draw_string_outline(g.FX, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(.01, .03, .04, m.a))
	L.draw_string(g.FX, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, m)

# a word that slams in, leaning, and settles
func word(L: Node2D, s: String, x: float, y: float, size: int, m: Color, t0: float) -> void:
	if t < t0: return
	var k := out(t0, t0 + 9)
	var z := 1 + 1.1 * (1 - k)
	var o: Vector2 = Vector2(x, y) + shake(t - t0 - 7, 5)
	L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z, z), -.16, o))
	L.draw_string_outline(g.FX, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 24, col(c.darkened(.55), .5 * k))
	letters(L, s, 0, 0, size, col(m, k), 12)
	L.draw_set_transform_matrix(g.T)
