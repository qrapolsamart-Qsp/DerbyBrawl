extends "res://Morph.gd"
# The transformation of the golden hair: he strains in the dark while stones lift off the ground, the gold flickers
# through his hair, everything falls silent, and then the power bursts out of him in a column of golden flame.
# Uses the big pictures of tools/cut_form_gold.py; Game.gd owns the clock and the sounds (goldStep).

const RAGE := 58  # closer; the gold comes and goes
const FLICK := [[84, 88], [102, 108], [118, 128], [138, 170]]  # when the hair is half gold
const HUSH := 160
const BURST := 174
const EYE := 272
const LAST_POSE := 316
const LAST := 424
const Z := .62
const EYE_AT := Vector2(72, -502)  # from his feet, in the big pictures
const DEEP := Color(1, .55, .1)
const HOT := Color(1, .96, .75)

func shot() -> int:  # 0 dark, 1 rage, 2 silence, 3 burst, 4 eyes, 5 pose
	for i in 5:
		if t < [RAGE, HUSH, BURST, EYE, LAST_POSE][i]: return i
	return 5

func flick() -> float:  # frames since the gold last flared up, or -1
	for f in FLICK:
		if t >= f[0] and t < f[1]: return t - f[0]
	return -1.0

# ---- the camera
func zoom() -> float:
	match shot():
		0: return Z * (.92 + .0022 * t)
		1: return Z * (1.45 + .0035 * (t - RAGE) + (.05 if flick() >= 0 else 0.0))
		2: return Z * (2.3 + .004 * (t - HUSH))
		3: return Z * (lerpf(.8, .98, sm(BURST + 14, EYE)) + .5 * exp(-(t - BURST) * .22))
		4: return Z * (3.1 + .003 * (t - EYE) + .7 * exp(-(t - EYE) * .3))
	return Z * (.98 + .0003 * (t - LAST_POSE) + .22 * (1 - out(LAST_POSE, LAST_POSE + 16)))

func body() -> Vector2:  # where his feet are
	var z := zoom()
	match shot():
		0: return Vector2(W / 2, H / 2 + 330 * z)
		1:
			var f := flick()
			return Vector2(W / 2 - 14, H / 2 + 440 * z) + (shake(f, 9) if f >= 0 else Vector2.ZERO)
		2: return Vector2(W / 2, H / 2) - Vector2(EYE_AT.x - 20, EYE_AT.y + 40) * z
		3: return Vector2(W / 2, H - 74) + shake(t - BURST, 24) + Vector2(rnd2(), rnd2()) * 2.4 * (1 - sm(BURST + 40, EYE))
		4: return Vector2(W / 2 - 10 + (t - EYE) * .8, H / 2 + 26) - EYE_AT * z
	return Vector2(W / 2 + 190 * sm(LAST_POSE + 8, LAST_POSE + 32), H - 62) + shake(t - LAST_POSE, 8)

func at(L: Node2D, k: String, o: Vector2, z: float, m := Color.WHITE) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z, z), 0, o))
	L.draw_texture(x, -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# the golden flame round him: eight pictures at a quarter of the size of the big ones, one melting into the next
func flame(L: Node2D, k: String, o: Vector2, z: float, al: float, s := Vector2.ONE) -> void:
	var f := fposmod(t * .3, 8.0)
	var i := int(f)
	for q in [[i, 1 - (f - i)], [(i + 1) % 8, f - i]]:
		var n := "%s_%d" % [k, q[0]]
		L.draw_set_transform_matrix(g.T * Transform2D(0, s * z * 4, 0, o))
		L.draw_texture(g.kit_tex(n), -g.kit_ab(n), Color(1, 1, 1, a * al * q[1]))
	L.draw_set_transform_matrix(g.T)

func bolt(L: Node2D, p: Vector2, q: Vector2, seed: float, w: float, al: float) -> void:
	var ps := PackedVector2Array()
	var n := (q - p).orthogonal().normalized()
	for i in 9:
		var u := i / 8.0
		ps.append(p.lerp(q, u) + n * (hs(seed + i * 3.7) - .5) * p.distance_to(q) * .34 * sin(u * PI))
	L.draw_polyline(ps, col(DEEP, .35 * al), w * 4, true)
	L.draw_polyline(ps, col(c, .7 * al), w * 1.8, true)
	L.draw_polyline(ps, col(HOT, al), w * .8, true)

func bolts(L: Node2D, n: int, z: float, al: float) -> void:  # crackling over his body
	var o := body()
	var k := floorf(t / 3.0)
	for i in n:
		if hs(k * 7 + i) < .4: continue
		var p := o + Vector2((hs(k + i * 5) - .5) * 420, -40 - hs(k * 3 + i) * 560) * z
		var an := hs(k * 5 + i * 9) * TAU
		bolt(L, p, p + Vector2(cos(an), sin(an)) * (90 + 170 * hs(k + i)) * z, k * 11 + i * 17, 2.6 * maxf(1, z), al)

# stones that lift off the ground; v: how fast
func stones(L: Node2D, n: int, v: float, al: float) -> void:
	for i in n:
		var w := fposmod(t * v * (.5 + .8 * hs(i + 2)) + hs(i + 40), 1.0)
		var o := Vector2(hs(i + 7) * W, H + 20 - w * (H + 60))
		if absf(o.x - W / 2) < 90: o.x += 180 * signf(o.x - W / 2 + .1)
		var r := (4 + 13 * hs(i + 11)) * (1 + .4 * w)
		var ps := PackedVector2Array()
		for j in 6: ps.append(o + Vector2.from_angle(j * TAU / 6 + t * .02 * (hs(i) - .5) * 4 + i) * r * (.65 + .5 * hs(i * 7 + j)))
		var m := al * minf(1, minf(w * 6, (1 - w) * 5))
		L.draw_colored_polygon(ps, col(Color(.2, .17, .2), m))
		L.draw_line(ps[0], ps[1], col(DEEP.lerp(HOT, .3), m * .9), 2)
		L.draw_line(ps[1], ps[2], col(DEEP, m * .7), 2)

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var base := Color(.02, .03, .075)
	if s == 1: base = base.lerp(Color(.1, .06, .04), sm(RAGE, HUSH))
	if s == 2: base = Color.BLACK
	if s >= 3: base = Color(.13, .075, .02)
	L.draw_rect(Rect2(0, 0, W, H), col(base, 1))
	if s == 2: return
	for i in 2:
		var o := Vector2(t * (.7 if i == 0 else -.5), t * (1.2 + i) * (6.0 if s >= 3 else 1.0) + i * 190)
		L.draw_texture_rect_region(tx.smoke, Rect2(0, 0, W, H), Rect2(o, Vector2(W, H) * (.62 - .2 * i)), col(Color(.3, .45, 1) if s == 0 else Color(1, .65, .2), .13 + .06 * i))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			pic(L, "glow", o - Vector2(0, 260) * z, Vector2(3.4, 3.4), col(Color(.25, .45, 1), .38 * sm(4, 34)))
			pic(L, "glow", o, Vector2(4.4, .5), col(DEEP, .5 * sm(30, 56)))
		1:
			var f := flick()
			pic(L, "glow", o, Vector2(6, 1.2), col(DEEP, .7))
			if f >= 0:
				var k := .55 + .45 * exp(-f * .12)
				pic(L, "glow", o - Vector2(0, 330) * z, Vector2(5, 5), col(DEEP, .6 * k))
				flame(L, "aura_a", o, z, k, Vector2(1, .85))
		3:
			var q := t - BURST
			var k := out(BURST, BURST + 12)
			pic(L, "glow", o - Vector2(0, 220) * z, Vector2(8, 6) * k, col(DEEP, .55))
			pic(L, "rays", o - Vector2(0, 260) * z, Vector2(2.2, 2.2) * k, col(c, .55 + .4 * exp(-q * .06)), t * .006)
			for u in [[1.6, .2], [.9, .28], [.4, .42]]:  # the column that shoots up out of him
				var w: float = 330 * u[0] * k * (1 + .06 * sin(t * .9)) * (1 - .45 * sm(BURST + 40, EYE))
				L.draw_texture_rect(tx.glow, Rect2(o.x - w, -H * .8, w * 2, H * 2.4), false, col(DEEP.lerp(HOT, 1 - u[0] * .55), u[1] * k))
			for i in 26:
				var w := fposmod(t * (.035 + .03 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(o.x + (hs(i + 30) - .5) * 760, H + 120 - w * (H + 260)), Vector2(.35 + .5 * hs(i), .55), col(HOT, .5 * k), -PI / 2)
			for i in 3:
				var w := clampf((q - i * 8) / 32.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", o, Vector2(5.6, 1.5) * (1 - pow(1 - w, 2)), col(HOT, .95 * (1 - w)))
			flame(L, "aura_a", o, z, 1.0, Vector2(1.45, 1.35) * lerpf(.5, 1, k))
			flame(L, "aura_a", o, z, 1.0)
		4:
			for i in 30:
				var w := fposmod(t * (.05 + .04 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(hs(i + 30) * W, H + 160 - w * (H + 320)), Vector2(.6 + .7 * hs(i), .7), col(c.lerp(HOT, hs(i + 3)), .55), -PI / 2)
			flame(L, "aura_a", o, z, .8)
		5:
			var k := out(LAST_POSE, LAST_POSE + 18)
			pic(L, "glow", o - Vector2(0, 250) * z, Vector2(6, 5) * k, col(DEEP, .5))
			pic(L, "rays", o - Vector2(0, 300) * z, Vector2(1.8, 1.8) * k, col(c, .5), t * .004)
			for i in 6: flame(L, "aura_b", Vector2(-40 + i * 208.0, H + 150), .5 + .1 * hs(i), .3 * out(LAST_POSE + i * 2, LAST_POSE + 26 + i * 2))
			flame(L, "aura_b", o, z * lerpf(.6, 1.0, k), 1.0)

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			pic(L, "glow", o, Vector2(2.2, .3), Color(0, 0, 0, .8 * a))
			stones(L, 12, .004, sm(20, 50))
			at(L, "t_0", o + Vector2(rnd2(), 0) * 1.3 * sm(16, 50), z, Color(.62, .7, .95))
		1:
			var f := flick()
			stones(L, 22, .011, 1)
			var j := Vector2(rnd2(), rnd2() * .5) * (1.6 + 1.6 * sm(RAGE, HUSH))
			if f < 0: at(L, "t_0", o + j, z, Color(.8, .8, .92))
			else: at(L, "t_1", o + j, z, Color(1, 1, 1).lerp(Color(1.9, 1.7, 1.2), exp(-f * .4)))
		2: at(L, "t_1", o, z, Color(.34, .3, .36))
		3:
			stones(L, 26, .03, 1 - sm(EYE - 30, EYE))
			var w := exp(-(t - BURST) * .14)
			at(L, "t_2", o + Vector2(rnd2(), rnd2()) * 1.5, z, Color(1 + 1.6 * w, 1 + 1.4 * w, 1 + w))
		4: at(L, "t_2", o, z)
		5:
			pic(L, "glow", o, Vector2(1.7, .22), Color(0, 0, 0, .8 * a))
			at(L, "t_3", o, z)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			if t > 34: bolts(L, 2, z, .7)
		1:
			var f := flick()
			bolts(L, 4 if f < 0 else 9, z, 1)
			if f >= 0: pic(L, "glow", o - Vector2(0, 560) * z, Vector2(2.6, 1.8), col(c, .6 * exp(-f * .2)))
		2:  # one drop of light in the dark
			var k := sin(clampf((t - HUSH - 2) / 11.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", o + EYE_AT * z, Vector2(1.1, .6) * k, col(Color(.5, 1, .7), k))
		3:
			bolts(L, 9, z, 1)
			var q := t - BURST
			for i in 40:
				var an := hs(i) * TAU
				var r := (30 + 26 * hs(i + 20)) * q
				if r < 900: pic(L, "streak", o - Vector2(0, 260) * z + Vector2(cos(an), sin(an)) * r, Vector2(.5, .7), col(HOT.lerp(c, hs(i + 9)), clampf(1.5 - q / 20.0, 0, 1)), an)
			flame(L, "aura_a", o + Vector2(0, 26), z, .16, Vector2(1.1, .8))
		4:
			var k := sin(clampf((t - EYE - 8) / 24.0, 0, 1) * PI)
			if k > 0:
				pic(L, "flare", o + EYE_AT * z, Vector2(1.9, 1) * k, col(Color(.45, 1, .65), k))
				pic(L, "glow", o + EYE_AT * z, Vector2(.7, .7) * k, col(Color(.3, 1, .5), .8 * k))
			bolts(L, 5, z * .6, .9)
		5: bolts(L, 5, z, .9)

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * (.5 if s in [3, 5] else .9)))
	var calm: float = .35 if g.SAVE.calm else 1.0
	for m in [[RAGE, 7.0, .4], [FLICK[0][0], 5.0, .45], [FLICK[1][0], 5.0, .45], [FLICK[2][0], 5.0, .5], [FLICK[3][0], 6.0, .5], [BURST, 20.0, 1.0], [EYE, 8.0, .8], [LAST_POSE, 10.0, .9]]:
		var q: float = t - m[0]
		if q >= 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(1, .97, .86, a * m[2] * pow(1 - q / m[1], 1.6) * calm))
	if s == 3:
		word(L, "แปลง", 50, 190, 82, Color.WHITE, BURST + 18)
		word(L, "ร่าง!!", 650, 300, 100, c, BURST + 30)
	if s == 5:
		word(L, F.nm, 40, 230, 60, c, LAST_POSE + 20)
		var k := out(LAST_POSE + 36, LAST_POSE + 52)
		letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 300, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 50 - 50 * (1 - k), 340, 20, col(c2, k), 4)
	var bar := 46.0
	if s == 0: bar = 46 + 90 * (1 - out(0, 14))
	if s == 2: bar = 46 + 70 * sm(HUSH, HUSH + 8)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#a09880"), .8))
