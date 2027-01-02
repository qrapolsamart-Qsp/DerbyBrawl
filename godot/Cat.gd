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

# ---- the transformed look's own super: he makes the sign and there are three of him.
# Two run right across the street from both sides, then all three come down on whoever is left.
const SPLIT := 18
const RUN := [36, 48, 62]  # the first, the second, and both again the other way round
const RUN_T := 16
const SKY := 84  # they leap
const DOWN := 100  # and land
const TRIO_LEN := 132
const SIDE := 92.0

func trio_step(p, t: int) -> void:
	if t == 2: g.snd(1318, .4, "triangle", .06)
	if t == SPLIT:
		g.whoosh(1.5)
		g.thud(.8)
		g.flash("#ffffff", 5)
		for s in [-1, 0, 1]:
			for i in 5: g.fx.append({k = "dust", x = p.x + s * SIDE + g.rnd(-26, 26), y = p.y + g.rnd(-6, 8), t = 0})
			g.burst(p.x + s * SIDE, p.y, 60, 8, ["#ffffff", "#ff6b6b"], 5.0)
	for i in RUN.size():
		if t == RUN[i]:
			g.whoosh(1.3 + .15 * i)
			p.hs = {}
		if t >= RUN[i] and t < RUN[i] + RUN_T:
			g.shake = maxf(g.shake, 6.0)
			for w in ([1] if i == 0 else ([-1] if i == 1 else [1, -1])):
				var x: float = run_x(t - RUN[i], w)
				for e in g.foes.duplicate():
					if not p.hs.has(e) and g.onScreen(e) and absf(e.x - x) < 62:
						p.hs[e] = true
						g.hit(p, e, 15, false, w * 2)
						g.fx.append({k = "claw", x = e.x, y = e.y, t = 0, n = 14, f = w, s = 1.0, col = "#ff6b6b"})
						g.snd(1000 + 160 * i, .1, "sawtooth", .04)
	if t == SKY: g.whoosh(.8)
	p.z = trio_z(t)
	p.vz = 0
	if t == DOWN:
		g.superBang("#ffe3e3")
		g.fx.append({k = "txt", s = "เมี้ยว x3!!", x = p.x, y = p.y, z = 215.0, t = 0})
		for s in [-1, 0, 1]:
			var x: float = p.x + s * 190
			g.mark("crack", x, p.y, 120.0)
			g.fx.append({k = "ring", x = x, y = p.y, t = 0, s = 1.4, col = "#ff8a8a"})
			for j in 2: g.fx.append({k = "claw", x = x, y = p.y, t = -j * 4, n = 16, f = 1 if j == 0 else -1, s = 1.5, col = ["#ff3b4e", "#ffffff"][j]})
		for e in g.foes.duplicate():
			if g.onScreen(e) and e.hp > 0:
				if e.state == "down": g.setst(e, "hurt")  # nobody sleeps through this one
				g.hit(p, e, 42, true, g.sg1(e.x - p.x) * 7)

func run_x(q: int, way: int) -> float:  # across the screen, edge to edge
	return g.cam + g.W / 2.0 + way * (q / float(RUN_T - 1) - .5) * (g.W + 160)

func trio_pose(t: int) -> String:
	if t < SPLIT + 4: return "x_0"
	if t < SKY: return "x_1" if t < RUN[0] else "x_3"
	if t < DOWN: return "x_4"
	return "x_1" if t < DOWN + 10 else "x_5"

func trio_z(t: int) -> float:  # how high they are in the last leap
	return maxf(0, 150 * sin(clampf((t - SKY) / float(DOWN - SKY), 0, 1) * PI))

func _cat(k: String, x: float, y: float, z: float, face: float, a := 1.0) -> void:
	g.ell(x, y, 30 * (1 - z / 500), 7, Color(0, 0, 0, .35 * a))
	g.xf(Transform2D(0, Vector2(face, 1), 0, Vector2(x, y - z)))
	g.draw_texture(g.kit_tex(k), -g.kit_ab(k), g.cc(Color(1, 1, 1, a)))
	g.xr()

# his two doubles; he himself is drawn by the game
func draw_trio(p, t: int) -> void:
	if t < SPLIT or t > TRIO_LEN: return
	for w in [1, -1]:
		var first: int = RUN[0] if w == 1 else RUN[1]
		if t < first:
			_cat(trio_pose(t) if t < RUN[0] else "x_1", p.x - w * SIDE, p.y - 6, 0, p.face)
		elif t < SKY:
			for r in ([RUN[0], RUN[2]] if w == 1 else [RUN[1], RUN[2]]):
				if t >= r and t < r + RUN_T:
					for j in range(3, -1, -1):  # with the shades of where he just was
						if t - r - j >= 0: _cat("x_2" if j > 0 or (t - r) % 8 < 4 else "x_3", run_x(t - r - j, w), p.y + w * 12, 0, w, .22 * (4 - j) if j > 0 else 1.0)
		else:
			var u := clampf((t - SKY) / float(DOWN - SKY), 0, 1)
			var x: float = p.x - w * lerpf(420, 190, u)
			_cat(trio_pose(t), x, p.y, trio_z(t) + 130 * (1 - u), w if t < DOWN + 10 else p.face, 1.0 - clampf((t - 122) / 9.0, 0, 1))
