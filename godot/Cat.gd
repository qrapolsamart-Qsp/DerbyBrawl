extends RefCounted
# the red-and-white shirt (kit 6): the ninja cat. Three rakes of his claws, then a giant paw comes down on what is left.
# His transformed look never falls over, and his last punch rakes three rows.

const RAKES := [10, 22, 34]
const PAW := 54  # the paw touches the ground
const LEN := 74
const REACH := 300.0

var g: Node2D

func pawX(p) -> float:
	return clampf(p.x + p.face * 165, g.cam + 130, g.cam + g.W - 130)

func super_step(p, t: int) -> void:
	var b := RAKES.find(t)
	if b >= 0:
		g.whoosh(1.4 + .2 * b)
		g.snd(900 + 260 * b, .12, "sawtooth", .04)
		for i in 3: g.fx.append({k = "claw", x = p.x + p.face * (70 + i * 95), y = p.y, t = -i * 2, n = 14, f = p.face * (1 if b % 2 == 0 else -1), s = 1.0 + .18 * b, col = ["#ffffff", "#ff6b6b", "#ffffff"][b]})
		g.shake = maxf(g.shake, 7.0)
		for e in g.foes.duplicate():
			var d: float = (e.x - p.x) * p.face
			if g.onScreen(e) and d > -90 and d < REACH and absf(e.y - p.y) < 80:
				g.hit(p, e, 12, false, p.face * 2)
				g.burst(e.x, e.y, 70, 4, ["#ff5468", "#ffffff"], 5.0)
	if t == PAW - 14: g.snd(1200, .4, "sine", .05)
	if t == PAW:
		var x := pawX(p)
		g.superBang("#ffe3e3")
		g.mark("crack", x, p.y, 170.0)
		g.fx.append({k = "ring", x = x, y = p.y, t = 0, s = 2.2, col = "#ff8a8a"})
		g.fx.append({k = "txt", s = "เมี้ยววว!!", x = x, y = p.y, z = 235.0, t = 0})
		for i in 8: g.fx.append({k = "dust", x = x + g.rnd(-120, 120), y = p.y + g.rnd(-14, 14), t = 0})
		for e in g.foes.duplicate():
			if g.onScreen(e) and absf(e.x - p.x) < 520 and absf(e.y - p.y) < 130:
				g.hit(p, e, 34 if absf(e.x - x) < 190 else 22, true, signf(e.x - x + .01) * 6)

func pose(t: int) -> String:
	for b in RAKES.size():
		if t >= RAKES[b] - 3 and t < RAKES[b] + 9: return "c_cross" if b % 2 == 0 else "c_upper"
	if t >= PAW - 14: return g.gfr("sup_2")
	return g.gfr("sup_0") if t < 10 else g.gfr("sup_1")

# last punch of the combo while transformed
func rake(p) -> void:
	g.whoosh(1.3)
	g.fx.append({k = "claw", x = p.x + p.face * 78, y = p.y, t = 0, n = 13, f = p.face, s = .95, col = "#ffb0b0"})
	for e in g.foes.duplicate():
		var d: float = (e.x - p.x) * p.face
		if e.hp > 0 and not p.hs.has(e) and d > -10 and d < 135 and absf(e.y - p.y) < 62:
			p.hs[e] = true
			g.hit(p, e, 16, true, p.face * 5)

# four curved cuts in the air, thick in the middle
func draw_claw(f: Dictionary) -> void:
	if f.t < 0: return
	var q: float = f.t / float(f.n)
	var grow := minf(1, q * 3)
	var a := 1 - maxf(0, q - .45) / .55
	for i in 4:
		for z in [[1.0, Color(f.col)], [.45, Color.WHITE]]:
			var up := PackedVector2Array()
			var dn := PackedVector2Array()
			for j in 9:
				var u := j / 8.0 * grow
				var c := Vector2(f.x + f.f * (lerpf(-46, 40, u) + (i - 1.5) * 21) * f.s, f.y - 74 + (lerpf(-52, 46, u) - sin(u * PI) * 12 + absf(i - 1.5) * 7) * f.s)
				var w: float = sin(u * PI) * 6.5 * z[0] * f.s + .4
				up.append(c + Vector2(w * f.f, -w * .5))
				dn.append(c - Vector2(w * f.f, -w * .5))
			dn.reverse()
			up.append_array(dn)
			if grow > .1: g.draw_colored_polygon(up, g.cc(Color(z[1].r, z[1].g, z[1].b, .9 * a)))

# the paw drops out of the sky, squashes, and lifts again
func draw_paw(p, t: int) -> void:
	if t < PAW - 16: return
	var x := pawX(p)
	var h := 0.0
	var sq := 1.0
	if t < PAW: h = pow((PAW - t) / 16.0, 1.4) * 520
	elif t < PAW + 8: sq = 1.0 - .22 * (1 - (t - PAW) / 8.0)
	else: h = pow(maxf(0, t - PAW - 8) / 14.0, 2) * 420
	g.ell(x, p.y, 118 * (1 - minf(h, 480) / 700), 24, Color(0, 0, 0, .45))
	g.xf(Transform2D(0, Vector2(1 + (1 - sq) * .7, sq), 0, Vector2(x, p.y - h)))
	for o in [[7.0, Color("#3a1c22")], [0.0, Color("#ffffff")]]:  # the leg, and the fur round the paw
		var w: float = o[0]
		g.draw_rect(Rect2(-62 - w, -760, 124 + w * 2, 700), g.cc(o[1]))
		g.ell(0, -62, 104 + w, 66 + w, o[1])
		for i in 4: g.circ(-75 + i * 50, -32 - (8 if i in [1, 2] else 0) + 6, 31 + w, o[1])
	for i in 5: g.draw_rect(Rect2(-62, -720 + i * 118, 124, 46), g.cc(Color("#e23b3b")))  # striped like his shirt
	for i in 4: g.ell(-75 + i * 50, -24 - (8 if i in [1, 2] else 0), 13, 15, "#ff9db0")
	g.ell(0, -74, 42, 26, "#ff9db0")
	g.xr()
