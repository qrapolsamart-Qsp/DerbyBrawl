extends RefCounted
# The turn of events in the middle of a ground, so that no two of them play alike. One wave in each of the first
# two rooms is an event instead of a plain fight; Game.gd asks start() when that wave begins and waits for done().
#   rush   hold out against a crowd that falls at one blow     smash  break everything before the clock runs out
#   storm  the fight goes on while things rain down            thief  a runner has the takings: catch him
#   dark   the lights fail; only the ground near you can be seen

const BY_TEAM := {  # by team number (STAGES): the event of the third wave, and of one wave in the second room
	0: ["rush", "storm"], 1: ["rush", "thief"], 2: ["storm", "smash"], 3: ["storm", "dark"], 4: ["storm", "dark"],
	5: ["smash", "rush"], 6: ["storm", "smash"], 7: ["thief", "dark"], 8: ["thief", "rush"], 9: ["thief", "storm"], 10: ["rush", ""]}
const RAIN := {0: "fire", 2: "fire", 3: "ice", 4: "rock", 6: "goo", 9: "bolt"}
const LAND := {fire = 56, ice = 42, rock = 52, goo = 30, bolt = 44}  # when it comes down (Game.upHaz)
const RAIN_NM := {0: "ลูกไฟนรกตก!", 2: "ปืนใหญ่ถล่ม!", 3: "น้ำแข็งผุดทั้งลาน!", 4: "หินเหมืองถล่ม!", 6: "ทอฟฟี่เดือดหก!", 9: "ฟ้าผ่ากลางเรือ!"}
const JUNK := {2: ["ทุบคลังดินปืน!", ["crate", "keg", "crate", "board"]], 5: ["พังของรักท่านหัวหน้า!", ["board", "cooler", "crate", "bin"]],
	6: ["ทุบสต็อกลูกอม!", ["crate", "cooler", "keg", "crate"]]}
const LOOT := {1: "มันขโมยค่าตั๋ว!", 7: "มันขโมยปลาทู!", 8: "มันขโมยเงินเดิมพัน!", 9: "มันขโมยถุงทอง!"}
const RUSH_T := 1080
const RUSH_GAP := 30
const SMASH_T := 900
const THIEF_T := 1320
const SEE := 175.0  # how far he sees in the dark

var g: Node2D
var kind := ""
var t := 0
var left := 0
var over := false
var n := 0  # knocked down, or broken
var goal := 0
var things := []
var drops := []
var runner = null
var was := 0.0
var cross := 0
var dk := 0.0  # how dark it is now
var hole: GradientTexture2D

# which event wave w (its number in STAGES) of team si is, if any
func at(si: int, w: int) -> String:
	var ev: Array = BY_TEAM.get(si, ["", ""])
	if w == 2: return ev[0]
	if g.STAGES[si].waves.size() < 10: return ""
	return ev[1] if w == (5 if "M" in String(g.STAGES[si].waves[6][2]) else 6) else ""

func clear() -> void:
	kind = ""
	over = false
	runner = null
	things = []
	drops = []
	dk = 0.0

func alone(k: String) -> bool:  # the wave's own men stay away
	return k in ["rush", "smash", "thief"]

func holding() -> bool:  # the street stays shut until this is settled
	return kind in ["rush", "smash"] and not over

func start(k: String) -> void:
	clear()
	kind = k
	t = 0
	n = 0
	cross = 0
	var L: float = g.lock
	match k:
		"rush": left = RUSH_T
		"smash":
			left = SMASH_T
			var ty: Array = JUNK[g.si][1]
			goal = 8
			for i in goal:
				var o = g.mkProp(ty[i % ty.size()], L + 120 + i * 104, g.TOP + 20 + [0, 62, 28][i % 3])
				o.hp = 1
				g.props = g.props.filter(func(q): return q.held or absf(q.x - o.x) > 46 or absf(q.y - o.y) > 26 or q in things)
				g.props.append(o)
				things.append(o)
		"thief":
			left = THIEF_T
			runner = g.mkFoe("g", L + g.W - 90, g.TOP + 50)
			runner.mouthy = false
			runner.nm = "จอมขโมย"
			runner.hp = 58
			runner.mx_hp = 58
			was = runner.hp
			g.foes.append(runner)
	g.whistle()
	g.swell += .1

func title() -> String:
	match kind:
		"rush": return "แฟนบอลบุกสนาม!"
		"smash": return JUNK[g.si][0]
		"storm": return RAIN_NM[g.si]
		"thief": return LOOT[g.si]
		"dark": return "ไฟดับ!!"
	return ""

func sub() -> String:
	match kind:
		"rush": return "ทีเดียวร่วงทุกคน อยู่ให้ครบเวลา"
		"smash": return "ทุบให้หมดก่อนหมดเวลา"
		"storm": return "ดูวงบนพื้น ล่อให้ตกใส่พวกมัน"
		"thief": return "วิ่งไล่ให้ทัน ก่อนมันหนี!"
		"dark": return "มองหาตาที่เรืองแสง"
	return ""

func prize(s: String, pts: int, food: bool) -> void:
	g.score += pts
	g.meter = minf(100, g.meter + 35)
	g.shout({k = "txt", s = s, x = g.P.x, y = g.P.y, z = 175.0, t = 0})
	g.fx.append({k = "ring", x = g.P.x, y = g.P.y, t = 0, s = .8, col = "#ffd23f"})
	g.roar(.8)
	if food: g.items.append({x = clampf(g.P.x + 60 * g.P.face, g.cam + 50, g.cam + g.W - 50), y = clampf(g.P.y + 6, g.TOP + 6, g.BOT), t = 0, k = g.pick(g.ITEM_KINDS)})
	if g.autotest: g.move_count["ev_" + kind + "_won"] = int(g.move_count.get("ev_" + kind + "_won", 0)) + 1

func step() -> void:
	dk = move_toward(dk, 1.0 if kind == "dark" and not over else 0.0, .05)
	if kind == "": return
	t += 1
	if g.lock == null:  # the wave is over
		if kind == "dark" and not over: prize("ไฟมาแล้ว!!", 500, false)
		over = true
		if dk <= 0: clear()
		return
	match kind:
		"rush": _rush()
		"smash": _smash()
		"storm": _storm()
		"thief": _runner()

func _rush() -> void:
	for e in g.foes:
		if e.one and e.hp <= 0:
			e.one = false
			n += 1
	if over: return
	left -= 1
	if t > 50 and left > 60 and t % RUSH_GAP == 0 and g.foes.filter(func(o): return o.hp > 0).size() < 7:
		var side := 1 if (t / RUSH_GAP) % 2 else -1
		var e = g.mkFoe("s" if (t / RUSH_GAP) % 3 == 0 else "g", g.lock + g.W + 30 if side > 0 else g.lock - 30, g.rnd(g.TOP + 12, g.BOT - 12))
		e.f = e.f.duplicate()
		e.f.spd *= 1.4
		e.f.erase("dash")
		e.hp = 1
		e.mx_hp = 1
		e.dmg *= .6
		e.cd = 20
		e.one = true
		g.foes.append(e)
	if left <= 0:
		over = true
		for e in g.foes:
			if e.hp > 0:
				e.hp = 0
				e.one = false
				g.setst(e, "down")
				e.vz = 6
				e.vx = g.sg1(e.x - g.P.x) * 6
		g.whistle()
		prize("ทดเวลาหมด! ล้มไป %d คน!!" % n, 100 * n, n >= 12)

func _smash() -> void:
	n = things.filter(func(o): return o.st == "broke").size()
	if over: return
	left -= 1
	if n >= goal:
		over = true
		prize("พังเรียบ!!", 1500, true)
	elif left <= 0:
		over = true
		g.shout({k = "txt", s = "หมดเวลา! พังไป %d/%d" % [n, goal], x = g.P.x, y = g.P.y, z = 175.0, t = 0})
		g.score += n * 100

func _storm() -> void:
	var k: String = RAIN[g.si]
	if t > 70 and t % 46 == 0 and not g.foes.is_empty() and g.P.hp > 0:
		var on_him := (t / 46) % 3 == 0  # one in three is meant for him; the rest fall anywhere
		var x: float = clampf(g.P.x if on_him else g.cam + g.rnd(60, g.W - 60), g.cam + 40, g.cam + g.W - 40)
		var y: float = g.P.y if on_him else g.rnd(g.TOP + 8, g.BOT - 4)
		var h := {x = x, y = y, t = 0, src = null, done = false, seed = randi() % 1000, sx = x + 60}
		if k != "fire": h.kind = k
		g.haz.append(h)
		if k != "fire": drops.append({x = x, y = y, t = 0})  # fire sees to the foes by itself
	for d in drops:
		d.t += 1
		if d.t == LAND[k]:
			for e in g.foes.duplicate():
				if e.hp > 0 and not g.is_boss(e) and absf(e.x - d.x) < 54 and absf(e.y - d.y) < 26 and e.z < 50:
					g.hit(null, e, 16, true, g.sg1(e.x - d.x) * 4)
	drops = drops.filter(func(d): return d.t < 60)

func _runner() -> void:
	if runner == null: return
	if left > 0: left -= 1
	if runner.hp < was:
		for i in 7: g.fx.append({k = "cf", x = runner.x, y = runner.y, z = 80.0, vx = g.rnd(-4, 4), vz = g.rnd(4, 9), col = g.pick(["#ffd23f", "#fff2a8", "#e0a020"]), t = 0})
		g.score += 200
		was = runner.hp
	if runner.hp <= 0:
		runner = null
		over = true
		prize("ได้ของคืนแล้ว!!", 1500, true)
	elif runner.gone or not runner in g.foes:
		runner = null
		over = true
		g.shout({k = "txt", s = "หนีไปได้!! ไอ้ตัวแสบ", x = g.P.x, y = g.P.y, z = 175.0, t = 0})

# he moves the thief while the man is on his feet; true: Game.upFoe has nothing more to do with him
func runs(e) -> bool:
	if e != runner or kind != "thief" or not e.state in ["idle", "walk"] or e.z > 0: return false
	var lo: float = g.cam + 46
	var hi: float = g.cam + g.W - 46
	var dx: float = e.x - g.P.x
	var spd := 3.5
	if left <= 0:  # away with it
		e.face = 1 if e.x > g.cam + g.W / 2.0 else -1
		e.x += e.face * 5.0
		e.state = "walk"
		if e.x < g.cam - 40 or e.x > g.cam + g.W + 40: e.gone = true
		return true
	if cross > 0: cross -= 1
	elif absf(dx) < 170:
		e.face = 1 if dx >= 0 else -1
		if (e.face > 0 and e.x > hi - 30) or (e.face < 0 and e.x < lo + 30):  # cornered: past him to the other side
			e.face = -e.face
			cross = 95
			g.talk(e, g.pick(["แบร่!", "ช้าไปป่ะ!", "จับให้ได้ดิ~"]), 60)
	elif absf(dx) > 300 or t % 160 < 60:  # out of reach: he stops to catch his breath, and that is the time to dash
		e.face = -1 if dx > 0 else 1
		e.state = "idle"
		return true
	if cross > 0:  # round him, on the far side of the road
		var ty: float = g.TOP + 8 if g.P.y > (g.TOP + g.BOT) / 2.0 else g.BOT - 6
		e.y = move_toward(e.y, ty, 2.4)
	e.x = clampf(e.x + e.face * spd, lo, hi)
	e.state = "walk"
	return true

# ---------------------------------------------------------------- drawing
func draw_world() -> void:  # over the fighters, in street coordinates
	if kind == "thief" and runner != null and runner.hp > 0 and runner.z <= 0 and runner.state != "down":
		var x: float = runner.x - runner.face * 20
		var y: float = runner.y - 74
		g.ell(x, y, 15, 14, "#3a2708")
		g.ell(x, y, 13, 12, "#c8922a")
		g.rect(x - 5, y - 18, 10, 6, "#8a5f16")
		g.text("฿", x, y, 15, "#fff2a8")
	if kind == "smash" and not over:
		for o in things:
			if o.st == "ground": g.stext("▼", o.x, o.y - o.o.w * 2 - 34 - 5 * absf(sin(g.G * .1)), 20, "#ffd23f")

func draw_dark() -> void:  # on the screen, under the panels
	if dk <= 0: return
	var a := .93 * dk
	if t < 44 and kind == "dark" and not g.SAVE.calm and (t / 5) % 3 == 1: a *= .35  # the lamps flicker first
	if hole == null:
		var q := Gradient.new()
		q.offsets = PackedFloat32Array([0.0, .5, 1.0])
		q.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, .12), Color.WHITE])
		hole = GradientTexture2D.new()
		hole.gradient = q
		hole.width = 512
		hole.height = 512
		hole.fill = GradientTexture2D.FILL_RADIAL
		hole.fill_from = Vector2(.5, .5)
		hole.fill_to = Vector2(1, .5)
	var c := Color(.015, .015, .05, a)
	var r := SEE + 60
	var x: float = g.P.x - g.cam
	var y: float = g.P.y - g.P.z - 60
	g.draw_texture_rect(hole, Rect2(x - r, y - r, r * 2, r * 2), false, c)
	g.draw_rect(Rect2(-40, -40, g.W + 80, y - r + 40), c)
	g.draw_rect(Rect2(-40, y + r, g.W + 80, maxf(0, g.H + 40 - y - r)), c)
	g.draw_rect(Rect2(-40, y - r, x - r + 40, r * 2), c)
	g.draw_rect(Rect2(x + r, y - r, maxf(0, g.W + 40 - x - r), r * 2), c)
	for e in g.foes:  # eyes in the dark
		if e.hp <= 0 or e.state == "down" or Vector2(e.x - g.P.x, e.y - g.P.y).length() < SEE - 20: continue
		var h: Vector2 = g.headOf(e)
		for s in [-5, 5]: g.draw_circle(Vector2(e.x - g.cam + h.x * e.face + s + e.face * 3, e.y - e.z + h.y + 20), 2.6, Color(1, .85, .3, dk))

func draw_hud() -> void:
	if kind == "" or over: return
	if t < 130:
		var a := clampf(minf(t / 8.0, (130 - t) / 20.0), 0, 1)
		g.ga = a
		g.rect(0, 118, g.W, 86, Color(0, 0, 0, .6))
		g.stext(title(), g.W / 2.0, 148, roundf(38 + maxf(0, 10 - t) * 3), "#ffd23f")
		g.text(sub(), g.W / 2.0, 186, 19, "#ffffff")
		g.ga = 1
		return
	var s := ""
	match kind:
		"rush": s = "อีก %d วิ · ล้ม %d" % [ceili(left / 60.0), n]
		"smash": s = "อีก %d วิ · พัง %d/%d" % [ceili(left / 60.0), n, goal]
		"thief": s = "มันจะหนีใน %d วิ" % ceili(left / 60.0)
	if s == "": return
	var y := 104.0 if g.vent else 62.0
	g.rr(g.W / 2.0 - 100, y - 17, 200, 34, 12, Color(0, 0, 0, .66))
	g.text(s, g.W / 2.0, y, 18, "#ff5468" if left < 300 and (left / 15) % 2 else "#ffffff")
