extends "res://Morph.gd"
# The transformation of the fire bird: the boy has carried an old iron box to the river port. He tears its chain off,
# the armour rises out of it as a metal bird, circles the moon, falls apart and closes round him.
# Uses the big pictures of tools/cut_form_bird.py; Game.gd owns the clock and the sounds (birdStep).

const KNEEL := 54  # the box is down, his hand on the ring
const GRIP := 90  # close-up: the chain drawn tight
const PULL := 122  # it comes off
const WAKE := 158  # the metal bird stands up out of the box
const SOAR := 202  # and flies
const FLOAT := 242  # it bursts over him; the plates circle him
const LEGS := 288
const CHEST := 314
const HELM := 342
const FACE := 374  # close-up: the eyes
const BLAZE := 410  # wings open, everything burns
const LAST := 532
const Z := .66
const FLOOR := 478.0
const PARTS := ["part_body", "part_wing_l", "part_wing_r", "part_arm_l", "part_arm_r", "part_helmet"]
const FIRE := [Color(1, .2, .05), Color(1, .5, .1), Color(1, .82, .3)]

func shot() -> int:  # -1 is the close-up of the chain, between 1 and 2
	if t >= GRIP and t < PULL: return -1
	return _shot()

func _shot() -> int:  # 0 the box on his back, 1 kneeling, 2 pull, 3 bird wakes, 4 soars, 5 floats, 6 legs, 7 chest, 8 helmet, 9 face, 10 ablaze
	for i in 10:
		if t < [KNEEL, PULL, WAKE, SOAR, FLOAT, LEGS, CHEST, HELM, FACE, BLAZE][i]: return i
	return 10

func start() -> int:
	if shot() < 0: return GRIP
	return [0, KNEEL, PULL, WAKE, SOAR, FLOAT, LEGS, CHEST, HELM, FACE, BLAZE][shot()]

func at(L: Node2D, k: String, o: Vector2, z: float, r := 0.0, s := Vector2.ONE, m := Color.WHITE, mid := false) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(r, s * z, 0, o))
	L.draw_texture(x, -x.get_size() / 2 if mid else -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# flames standing on the line y, between x0 and x1 (additive layers only)
func flames(L: Node2D, x0: float, x1: float, y: float, h: float, n: int, al: float) -> void:
	for i in n:
		var u := fposmod(t * (.022 + .02 * hs(i)) + hs(i + 40), 1.0)
		var x := lerpf(x0, x1, hs(i + 80)) + sin(t * .11 + i * 2.0) * 16 * u
		var w := sin(u * PI)
		pic(L, "glow", Vector2(x, y - u * h * (.5 + .7 * hs(i + 9))), Vector2(.34, .8 + .7 * u) * (1.25 - .7 * u), col(FIRE[i % 3], al * w))

func embers(L: Node2D, n: int, al: float, spd := 1.0) -> void:
	for i in n:
		var u := fposmod(t * (.004 + .006 * hs(i)) * spd + hs(i + 12), 1.0)
		var o := Vector2(hs(i + 5) * W + sin(t * .04 + i) * 30, H + 10 - u * (H + 40))
		pic(L, "glow", o, Vector2(.07, .07) * (.6 + hs(i + 2)), col(FIRE[1 + i % 2], al * sin(u * PI)))

func feathers(L: Node2D, n: int, al: float, o: Vector2, far: float, q: float) -> void:  # burning feathers, thrown out from o and sinking
	for i in n:
		var u := clampf(q / (70.0 + 60 * hs(i + 3)), 0, 1)
		if u >= 1: continue
		var d := Vector2.from_angle(hs(i + 20) * TAU) * far * (.3 + .8 * hs(i + 8)) * (1 - pow(1 - u, 3))
		pic(L, "feather_0", o + d + Vector2(sin(t * .08 + i) * 22, 150 * u * u), Vector2(.8, .8) * (.6 + .6 * hs(i + 1)), col(FIRE[i % 3], al * (1 - u * u)), hs(i) * TAU + t * .03 * (1 if i % 2 == 0 else -1))

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_rect(Rect2(0, 0, W, H), col(Color(.035, .035, .075) if s < 9 else Color(.12, .02, .01), 1))
	if s >= 9 or s < 0: return
	var sky := s >= 4
	for i in 40:
		var o := Vector2(hs(i) * W, hs(i + 50) * H)
		if sky or o.y < 300: L.draw_circle(o, 1 + 1.3 * hs(i + 7), col(Color(1, .92, .8), .25 + .35 * absf(sin(t * .05 + i))))
	if s == 4: L.draw_circle(Vector2(480, 250), 165, col(Color(1, .9, .72), 1))
	if s < 4:  # the port: warehouses, a crane, the river
		for i in 7:
			var x := i * 150.0 - 40 - t * .1
			var h := 100 + 70 * hs(i + 31)
			L.draw_colored_polygon(PackedVector2Array([Vector2(x, 430), Vector2(x, 420 - h), Vector2(x + 75, 384 - h), Vector2(x + 150, 420 - h), Vector2(x + 150, 430)]), col(Color(.075, .065, .11).lightened(.03 * hs(i)), 1))
			if hs(i + 3) > .35: L.draw_rect(Rect2(x + 48, 446 - h, 22, 26), col(Color(1, .66, .25), .7))
		var k := col(Color(.055, .05, .085), 1)
		for l in [[800, 430, 800, 120, 9], [830, 430, 806, 120, 6], [800, 150, 560, 96, 7], [800, 120, 900, 150, 7], [600, 104, 600, 210, 2]]: L.draw_line(Vector2(l[0], l[1]), Vector2(l[2], l[3]), k, l[4])
		L.draw_rect(Rect2(0, 430, W, 110), col(Color(.1, .085, .12), 1))
		L.draw_rect(Rect2(0, 430, W, 4), col(Color(.27, .2, .24), 1))
		for i in 6: L.draw_rect(Rect2(i * 190 - 60, 462 + 26 * (i % 2), 120, 2), col(Color(.05, .04, .07), 1))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	match shot():
		-1:
			streaks(L, 22, 34, .4)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(5, 3), col(FIRE[0], .3 + .3 * q / 32.0))
		0: pic(L, "glow", Vector2(480, 300), Vector2(4, 2.6), col(c, .16 + .05 * sin(t * .2)))
		1: pic(L, "glow", Vector2(300, 390), Vector2(2.6, 2), col(c, .2 + .5 * q / 38.0))
		2:
			pic(L, "rays", Vector2(300, 380), Vector2(1.5, 1.5), col(FIRE[1], .8 * sm(PULL + 4, PULL + 12)), t * .01)
			pic(L, "glow", Vector2(300, 360), Vector2(4.5, 4), col(FIRE[0], .6 * sm(PULL + 3, PULL + 8)))
		3:
			pic(L, "rays", Vector2(480, 330), Vector2(1.9, 1.9), col(FIRE[1], .8), t * .006)
			pic(L, "glow", Vector2(480, 330), Vector2(6, 5), col(FIRE[0], .6))
			flames(L, 250, 710, 470, 330, 60, .75)
		4:
			for i in 7:  # the trail of fire behind it
				var o := birdAt(t - 2 - i * 2.2)
				pic(L, "glow", o, Vector2(2.4, 2) * (1 - i * .1), col(FIRE[i % 3], .5 - i * .05))
		5, 6, 7, 8:
			var k := .5 + .16 * (shot() - 5)
			pic(L, "glow", Vector2(480, 270), Vector2(5.5, 4.6), col(c, .5 * k))
			pic(L, "rays", Vector2(480, 270), Vector2(1.8, 1.8), col(c, .75 * k), t * .006)
			flames(L, 230, 730, 560, 420, 40, .45 * k + .1)
		9:
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(6, 4), col(FIRE[0], .6))
			flames(L, 0, W, 600, 560, 60, .5)
		10:
			var k := out(BLAZE, BLAZE + 16)
			var o := foot() - Vector2(0, 250)
			pic(L, "glow", o, Vector2(7, 6) * k, col(FIRE[0], .55))
			pic(L, "rays", o, Vector2(2.1, 2.1) * k, col(FIRE[1], .75), t * .004)
			flames(L, 0, W, 590, 420, 54, .4)
			for sd in [-1, 1]:  # wings of light, larger than the screen
				for j in 3: pic(L, "wing_glow", o + Vector2(sd * (190 + 26 * j) * k, -60 - 10 * j), Vector2(sd * (1.25 - .22 * j), 1.25 - .22 * j) * (.3 + .7 * k), col(FIRE[j], .38), sd * (.5 * (1 - k) + .05 * sin(t * .07 + j)))
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", foot(), Vector2(4.8, 1.25) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))

func foot() -> Vector2:
	return Vector2(480 + 175 * sm(BLAZE + 14, BLAZE + 40), FLOOR + 12)

func birdAt(v: float) -> Vector2:  # up from the left, over the moon
	var u := (v - SOAR) / float(FLOAT - SOAR)
	return Vector2(lerpf(-120, 1010, u), 270 + 230 * pow(1 - u, 2.2) - 90 * sin(u * PI) - 60 * u)

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var tr := Vector2(rnd2(), rnd2() * .5)
	var side := Vector2(640, FLOOR)
	match shot():
		-1:
			var x: Texture2D = g.kit_tex("close_0")
			man(L, "close_0", x.get_size() / 2, Vector2(W / 2 - 70 - q * .5, H / 2 + 6) + tr * (1 + q * .12), .86 + .0022 * q)
		0:
			var o := Vector2(500, FLOOR + 24)
			pic(L, "glow", o, Vector2(2, .28), Color(0, 0, 0, .8 * a))
			at(L, "e_1", o, Z * (1.02 + .0013 * t))
		1:
			_box(L, "box_0", 1 + q * .06)
			pic(L, "glow", side, Vector2(2.2, .28), Color(0, 0, 0, .8 * a))
			at(L, "e_2", side + tr * q * .04, Z * 1.02)
		2:
			_box(L, "box_0" if q < 5 else "box_1", 4 * exp(-q * .1))
			pic(L, "glow", side, Vector2(2.2, .28), Color(0, 0, 0, .8 * a))
			at(L, "e_3", side + shake(q - 5, 8), Z * (1.02 + .1 * exp(-q * .25)))
			if q >= 5: at(L, "chain", Vector2(480 + q * 11, 250 - q * 9 + q * q * .34), .62, q * .19, Vector2.ONE, Color.WHITE, true)
		3:
			var u := out(WAKE, WAKE + 24)
			pic(L, "glow", Vector2(480, 486), Vector2(3, .34), Color(0, 0, 0, .8 * a))
			at(L, "box_1", Vector2(480, 512), .6, 0, Vector2.ONE, Color(.6, .5, .5))
			# it comes up out of the box: only what is above the rim shows
			var x: Texture2D = g.kit_tex("bird_0")
			var z := lerpf(.5, .74, u)
			var top := lerpf(400, 48, u)
			var h := minf(x.get_height(), maxf(1, (lerpf(410, 470, u) - top) / z))
			L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z, z), 0, Vector2(480, top) + tr * 2 * (1 - u)))
			L.draw_texture_rect_region(x, Rect2(-x.get_width() / 2.0, 0, x.get_width(), h), Rect2(0, 0, x.get_width(), h), Color(1, 1, 1, a).lerp(Color(2.6, 1.5, .8, a), 1 - u))
			L.draw_set_transform_matrix(g.T)
		4:
			var o := birdAt(t)
			var d := birdAt(t + 1) - o
			var beat := sin(t * .55)
			at(L, "bird_1", o, .62 + .3 * q / 40.0, d.angle() * .5, Vector2(1, 1 + .1 * beat), Color.WHITE, true)
		5, 6, 7, 8:
			var s := shot()
			var o := Vector2(480, 500 - 10 * sin(t * .07) - 18 * sm(FLOAT, FLOAT + 30))
			var hit := exp(-q * .28) if s > 5 else 0.0
			var left := PARTS.slice([0, 0, 3, 5][s - 5])  # what has not reached him yet
			if s == 8: left = []
			for i in left.size(): _part(L, left[i], i, left.size(), o - Vector2(0, 230), false)
			at(L, ["e_4", "e_5", "e_6", "e_7"][s - 5], o + shake(q if s > 5 else 99.0, 9), Z * (1.02 + .08 * hit), 0, Vector2.ONE, Color.WHITE.lerp(Color(2.6, 1.9, 1.2), hit))
			for i in left.size(): _part(L, left[i], i, left.size(), o - Vector2(0, 230), true)
			# the next plates close in just before the change
			if s == 6: at(L, "part_body", o - Vector2(0, 200), Z * lerpf(2.6, .95, pow(q / 26.0, 2)), 0, Vector2.ONE, Color(1.4, 1.2, 1, .9 * sm(LEGS + 12, CHEST - 2)), true)
			if s == 7:
				var u := pow(sm(CHEST + 10, HELM), 2)
				for sd in [-1, 1]: at(L, "part_wing_l" if sd < 0 else "part_wing_r", o + Vector2(sd * lerpf(420, 90, u), -230), Z * .95, sd * .9 * (1 - u), Vector2.ONE, Color.WHITE, true)
				at(L, "part_helmet", o - Vector2(0, lerpf(640, 420, u)), Z, 0, Vector2.ONE, Color.WHITE, true)
		9:
			var x: Texture2D = g.kit_tex("close_1")
			man(L, "close_1", x.get_size() / 2, Vector2(W / 2 - 20 - q * .7, H / 2 + 26) + tr + shake(q, 14), 1.02 + .002 * q + .2 * exp(-q * .35))
		10:
			var o := foot() + shake(q, 15)
			pic(L, "glow", o, Vector2(2.6, .3), Color(0, 0, 0, .8 * a))
			at(L, "e_8", o, Z * (1.12 + .0004 * q + .24 * (1 - out(BLAZE, BLAZE + 12))))

func _box(L: Node2D, k: String, jit: float) -> void:
	var o := Vector2(290, FLOOR + 4) + Vector2(rnd2(), rnd2() * .6) * jit
	pic(L, "glow", o, Vector2(2.4, .3), Color(0, 0, 0, .8 * a))
	at(L, k, o, .5 if k == "box_0" else .56)

func _part(L: Node2D, k: String, i: int, n: int, o: Vector2, near: bool) -> void:
	var an := i * TAU / n + (t - FLOAT) * .07
	if (sin(an) > 0) != near: return
	var r := lerpf(640, 285, out(FLOAT, FLOAT + 26))
	at(L, k, o + Vector2(cos(an) * r, sin(an) * r * .3), Z * (.62 if k == "part_body" else .9) * (1 + .22 * sin(an)), .3 * sin(t * .06 + i), Vector2.ONE, Color.WHITE if near else Color(.66, .5, .5), true)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var s := shot()
	embers(L, 26 if s < 3 else 50, .8, 1.0 if s < 3 else 2.4)
	match s:
		1:  # light leaks out of the seams
			for i in 5: pic(L, "flare", Vector2(200 + 45 * i, 330 + 26 * hs(i)), Vector2(.5, .3) * (.6 + .5 * absf(sin(t * .3 + i * 2))), col(FIRE[2], q / 38.0))
		2:
			blast(L, Vector2(300, 370), q - 5, 3)
			flames(L, 220, 390, 440, 460 * sm(PULL + 4, PULL + 14), 44, .85 * sm(PULL + 4, PULL + 9))
		3: flames(L, 330, 640, 520, 170, 26, .55)
		4: feathers(L, 26, .9, birdAt(t - 6), 260, q + 14)
		5:
			blast(L, Vector2(480, 200), q, 4)
			feathers(L, 44, 1, Vector2(480, 200), 560, q)
		6: blast(L, Vector2(480, 430), q, 5)
		7: blast(L, Vector2(480, 290), q, 9)
		8:
			blast(L, Vector2(480, 250), q, 12)
			var k := sin(clampf((q - 12) / 16.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(486, 130), Vector2(1.4, 1) * k, col(FIRE[2], k))
		9:
			var k := sin(clampf((q - 8) / 22.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(W / 2 + 178, H / 2 - 74), Vector2(1.9, 1) * k, col(FIRE[2], k))
		10:
			blast(L, foot() - Vector2(0, 240), q, 6)
			feathers(L, 60, 1, foot() - Vector2(0, 260), 640, q)

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * .55))
	var calm: float = .35 if g.SAVE.calm else 1.0
	for m in [[KNEEL, 5.0, .25], [PULL + 5, 10.0, .9], [WAKE, 6.0, .5], [SOAR, 7.0, .6], [FLOAT, 9.0, .8], [LEGS, 6.0, .5], [CHEST, 7.0, .6], [HELM, 8.0, .7], [FACE, 6.0, .5], [BLAZE, 15.0, 1.0]]:
		var f: float = t - m[0]
		if f >= 0 and f < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(1, .93, .82, a * m[2] * pow(1 - f / m[1], 1.6) * calm))
	if s == 0: word(L, "แบกมานานละ...", 90, 180, 46, Color.WHITE, 12)
	if s == 2: word(L, "ปลดโซ่!!", 90, 190, 92, FIRE[2], PULL + 6)
	if s == 3: word(L, "ตื่นได้แล้ว!!", 632, 250, 50, Color.WHITE, WAKE + 16)
	if s == 8:
		word(L, "แปลง", 60, 200, 78, Color.WHITE, HELM + 4)
		word(L, "ร่าง!!", 690, 430, 96, c, HELM + 10)
	if s == 10:
		word(L, F.nm, 36, 230, 56, Color.WHITE, BLAZE + 22)
		var k := out(BLAZE + 38, BLAZE + 54)
		letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 300, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 50 - 50 * (1 - k), 340, 20, col(Color(1, .92, .8), k), 4)
	var bar := 46.0 + (90 * (1 - out(0, 14)) if s == 0 else 0.0)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#949c9c"), .8))
