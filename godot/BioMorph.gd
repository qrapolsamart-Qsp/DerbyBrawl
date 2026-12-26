extends "res://Morph.gd"
# The transformation of the living armour: he calls it, it hatches out of its shell, flies round him and slams onto his
# back; its cords wrap him and turn into a second skin, everything stops, and then the plates break out of him.
# Uses the big pictures of tools/cut_form_bio.py; Game.gd owns the clock and the sounds (bioStep).

const EGG := 48  # close to the shell while it beats
const SPREAD := 82  # and it opens
const LUNGE := 116
const SLAM := 132  # onto his back
const ARM := 172  # close-up: the cords run up his arm
const WRAP := 208  # on one knee
const SKIN := 238
const FACE := 268  # close-up: it closes over his face
const STILL := 304  # not a sound, no face
const HATCH := 334  # the plates break out
const BEAST := 374
const LAST_POSE := 418
const LAST := 528
const Z := .62
const SMALL := {last = .913, open = .913}  # these sheets were drawn a little larger
const INK := Color(.13, .15, .32)
const FOAM := Color(.8, 1, .97)
const EYE_AT := Vector2(62, -470)  # from his feet: the eyes of the crouching beast
const CORE_AT := Vector2(12, -470)  # the stone in his chest in the last picture

func shot() -> int:  # 0 call, 1 shell, 2 it opens, 3 lunge, 4 on his back, 5 arm, 6 kneeling, 7 skin, 8 face, 9 still, 10 hatching, 11 beast, 12 pose
	for i in 12:
		if t < [EGG, SPREAD, LUNGE, SLAM, ARM, WRAP, SKIN, FACE, STILL, HATCH, BEAST, LAST_POSE][i]: return i
	return 12

func start() -> int:  # when this shot began
	return [0, EGG, SPREAD, LUNGE, SLAM, ARM, WRAP, SKIN, FACE, STILL, HATCH, BEAST, LAST_POSE][shot()]

# ---- the camera
func zoom() -> float:
	var q := t - start()
	match shot():
		0: return Z * (.86 + .0016 * t)
		3: return Z * (.95 + .004 * q)
		4: return Z * (1.12 + .002 * q + .22 * exp(-q * .2))
		6: return Z * (1.18 + .003 * q)
		7: return Z * (1.42 + .003 * q + .12 * exp(-q * .3))
		9: return Z * (.92 + .0012 * q)
		10: return Z * (1.05 + .0008 * q + .35 * exp(-q * .2))
		11: return Z * (1.75 + .003 * q + .5 * exp(-q * .28))
	return Z * (.98 + .0003 * q + .22 * (1 - out(LAST_POSE, LAST_POSE + 16)))

func body() -> Vector2:  # where his feet are
	var z := zoom()
	var q := t - start()
	match shot():
		0: return Vector2(W / 2 - 170, H - 66)
		3: return Vector2(W / 2 + 80 - q * 2, H - 60)
		4: return Vector2(W / 2 + 50 + 26 * out(SLAM, SLAM + 10), H / 2 + 330 * z) + shake(q, 20)
		6: return Vector2(W / 2, H / 2 + 300 * z) + shake(q, 9)
		7: return Vector2(W / 2 + 10, H / 2 + 380 * z) + shake(q, 9)
		9: return Vector2(W / 2, H - 66)
		10: return Vector2(W / 2, H / 2 + 330 * z) + shake(q, 22)
		11: return Vector2(W / 2 - 60, H / 2 + 20) - Vector2(EYE_AT.x * .4, EYE_AT.y + 70) * z + shake(q, 14)
	return Vector2(W / 2 + 190 * sm(LAST_POSE + 8, LAST_POSE + 32), H - 62) + shake(q, 9)

func at(L: Node2D, k: String, o: Vector2, z: float, m := Color.WHITE, r := 0.0, s := Vector2.ONE) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(r, s * z * SMALL.get(k, 1.0), 0, o))
	L.draw_texture(x, -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# the creature, centred at o
func beast(L: Node2D, k: String, o: Vector2, z: float, m := Color.WHITE, r := 0.0, s := Vector2.ONE) -> void:
	var x: Texture2D = g.kit_tex("beast_" + k)
	L.draw_set_transform_matrix(g.T * Transform2D(r, s * z, 0, o))
	L.draw_texture(x, -x.get_size() / 2, Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# a living cord from p to q: thick at the root, a glint along it, still writhing
func cord(L: Node2D, p: Vector2, q: Vector2, w: float, seed: float, grown: float) -> void:
	if grown <= .02: return
	var n := (q - p).orthogonal().normalized()
	var len := p.distance_to(q)
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	var hi := PackedVector2Array()
	for i in 25:
		var u := i / 24.0
		var v := u * grown
		var c0 := p.lerp(q, v) + n * len * (.13 * sin(v * 5.5 + seed + t * .045) + .05 * sin(v * 13 - t * .09 + seed * 3)) * minf(1, v * 4)
		var hw := w * (1 - .92 * u)
		up.append(c0 + n * hw)
		dn.append(c0 - n * hw)
		hi.append(c0 + n * hw * .35)
	dn.reverse()
	up.append_array(dn)
	L.draw_polyline(up, col(Color(.03, .04, .1), 1), 5, true)
	L.draw_colored_polygon(up, col(INK.lightened(.08), 1))
	L.draw_polyline(hi, col(Color(.45, .55, .85), .8), maxf(1.5, w * .22), true)

func cords(L: Node2D, n: int, from: Vector2, spread: float, to: Vector2, t0: float, w: float) -> void:
	for i in n:
		var u := (i + .5) / n - .5
		cord(L, from + Vector2(0, u * spread), to + Vector2(hs(i + 3) * 260, u * spread * 1.5), w * (.6 + .7 * hs(i + 9)), i * 2.1, out(t0 + i * 2.5, t0 + 24 + i * 2.5))

func bubbles(L: Node2D, n: int, v: float, al: float) -> void:
	for i in n:
		var w := fposmod(t * v * (.5 + .8 * hs(i + 2)) + hs(i + 40), 1.0)
		var r := 2 + 9 * hs(i + 11) * hs(i + 12)
		var o := Vector2(hs(i + 7) * W + 14 * sin(t * .06 + i), H + 20 - w * (H + 60))
		L.draw_arc(o, r, 0, TAU, 18, col(FOAM, .55 * al), 1.5, true)
		L.draw_circle(o + Vector2(-r, -r) * .35, r * .22, col(Color.WHITE, .8 * al))

func beat(p: float) -> float:  # two knocks and a rest
	var q := fposmod(p, 1.0)
	return exp(-q * 9) + (.7 * exp(-(q - .28) * 9) if q > .28 else 0.0)

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var base := Color(.01, .045, .075)
	if s in [4, 6, 7]: base = Color(.015, .03, .085)
	if s == 9: base = Color(.004, .012, .022)
	if s in [10, 12]: base = Color(.012, .12, .14)
	L.draw_rect(Rect2(0, 0, W, H), col(base, 1))
	if s == 9: return
	for i in 2:
		var o := Vector2(t * (.8 if i == 0 else -.6) * (6.0 if s in [3, 5, 8, 11] else 1.0), t * (.8 + i) + i * 190)
		L.draw_texture_rect_region(tx.smoke, Rect2(0, 0, W, H), Rect2(o, Vector2(W, H) * (.62 - .2 * i)), col(Color(.1, .55, .75), .15 + .07 * i))
	if s in [0, 10, 12]:  # light falling through water
		for i in 6:
			var x := (hs(i + 3) * 1.3 - .15) * W + 30 * sin(t * .012 + i * 2)
			var w := 36 + 70 * hs(i + 8)
			L.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w * 2.2 - 150, H), Vector2(x - w - 150, H)]), col(Color(.3, .9, .9), .05 + .03 * sin(t * .05 + i)))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	var q := t - start()
	match shot():
		0:
			pic(L, "glow", o - Vector2(0, 260) * z, Vector2(3.6, 3.2), col(c, .3 * sm(4, 34)))
			var e := shell()
			pic(L, "glow", e, Vector2(3, 3), col(c, .6 * sm(12, 30)))
			pic(L, "rays", e, Vector2(.8, .8), col(c, .5 * sm(16, 34)), t * .01)
		1, 2:
			var k := beat(q / 24.0) if shot() == 1 else out(SPREAD, SPREAD + 12)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(6, 4.6), col(c, .3 + .3 * k))
			pic(L, "rays", Vector2(W / 2, H / 2), Vector2(1.8, 1.8) * (.9 + .15 * k), col(c, .35 + .35 * k), t * .006)
		3: streaks(L, 26, 40, .5)
		4:
			pic(L, "glow", o + Vector2(-90, -430) * z, Vector2(5, 4), col(c, .35 + .5 * exp(-q * .1)))
			pic(L, "rays", o + Vector2(-90, -430) * z, Vector2(1.6, 1.6), col(c, .7 * exp(-q * .05)), t * .006)
		5, 8:
			streaks(L, 26, 40, .45)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(5, 3), col(c, .4))
		6, 7:
			pic(L, "glow", o - Vector2(0, 280) * z, Vector2(5, 4), col(Color(.25, .35, 1), .45))
			pic(L, "glow", o - Vector2(0, 280) * z, Vector2(3, 3), col(c, .4 * beat(t / 22.0)))
		9: pic(L, "glow", o - Vector2(0, 330) * z, Vector2(3.4, 3.6), col(c, .1 + .3 * beat((q - 5) / 13.0 * .5) if q > 5 else .1))
		10, 11:
			var m := o - Vector2(0, 300) * z
			pic(L, "glow", m, Vector2(7, 5.4) * out(HATCH, HATCH + 10), col(c, .55))
			pic(L, "rays", m, Vector2(2.1, 2.1), col(c, .5 + .4 * exp(-q * .07)), t * .006)
			if shot() == 11: streaks(L, 20, 34, .4)
			for i in 3:
				var w := clampf((q - i * 7) / 30.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", m, Vector2(5, 5) * (1 - pow(1 - w, 2)), col(c2, .8 * (1 - w)))
		12:
			var k := out(LAST_POSE, LAST_POSE + 18)
			var m := o - Vector2(0, 260) * z
			pic(L, "glow", m, Vector2(6, 5) * k, col(c, .5))
			pic(L, "rays", m, Vector2(1.9, 1.9) * k, col(c, .55), t * .004)
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", o - Vector2(0, 6), Vector2(4.6, 1.25) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))
			for i in 26:  # sea water thrown up round him
				var w := fposmod(t * (.02 + .02 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(o.x + (hs(i + 30) - .5) * 620, H + 60 - w * (H + 160)), Vector2(.3 + .4 * hs(i), .5), col(c.lerp(FOAM, hs(i)), .4 * k * (1 - w)), -PI / 2)

func shell() -> Vector2:  # where it floats when he calls
	return Vector2(W / 2 + 200, lerpf(-160, 232, out(12, 34)) + 7 * sin(t * .12))

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	var q := t - start()
	var tr := Vector2(rnd2(), rnd2() * .5)
	match shot():
		0:
			pic(L, "glow", o, Vector2(2.2, .3), Color(0, 0, 0, .8 * a))
			at(L, "t_1", o, z, Color(.8, .95, 1))
			beast(L, "egg", shell(), .3 + .012 * beat(t / 22.0), Color.WHITE, .05 * sin(t * .07))
		1: beast(L, "egg", Vector2(W / 2, H / 2) + tr * 1.2, .82 + .0016 * q + .05 * beat(q / 9.0 * .38), Color.WHITE, .012 * sin(t * .4))
		2:
			var k := out(SPREAD, SPREAD + 13)
			beast(L, "spread", Vector2(W / 2, H / 2 + 26) + shake(q, 16), lerpf(.45, .84, k) + .0012 * q, Color(1, 1, 1).lerp(Color(2, 2.2, 2.2), exp(-q * .35)), .02 * sin(t * .1), Vector2(1 + .025 * sin(t * .22), 1))
		3:
			at(L, "t_1", o, z)
			var u := q / float(SLAM - LUNGE)
			beast(L, "lunge", Vector2(lerpf(-260, o.x - 150 * z, pow(u, 1.4)), lerpf(150, o.y - 440 * z, u)), .62, Color.WHITE, .12)
		4: at(L, "t_2", o + tr * 1.6, z, Color(1, 1, 1).lerp(Color(1.9, 2.2, 2.2), exp(-q * .35)))
		5, 8:
			var x: Texture2D = g.kit_tex("close_0" if shot() == 5 else "close_1")
			var zz := 1.22 + .0012 * q + .22 * exp(-q * .35)
			man(L, "close_0" if shot() == 5 else "close_1", x.get_size() / 2, Vector2(W / 2 + (30 - q * 1.2) * (1 if shot() == 5 else -1), H / 2) + tr * 1.5 + shake(q, 12), zz)
		6: at(L, "t_3", o + tr * 2, z)
		7: at(L, "t_4", o + tr * 2.4, z, Color(1, 1, 1).lerp(Color(1.7, 1.9, 2.2), exp(-q * .3)))
		9:
			pic(L, "glow", o, Vector2(1.8, .24), Color(0, 0, 0, .9 * a))
			at(L, "t_5", o, z, Color(.55, .65, .85))
		10: at(L, "t_6", o + tr * 1.8, z, Color(1, 1, 1).lerp(Color(2.4, 2.8, 2.8), exp(-q * .22)))
		11: at(L, "t_7", o + tr * .8, z, Color(1, 1, 1).lerp(Color(2, 2.2, 2.2), exp(-q * .4)))
		12:
			pic(L, "glow", o, Vector2(1.7, .22), Color(0, 0, 0, .8 * a))
			at(L, "last", o, z)
	match shot():  # its cords, in front of him
		2: cords(L, 7, Vector2(-30, H / 2), H * 1.1, Vector2(150, H / 2), SPREAD + 6, 9)
		4: cords(L, 5, o + Vector2(-190, -400) * z, 60, o + Vector2(40, -300) * z, SLAM + 6, 7)
		5: cords(L, 8, Vector2(-40, H / 2), 420, Vector2(360, H / 2), ARM + 2, 15)
		8:
			for i in 7: cord(L, Vector2(W + 40, 40 + i * 78), Vector2(W / 2 + 190 + 90 * hs(i), 120 + i * 50), 12 + 8 * hs(i), i * 1.7, out(FACE + 4 + i * 2, FACE + 30 + i * 2))

# splinters of shell flying outwards
func splinters(L: Node2D, o: Vector2, q: float, n: int, v: float) -> void:
	for i in n:
		var an := hs(i) * TAU
		var r := (40 + 420 * hs(i + 20)) * (1 - exp(-q * v))
		var p := o + Vector2(cos(an), sin(an) * .85) * r + Vector2(0, q * q * .06)
		var k := (7 + 20 * hs(i + 5)) * clampf(1.6 - q / 30.0, 0, 1)
		if k <= .5: continue
		var d := Vector2.from_angle(an + q * .18 * (hs(i + 2) - .5) * 3)
		var ps := PackedVector2Array([p + d * k, p + d.orthogonal() * k * .4, p - d * k * .7, p - d.orthogonal() * k * .3])
		L.draw_colored_polygon(ps, col(Color(.42, .7, .88), 1))
		L.draw_polyline(ps, col(Color(.85, .97, 1), .9), 2, true)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	var q := t - start()
	match shot():
		0:
			bubbles(L, 26, .006, .8)
			var k := sm(22, 40)
			pic(L, "glow", shell() + Vector2(24, 8), Vector2(.8, .8), col(c, k * (.5 + .4 * beat(t / 22.0))))
		1:
			var k := beat(q / 9.0 * .38)
			pic(L, "glow", Vector2(W / 2 + 96, H / 2 + 26), Vector2(2.2, 2.2), col(c, .35 + .5 * k))
			pic(L, "flare", Vector2(W / 2 + 96, H / 2 + 26), Vector2(1.4, .9) * (.4 + .6 * k), col(FOAM, .8))
		2:
			splinters(L, Vector2(W / 2, H / 2), q, 34, .09)
			pic(L, "flare", Vector2(W / 2 - 4, H / 2 - 6), Vector2(1.7, 1) * (.7 + .3 * sin(t * .5)), col(c2, .9))
		4: blast(L, o + Vector2(-110, -430) * z, q, 5)
		6, 7: bubbles(L, 22, .01, .7)
		8:
			var k := sin(clampf((q - 12) / 22.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(W / 2 + 150, H / 2 - 40), Vector2(1.3, .8) * k, col(c, k))
		10:
			splinters(L, o - Vector2(0, 320) * z, q, 44, .07)
			blast(L, o - Vector2(0, 320) * z, q, 21)
		11:
			var k := sin(clampf((q - 8) / 26.0, 0, 1) * PI)
			if k > 0:
				pic(L, "flare", o + EYE_AT * z, Vector2(2, 1) * k, col(c, k))
				pic(L, "glow", o + EYE_AT * z, Vector2(.8, .6) * k, col(c2, .7 * k))
		12:
			bubbles(L, 34, .008, 1)
			var k := sin(clampf((q - 30) / 24.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", o + CORE_AT * z, Vector2(1.5, 1) * k, col(c2, k))

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * (.5 if s in [10, 12] else .9)))
	var calm: float = .35 if g.SAVE.calm else 1.0
	for m in [[EGG, 6.0, .4], [SPREAD, 10.0, .9], [LUNGE, 5.0, .4], [SLAM, 10.0, .95], [ARM, 8.0, .7], [WRAP, 7.0, .6], [SKIN, 7.0, .5], [FACE, 8.0, .8], [HATCH, 18.0, 1.0], [BEAST, 8.0, .8], [LAST_POSE, 11.0, .9]]:
		var q: float = t - m[0]
		if q >= 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.88, 1, .98, a * m[2] * pow(1 - q / m[1], 1.6) * calm))
	if s == 11:
		word(L, "แปลง", 50, 190, 82, Color.WHITE, BEAST + 6)
		word(L, "ร่าง!!", 640, 440, 100, c, BEAST + 15)
	if s == 12:
		word(L, F.nm, 40, 230, 54, c, LAST_POSE + 20)
		var k := out(LAST_POSE + 36, LAST_POSE + 52)
		letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 300, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 50 - 50 * (1 - k), 340, 20, col(c2, k), 4)
	var bar := 46.0
	if s == 0: bar = 46 + 90 * (1 - out(0, 14))
	if s == 9: bar = 46 + 36 * sm(STILL, STILL + 8)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#7f949c"), .8))
