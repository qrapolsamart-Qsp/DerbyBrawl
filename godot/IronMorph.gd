extends "res://Morph.gd"
# The transformation of the steel suit: in the gunners' workshop he presses the red button of a home-made remote control.
# Robot arms bolt the suit on piece by piece, he lights his boots, goes out through the roof, and the old guns salute him.
# Uses the big pictures of tools/cut_form_iron.py; Game.gd owns the clock and the sounds (ironStep).

const PRESS := 56  # close-up: the button
const STAND := 84  # the platform lights up, the robot arms unfold
const BOOTS := 128
const LEGS := 158
const CHEST := 188
const GUNS := 220
const FACE := 250  # close-up: he grins ...
const SHUT := 282  # ... and the helmet closes
const LIFT := 314  # boots lit, straight up
const LAND := 366  # outside, in front of the guns
const SHOTS := [LAND + 14, LAND + 26, LAND + 38, LAND + 50]  # the four guns
const LAST := 496
const Z := .66
const M := .61  # his size on the platform
const FLOOR := 470.0
const AMBER := Color(1, .72, .25)
const JET := [Color(.3, .75, 1), Color(.65, .92, 1), Color(1, 1, 1)]
const FIRE := [Color(1, .2, .05), Color(1, .5, .1), Color(1, .82, .3)]
const GUN_X := [262.0, 372.0, 700.0, 590.0]  # they point outwards; the outer two stand in front

func shot() -> int:  # 0 the idea, 1 the button, 2 the platform, 3 boots, 4 legs and gloves, 5 chest, 6 guns, 7 grin, 8 helmet, 9 off, 10 salute
	var n := 0
	for k in [PRESS, STAND, BOOTS, LEGS, CHEST, GUNS, FACE, SHUT, LIFT, LAND]:
		if t >= k: n += 1
	return n

func start() -> int:
	return [0, PRESS, STAND, BOOTS, LEGS, CHEST, GUNS, FACE, SHUT, LIFT, LAND][shot()]

func at(L: Node2D, k: String, o: Vector2, z: float, r := 0.0, s := Vector2.ONE, m := Color.WHITE, mid := false) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(r, s * z, 0, o))
	L.draw_texture(x, -x.get_size() / 2 if mid else -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# a jet of flame from o, pointing down (additive layers only)
func jet(L: Node2D, o: Vector2, h: float, w: float, al: float, hue := JET) -> void:
	for i in 9:
		var u := i / 9.0
		var f := 1 + .16 * sin(t * 1.9 + i * 1.3)
		pic(L, "glow", o + Vector2(sin(t * .9 + i) * 3 * u, u * h * f), Vector2(w * (1 - .75 * u), h / 240.0), col(hue[2 if u < .2 else (1 if u < .5 else 0)], al * (1 - .8 * u)))

func smoke(L: Node2D, n: int, x0: float, x1: float, y: float, al: float) -> void:
	for i in n:
		var u := fposmod(t * (.006 + .008 * hs(i)) + hs(i + 60), 1.0)
		pic(L, "glow", Vector2(lerpf(x0, x1, hs(i + 30)) + 40 * u, y - 90 * u), Vector2(1.3, .8) * (.4 + .9 * u), col(Color(.4, .43, .5), al * sin(u * PI)))

# welding sparks thrown out of o
func sparks(L: Node2D, o: Vector2, n: int, al: float, seed := 0) -> void:
	for i in n:
		var u := fposmod(t * (.05 + .03 * hs(i + seed)) + hs(i * 3 + seed), 1.0)
		var an := hs(i + 5 + seed + floorf(t * .05)) * TAU
		var p := o + Vector2(cos(an), sin(an) - .5) * 150 * u + Vector2(0, 130 * u * u)
		pic(L, "glow", p, Vector2(.09, .09) * (1.2 - u), col(FIRE[2], al * (1 - u)))
	pic(L, "flare", o, Vector2(.9, .7) * (.5 + .5 * hs(floorf(t * .6) + seed)), col(Color(1, .95, .8), al))

func man_at() -> Vector2:
	return Vector2(480, FLOOR - 22)

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	if s == 1 or s == 7 or s == 8:
		L.draw_rect(Rect2(0, 0, W, H), col(Color(.09, .02, .03) if s == 1 else Color(.03, .04, .07), 1))
		return
	if s < 10: _workshop(L)
	else: _fort(L)

func _workshop(L: Node2D) -> void:
	var up := pow(sm(LIFT + 18, LAND), 2) * 520  # the camera follows him to the roof
	L.draw_rect(Rect2(0, 0, W, H), col(Color(.045, .05, .075), 1))
	for i in 9:  # wall plates
		var x := i * 120.0 - 30
		L.draw_rect(Rect2(x, -400 + up, 116, 800), col(Color(.065, .07, .1).lightened(.025 * hs(i)), 1))
		for j in 6: L.draw_circle(Vector2(x + 8, -330 + j * 140 + up), 2.5, col(Color(.14, .15, .2), 1))
	for x in [70.0, 340.0, 620.0, 890.0]:  # girders
		L.draw_rect(Rect2(x - 13, -420 + up, 26, 830), col(Color(.115, .1, .12), 1))
		for j in 10:
			var y := -420 + j * 83 + up
			L.draw_line(Vector2(x - 12, y), Vector2(x + 12, y + 83), col(Color(.045, .045, .065), 1), 4)
	for y in [-150.0, 92.0]:
		L.draw_rect(Rect2(0, y + up, W, 20), col(Color(.135, .115, .13), 1))
		L.draw_rect(Rect2(0, y + 18 + up, W, 3), col(Color(.03, .03, .045), 1))
	for i in 5:  # chains
		var x := 130 + i * 175.0
		for j in 9: L.draw_arc(Vector2(x + sin(t * .03 + i) * j * .7, 116 + j * 11 + up), 4.5, 0, TAU, 8, col(Color(.2, .2, .25), 1), 2)
	for x in [205.0, 755.0]:  # tool boards
		L.draw_rect(Rect2(x - 62, 215 + up, 124, 92), col(Color(.095, .1, .13), 1))
		for j in 5: L.draw_line(Vector2(x - 46 + j * 23, 230 + up), Vector2(x - 46 + j * 23, 262 + 20 * hs(j + x) + up), col(Color(.24, .26, .31), 1), 5)
	L.draw_rect(Rect2(0, 410 + up, W, 200), col(Color(.085, .085, .11), 1))
	for i in 24:  # hazard stripe
		L.draw_colored_polygon(PackedVector2Array([Vector2(i * 42, 422 + up), Vector2(i * 42 + 21, 422 + up), Vector2(i * 42 + 13, 410 + up), Vector2(i * 42 - 8, 410 + up)]), col(Color(.62, .46, .1), .8))
	for i in 8: L.draw_line(Vector2(480 + (i - 3.5) * 90, 422 + up), Vector2(480 + (i - 3.5) * 260, 610 + up), col(Color(.045, .045, .065), 1), 3)
	if up > 0:  # the roof opens on the night
		var y := -420 + up * 1.15
		L.draw_rect(Rect2(0, y - 300, W, 300), col(Color(.07, .1, .22), 1))
		for i in 20: L.draw_circle(Vector2(hs(i) * W, y - 280 * hs(i + 9)), 1.6, col(Color.WHITE, .8))

func _fort(L: Node2D) -> void:
	L.draw_rect(Rect2(0, 0, W, H), col(Color(.05, .055, .13), 1))
	L.draw_rect(Rect2(0, 240, W, 300), col(Color(.17, .07, .1), .5))
	for i in 46: L.draw_circle(Vector2(hs(i) * W, hs(i + 50) * 250), 1 + 1.2 * hs(i + 7), col(Color(1, .95, .85), .3 + .4 * absf(sin(t * .05 + i))))
	var k := col(Color(.13, .06, .085), 1)
	for x in [-30.0, 800.0]:  # round towers
		L.draw_rect(Rect2(x, 120, 190, 320), k)
		for j in 4: L.draw_rect(Rect2(x - 8 + j * 55, 96, 34, 30), k)
		L.draw_rect(Rect2(x + 82, 180, 18, 40), col(AMBER, .7))
	L.draw_rect(Rect2(0, 236, W, 210), col(Color(.17, .075, .095), 1))
	for i in 18: L.draw_rect(Rect2(i * 56, 212, 34, 26), col(Color(.17, .075, .095), 1))
	for r in 7:  # bricks
		for i in 17:
			if hs(i * 3 + r * 17) > .45: L.draw_rect(Rect2(i * 60 + (30 if r % 2 else 0), 248 + r * 27, 54, 22), col(Color(.23, .1, .115).lightened(.04 * hs(i + r)), .8))
	L.draw_rect(Rect2(0, 440, W, 100), col(Color(.1, .085, .12), 1))
	L.draw_rect(Rect2(0, 440, W, 4), col(Color(.3, .2, .24), 1))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var s := shot()
	match s:
		0:
			for x in [205.0, 755.0]: pic(L, "glow", Vector2(x, 60), Vector2(1.9, 2.6), col(AMBER, .32))
			pic(L, "glow", Vector2(680, 230), Vector2(3.4, 3.6), col(c2, .16 + .05 * sin(t * .15)))
		1:
			streaks(L, 18, 30, .35)
			pic(L, "glow", Vector2(480, 260), Vector2(5, 4), col(c, .35 + .3 * sm(PRESS + 12, PRESS + 16)))
			if q > 14: pic(L, "rays", Vector2(480, 270), Vector2(1.7, 1.7), col(c, .8 * sm(PRESS + 14, PRESS + 20)), t * .02)
		2, 3, 4, 5, 6:
			var k := .4 + .12 * (s - 2)
			for sd in [-1, 1]:  # work lamps
				pic(L, "glow", Vector2(480 + sd * 330, 90), Vector2(2.4, 2.6), col(AMBER, .3))
			pic(L, "glow", Vector2(480, 290), Vector2(4.6, 4.2), col(c2, .5 * k))
			pic(L, "rays", Vector2(480, 290), Vector2(1.5, 1.5), col(c2.lerp(AMBER, .5), .55 * k), t * .005)
		7: pic(L, "glow", Vector2(480, 280), Vector2(6, 4), col(c2, .28))
		8:
			streaks(L, 26, 40, .5)
			pic(L, "glow", Vector2(480, 280), Vector2(6, 4), col(c, .5))
		9:
			var o := _fly()
			pic(L, "glow", o - Vector2(0, 200), Vector2(5, 5), col(c2, .5))
			pic(L, "glow", Vector2(480, FLOOR), Vector2(6, 1.6), col(c2, .5 * (1 - sm(LIFT + 26, LAND))))
			for x in [-28, 28]: jet(L, o + Vector2(x, -6), 50 + 150 * sm(LIFT + 6, LIFT + 26), .3, .6 * sm(LIFT + 3, LIFT + 9))
			for x in [-105, 105]: jet(L, o + Vector2(x, -116), 30 + 80 * sm(LIFT + 6, LIFT + 26), .2, .6 * sm(LIFT + 3, LIFT + 9))
		10:
			var o := foot() - Vector2(0, 220)
			var k := out(LAND, LAND + 16)
			pic(L, "glow", o, Vector2(6, 5) * k, col(c, .5))
			pic(L, "rays", o, Vector2(2, 2) * k, col(AMBER, .7), t * .004)
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", foot(), Vector2(4.8, 1.25) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))

func foot() -> Vector2:
	return Vector2(480, FLOOR + 30)

func _fly() -> Vector2:  # up from the platform, slowly at first
	var u := sm(LIFT + 8, LIFT + 26) * 34 + pow(clampf((t - LIFT - 24) / float(LAND - LIFT - 24), 0, 1), 2.4) * 330
	return man_at() - Vector2(0, u) + Vector2(rnd2(), 0) * 1.6

func _robots(L: Node2D) -> void:
	var up := out(STAND + 6, STAND + 30)
	var away := sm(LIFT, LIFT + 16)
	var h := (1 - up + away) * 460
	var hit := 0.0  # they jerk in with every piece
	for k in [BOOTS, LEGS, CHEST, GUNS]: hit = maxf(hit, sm(k - 9, k) * (1 - sm(k, k + 14)))
	for i in 2:
		var sd := -1 if i == 0 else 1
		var o := Vector2(480 + sd * (330 - 34 * hit), FLOOR + 26 + h)
		var r := sd * (-.05 * sin(t * .09 + i * 2) + .1 * hit)
		pic(L, "glow", Vector2(o.x, FLOOR + 26), Vector2(1.3, .2), Color(0, 0, 0, .7 * a * (1 - away)))
		at(L, "arm_%d" % i, o, .57, r, Vector2(-sd, 1), Color(.82, .8, .86))

func _pad(L: Node2D) -> void:
	pic(L, "glow", Vector2(480, FLOOR + 50), Vector2(3.6, .5), Color(0, 0, 0, .8 * a))
	at(L, "pad_0", Vector2(480, FLOOR + 62), .56, 0, Vector2(1.25, .62), Color(1.15, 1.12, 1.05))

func _suit(L: Node2D, o: Vector2, z: float, m: Color) -> void:  # the empty suit on its rack
	for sd in [-1, 1]:
		at(L, "part_gun_l" if sd < 0 else "part_gun_r", o + Vector2(sd * 215, -640) * z, z, 0, Vector2.ONE, m, true)
		at(L, "part_leg_l" if sd < 0 else "part_leg_r", o + Vector2(sd * 88, 0) * z, z, 0, Vector2.ONE, m)
	at(L, "part_body", o - Vector2(0, 205) * z, z, 0, Vector2.ONE, m)

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var s := shot()
	var tr := Vector2(rnd2(), rnd2() * .5)
	match s:
		0:
			_suit(L, Vector2(690, FLOOR + 8), .57, Color(.3, .34, .46))
			var o := Vector2(355, FLOOR + 32)
			pic(L, "glow", o, Vector2(2, .28), Color(0, 0, 0, .8 * a))
			at(L, "e_1", o, Z * (1.06 + .0012 * t))
		1:
			var down := sm(PRESS + 10, PRESS + 13)
			at(L, "remote", Vector2(480, 300 + 10 * down) + shake(q - 13, 10), 1.02 + .003 * q - .05 * down, -.06 + .06 * down, Vector2.ONE, Color.WHITE.lerp(Color(1.25, 1.1, 1.05), down), true)
		2, 3, 4, 5, 6:
			_robots(L)
			_pad(L)
			var hit := exp(-q * .28) if s > 2 else 0.0
			var o := man_at()
			at(L, ["e_2", "e_3", "e_4", "e_5", "e_6"][s - 2], o + shake(q if s > 2 else 99.0, 8), M * (1 + .07 * hit), 0, Vector2.ONE, Color.WHITE.lerp(Color(2.2, 2.1, 2.2), hit))
			# the next pieces close in just before the change
			if s == 2:
				var u := pow(sm(BOOTS - 20, BOOTS), 2)
				for sd in [-1, 1]: at(L, "part_leg_l" if sd < 0 else "part_leg_r", o + Vector2(sd * lerpf(420, 58, u), -lerpf(150, 0, u)), M, sd * .8 * (1 - u))
			if s == 5:
				var u := pow(sm(GUNS - 18, GUNS), 2)
				for sd in [-1, 1]: at(L, "part_gun_l" if sd < 0 else "part_gun_r", o + Vector2(sd * lerpf(460, 76, u), -lerpf(400, 300, u)), M, sd * 2.4 * (1 - u), Vector2.ONE, Color.WHITE, true)
		7:
			var x: Texture2D = g.kit_tex("close_0")
			man(L, "close_0", x.get_size() / 2, Vector2(W / 2 + 34, H / 2) + tr * .4, 1.24 + .002 * q)
		8:
			var x: Texture2D = g.kit_tex("close_1")
			man(L, "close_1", x.get_size() / 2, Vector2(W / 2 + 90 - q * .8, H / 2) + shake(q, 16), 1.24 + .002 * q + .2 * exp(-q * .35))
		9:
			var up := pow(sm(LIFT + 18, LAND), 2) * 520
			L.draw_set_transform_matrix(g.T)
			at(L, "pad_0", Vector2(480, FLOOR + 62 + up), .56, 0, Vector2(1.25, .62), Color(1.15, 1.12, 1.2))
			_robots(L)
			at(L, "e_7", _fly(), M)
		10:
			for i in [1, 3, 0, 2]: _gun(L, i)
			var o := foot() + shake(q, 15)
			pic(L, "glow", o, Vector2(2.6, .3), Color(0, 0, 0, .8 * a))
			at(L, "e_8", o - Vector2(0, 420 * pow(1 - sm(LAND, LAND + 6), 2)), Z * (1.1 + .0004 * q))

func _gun(L: Node2D, i: int) -> void:
	var back := i % 2 == 1
	var sd := -1 if i < 2 else 1
	var kick := exp(-maxf(0, t - SHOTS[i]) * .16) if t >= SHOTS[i] else 0.0
	var o := Vector2(GUN_X[i] - sd * 26 * kick, 452 if back else 500)
	pic(L, "glow", o, Vector2(1.7, .22), Color(0, 0, 0, .7 * a))
	at(L, "cannon", o, .36 if back else .5, -sd * (.1 + .1 * kick), Vector2(sd, 1), Color(.62, .6, .7) if back else Color.WHITE)

func muzzle(i: int) -> Vector2:
	var z := .36 if i % 2 == 1 else .5
	return Vector2(GUN_X[i], 452 if i % 2 == 1 else 500) + Vector2(-1 if i < 2 else 1, 1) * Vector2(330, -480) * z

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var q := t - start()
	var s := shot()
	match s:
		0:
			pic(L, "flare", Vector2(690, 124), Vector2(.7, .4) * (.8 + .2 * sin(t * .2)), col(c2, .7 * sm(20, 34)))  # the suit's eyes answer
			var k := sin(clampf((t - 34) / 14.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(418, 300), Vector2(1, .8) * k, col(c, k))
		1:
			if q >= 13: blast(L, Vector2(476, 236), q - 13, 3)
		2:
			for i in 8:  # the lamps of the platform come on one by one
				if t > STAND + 4 + i * 3:
					var an := i * TAU / 8 + .2
					pic(L, "glow", Vector2(480 + cos(an) * 178, FLOOR + 2 + sin(an) * 40), Vector2(.4, .34), col(AMBER, .9))
		3, 4, 5, 6:
			var y: float = [FLOOR - 76, FLOOR - 180, FLOOR - 252, FLOOR - 312][s - 3]
			blast(L, Vector2(480, y), q, s * 3)
			for sd in [-1, 1]: sparks(L, Vector2(480 + sd * [60, 96, 78, 90][s - 3], y), 16, 1 - sm(start() + 12, start() + 22), 20 * sd + 40)
			for i in 8:
				var an := i * TAU / 8 + .2
				pic(L, "glow", Vector2(480 + cos(an) * 178, FLOOR + 2 + sin(an) * 40), Vector2(.4, .34), col(AMBER, .7))
			if s >= 5: pic(L, "glow", Vector2(478, FLOOR - 244), Vector2(.8, .7), col(AMBER, .5 + .2 * sin(t * .4)))
		7:
			var k := sin(clampf((q - 8) / 16.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(572, 214), Vector2(1.1, .8) * k, col(Color.WHITE, k))
		8:
			blast(L, Vector2(520, 270), q, 6)
			var k := sin(clampf((q - 8) / 20.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(620 - q * .8, 212), Vector2(2.4, 1.2) * k, col(c2, k))
		9:
			smoke(L, 26, 200, 760, FLOOR + 40, .5 * sm(LIFT + 4, LIFT + 18) * (1 - sm(LIFT + 34, LAND)))
		10:
			blast(L, foot() - Vector2(0, 20), q - 5, 6)
			for i in 4:
				var u: float = t - SHOTS[i]
				if u < 0 or u > 30: continue
				var o := muzzle(i)
				var d := Vector2(-1 if i < 2 else 1, -.3).normalized()
				var f := pow(1 - u / 30.0, 2)
				pic(L, "glow", o, Vector2(3, 2.4) * (.5 + .5 * f), col(FIRE[1], f))
				pic(L, "flare", o, Vector2(1.6, 1.2) * f, col(FIRE[2], f))
				for j in 12: pic(L, "glow", o + d.rotated((hs(j + i) - .5) * .7) * (20 + 260 * (1 - f) * hs(j + 9)), Vector2(.5, .5) * (1.2 - .8 * (1 - f)), col(FIRE[j % 3], f))
			smoke(L, 22, 60, 900, 430, .4 * sm(SHOTS[0], SHOTS[1]))
			pic(L, "glow", foot() + Vector2(-6, -272), Vector2(.8, .7), col(AMBER, .5 + .2 * sin(t * .4)))

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * .55))
	var calm: float = .35 if g.SAVE.calm else 1.0
	for m in [[PRESS, 5.0, .25], [PRESS + 13, 8.0, .7], [BOOTS, 6.0, .5], [LEGS, 6.0, .5], [CHEST, 6.0, .55], [GUNS, 7.0, .6], [SHUT, 8.0, .8], [LIFT, 5.0, .3], [LAND, 14.0, 1.0]]:
		var f: float = t - m[0]
		if f >= 0 and f < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.93, .97, 1, a * m[2] * pow(1 - f / m[1], 1.6) * calm))
	match s:
		0: word(L, "ของเล่นใหม่...", 70, 160, 46, Color.WHITE, 12)
		1: word(L, "กดเลย!!", 110, 190, 80, c, PRESS + 13)
		2: word(L, "ประกอบร่าง!!", 40, 150, 58, AMBER, STAND + 14)
		8:
			word(L, "แปลง", 70, 210, 78, Color.WHITE, SHUT + 4)
			word(L, "ร่าง!!", 730, 450, 92, c, SHUT + 10)
		9: word(L, "ออกตัว!!", 640, 250, 72, c2, LIFT + 14)
		10:
			word(L, F.nm, 36, 170, 56, Color.WHITE, LAND + 20)
			var k := out(LAND + 36, LAND + 52)
			letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 226, 32, col(Color.WHITE, k), 5)
			letters(L, F.pt, 50 - 50 * (1 - k), 262, 20, col(Color(1, .92, .8), k), 4)
	var bar := 46.0 + (90 * (1 - out(0, 14)) if s == 0 else 0.0)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, H - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col(Color("#949c9c"), .8))
