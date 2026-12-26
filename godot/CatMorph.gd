extends "res://Morph.gd"
# The transformation of the lunch-box ninja cat: he rings a bell, a cat-faced cannon rolls in, he hops into its mouth
# (and thinks better of it), is shot into the night sky, and his armour catches up with him in the air.
# Uses the big pictures of tools/cut_form_cat.py; Game.gd owns the clock and the sounds (catStep).

const ROLL := 50  # the cannon rolls in
const HOP := 84  # he jumps into it
const PEEK := 122  # close-up: in the muzzle, the fuse burning
const AIM := 168  # the barrel goes up
const FIRE := 200
const FLY := 222  # up through the clouds
const SPIN := 262  # rolled up; the plates come after him
const DON := 330  # and slam on
const FACE := 366  # close-up: the helmet
const DIVE := 404
const LAND := 430
const LAST := 540
const Z := .72
const GZ := .62  # the cannon
const PARTS := ["part_helmet", "part_chest", "part_arm_l", "part_arm_r", "part_claw_l", "part_claw_r", "part_shin_l", "part_shin_r", "part_tail"]
const FLOOR := 474.0

func shot() -> int:  # 0 bell, 1 cannon, 2 hop, 3 peek, 4 aim, 5 fire, 6 fly, 7 spin, 8 armour, 9 face, 10 dive, 11 landed
	for i in 11:
		if t < [ROLL, HOP, PEEK, AIM, FIRE, FLY, SPIN, DON, FACE, DIVE, LAND][i]: return i
	return 11

func start() -> int:
	return [0, ROLL, HOP, PEEK, AIM, FIRE, FLY, SPIN, DON, FACE, DIVE, LAND][shot()]

func at(L: Node2D, k: String, o: Vector2, z: float, r := 0.0, s := Vector2.ONE, m := Color.WHITE, mid := false) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(r, s * z, 0, o))
	L.draw_texture(x, -x.get_size() / 2 if mid else -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

func gunAt() -> Vector2:
	var s := shot()
	var x := lerpf(-260, 300, out(ROLL, ROLL + 26))
	if s == 5: x -= 70 * exp(-(t - FIRE) * .12) * minf(1, (t - FIRE) * .5)
	return Vector2(x, FLOOR)

func puff(L: Node2D, o: Vector2, q: float, n: int, far: float, k := Color.WHITE) -> void:  # balls of smoke
	for i in n:
		var u := q / (26.0 + 20 * hs(i + 4))
		if u < 0 or u >= 1: continue
		var d := Vector2.from_angle(hs(i) * TAU) * Vector2(1, .55) * far * (.35 + hs(i + 9)) * (1 - pow(1 - u, 3))
		var r := (16 + 34 * hs(i + 2)) * (.5 + u) * (1 - u * u)
		L.draw_circle(o + d - Vector2(0, 24 * u), r + 3, col(Color(.2, .12, .16), .9 * (1 - u)))
		L.draw_circle(o + d - Vector2(0, 24 * u), r, col(k.lerp(Color(.78, .74, .8), hs(i + 6)), 1 - u * u))

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var sky := s in [6, 7, 8, 10]
	L.draw_rect(Rect2(0, 0, W, H), col(Color(.03, .035, .1) if sky else Color(.07, .02, .045), 1))
	if s in [3, 9]: return
	if s == 11:
		L.draw_rect(Rect2(0, 0, W, H), col(Color(.3, .03, .05), out(LAND, LAND + 14)))
	for i in 46:  # stars
		var o := Vector2(hs(i) * W, fposmod(hs(i + 50) * H + (t * (9 + 9 * hs(i + 3)) if s in [6, 7] else 0.0), H))
		if sky or o.y < 330: L.draw_circle(o, 1 + 1.4 * hs(i + 7), col(Color(1, .95, .8), .35 + .4 * absf(sin(t * .05 + i))))
	if sky or s < 6:  # the moon
		var m := Vector2(730, 130) if s < 6 else (Vector2(480, 210) if s in [7, 8] else Vector2(700, lerpf(60, 250, (t - FLY) / 40.0)))
		var r := 62.0 if s < 6 else (190.0 if s in [7, 8] else 110.0)
		L.draw_circle(m, r, col(Color(1, .93, .74), 1))
		for i in 5: L.draw_circle(m + Vector2(hs(i + 1) - .5, hs(i + 14) - .5) * r * 1.2, r * (.08 + .1 * hs(i + 21)), col(Color(.93, .82, .6), 1))
	if s < 6:  # roofs, and the street
		for i in 9:
			var x := i * 118.0 - 20
			var h := 90 + 110 * hs(i + 31)
			L.draw_colored_polygon(PackedVector2Array([Vector2(x, H), Vector2(x, 430 - h), Vector2(x + 59, 392 - h), Vector2(x + 118, 430 - h), Vector2(x + 118, H)]), col(Color(.1, .05, .1).lightened(.04 * hs(i)), 1))
			if hs(i + 3) > .4: L.draw_rect(Rect2(x + 40, 460 - h, 20, 26), col(Color(1, .75, .3), .8))
		L.draw_rect(Rect2(0, 440, W, 100), col(Color(.16, .09, .13), 1))
		L.draw_rect(Rect2(0, 440, W, 4), col(Color(.35, .2, .26), 1))
	if s == 6:  # clouds rushing down past him
		for i in 9:
			var o := Vector2(hs(i + 60) * W, fposmod(hs(i + 70) * 900 + t * (16 + 10 * hs(i)), 900) - 180)
			for j in 4: L.draw_circle(o + Vector2(j * 42 - 60, 10 * sin(j * 2.0 + i)), 34 + 12 * hs(i + j), col(Color(.17, .18, .34), 1))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	match shot():
		0:
			pic(L, "glow", Vector2(330, 260), Vector2(4, 3.2), col(c, .35))
			pic(L, "rays", Vector2(400, 130), Vector2(1, 1), col(Color(1, .85, .4), .5 * sm(6, 20)), t * .01)
		3, 9:
			streaks(L, 22, 34, .4)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(5, 3), col(c, .45))
		5: pic(L, "rays", Vector2(480, 190), Vector2(2.2, 2.2), col(Color(1, .8, .4), .8 * exp(-q * .08)), t * .01)
		6:
			for i in 26:
				var w := fposmod(t * (.05 + .05 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(hs(i + 30) * W, -80 + w * (H + 160)), Vector2(.6, .5), col(Color.WHITE, .35), PI / 2)
		7, 8:
			var k := 1.0 if shot() == 8 else .5
			pic(L, "glow", Vector2(480, 270), Vector2(5, 4.4), col(c, .4 * k))
			pic(L, "rays", Vector2(480, 270), Vector2(2, 2), col(c, .7 * k), t * .008)
			if shot() == 8: for i in 3:
				var w := clampf((q - i * 6) / 26.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", Vector2(480, 280), Vector2(5, 5) * (1 - pow(1 - w, 2)), col(c2, .8 * (1 - w)))
		10: for i in 22:
				var w := fposmod(t * (.06 + .05 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(1100 - w * 1300, 640 * hs(i + 30) + 200 - w * 300), Vector2(.9, .5), col(Color.WHITE, .4), .55)
		11:
			var k := out(LAND, LAND + 18)
			pic(L, "glow", Vector2(660, 290), Vector2(6, 5) * k, col(c, .5))
			pic(L, "rays", Vector2(660, 290), Vector2(2, 2) * k, col(c, .55), t * .004)
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", Vector2(660, FLOOR), Vector2(4.6, 1.2) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))

func gun(L: Node2D, k: String, s := Vector2.ONE, jit := 0.0) -> void:
	var o := gunAt() + Vector2(rnd2(), rnd2() * .5) * jit
	pic(L, "glow", o, Vector2(2.6, .3), Color(0, 0, 0, .8 * a))
	at(L, k, o, GZ, 0, s)

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var tr := Vector2(rnd2(), rnd2() * .5)
	var stand := Vector2(690, FLOOR)
	match shot():
		0:
			var z := Z * (1.02 + .0012 * t)
			var o := Vector2(400, FLOOR + 30)
			pic(L, "glow", o, Vector2(2.2, .3), Color(0, 0, 0, .8 * a))
			at(L, "e_1", o, z)
		1:
			gun(L, "gun_0", Vector2(1 + .05 * sin(q * .6) * exp(-q * .06), 1 - .05 * sin(q * .6) * exp(-q * .06)))
			at(L, "e_1", stand, Z * .72, 0, Vector2(-1, 1))
		2:
			var u := clampf((q - 6) / 24.0, 0, 1)
			var mouth := Vector2(452, 330)
			var o := stand.lerp(mouth, u) - Vector2(0, 250 * sin(u * PI))
			var sw := sin(clampf((u - 1 + .001) * 1000, 0, 1) * PI)
			if u < 1: at(L, "e_1" if q < 6 else "e_2", o, Z * .72 * lerpf(1, .45, pow(u, 4)), 0, Vector2(-1, 1))
			var gulp := exp(-(q - 30) * .25) if q >= 30 else 0.0
			gun(L, "gun_0", Vector2(1 + .12 * gulp + sw * .01, 1 - .08 * gulp))
			if u < 1 and u > 0: at(L, "e_2", o, Z * .72 * lerpf(1, .45, pow(u, 4)), 0, Vector2(-1, 1))
		3:
			var x: Texture2D = g.kit_tex("close_0")
			man(L, "close_0", x.get_size() / 2, Vector2(W / 2 - 10 + q * .5, H / 2 + 20) + tr * (1 + q * .05) + shake(q, 8), .92 + .0022 * q)
		4: gun(L, "gun_0" if q < 6 else "gun_1", Vector2(1, 1 + .08 * exp(-(q - 6) * .2) * sin(q * .8) if q >= 6 else .94), .3 + q * .14)
		5: gun(L, "gun_2", Vector2(1 - .16 * exp(-q * .2), 1 + .12 * exp(-q * .2)), 5 * exp(-q * .15))
		6:
			var u := out(FLY, FLY + 16)
			at(L, "e_4", Vector2(480 + 8 * sin(t * .5), lerpf(H + 460, 482, u)) + tr * 2.5, Z * .86, .03 * sin(t * .8), Vector2(.94, 1.07))
		7:
			var o := Vector2(480, 280)
			for i in PARTS.size():  # the far half of the ring of plates
				_part(L, i, o, q, false)
			at(L, "e_5", o, Z * .95, q * .27 * (1 - .4 * sm(DON - 24, DON)), Vector2.ONE, Color.WHITE, true)
			for i in PARTS.size(): _part(L, i, o, q, true)
		8:
			at(L, "e_6", Vector2(480, 500) + tr * 1.2 + shake(q, 18), Z * (1.0 + .25 * exp(-q * .3)), 0, Vector2.ONE, Color(1, 1, 1).lerp(Color(2.4, 2.2, 2.2), exp(-q * .3)))
			var h := out(DON + 14, FACE, 2)
			at(L, "part_helmet", Vector2(486, lerpf(-160, 60, h)), Z * 1.25, .5 * (1 - h) * sin(t * .3), Vector2.ONE, Color.WHITE, true)
		9:
			var x: Texture2D = g.kit_tex("close_1")
			man(L, "close_1", x.get_size() / 2, Vector2(W / 2 + 20 - q * .7, H / 2 + 26) + tr + shake(q, 14), .98 + .002 * q + .2 * exp(-q * .35))
		10:
			var u := q / float(LAND - DIVE)
			at(L, "e_7", Vector2(lerpf(180, 800, u), lerpf(60, 480, u * u)), Z * lerpf(.7, 1.25, u), .45, Vector2.ONE, Color.WHITE, true)
		11:
			var o := Vector2(480 + 180 * sm(LAND + 8, LAND + 32), FLOOR + 14) + shake(q, 14)
			pic(L, "glow", o, Vector2(2.4, .3), Color(0, 0, 0, .8 * a))
			at(L, "e_8", o, Z * (1.18 + .0004 * q + .2 * (1 - out(LAND, LAND + 12))))

# one plate: chases him up from below, circles, then closes in
func _part(L: Node2D, i: int, o: Vector2, q: float, near: bool) -> void:
	var an := i * TAU / PARTS.size() + q * .085
	if (sin(an) > 0) != near: return
	var come := out(SPIN + i * 2, SPIN + 26 + i * 2)
	var shut := pow(sm(DON - 18, DON), 2)
	var r := lerpf(lerpf(700, 250, come), 40, shut)
	at(L, PARTS[i], o + Vector2(cos(an) * r, sin(an) * r * .42 + (1 - come) * 380), Z * (.95 + .22 * sin(an)), q * .05 * (1 if i % 2 == 0 else -1), Vector2.ONE, Color.WHITE if near else Color(.62, .6, .75), true)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	match shot():
		0:
			var b := Vector2(400, FLOOR + 30) + Vector2(228 - 174, -420) * Z * 1.05 + Vector2(130, 0)
			for i in 3:
				var w := fposmod((q - 8) / 22.0 + i / 3.0, 1.0)
				if q > 8: pic(L, "ring", b, Vector2(1.5, 1.5) * w, col(Color(1, .85, .4), .8 * (1 - w)))
			pic(L, "flare", b, Vector2(1, .7) * (.6 + .3 * sin(t * .7)), col(Color(1, .9, .5), sm(6, 12)))
		3:
			var f := Vector2(W / 2 + 290 - q * 1.6, H / 2 + 30 + q * .3)  # the spark eats its way along
			pic(L, "flare", f, Vector2(.9, .6) * (.8 + .4 * randf()), col(Color(1, .75, .3), .95))
			pic(L, "glow", f, Vector2(.9, .9), col(Color(1, .5, .2), .6))
		5: blast(L, Vector2(470, 200), q, 5)
		8: blast(L, Vector2(480, 270), q, 9)
		9:
			var k := sin(clampf((q - 10) / 22.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(W / 2 + 80, H / 2 - 10), Vector2(1.8, .9) * k, col(c2, k))
		11:
			var k := sin(clampf((q - 30) / 24.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(660, 288), Vector2(1.5, 1) * k, col(Color(1, .9, .5), k))

func claws(L: Node2D, o: Vector2, k: float, z: float) -> void:  # three torn lines across the picture
	for i in 3:
		var p := o + Vector2(i * 74 - 74, 0) * z
		var up := PackedVector2Array()
		var dn := PackedVector2Array()
		for j in 13:
			var u := j / 12.0 * k
			var m := p + Vector2(lerpf(170, -170, u), lerpf(-240, 240, u)) * z
			var w := (sin(u * PI) * 17 + 3 * sin(j * 2.4 + i)) * z
			up.append(m + Vector2(maxf(w, .5), 0))
			dn.append(m - Vector2(maxf(w, .5), 0))
		dn.reverse()
		up.append_array(dn)
		if k > .1 and Geometry2D.triangulate_polygon(up).size() > 0: L.draw_colored_polygon(up, col(Color(1, .16, .2), .85))

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var q := t - start()
	if s == 1: puff(L, gunAt() + Vector2(-90, 0), t - ROLL - 4, 14, 150)
	if s == 2: puff(L, Vector2(470, 330), t - HOP - 30, 8, 70)
	if s == 5: puff(L, Vector2(470, 210), q, 34, 330)
	if s == 11: puff(L, Vector2(560, FLOOR), q, 26, 360)
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * .55))
	var calm: float = .35 if g.SAVE.calm else 1.0
	for m in [[ROLL, 5.0, .3], [PEEK, 7.0, .5], [FIRE, 12.0, 1.0], [FLY, 6.0, .5], [DON, 14.0, 1.0], [FACE, 8.0, .8], [DIVE, 6.0, .5], [LAND, 13.0, .95]]:
		var f: float = t - m[0]
		if f >= 0 and f < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(1, .95, .9, a * m[2] * pow(1 - f / m[1], 1.6) * calm))
	if s == 0: word(L, "กริ๊งงง!", 60, 170, 60, Color(1, .85, .4), 12)
	if s == 3: word(L, "เดี๋ยวๆๆ...", 610, 130, 50, Color.WHITE, PEEK + 14)
	if s == 5: word(L, "ตูมมม!!", 560, 330, 104, Color(1, .8, .35), FIRE + 2)
	if s == 8:
		word(L, "แปลง", 40, 190, 82, Color.WHITE, DON + 4)
		word(L, "ร่าง!!", 660, 440, 100, c, DON + 12)
	if s == 11:
		claws(L, Vector2(200, 250), out(LAND + 14, LAND + 24), .72)
		word(L, F.nm, 40, 230, 54, Color.WHITE, LAND + 20)
		var k := out(LAND + 36, LAND + 52)
		letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 300, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 50 - 50 * (1 - k), 340, 20, col(Color(1, .85, .85), k), 4)
	var bar := 46.0 + (90 * (1 - out(0, 14)) if s == 0 else 0.0)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#949c9c"), .8))
