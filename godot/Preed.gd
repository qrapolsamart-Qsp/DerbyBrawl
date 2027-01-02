extends RefCounted
# มิสเตอร์ปรี๊ด, the last boss (the VAR room, STAGES[10]). What he does besides punching; Game.gd owns the rest of him.
# blow: a ring on the ground fills up, then his whistle stops everyone in it (guard, jump or step out)
# deal: a hand of red cards   offside: a red line comes down where the player stands (step sideways)
# rewind: he asks the VAR to look again and gets back the health he had a few seconds ago, unless he is hit three times

const TEAM := 10
const RING := Vector2(235, 74)
const BLOW_T := 38
const CHECK_T := 150  # how long the VAR takes to look
const CHECKS := 3  # times he may ask for it
const NEED := 3  # hits that spoil it
const LINE_T := 46
const MOVES := ["blow", "deal", "offside", "rewind"]
const FROZEN := 58

var g: Node2D
var past := []  # [health, x, y], one every ten frames, the oldest about eight seconds old
var asked := 0
var checking := false
var back := Vector2.ZERO  # where he was, for the streak he leaves on the way there
var backT := 0

func clear() -> void:
	past = []
	asked = 0
	checking = false
	backT = 0

func count(k: String) -> void:
	if g.autotest: g.move_count["preed_" + k] = int(g.move_count.get("preed_" + k, 0)) + 1

func say(e, s: String, z := 190.0) -> void:
	g.fx.append({k = "txt", s = s, x = e.x, y = e.y, z = z, t = 0})

# every frame, whatever he is doing
func tick(e) -> void:
	if backT > 0: backT -= 1
	if g.G % 10 == 0 and e.hp > 0 and e.state != "rewind":
		past.append([e.hp, e.x, e.y])
		if past.size() > 48: past.pop_front()
	if checking and e.state != "rewind":  # knocked out of it
		checking = false
		if e.hp > 0: say(e, "ภาพไม่ชัด! ยกเลิกการเช็ก!!", 205.0)
		count("spoiled")
		past.clear()

func special(e, adx: float, ady: float) -> bool:
	if asked < CHECKS and e.gcd <= 0 and adx > 95 and not past.is_empty() and past[0][0] - e.hp > e.mx_hp * .09:
		asked += 1
		e.gcd = 900
		e.ns = 0
		checking = true
		g.setst(e, "rewind")
		return true
	var r := randf()
	if adx < 210 and ady < 60 and r < .45: g.setst(e, "blow")
	elif r < .75: g.setst(e, "deal")
	else: g.setst(e, "offside")
	return true

# a light punch does not stop the check at once. True while he keeps at it
func holds(e) -> bool:
	e.ns += 1
	return e.ns < NEED

func spoil(e) -> void:
	e.ns = 0
	e.daze = 45  # stands there with stars round his head

func line(e, x: float, t := 0) -> void:
	g.haz.append({x = clampf(x, g.cam + 24, g.cam + g.W - 24), y = g.TOP, t = t, src = e, done = false, kind = "line"})

func deal(e, n: int) -> void:
	g.whoosh(1.2)
	for i in n:
		var o := i - (n - 1) / 2.0
		g.balls.append(g.mkball(e, e.x + e.face * (44 - absf(o) * 10), e.y + o * 25, 62, e.face * 7.2, e.dmg * .75, false, false))
		g.balls[-1].card = i

func blow(e) -> void:
	g.whistle()
	g.shake = maxf(g.shake, 9)
	g.fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.0, col = "#ffd23f"})
	g.flash("#fff2a8", 5)
	var p = g.P
	if p.hp <= 0 or p.inv > 0 or p.z > 12 or ((p.x - e.x) / RING.x) ** 2 + ((p.y - e.y) / RING.y) ** 2 > 1: return
	if p.state == "parry":
		say(p, "อุดหู!!", 165.0)
		g.meter = minf(100, g.meter + 10)
		return
	if p.state in ["down", "sp", "caught"]: return
	p.stun = FROZEN
	say(p, "หยุดเล่น!!", 165.0)
	count("froze")

# one frame of the moves in MOVES
func step(e) -> void:
	var p = g.P
	var done := false
	match e.state:
		"blow":
			if e.t < BLOW_T - 14: e.face = 1 if p.x > e.x else -1
			if e.t == 4: g.snd(240, .5, "sine", .05)  # the breath
			if e.t == BLOW_T: blow(e)
			done = e.t >= BLOW_T + 26
		"deal":
			if e.t < 24: e.face = 1 if p.x > e.x else -1
			if e.t == 28: deal(e, 3)
			if e.t == 58 and e.ph == 2: deal(e, 4)
			done = e.t >= (84 if e.ph == 2 else 52)
		"offside":
			if e.t == 1: g.snd(880, .2, "square", .03)
			for i in (3 if e.ph == 2 else 1):
				if e.t == 14 + i * 24: line(e, p.x + p.vx * 6)
			done = e.t >= (96 if e.ph == 2 else 62)
		"rewind":
			if e.t == 1: g.whistle()
			if e.t % 24 == 0: g.snd(500 + e.t * 3, .05, "square", .03)
			if e.t >= CHECK_T:
				take_back(e)
				done = true
	if done:
		g.setst(e, "idle")
		e.cd = 12.0 if p.stun > 0 else g.rnd(80, 130) * (.6 if e.ph == 2 else 1.0)  # comes straight for whoever he has frozen

func take_back(e) -> void:
	checking = false
	if past.is_empty(): return
	var was: Array = past[0]
	past.clear()
	back = Vector2(e.x, e.y)
	backT = 24
	e.hp = maxf(e.hp, minf(was[0], minf(e.hp + e.mx_hp * .22, e.mx_hp * (.5 if e.ph == 2 else 1.0))))
	e.x = clampf(was[1], g.cam + 60, g.cam + g.W - 60)
	e.y = was[2]
	say(e, "กรอกลับ! เลือดคืน!!", 205.0)
	g.flash("#7fd4ff", 9)
	g.whoosh(1.5)
	g.snd(1200, .4, "sawtooth", .04)
	count("rewound")

# phase 2's big one: the line comes down again and again, twice from both sides at once, and then the whistle
func ult(e) -> bool:
	e.face = 1 if g.P.x > e.x else -1
	for i in 6:
		if e.t == 20 + i * 24:
			g.snd(700 + i * 60, .12, "square", .04)
			if i % 3 == 2:
				for d in [-1, 1]: line(e, g.P.x + d * 62)
			else: line(e, g.P.x)
	if e.t == 150: deal(e, 5)
	return e.t >= 186

# ---------------------------------------------------------------- drawing
func frame(e) -> String:
	match e.state:
		"blow": return "blow" if e.t > 6 else "stance"
		"deal": return "prep" if e.t < 27 or (e.ph == 2 and e.t > 40 and e.t < 57) else ("throw" if e.t < 72 else "stance")
		"offside", "rewind": return "taunt"
	return "stance" if e.t < 8 else ("prep" if e.t > 130 and e.t < 149 else ("throw" if e.t >= 149 else "taunt"))

# on the ground, under everybody
func under(e) -> void:
	if e.state == "blow" and e.t < BLOW_T:
		var q: float = e.t / float(BLOW_T)
		g.ell(e.x, e.y, RING.x, RING.y, Color(1, .75, .2, .14))
		g.ell(e.x, e.y, RING.x * q, RING.y * q, Color(1, .6, .15, .22))
		g.ells(e.x, e.y, RING.x, RING.y, Color(1, .85, .35, .95), 4)
	if backT > 0:  # the way he went, run backwards
		var tex: Texture2D = g.FS.b11.stance
		for i in 5:
			var at := back.lerp(Vector2(e.x, e.y), (i + 1) / 6.0)
			g.draw_texture(tex, at - Vector2(tex.get_width() / 2.0, tex.get_height()), g.cc(Color(.4, .85, 1.3, .5 * backT / 24.0)))

func over(e) -> void:
	if e.state == "blow" and e.t < BLOW_T:
		g.stext("กำลังจะเป่า! กันหรือหนี!!", clampf(e.x, g.cam + 130, g.cam + g.W - 130), e.y - 212, 22, "#ffd23f")
	elif e.state == "blow":
		for i in 3: g.ells(e.x + e.face * 26, e.y - 150, 16 + (e.t - BLOW_T) * 7 + i * 20, 12 + (e.t - BLOW_T) * 5 + i * 14, Color(1, .9, .4, maxf(0, 1 - (e.t - BLOW_T) / 22.0)), 3)
	elif e.state == "deal" and e.t < 27: g.stext("ใบแดงงง!!", e.x, e.y - 212, 22, "#ff5468")
	elif e.state == "offside" and e.t < 40: g.stext("ล้ำหน้า!!", e.x, e.y - 212, 24, "#ff5468")
	elif e.state == "rewind": _check(e)

# the frame he draws in the air, and how far the check has got
func _check(e) -> void:
	var q: float = e.t / float(CHECK_T)
	var c := Color("#7fd4ff")
	var u := minf(1, e.t / 18.0)
	var r := Rect2(e.x - 78 * u, e.y - 100 - 112 * u, 156 * u, 220 * u)
	g.rect(r.position.x, r.position.y, r.size.x, r.size.y, Color(.3, .75, 1, .13))
	for k in int(r.size.y / 7): g.rect(r.position.x, r.position.y + fmod(k * 7 - g.G * .8, r.size.y) if fmod(k * 7 - g.G * .8, r.size.y) >= 0 else r.position.y + fmod(k * 7 - g.G * .8, r.size.y) + r.size.y, r.size.x, 1.5, Color(.7, .95, 1, .3))
	g.rrs(r.position.x, r.position.y, r.size.x, r.size.y, 3, c, 4)
	if e.t < 18:
		g.stext("ขอเช็ก VAR!", e.x, e.y - 212, 24, "#7fd4ff")
		return
	var x := clampf(e.x, g.cam + 150, g.cam + g.W - 150)
	var y := maxf(150, r.position.y - 38)
	g.rr(x - 132, y - 20, 264, 48, 8, Color(.03, .05, .1, .92))
	g.text("◀◀ เช็ก VAR ขอเลือดคืน %d%%" % int(q * 100), x, y - 6, 16, "#ffffff")
	g.bar(x - 118, y + 10, 236, 9, q, "#7fd4ff")
	g.stext("ตีขัดเลย! อีก %d ที" % maxi(1, NEED - e.ns), x, y - 38, 20, "#ffd23f")

func draw_line(h: Dictionary) -> void:
	var q: float = h.t / float(LINE_T)
	var hot: bool = h.t >= LINE_T
	var w := 30.0
	if hot:
		var a: float = 1 - (h.t - LINE_T) / 10.0
		g.rect(h.x - w, 0, w * 2, g.BOT + 14, Color(1, .2, .2, .55 * a))
		g.rect(h.x - 5, 0, 10, g.BOT + 14, Color(1, .95, .9, a))
		return
	g.rect(h.x - w, g.TOP - 34, w * 2, g.BOT - g.TOP + 48, Color(1, .2, .2, .12 + .2 * q))
	g.rect(h.x - w * q, g.TOP - 34, w * 2 * q, g.BOT - g.TOP + 48, Color(1, .25, .2, .28))
	for s in [-1, 1]: g.rect(h.x + s * w - 1.5, g.TOP - 34, 3, g.BOT - g.TOP + 48, Color(1, .4, .35, .95))
	g.rect(h.x - 1, 120, 2, g.TOP - 154, Color(1, .3, .3, .5 * q))
	g.stext("ล้ำหน้า!", h.x, g.TOP - 48, 16, "#ffb0a8")

func step_line(h: Dictionary) -> void:
	if h.t == LINE_T:
		g.shake = maxf(g.shake, 7)
		g.snd(1400, .16, "sawtooth", .05)
		g.thud(.9)
		g.burst(h.x, g.P.y, 30, 14, ["#ff5a4a", "#ffffff", "#ffd23f"], 7.0)
		if g.P.hp > 0 and absf(g.P.x - h.x) < 32:
			g.hit(h.src, g.P, 11, true, g.sg1(g.P.x - h.x) * 5)
	if h.t >= LINE_T + 10: h.done = true
