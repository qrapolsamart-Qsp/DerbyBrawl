extends RefCounted
# the all-red shirt (kit 7): the fire bird. He calls it up with a raised fist; it dives across the street, turns, and comes back.
# His transformed look gets up from the ashes once in every ground.

const RISE := 18   # it bursts out of him
const DIVE1 := 44  # across, the way he faces
const DIVE2 := 78  # and back
const CROSS := 22  # frames it takes to cross the screen
const LEN := 112

var g: Node2D
var used := false  # the ashes, once per ground

func at(p, t: int) -> Vector3:  # x, height over the ground, way it flies
	if t < DIVE1 - 4:
		var q := maxf(0, t - RISE) / float(DIVE1 - 4 - RISE)
		return Vector3(p.x + p.face * sin(q * PI) * 60, 80 + q * q * 560, p.face)
	var back := t >= DIVE2 - 6
	var u := (t - (DIVE2 if back else DIVE1)) / float(CROSS)
	var way: int = -p.face if back else p.face
	var x: float = g.cam + g.W / 2.0 + way * (u - .5) * (g.W + 360)
	return Vector3(x, 78 + pow(absf(u - .5) * 2, 2) * 150, way)

func super_step(p, t: int) -> void:
	if t == RISE:
		g.flash("#ffb03a", 6)
		g.whoosh(.7)
		g.snd(520, .5, "sawtooth", .05)
		g.fx.append({k = "ring", x = p.x, y = p.y, t = 0, s = 1.3, col = "#ff9a2e"})
		g.burst(p.x, p.y, 90, 24, ["#ffd23f", "#ff7a1a", "#ff3b1f"], 8.0)
	for d in [DIVE1, DIVE2]:
		if t == d:
			g.whoosh(.55)
			g.snd(900 if d == DIVE1 else 1100, .4, "sawtooth", .05)
			p.hs = {}
		if t >= d and t < d + CROSS + 4:
			var b: Vector3 = at(p, t)
			g.shake = maxf(g.shake, 9.0)
			if t % 2 == 0: g.burst(b.x - b.z * 60, p.y, b.y * .6, 5, ["#ffd23f", "#ff7a1a", "#ff3b1f"], 5.0)
			if t % 7 == 0: g.mark("scorch", b.x, p.y + g.rnd(-30, 30), 90.0)
			for e in g.foes.duplicate():
				if not p.hs.has(e) and g.onScreen(e) and absf(e.x - b.x) < 80:
					p.hs[e] = true
					g.hit(p, e, 30 if d == DIVE1 else 38, d == DIVE2, b.z * (3 if d == DIVE1 else 7))
					if e.hp > 0: g.setBurn(e, 150)
	if t == DIVE2 + CROSS / 2: g.superBang("#ffb03a")

func pose(t: int) -> String:
	return g.gfr("sup_0") if t < RISE - 4 else g.gfr("sup_1")

# the blow that would have finished him: true when he burns up and stands again
func rise(p) -> bool:
	if used or not g.hasPower("phoenix"): return false
	used = true
	p.hp = round(p.mx_hp * .4)
	p.inv = 90
	g.superBang("#ffb03a")
	g.fx.append({k = "bird", x = p.x, y = p.y, t = 0, n = 46, f = p.face})
	g.fx.append({k = "ring", x = p.x, y = p.y, t = 0, s = 2.0, col = "#ff9a2e"})
	g.fx.append({k = "txt", s = "ฟื้นจากเถ้า!!", x = p.x, y = p.y, z = 225.0, t = 0})
	g.burst(p.x, p.y, 60, 30, ["#ffd23f", "#ff7a1a", "#777777"], 8.0)
	for e in g.foes.duplicate():
		if absf(e.x - p.x) < 200 and absf(e.y - p.y) < 90: g.hit(p, e, 14, true, signf(e.x - p.x + .01) * 6)
	return true

func _poly(pts: Array, o: Vector2, s: float, way: float, col: Color) -> void:
	var out := PackedVector2Array()
	for q: Vector2 in pts: out.append(o + Vector2(q.x * way, q.y) * s)
	if Geometry2D.triangulate_polygon(out).size() > 0: g.draw_colored_polygon(out, g.cc(col))

# one layer of the bird, flying to the right; beat -1..1 is the wing stroke
func _layer(o: Vector2, s: float, way: float, beat: float, t: float, k: float, col: Color) -> void:
	for i in 3:  # tail plumes
		var w := sin(t * .5 + i * 1.7) * 9
		var y := (i - 1) * 17.0
		_poly([Vector2(-20, y * .3 - 8 * k), Vector2(-75, y + w * .5 - 8 * k), Vector2(-60 - 95 * k, y * 1.7 + w), Vector2(-75, y + w * .5 + 8 * k), Vector2(-20, y * .3 + 8 * k)], o, s, way, col)
	for side in [-.72, 1.0]:  # far wing, near wing
		var up: float = -beat * 88
		var r := Vector2(-4 if side > 0 else 14, -4)
		var pts := [r + Vector2(24, 0) * k, r + Vector2(16, up * .55 - 16 * k), r + Vector2(-18, up * 1.05 - 16 * k)]
		for i in 5:  # feathers, from the tip back to the body
			var u := i / 4.0
			pts.append(r + Vector2(-58 - 28 * k + u * 44, up * (1.15 - u * .95) + (10 + 22 * u) * k))
			if i < 4: pts.append(r + Vector2(-34 + u * 26, up * (.98 - u * .9) + 6 * k))
		pts.append(r + Vector2(-24, 6) * k)
		var c := col if side > 0 else Color(col.r * .8, col.g * .72, col.b * .7, col.a)
		_poly(pts, o, s * absf(side), way, c)
	_poly([Vector2(-34, 0), Vector2(-12, -17 * k), Vector2(26, -15 * k), Vector2(40, -24 * k), Vector2(54, -21 * k), Vector2(60, -12), Vector2(50, -2 * k), Vector2(28, 10 * k), Vector2(-8, 15 * k)], o, s, way, col)
	for i in 3:  # crest
		_poly([Vector2(40, -18 * k), Vector2(26 - i * 9, -34 - 5 * i + sin(t * .6 + i) * 4), Vector2(50, -20 * k)], o, s, way, col)

func draw_bird(x: float, y: float, s: float, way: float, t: float, a := 1.0) -> void:
	var o := Vector2(x, y)
	var beat := .72 + .42 * sin(t * .42)  # never flat, or he looks like an arrow
	for i in 5: g.circ(x, y, (110 - i * 17) * s, Color(1, .45 + i * .04, .1, .045 * a))
	_layer(o, s * 1.12, way, beat, t, 1.15, Color(.62, .08, .04, a))
	_layer(o, s, way, beat, t, 1.0, Color(1, .33, .08, a))
	_layer(o, s * .8, way, beat, t, .8, Color(1, .66, .14, a))
	_layer(o, s * .52, way, beat, t, .7, Color(1, .93, .55, a))
	_poly([Vector2(58, -19), Vector2(80, -8), Vector2(57, -5)], o, s, way, Color(1, .85, .25, a))
	g.circ(x + 48 * s * way, y - 14 * s, 3.2 * s, Color(.15, .03, .02, a))

func draw_super(p, t: int) -> void:
	if t < RISE or t > DIVE2 + CROSS + 4: return
	var b: Vector3 = at(p, t)
	if b.y > 620: return
	var s := lerpf(.5, 1.5, clampf((t - RISE) / 14.0, 0, 1))
	g.ell(b.x, p.y, 95 * s * .8, 16, Color(1, .4, .05, .22))
	draw_bird(b.x, p.y - b.y, s, b.z, t)

func draw_fx(f: Dictionary) -> void:  # rising out of the ashes
	var q: float = f.t / float(f.n)
	draw_bird(f.x, f.y - 60 - q * q * 330, .7 + q * .7, f.f, f.t, 1 - maxf(0, q - .6) / .4)
