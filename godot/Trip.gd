extends RefCounted
# The map between two grounds: the hero walks from the one he has beaten to the next, then waits to be sent in.
# Game.gd calls go() and, while mode is "trip", step() and draw(). from -1: he comes back to a saved game and is
# already standing there.

const STAMP := 34  # frames the camera holds on the beaten ground first
const WALK_MIN := 90
const WALK_MAX := 170
const SPOT := {left = Vector2(30, 0), right = Vector2(-30, 0), top = Vector2(30, 0)}  # beside the pin, away from its name
const SEEN_X := 320.0  # the middle of the map that the card leaves free

var g: Node2D
var from := -1
var to := 0
var fresh := false  # the run has yet to be started (from the title), not only the next ground
var t := 0
var n := 0  # frames the walk takes
var here := 0  # frames since he got there

func go(a: int, b: int, start := false) -> void:
	from = a
	to = b
	fresh = start
	t = 0
	here = 0
	n = 0 if a < 0 else int(clampf(WALK_MIN + g.TEAMS[a].at.distance_to(g.TEAMS[b].at) * .45, WALK_MIN, WALK_MAX))
	g.ss = b
	g.mapT = 0
	g.mode = "trip"
	g.clearPressed()

func arrived() -> bool:
	return from < 0 or t >= STAMP + n

func step() -> void:
	t += 1
	if arrived():
		here += 1
		g.mapT += 1
		if here == 1 and from >= 0: g.snd(660, .1, "triangle", .05)
	elif t > STAMP and t % 16 == 0: g.snd(150, .03, "triangle", .025)
	if g.pressed.get("p") or g.pressed.get("b"):
		g.mode = "title"
		g.menuI = 1 if g.story or fresh else 0
	elif g.pressed.get("e") or g.pressed.get("a"):
		if not arrived():
			if t > 8: t = STAMP + n
		elif here > 14: enter()

func enter() -> void:
	g.snd(660, .06, "triangle", .04)
	if fresh:
		g.startGame(false, true)
		g.score = int(g.SAVE.sscore)
		g.score0 = g.score
	else: g.startStage(to)

func tap(at: Vector2) -> void:
	g.pressed["b" if g.tapped(g._back_rect_map(), at) else "e"] = true

# ---------------------------------------------------------------- drawing
func _stand(i: int) -> Vector2:  # where he stands at that ground, on the unzoomed map
	return g.TEAMS[i].at + g.TEAMS[i].head

func _q() -> float:
	return 1.0 if n == 0 else smoothstep(0.0, 1.0, clampf((t - STAMP) / float(n), 0, 1))

func _way(q: float, a: Vector2, b: Vector2) -> Vector2:
	return a.lerp(b, q) + Vector2(0, -sin(PI * q) * minf(34, a.distance_to(b) * .14))

func look() -> void:  # the camera: close enough to tell two grounds of one city apart
	var b := _stand(to)
	var a := _stand(from) if from >= 0 else b
	var z := clampf(300.0 / maxf(60.0, a.distance_to(b)), 1.35, 2.4)
	if from < 0: z = 1.6
	var c := a.lerp(b, _q())
	c.x = clampf(c.x, SEEN_X / z, g.W - (g.W - SEEN_X) / z)
	c.y = clampf(c.y, g.H / 2.0 / z, g.H - g.H / 2.0 / z)
	g.mapZ = z
	g.mapC = Vector2(SEEN_X, g.H / 2.0) - c * z

func draw() -> void:
	look()
	var a := Vector2.ZERO
	var b: Vector2 = g.mapXY(_stand(to)) + SPOT[g.TEAMS[to].nm]
	if from >= 0: a = g.mapXY(_stand(from)) + SPOT[g.TEAMS[from].nm]
	for i in g.TEAMS.size():
		if i != from and i != to: g.drawPin(i, g.CHAPTERS[g.chapter_of(to)].has(i))
	if from >= 0:
		g.drawPin(from)
		var m := maxi(4, int(a.distance_to(b) / 15.0))
		for j in range(1, m):
			var d := _way(j / float(m), a, b) + Vector2(0, 26)
			var done: bool = j / float(m) <= _q()
			g.ell(d.x, d.y, 4 if done else 3, 3 if done else 2.2, Color(1, .82, .25, 1) if done else Color(1, 1, 1, .55))
	g.drawPin(to)
	var p := b if from < 0 else _way(_q(), a, b)
	var walks := from >= 0 and t > STAMP and not arrived()
	var face := 1.0 if from < 0 or b.x >= a.x else -1.0
	if arrived(): face = 1.0
	var fr: String = g.gfr("walk6_%d" % (int(t / 6) % 6)) if walks else ("c_guard" if arrived() else g.gfr("win_0"))
	g.ell(p.x, p.y + 27, 17, 5, Color(0, 0, 0, .5))
	g.drawSprite(fr, p.x, p.y + 28, face, .62)
	g.hgrad(560, g.W, 0, g.H, Color(.02, .05, .08, 0), Color(.02, .05, .08, .6))
	var ch: int = g.chapter_of(to)
	var S: Dictionary = g.STAGES[to]
	g.rr(14, 14, 372, 74, 14, Color(.03, .05, .07, .82))
	g.stext("ไปต่อ ด่าน %d" % g.stage_no(to) if from >= 0 else "ด่าน %d" % g.stage_no(to), 30, 38, 28, "#ffd23f", "left")
	var way: String = "%s → %s" % [g.TEAMS[from].t, g.TEAMS[to].t] if from >= 0 else g.TEAMS[to].t
	g.text("บทที่ %d %s · %s" % [ch + 1, g.Story.CH[ch], way], 30, 70, 15, "#e7f1ea", "left", 600)
	if arrived():
		var off := 0.0 if from < 0 else 330.0 * pow(1.0 - minf(1, here / 16.0), 3)
		var T0: Transform2D = g.T
		g.T = Transform2D(0, Vector2(off, 0)) * T0
		g.xr()
		g.drawMapCard()
		g.T = T0
		g.xr()
	g.drawBtn(g._back_rect_map(), "กลับ")
