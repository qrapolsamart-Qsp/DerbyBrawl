extends "res://Morph.gd"
# The transformation of the horned armour: he floats up in a pillar of fire, ribbons of flame turn round him, and
# the armour flies in piece by piece; then he drops, lands on one fist, and stands up in a wall of fire.
# Uses the big pictures of tools/cut_form_oni.py; Game.gd owns the clock and the sounds (oniStep).

const FIRE := 46  # out of the close-up of the demon mask: he gathers himself and catches fire
const RISE := 96
const HIT := {chest = 176, shoulder_l = 190, shoulder_r = 198, skirt = 212, arm_l = 226, arm_r = 234, leg_l = 258, leg_r = 270, helmet = 316}
const BODY_ON := 236  # the picture with the armour of the body, and the one with the legs too
const LEGS_ON := 272
const FACE := 342
const FALL := 378
const LAND := 392
const STAND := 446
const LAST := 548
const FLY := 26.0  # frames a piece is in the air
const FROM := {chest = Vector2(620, -330), shoulder_l = Vector2(-700, -260), shoulder_r = Vector2(700, -200), skirt = Vector2(-560, 380),
	arm_l = Vector2(-720, 60), arm_r = Vector2(720, 120), leg_l = Vector2(-560, 420), leg_r = Vector2(620, 380), helmet = Vector2(30, -560)}
const Z := .62
const GEM := Vector2(900, 296)  # the stone of the mask in its close-up
const EMBER := Color(1, .55, .15)
const HOT := Color(1, .9, .55)

func shot() -> int:  # 0 mask, 1 fire, 2 floating, 3 face, 4 falling, 5 fist, 6 standing
	for i in 6:
		if t < [FIRE, RISE, FACE, FALL, LAND, STAND][i]: return i
	return 6

func last_hit() -> float:  # frames since the last piece landed
	var q := 999.0
	for k in HIT:
		if t >= HIT[k]: q = minf(q, t - HIT[k])
	return q

# ---- the camera: how large he is, and which height of his body is in the middle
func zoom() -> float:
	match shot():
		1: return Z * (1.05 + .0016 * (t - FIRE) + .1 * exp(-(t - FIRE) * .12))
		2: return Z * (lerpf(lerpf(.92, 1.42, sm(158, 178)), lerpf(1.3, 1.6, sm(296, 312)), sm(272, 300)) + .03 * exp(-last_hit() * .3))
		5: return Z * (1.06 + .16 * exp(-(t - LAND) * .1))
		6: return Z * (.88 + .0002 * (t - STAND) + .2 * (1 - out(STAND, STAND + 16)))
	return Z
func look() -> float:
	match shot():
		2:
			var y := lerpf(360, 440, sm(158, 178))
			y = lerpf(y, 300, sm(204, 216))
			y = lerpf(y, 400, sm(216, 226))
			y = lerpf(y, 170, sm(242, 256))
			return lerpf(y, 560, sm(288, 308))
		5: return 250.0
		6: return 395.0
	return 340.0
func body() -> Vector2:
	var hover := 0.0
	if shot() == 2: hover = 120 * (1 - out(RISE, RISE + 40)) + 7 * sin(t * .07)
	var q := last_hit() if shot() == 2 else (t - LAND if shot() == 5 else t - STAND)
	var side := 205 * sm(STAND + 12, STAND + 36) if shot() == 6 else 0.0
	return Vector2(W / 2 + side, H / 2 + look() * zoom() + hover) + shake(q, 16 if shot() == 5 else 6)

func pose_now() -> String:
	if t < RISE: return "t_0"
	if t < BODY_ON: return "t_1"
	if t < LEGS_ON: return "t_2"
	if t < 292: return "t_3"
	if t < HIT.helmet: return "t_4"
	return "t_5"

# a large picture standing at o on its own anchor
func at(L: Node2D, k: String, o: Vector2, z: float, m := Color.WHITE, sx := 1.0) -> void:
	var x: Texture2D = g.kit_tex(k)
	L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z * sx, z), 0, o))
	L.draw_texture(x, -g.kit_ab(k), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

# one turn after another of burning ribbon; near: the half that passes in front of him
func ribbons(L: Node2D, near: bool, al: float) -> void:
	var o := body()
	var z := zoom()
	var grown := out(RISE + 4, RISE + 60, 2)
	for n in 2:
		var ps := PackedVector2Array()
		var ws := PackedFloat32Array()
		var ds := PackedFloat32Array()  # how near: -1 behind him, 1 in front
		for i in 111:
			var u := i / 110.0
			if u > grown: break
			var an := u * TAU * 1.9 + t * .1 + n * PI
			var r := (270 + 40 * sin(u * 5 + t * .05)) * (1 - .35 * absf(u - .45))
			ps.append(o + Vector2(cos(an) * r, -20 - u * 700 + sin(an) * r * .26) * z)
			ws.append((3.0 + 5.0 * (.5 + .5 * sin(an))) * z * minf(1, minf(u * 9, (grown - u) * 9)))
			ds.append(sin(an))
		for i in range(1, ps.size() - 2):
			var k := smoothstep(0.0, .3, ds[i] if near else -ds[i])  # fades out where it turns the corner
			if k <= 0: continue
			var n0 := (ps[i + 1] - ps[i - 1]).orthogonal().normalized()
			var n1 := (ps[i + 2] - ps[i]).orthogonal().normalized()
			for q in [[3.4, EMBER, .16], [1.3, EMBER, .4], [.45, HOT, .8]]:
				var a0: Vector2 = n0 * (ws[i] * q[0] + .3)
				var a1: Vector2 = n1 * (ws[i + 1] * q[0] + .3)
				var m := col(q[1], q[2] * al * k)
				L.draw_primitive(PackedVector2Array([ps[i] - a0, ps[i] + a0, ps[i + 1] + a1, ps[i + 1] - a1]), PackedColorArray([m, m, m, m]), PackedVector2Array())

# the painted fire, breathing; sw: how far it leans out of step with the other sheet of it
func flame(L: Node2D, k: String, o: Vector2, z: float, al: float) -> void:
	for i in 2:
		var s := 1 + .05 * sin(t * (.31 + .1 * i) + i * 2)
		var x: Texture2D = g.kit_tex(k)
		L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z * (1.0 if i == 0 else -1.08), z * s * (1.0 + .12 * i)), .03 * sin(t * .17 + i), o))
		L.draw_texture(x, -g.kit_ab(k), Color(1, .9 - .15 * i, .8, a * al * (.95 - .35 * i)))
	L.draw_set_transform_matrix(g.T)

# his sign, drawn in light: two circles, and a horned face
func sign_(L: Node2D, o: Vector2, r: float, al: float) -> void:
	var m := col(EMBER.lerp(HOT, .3), al)
	for q in [[1.0, 5.0], [.93, 2.0], [.68, 3.0]]: L.draw_arc(o, r * q[0], 0, TAU, 72, m, q[1], true)
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24 + t * .006)
		L.draw_line(o + d * r * .7, o + d * r * (.9 if i % 3 == 0 else .78), m, 4 if i % 3 == 0 else 2, true)
	for sd in [-1.0, 1.0]:
		var horn := PackedVector2Array()
		for p in [Vector2(.1, -.2), Vector2(.34, -.26), Vector2(.47, -.42), Vector2(.44, -.62), Vector2(.58, -.4), Vector2(.52, -.18), Vector2(.36, -.06), Vector2(.14, -.06)]: horn.append(o + Vector2(p.x * sd, p.y) * r)
		L.draw_colored_polygon(horn, m)
		L.draw_colored_polygon(PackedVector2Array([o + Vector2(.07 * sd, .16) * r, o + Vector2(.36 * sd, .02) * r, o + Vector2(.3 * sd, .16) * r]), m)
		L.draw_colored_polygon(PackedVector2Array([o + Vector2(.1 * sd, .34) * r, o + Vector2(.24 * sd, .3) * r, o + Vector2(.17 * sd, .52) * r]), m)

func embers(L: Node2D, n: int, al: float, up := 1.0) -> void:
	for i in n:
		var w := fposmod(t * (.006 + .008 * hs(i)) * up + hs(i + 60), 1.0)
		var o := Vector2(hs(i + 3) * W + 26 * sin(t * .05 + i), H + 20 - w * (H + 60))
		pic(L, "glow", o, Vector2(1, 1) * (.03 + .05 * hs(i + 8)), col(EMBER.lerp(HOT, hs(i)), al * sin(w * PI)))

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var base := Color(.05, .012, .01)
	if s == 4: base = Color.BLACK
	if s == 6: base = base.lerp(Color(.2, .035, .02), out(STAND, STAND + 14))
	L.draw_rect(Rect2(0, 0, W, H), col(base, 1))
	if s == 4: return
	for i in 2:
		var o := Vector2(t * (.8 if i == 0 else -.6), t * (2.6 + i) * (2.0 if s in [2, 3] else 1.0) + i * 190)
		L.draw_texture_rect_region(tx.smoke, Rect2(0, 0, W, H), Rect2(o, Vector2(W, H) * (.62 - .2 * i)), col(Color(1, .3, .1), .16 + .07 * i))

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(4.5, 2.6), col(EMBER, .3))
		1:
			var k := sm(FIRE + 10, FIRE + 24)
			pic(L, "glow", o - Vector2(0, 200) * z, Vector2(3.6, 3.6) * k, col(EMBER, .5 * k))
			flame(L, "f_aura", o, z * (.7 + .5 * out(FIRE + 10, FIRE + 30)), k)
		2:
			var p := o - Vector2(0, 330) * z
			var k := out(RISE, RISE + 26)
			for q in [[1.5, .22], [.95, .3], [.45, .4]]:  # the pillar
				L.draw_texture_rect(tx.glow, Rect2(o.x - 290 * q[0] * k, -H * .6, 580 * q[0] * k, H * 2.2), false, col(EMBER.lerp(HOT, 1 - q[0] * .6), q[1] * k))
			sign_(L, p - Vector2(0, 60) * z, 265 * z * (1.5 - .5 * k), .5 * k * (.8 + .2 * sin(t * .1)))
			for i in 22:  # light streaming upwards
				var w := fposmod(t * (.02 + .02 * hs(i)) + hs(i + 5), 1.0)
				pic(L, "streak", Vector2(o.x + (hs(i + 30) - .5) * 620, H + 120 - w * (H + 240)), Vector2(.3 + .4 * hs(i), .5), col(HOT, .5 * k), -PI / 2)
			ribbons(L, false, .8 * k)
		3:
			streaks(L, 30, 46, .5)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(4.6, 3), col(EMBER, .55))
		4:
			var q := (t - FALL) / float(LAND - FALL)
			for i in 5: pic(L, "streak", Vector2(W / 2 + (i - 2) * 16, -160 + 640 * q - absf(i - 2) * 30), Vector2(1.3, 1.4), col(HOT if i == 2 else EMBER, .9), PI / 2)
		5:
			var q: float = t - LAND
			pic(L, "glow", o - Vector2(0, 90) * z, Vector2(6, 3.6) * out(LAND, LAND + 10), col(EMBER, .3 + .45 * exp(-q * .06)))
			pic(L, "rays", o, Vector2(1.7, 1.7) * out(LAND, LAND + 14), col(c, .6 * exp(-q * .05)), t * .004)
			flame(L, "f_burst", o, z * (.8 + .75 * out(LAND, LAND + 12)), .35 + .65 * exp(-q * .045))
			for i in 2:
				var w := clampf((q - i * 7) / 30.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", o, Vector2(4.8, 1.2) * (1 - pow(1 - w, 2)), col(HOT, .9 * (1 - w)))
		6:
			var k := out(STAND, STAND + 18)
			pic(L, "glow", o - Vector2(0, 250) * z, Vector2(6, 5) * k, col(EMBER, .5))
			pic(L, "rays", o - Vector2(0, 330) * z, Vector2(1.8, 1.8) * k, col(c, .5), t * .003)
			sign_(L, Vector2(W * .27, H * .47), 190 * (1.3 - .3 * out(STAND + 8, STAND + 34)), .22 * sm(STAND + 8, STAND + 24))
			for i in 6:  # a line of fire right across, then the wall round him
				var x := -60 + i * 215.0
				flame(L, "f_wall", Vector2(x, H + 60), .55 + .1 * hs(i), .4 * out(STAND + i * 2, STAND + 24 + i * 2))
			flame(L, "f_wall", o + Vector2(0, 8), z * lerpf(.55, 1.12, k), 1.0)
			at(L, "t_7_h", o, z, Color(1, .5, .2, .8))

# a piece of armour on its way: from far out, turning, to exactly where it belongs
func piece(L: Node2D, k: String, glow: bool) -> void:
	var land: float = HIT[k]
	var u := (t - land + FLY) / FLY
	if u <= 0 or (u >= 1 and glow): return
	if t >= (HIT.helmet if k == "helmet" else (LEGS_ON if k.begins_with("leg") else BODY_ON)): return  # it is in the picture by now
	var x: Texture2D = g.kit_tex("p_" + k)
	var z := zoom()
	var mid: Vector2 = body() + (x.get_size() / 2 - g.kit_ab("p_" + k)) * z
	var rest := pow(1 - minf(u, 1), 1.5)
	var p: Vector2 = mid + FROM[k] * rest
	var sd := signf(FROM[k].x)
	if glow:
		var d: Vector2 = -FROM[k].normalized()
		pic(L, "streak", p - d * 150, Vector2(.75, 2.4), col(EMBER, .9), d.angle())
		pic(L, "streak", p - d * 110, Vector2(.5, 1.0), col(HOT, 1), d.angle())
		pic(L, "glow", p, Vector2(.8, .8), col(EMBER, .5))
		return
	var fresh := maxf(0, 1 - (t - land) / 7.0) if u >= 1 else 0.0
	L.draw_set_transform_matrix(g.T * Transform2D(rest * 7 * sd, Vector2(z, z) * (1 + 1.3 * rest), 0, p))
	L.draw_texture(x, -x.get_size() / 2, Color(1 + 1.6 * fresh, 1 + 1.3 * fresh, 1 + fresh, a))
	L.draw_set_transform_matrix(g.T)

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			closeUp(L, "close_0", Vector2(W / 2 - 150 + t * .7, H / 2 + 60 - t * .5) + shake(t - 26, 7), 1.0 + .0026 * t)
		1:
			var tremble := Vector2(rnd2(), rnd2() * .4) * 1.4 * sm(FIRE + 10, FIRE + 40)
			at(L, "t_0", o + tremble, z)
		2:
			var w := exp(-last_hit() * .28) * .35
			at(L, pose_now(), o, z, Color(1 + w, 1 + w * .8, 1 + w * .6))
			for k in HIT: piece(L, k, false)
		3:
			closeUp(L, "close_1", Vector2(W / 2 - 40 + (t - FACE) * 1.1, H / 2 + 20) + shake(t - FACE - 8, 10), 1.02 + .0012 * (t - FACE) + .2 * exp(-(t - FACE) * .35))
		5:
			pic(L, "glow", o, Vector2(1.9, .22), Color(0, 0, 0, .8 * a))
			at(L, "t_6", o, z)
		6:
			pic(L, "glow", o, Vector2(1.5, .2), Color(0, 0, 0, .8 * a))
			at(L, "t_7", o, z)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var o := body()
	var z := zoom()
	match shot():
		0:
			var e := Vector2(W / 2 - 150 + t * .7, H / 2 + 60 - t * .5) + (GEM - Vector2(720, 441)) * (1.0 + .0026 * t)
			gem(L, e, .3 + .9 * sm(16, 30))
			blast(L, e, t - 26, 5)
		1:
			embers(L, 26, sm(FIRE + 10, FIRE + 24))
			blast(L, o - Vector2(0, 260) * z, t - FIRE - 12, 20)
		2:
			for k in HIT: piece(L, k, true)
			ribbons(L, true, .75 - .5 * sm(158, 178))
			embers(L, 24, .9, 1.6)
			for k in HIT:
				var q: float = t - HIT[k]
				if q >= 0 and q < 16:
					var x: Texture2D = g.kit_tex("p_" + k)
					soft = .3  # nine of them close together: kept low, for eyes that cannot take flicker
					blast(L, o + (x.get_size() / 2 - g.kit_ab("p_" + k)) * z, q, hash(k) % 90)
					soft = 1.0
		3:
			var e := Vector2(W / 2 - 40 + (t - FACE) * 1.1, H / 2 + 20) + Vector2(355, -40)
			var k := sin(clampf((t - FACE - 6) / 20.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", e, Vector2(1.7, 1) * k, col(HOT, k))
			embers(L, 20, .8, 2.0)
		5:
			var q: float = t - LAND
			for i in 34:  # stones and sparks thrown up
				var an := -PI * (.08 + .84 * hs(i))
				var v := 9 + 15 * hs(i + 20)
				var p := o + Vector2(cos(an) * v * q, sin(an) * v * q + .42 * q * q)
				if p.y < H + 20: pic(L, "streak", p, Vector2(.12, .5), col(HOT.lerp(EMBER, hs(i + 9)), clampf(1.4 - q / 34.0, 0, 1)), (Vector2(cos(an) * v, sin(an) * v + .84 * q)).angle())
			embers(L, 20, .8)
		6:
			embers(L, 44, 1)
			var k := sin(clampf((t - STAND - 30) / 20.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", o + Vector2(12, -640) * z, Vector2(1.4, .9) * k, col(HOT, k))

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * (.55 if s == 6 else .85)))
	for m in [[FIRE, 8.0, .8], [RISE, 9.0, .85], [HIT.helmet, 8.0, .75], [FACE, 9.0, .9], [LAND, 14.0, 1.0], [STAND, 12.0, .9]]:
		var q: float = t - m[0]
		if q >= 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(1, .95, .86, a * m[2] * pow(1 - q / m[1], 1.7) * (.35 if g.SAVE.calm else 1.0)))
	if s == 2 and t < 164:
		word(L, "แปลง", 60, 200, 78, Color.WHITE, RISE + 10)
		word(L, "ร่าง!!", 60, 302, 98, c, RISE + 22)
	if s == 6:
		word(L, F.nm, 40, 250, 52, Color.WHITE, STAND + 28)
		var k := out(STAND + 44, STAND + 60)
		letters(L, String(g.SAVE.name), 50 - 30 * (1 - k), 316, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 50 - 50 * (1 - k), 356, 20, col(Color(1, .92, .8), k), 4)
	var bar := 46.0
	if s == 0: bar = 46 + 90 * (1 - out(0, 14))
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, H - 15), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col(Color.WHITE, .92))
