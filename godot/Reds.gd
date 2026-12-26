extends RefCounted
# Liverpool's four extra men (STAGES[1]). Each makes the player do something else; Game.gd owns the rest of them.
# g2d อิแสบ: crouches far away, dashes in and shoots along his row, then stops to gloat (leave the row, hit him while he gloats)
# g2e เวียนหัว: whirls round behind the player, kicks, and is dizzy after it (turn round, then hit back)
# g2f ซัดบอสไหล: a long wind-up and one heavy ball, which a blow sends back; then his foot hurts (hit the ball or step aside)
# g2g น้าเล่าตำนาน: a story that makes the player sleepy, thrown magazines, and glasses to be wiped (stop the story early)

const NAMES := {g2d = "อเล็กซานเดอร์ อิแสบ", g2e = "ฟลอเรียน เวียนหัว", g2f = "โดมินิก ซัดบอสไหล", g2g = "น้าเล่าตำนาน"}
const G_TURN := ["g2", "g2f", "g2c", "g2g", "g2", "g2c"]  # what the ordinary fans turn into, in order
const S_TURN := ["g2b", "g2d", "g2b", "g2e"]  # ... and the full-backs
const HP := {g2d = 54.0, g2e = 50.0, g2f = 70.0, g2g = 60.0}
const STATES := ["poach", "whirl", "blast", "tale", "mags", "wipe"]

const CROUCH_T := 30
const SHOT_T := 46
const WHIRL_T := 48
const BLAST_T := 48
const TALE_T := 40  # from here on the story works
const SLEEP_T := 170

const L_POACH := ["ขอที่ยิงหน่อย~", "เดี๋ยวก็เข้า!!", "อยู่ถูกที่ถูกเวลา~"]
const L_HUSH := ["ชู่ว~", "เงียบทั้งสนาม~", "ยิงแล้วไม่ดีใจนะ~"]
const L_EX := "อ้าว แฟนเก่า ยังไม่ลืมกันอีกเหรอ~"
const L_WHIRL := ["หมุนนน~", "จับผมให้ทันสิ!!", "ซ้าย ขวา หลัง!!"]
const L_DIZZY := ["ใครหมุนโลกเนี่ย...", "เห็นบอลสามลูก...", "จะอ้วก..."]
const L_BLAST := ["ถอยไป เดี๋ยวเจ็บ!!", "ไกลแค่ไหนก็ซัด!!", "รับให้อยู่นะ!!"]
const L_HOP := ["โอ๊ย! นิ้วโป้ง!!", "แรงไปนิด...", "ขอน้ำแข็งที!!"]
const L_TALE := ["สมัยก่อนนะ ลุงนั่งรถไฟไปดูบอล...", "เรื่องมันยาว ต้องย้อนไปปี...", "เล่าถึงไหนแล้วนะ เอาใหม่..."]
const L_MAGS := ["อ่านซะบ้าง!!", "ฉบับนี้หายากนะ!!", "มีครบทุกเล่ม!!"]
const L_WIPE := ["เอ๊ะ แว่นมัว...", "ใครปิดไฟ...", "มองไม่เห็นเลย..."]

var g: Node2D
var gi := 0
var si := 0
var sleepT := 0
var met := false

func clear() -> void:
	gi = 0
	si = 0
	sleepT = 0
	met = false

func count(k: String) -> void:
	if g.autotest: g.move_count["red_" + k] = int(g.move_count.get("red_" + k, 0)) + 1

# the look of the next fan or full-back; there is only one of each named man on the pitch at a time
func look(k: String) -> String:
	var l: String
	if k == "s":
		l = S_TURN[si % S_TURN.size()]
		si += 1
	else:
		l = G_TURN[gi % G_TURN.size()]
		gi += 1
	if NAMES.has(l) and g.foes.any(func(o): return o.look == l and o.hp > 0): return "g2b" if k == "s" else "g2"
	return l

func special(e, adx: float, ady: float) -> bool:
	match e.look:
		"g2d":
			if adx > 170 and adx < 480 and ady < 34 and randf() < .035 and not _any("poach"):
				g.setst(e, "poach")
				if not met and int(g.SAVE.kit) == 4: g.talk(e, L_EX, 90)
				else: g.talk(e, g.pick(L_POACH), 50)
				met = true
				count("poach")
				return true
		"g2e":
			if adx > 60 and adx < 240 and ady < 60 and randf() < .03 and not _any("whirl"):
				g.setst(e, "whirl")
				e.uy = -signf(g.P.x - e.x)  # the side he starts from
				e.jx = e.x
				e.jy = e.y
				g.talk(e, g.pick(L_WHIRL), 50)
				count("whirl")
				return true
		"g2f":
			if adx > 130 and adx < 480 and ady < 26 and randf() < .035 and not _any("blast"):
				g.setst(e, "blast")
				g.talk(e, g.pick(L_BLAST), 60)
				count("blast")
				return true
		"g2g":
			if sleepT <= 0 and e.gcd <= 0 and adx > 60 and adx < 230 and ady < 60 and randf() < .04:
				g.setst(e, "tale")
				e.gcd = 480
				g.talk(e, g.pick(L_TALE), 100)
				count("tale")
				return true
			if adx > 170 and adx < 430 and ady < 30 and randf() < .03 and not _any("mags"):
				g.setst(e, "mags")
				g.talk(e, g.pick(L_MAGS), 55)
				count("mags")
				return true
			if adx > 36 and adx < 88 and ady < 16 and g.busy() < 2 and randf() < .05:
				g.setst(e, "smash")
				return true
	return false

func _any(s: String) -> bool:
	return g.foes.any(func(o): return o.state == s)

func _turn(e) -> void:
	e.face = 1 if g.P.x > e.x else -1

func _done(e, a: float, b: float) -> void:
	g.setst(e, "idle")
	e.cd = g.rnd(a, b)

func step(e) -> void:
	var P = g.P
	var edge := Vector2(g.cam + 30, g.cam + g.W - 30)
	match e.state:
		"poach":
			if e.t < CROUCH_T:
				_turn(e)
				e.y += clampf(P.y - e.y, -1.2, 1.2)
			elif e.t < SHOT_T - 4:
				if e.t == CROUCH_T: g.whoosh(1.3)
				if absf(P.x - e.x) > 120: e.x = clampf(e.x + e.face * 11.0, edge.x, edge.y)
				if g.G % 3 == 0: g.fx.append({k = "dust", x = e.x - e.face * 18, y = e.y, t = 0})
			if e.t == SHOT_T:
				g.balls.append(g.mkball(e, e.x + e.face * 48, e.y, 34, e.face * 11.5, e.dmg * 1.1, false, false))
				g.thud(.8)
			if e.t == 70: g.talk(e, g.pick(L_HUSH), 60)
			if e.t >= 128: _done(e, 110, 180)
		"whirl":
			if e.t <= WHIRL_T:  # half a circle round him, to the other side
				var q := smoothstep(0.0, 1.0, float(e.t) / WHIRL_T)
				var a := q * PI
				var to := clampf(P.x - e.uy * 58, edge.x, edge.y)
				e.x = lerpf(e.jx, to, (1 - cos(a)) / 2)
				e.y = clampf(lerpf(e.jy, P.y, q) + sin(a) * (34 if P.y < (g.TOP + g.BOT) / 2.0 else -34), g.TOP, g.BOT)
				if e.t % 12 == 1: g.snd(500 + e.t * 9, .06, "triangle", .03)
				if e.t == WHIRL_T: _turn(e)
			if e.t == WHIRL_T + 10: g.whoosh(1.1)
			if e.t >= WHIRL_T + 11 and e.t <= WHIRL_T + 16: g.strike(e, [P], 72, e.dmg * 1.3, true, 20.0)
			if e.t >= WHIRL_T + 32:
				g.setst(e, "dizzy")
				e.t = -45
				g.talk(e, g.pick(L_DIZZY), 80)
		"blast":
			if e.t < 34:
				_turn(e)
				e.y += clampf(P.y - e.y, -.8, .8)
			if e.t == 20 or e.t == 34: g.snd(140 + e.t * 3, .16, "sawtooth", .04)
			if e.t == BLAST_T:
				g.balls.append(g.mkball(e, e.x + e.face * 60, e.y, 52, e.face * 8.0, e.dmg * 1.8, true, false))
				g.balls[-1].heavy = 1
				g.thud(1.2)
				g.shake = maxf(g.shake, 7)
				g.fx.append({k = "ring", x = e.x + e.face * 50, y = e.y - 46, t = 0, s = .7, col = "#ffd23f"})
			if e.t == 72: g.talk(e, g.pick(L_HOP), 70)
			if e.t >= 140: _done(e, 120, 190)
		"tale":
			_turn(e)
			if e.t >= 16 and e.t % 14 == 0: g.snd(210 + 40 * ((e.t / 14) % 3), .1, "triangle", .035)
			if e.t >= TALE_T and sleepT <= 0 and P.hp > 0 and P.hb == null and g.hotT <= 0 and P.inv <= 0 and absf(P.x - e.x) < 230 and absf(P.y - e.y) < 62:
				sleepT = SLEEP_T
				g.fx.append({k = "txt", s = "ง่วงงง~ ขาหนักเลย", x = P.x, y = P.y, z = 170.0, t = 0})
				count("asleep")
			if e.t >= 104: g.setst(e, "wipe")
		"mags":
			if e.t < 20: _turn(e)
			for i in 2:
				if e.t == 24 + i * 26:
					g.whoosh(1.0)
					g.balls.append(g.mkball(e, e.x + e.face * 52, e.y, 62, e.face * 6.5, e.dmg * .8, false, false))
					g.balls[-1].mag = i
			if e.t >= 74: g.setst(e, "wipe")
		"wipe":
			if e.t == 1: g.talk(e, g.pick(L_WIPE), 80)
			if e.t >= 90: _done(e, 120, 190)

func tick() -> void:
	if sleepT > 0: sleepT -= 1
	if g.P.state in ["down", "sp"] or g.hotT > 0: sleepT = 0  # a fall, or a transformation, wakes him up

func pace() -> float:
	return .5 if sleepT > 0 else 1.0

# a heavy ball in reach of his fist or foot goes back where it came from
func ball(b: Dictionary) -> void:
	var P = g.P
	if b.has("back"):
		for o in g.foes:
			if o.hp > 0 and o.z < 60 and o.state != "down" and not o.hs.has(b.src) and absf(o.x - b.x) < 34 and absf(o.y - b.y) < 26:
				o.hs[b.src] = true
				g.hit(P, o, 26, true, signf(b.vx) * 7)
		return
	var d: float = (b.x - P.x) * P.face
	if P.state in ["atk", "patk", "kick", "dashatk", "cpunch"] and signf(b.vx) != P.face and d > -10 and d < 96 and absf(b.y - P.y) < 26:
		b.back = 1
		b.spent = true  # it can't hurt him any more
		b.vx = P.face * 14.0
		b.life = 120
		b.y = b.src.y if is_instance_valid(b.src) and absf(b.src.y - b.y) < 40 else b.y
		for o in g.foes: o.hs.erase(b.src)
		g.hitstop = 6
		g.shake = maxf(g.shake, 9)
		g.thud(1.25)
		g.fx.append({k = "hit", x = b.x, y = b.y, z = b.z, t = 0})
		g.fx.append({k = "txt", s = "เอาคืนไป!!", x = P.x, y = P.y, z = 170.0, t = 0})
		count("returned")

func frame(e) -> String:
	var t: int = e.t
	match e.state:
		"poach":
			if t < CROUCH_T: return "crouch"
			if t < SHOT_T - 2: return "run"
			if t < 66: return "shot"
			return "hush" if t < 122 else "stance"
		"whirl":
			if t <= WHIRL_T: return "spin" if t % 14 < 9 else "stance"
			return "stance" if t < WHIRL_T + 9 else ("heel" if t < WHIRL_T + 26 else "stance")
		"dizzy": return "sick" if t > 12 and t < 44 else "dizzy"
		"blast":
			if t < BLAST_T - 2: return "wind"
			if t < 70: return "shot"
			return "hop" if t < 134 else "stance"
		"tale": return "tell" if t > 6 else "stance"
		"mags": return "throw" if (t >= 22 and t < 40) or (t >= 48 and t < 66) else "stance"
		"wipe": return "wipe"
		"smash": return "stance" if t < 28 else ("whack" if t < 46 else "stance")
	return "stance"

# which way round he is drawn: the whirl shows his back and front in turn
func turned(e) -> int:
	return -e.face if e.state == "whirl" and e.t <= WHIRL_T and e.t % 28 >= 14 else e.face

func over(e) -> void:
	if e.state == "poach" and e.t < CROUCH_T:
		var a: float = .12 + .16 * e.t / CROUCH_T
		var x0: float = e.x + e.face * 40
		g.rect(minf(x0, x0 + e.face * 420), e.y - 5, 420, 10, Color(1, .2, .12, a))
		g.stext("!", e.x, e.y - 128, 28, "#ff4a3a")
	elif e.state == "poach" and e.t < SHOT_T:
		g.drawBall({x = e.x + e.face * 46, y = e.y, z = 2 + 3 * absf(sin(e.t * .5)), vx = 1.0, r = e.t * .5 * e.face})
	elif e.state == "whirl" and e.t > WHIRL_T and e.t < WHIRL_T + 11: g.stext("!", e.x, e.y - 142, 28, "#ff4a3a")
	elif e.state == "blast" and e.t < BLAST_T:
		var q: float = float(e.t) / BLAST_T
		g.ell(e.x + e.face * 52, e.y, 30 * q, 9 * q, Color(1, .45, .1, .4))
		g.drawBall({x = e.x + e.face * 52 + (g.rnd(-2, 2) if q > .6 else 0.0), y = e.y, z = 4.0, vx = 1.0, r = 0.0, heavy = 1})
		g.stext("!", e.x, e.y - 150, 26 + 10 * q, "#ff4a3a")
	elif e.state == "mags" and e.t < 22: g.stext("!", e.x, e.y - 146, 26, "#ff4a3a")
	elif e.state == "tale" and e.t > 10:  # the words drift over to the player
		for i in 4:
			var q := fmod(e.t * .012 + i * .25, 1.0)
			g.stext(["บลา", "~", "บลาๆ", "ฯลฯ"][i], e.x + e.face * (36 + q * maxf(20, absf(g.P.x - e.x) - 80)), e.y - 96 - sin(q * PI) * 26, 13 + 6 * sin(q * PI), Color(1, .95, .75, sin(q * PI)))

func draw_player() -> void:
	if sleepT <= 0: return
	var P = g.P
	for i in 3:
		var q := fmod(g.G * .012 + i * .33, 1.0)
		g.stext("Z", P.x + 16 + q * 22 + sin(q * 7) * 4, P.y - P.z - 122 - q * 40, 13 + 12 * q, Color(.75, .88, 1, minf(1, (1 - q) * 2)))

func draw_ball(b: Dictionary, c: Vector2) -> bool:
	if b.has("mag"):  # an old magazine, turning flat, its pages open
		g.xf(Transform2D(b.r * 1.3 + b.mag, Vector2(1, .6 + .4 * absf(cos(b.r * 1.7))), 0, c))
		g.draw_rect(Rect2(-19, -13, 38, 26), g.cc(Color("#2a2320")))
		g.draw_rect(Rect2(-17, -11, 16.5, 22), g.cc(Color("#f2e8cf")))
		g.draw_rect(Rect2(.5, -11, 16.5, 22), g.cc(Color("#e6d8b8")))
		g.draw_rect(Rect2(-14, -8, 11, 8), g.cc(Color("#c8332b")))
		for i in 3: g.draw_rect(Rect2(3, -7 + i * 5, 11 - i * 2, 2), g.cc(Color("#8a7a60")))
		g.xr()
		return true
	if b.has("heavy"):
		if absf(b.vx) > 2:  # glowing behind
			for i in 6: g.circ(c.x - signf(b.vx) * i * 13, c.y + sin(g.G * .5 + i) * 3, 17 - i * 2.4, Color(1, .75 - i * .1, .2, .5 - i * .07))
		g.xf(Transform2D(b.r, Vector2(1.75, 1.75), 0, c))
		g.circ(0, 0, 10, "#241a16")
		g.circ(0, 0, 8.8, "#ffe2a0" if absf(b.vx) > 2 else "#ffffff")
		g.circ(0, 0, 3.3, "#2a2020")
		for i in 5:
			var a := i * 1.2566
			g.circ(cos(a) * 7.1, sin(a) * 7.1, 2.0, "#2a2020")
		g.xr()
		return true
	return false
