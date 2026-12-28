extends RefCounted
# the red shirt with white sleeves (kit 8): the gunner. He salutes, and the old guns of his ground answer with a salvo.
# His transformed look unfolds two guns over its shoulders, and sends small rockets after the nearest foes by itself.

const BALLS := [16, 25, 34, 43, 52]  # each lands
const BIG := 74  # and the one for luck
const FALL := 11
const LEN := 104
const EVERY := 95  # frames between two flights of rockets
const FLIGHT := 26

var g: Node2D
var at := []  # where the balls come down
var hitting := false  # a rocket is doing the hitting, not his fists
var rockets := []  # {t, a, b, e}: from, to, whom

func bigX(p) -> float:
	return clampf(p.x + p.face * 150, g.cam + 150, g.cam + g.W - 150)

func super_step(p, t: int) -> void:
	if t == 0: at = []
	if t == 2: g.snd(160, .7, "sawtooth", .05)
	for i in BALLS.size():
		if t == BALLS[i] - FALL:
			g.thud(.7)
			g.snd(1500 - i * 60, .3, "sine", .04)
			var live: Array = g.foes.filter(func(e): return g.onScreen(e) and e.hp > 0)
			at.append(Vector2(live[i % live.size()].x, live[i % live.size()].y) if not live.is_empty() else Vector2(p.x + p.face * (80 + i * 70), p.y))
		if t == BALLS[i]: boom(p, at[i], 100, 15, false, 1.0)
	if t == BIG - FALL: g.snd(1100, .4, "sine", .05)
	if t == BIG:
		g.superBang("#ffd0a0")
		boom(p, Vector2(bigX(p), p.y), 460, 36, true, 2.1)
		g.fx.append({k = "txt", s = "ตูมมม!!", x = bigX(p), y = p.y, z = 225.0, t = 0})

func boom(p, o: Vector2, r: float, dmg: float, kd: bool, s: float) -> void:
	g.thud(1.0)
	g.shake = maxf(g.shake, 9.0)
	g.mark("crack", o.x, o.y, 80.0 * s)
	g.mark("scorch", o.x, o.y, 90.0 * s)
	g.fx.append({k = "ring", x = o.x, y = o.y, t = 0, s = s, col = "#ff9a2e"})
	g.burst(o.x, o.y, 14, int(16 * s), ["#ffd23f", "#ff7a1a", "#ff3b1f", "#777777"], 7.0)
	for i in int(5 * s): g.fx.append({k = "dust", x = o.x + g.rnd(-50, 50) * s, y = o.y + g.rnd(-10, 12), t = 0})
	if dmg <= 0: return
	for e in g.foes.duplicate():
		if e.hp <= 0 or not g.onScreen(e) or absf(e.x - o.x) > r or absf(e.y - o.y) > maxf(70, r * .4): continue
		if kd and e.state == "down": g.setst(e, "hurt")
		g.hit(p, e, dmg, kd, signf(e.x - o.x + .01) * (7 if kd else 3))

func pose(t: int) -> String:
	return g.gfr("sup_0") if t < 6 else ("c_upper" if t < BIG - 6 else g.gfr("sup_2"))

func ball(o: Vector2, r: float, from: Vector2) -> void:  # black iron, with fire behind it
	var d := (from - o).normalized()
	var n := d.orthogonal()
	for z in [[1.0, 5.5, Color(1, .3, .06, .7)], [.7, 4.0, Color(1, .65, .15, .8)], [.4, 2.8, Color(1, .95, .6, .9)]]:
		g.draw_colored_polygon(PackedVector2Array([o + n * r * z[0], o + d * r * z[1] + n * sin(g.G * .9) * r * .3, o - n * r * z[0]]), g.cc(z[2]))
	g.circ(o.x, o.y, r + 2, Color(.04, .04, .05))
	g.circ(o.x, o.y, r, Color(.17, .18, .21))
	g.circ(o.x - r * .3, o.y - r * .35, r * .32, Color(.55, .58, .64))

func draw_super(p, t: int) -> void:
	for i in at.size() + 1:
		var last: bool = i == at.size()
		var land: int = BIG if last else BALLS[i]
		var q := (t - land + FALL) / float(FALL)
		if q < 0 or q >= 1: continue
		var to: Vector2 = Vector2(bigX(p), p.y) if last else at[i]
		var r := 42.0 if last else 17.0
		var from := to + Vector2(-p.face * 260, -560)
		g.ell(to.x, to.y, r * (.6 + 1.4 * q), r * .4 * (.6 + 1.4 * q), Color(0, 0, 0, .5 * q))
		ball(from.lerp(to - Vector2(0, r), q), r, from)

# ---- the transformed look's own super: the guns on his back swing forward and mark everyone; three volleys,
# a low flight across the street dropping bombs, and he comes down in the middle of it
const SWING := 12  # the guns come up
const LOCK := 24  # and point; the marks close
const VOLLEY := [42, 55, 68]
const SHELL := 9  # frames in the air
const TAKEOFF := 84  # out over the edge he faces
const BACK := 104  # in again from behind
const TOUCH := 122
const GUNS_LEN := 160
const MUZZLES := [Vector2(-20, 113), Vector2(14, 111)]  # at the kick, when the picture leans back
var marks := []  # whom the volley goes to: {e, o}
var lastX := 0.0  # where the last bomb went off

func away(t: int) -> bool:  # he is drawn by draw_guns, not where the game thinks he stands
	return t >= TAKEOFF and t < TOUCH

func fly_at(p, t: int) -> Vector2:  # x, height
	var f: float = p.face
	if t < BACK:
		var u := (t - TAKEOFF) / float(BACK - TAKEOFF - 2)
		return Vector2(lerpf(p.x, g.cam + (g.W + 150 if f > 0 else -150.0), u * u), 46 * minf(1, u * 3))
	var v := (t - BACK) / float(TOUCH - BACK)
	return Vector2(lerpf(g.cam + (-150.0 if f > 0 else g.W + 150), p.x, v), 46 * minf(1, (1 - v) * 4))

func aim() -> void:
	marks = []
	for e in g.foes:
		if g.onScreen(e): marks.append({e = e, o = Vector2(e.x, e.y)})
	while marks.size() < 4: marks.append({e = null, o = Vector2(g.cam + g.rnd(60, g.W - 60), g.rnd(g.TOP, g.BOT))})

func guns_step(p, t: int) -> void:
	if t == 0: marks = []
	if t == 2: g.snd(120, .5, "sawtooth", .05)
	if t == SWING:
		g.matSnd("pipe", .9)
		g.whoosh(1.0)
	if t == LOCK:
		g.matSnd("pipe", 1.0)
		aim()
	for i in 3:
		if t == LOCK + 4 + i * 5: g.snd(1500 + 250 * i, .07, "square", .03)
	for v in VOLLEY:
		if t == v:
			aim()
			g.thud(1.2)
			g.snd(90, .3, "sawtooth", .08)
			g.shake = maxf(g.shake, 8.0)
			g.rumble(.6, .12)
			for i in 4: g.fx.append({k = "dust", x = p.x - p.face * g.rnd(20, 70), y = p.y + g.rnd(-6, 8), t = 0})
		if t == v + SHELL:
			for m in marks: boom(p, m.o, 0, 0, false, .55)
			for e in g.foes.duplicate():
				if g.onScreen(e): g.hit(p, e, 12, false, signf(e.x - p.x + .01) * 2)
	for d in [TAKEOFF, BACK]:
		if t == d:
			g.whoosh(.6)
			g.snd(260 if d == TAKEOFF else 340, .5, "sawtooth", .06)
			p.hs = {}
			lastX = fly_at(p, t).x
	if away(t):
		var o := fly_at(p, t)
		if absf(o.x - lastX) > 105 and o.x > g.cam - 20 and o.x < g.cam + g.W + 20:
			boom(p, Vector2(lastX, p.y + g.rnd(-22, 22)), 0, 0, false, .8)
			lastX = o.x
		for e in g.foes.duplicate():
			if not p.hs.has(e) and g.onScreen(e) and absf(e.x - o.x) < 85:
				p.hs[e] = true
				g.hit(p, e, 16, false, p.face * 3)
	if t == TOUCH:
		g.superBang("#ffd0a0")
		boom(p, Vector2(p.x, p.y), 0, 0, false, 2.1)
		g.fx.append({k = "txt", s = "ตูมมม!!", x = p.x, y = p.y, z = 215.0, t = 0})
		for e in g.foes.duplicate():
			if g.onScreen(e) and e.hp > 0:
				if e.state == "down": g.setst(e, "hurt")
				g.hit(p, e, 36, true, signf(e.x - p.x + .01) * 7)

func guns_pose(t: int) -> String:
	if t < SWING: return "x_0"
	if t < LOCK: return "x_1"
	if t < TOUCH:
		for v in VOLLEY:
			if t >= v and t < v + 7: return "x_3"
		return "x_2"
	return "land" if t < TOUCH + 14 else "x_5"

func draw_guns(p, t: int) -> void:
	if away(t):
		var o := fly_at(p, t)
		g.ell(o.x, p.y, 60, 11, Color(0, 0, 0, .35))
		var b := Vector2(o.x - p.face * 72, p.y - o.y - 18)
		for i in 7: g.circ(b.x - p.face * i * 13, b.y + g.rnd(-2, 2), (13 - i * 1.6), Color(.45 + .4 * float(i < 2), .85, 1, .55 - i * .07))
		g.xf(Transform2D(0, Vector2(p.face, 1), 0, Vector2(o.x, p.y - o.y)))
		g.draw_texture(g.kit_tex("x_4"), -g.kit_ab("x_4"))
		g.xr()
		return
	if t >= LOCK and t < VOLLEY[2] + SHELL:  # the marks
		for m in marks:
			var o: Vector2 = Vector2(m.e.x, m.e.y - 62) if m.e != null and m.e.hp > 0 else m.o
			if m.e == null: continue
			var r := lerpf(70, 26, clampf((t - LOCK) / 12.0, 0, 1))
			var rc := Color(1, .25, .2, .95)
			g.ells(o.x, o.y, r, r, rc, 2.5)
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2 + t * .05)
				g.line(o.x + d.x * r * .7, o.y + d.y * r * .7, o.x + d.x * r * 1.35, o.y + d.y * r * 1.35, 2.5, rc)
	for v in VOLLEY:
		if t >= v and t < v + 6:
			for z in MUZZLES:
				var o := Vector2(p.x + p.face * (z.x + 12), p.y - z.y - 12)
				g.circ(o.x, o.y, 22 - (t - v) * 3, Color(1, .55, .12, .85))
				g.circ(o.x, o.y, 12 - (t - v) * 1.5, Color(1, .95, .7, .95))
		var q: float = (t - v) / float(SHELL)
		if q < .12 or q >= 1: continue
		for i in marks.size():
			var z: Vector2 = MUZZLES[i % 2]
			var from := Vector2(p.x + p.face * (z.x + 14), p.y - z.y - 8)
			var to: Vector2 = marks[i].o - Vector2(0, 14)
			var o := from.lerp(to, q) - Vector2(0, 90 * sin(q * PI))
			var w := from.lerp(to, maxf(0, q - .1)) - Vector2(0, 90 * sin(maxf(0, q - .1) * PI))
			ball(o, 8.0, o + (w - o).normalized() * 60 if q > 0 else from)

# ---- the transformed look: rockets out of the shoulders
func step() -> void:
	for m in rockets: m.t += 1
	for m in rockets.duplicate():
		if m.t < FLIGHT: continue
		rockets.erase(m)
		var o: Vector2 = m.b
		g.burst(o.x, o.y, 60, 9, ["#ffd23f", "#ff7a1a", "#8fe8ff"], 6.0)
		g.fx.append({k = "ring", x = o.x, y = o.y, t = 0, s = .6, col = "#ff9a2e"})
		g.thud(.6)
		hitting = true
		for e in g.foes.duplicate():
			if e.hp > 0 and e.state != "held" and absf(e.x - o.x) < 50 and absf(e.y - o.y) < 30: g.hit(g.P, e, 6, false, signf(e.x - g.P.x + .01) * 2)
		hitting = false
	if not g.hasPower("iron") or g.G % EVERY != 0 or g.P.hp <= 0 or g.P.state in ["sp", "morph", "down"]: return
	var near: Array = g.foes.filter(func(e): return g.onScreen(e) and e.hp > 0 and e.state != "down")
	if near.is_empty(): return
	near.sort_custom(func(a, b): return absf(a.x - g.P.x) < absf(b.x - g.P.x))
	g.whoosh(1.8)
	for i in 3:
		rockets.append({t = -i * 4, a = Vector2(g.P.x - g.P.face * 14, g.P.y - g.P.z - 92), e = near[i % near.size()], b = Vector2.ZERO})

func path(m: Dictionary, u: float) -> Vector2:
	if m.e.hp > 0: m.b = Vector2(m.e.x, m.e.y)
	var to: Vector2 = m.b - Vector2(0, 62)
	var top: Vector2 = Vector2((m.a.x * 2 + to.x) / 3.0, minf(m.a.y, to.y) - 95)
	return m.a.lerp(top, u).lerp(top.lerp(to, u), u)

func draw_rockets() -> void:
	for m in rockets:
		if m.t < 0: continue
		var u: float = m.t / float(FLIGHT)
		var o := path(m, u)
		var d := (path(m, u + .03) - o).normalized()
		var n := d.orthogonal()
		for j in range(1, 7): g.circ(path(m, maxf(0, u - j * .05)).x, path(m, maxf(0, u - j * .05)).y, 1.5 + j * .7, Color(1, .8 - j * .08, .55, .55 - j * .08))
		g.draw_colored_polygon(PackedVector2Array([o - d * 7 + n * 3, o - d * (14 + 4 * sin(g.G)), o - d * 7 - n * 3]), g.cc(Color(.55, .92, 1)))
		g.draw_colored_polygon(PackedVector2Array([o + d * 10, o + d * 4 + n * 3.6, o - d * 8 + n * 3.6, o - d * 8 - n * 3.6, o + d * 4 - n * 3.6]), g.cc(Color(.86, .2, .15)))
		g.draw_colored_polygon(PackedVector2Array([o + d * 10, o + d * 4 + n * 3.6, o + d * 4 - n * 3.6]), g.cc(Color(1, .8, .3)))
