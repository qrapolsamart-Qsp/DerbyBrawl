extends RefCounted
# The odd things lying about: four that turn up on any ground, and one that belongs to each ground.
# They are props like the bins and the pipe (picked up, carried, thrown); this file holds what each of them does.
# Once let loose, a thing keeps its place among the props with st = "odd" and moves here.

const THINGS := {
	redcard = {name = "ใบแดง", carry = 1, w = 14, verb = "แจกใบแดง", cols = ["#e8352e", "#ff8a80"]},
	whistle = {name = "นกหวีด", carry = 1, w = 14, verb = "เป่า", cols = ["#ffd23f", "#b8862a"]},
	flipflop = {name = "รองเท้าแตะ", carry = 1, w = 16, dmg = 14, verb = "ขว้าง", cols = ["#4f86c6", "#f2efe6"]},
	durian = {name = "ทุเรียน", carry = 1, w = 20, dmg = 26, verb = "ขว้าง", cols = ["#9aa52a", "#d8dc6a", "#6e4a24"]},
	toffee = {name = "หม้อทอฟฟี่", carry = 1, w = 24, dmg = 18, verb = "สาด", cols = ["#e09a2a", "#ffd56a", "#33302c"]},
	guitar = {name = "กีตาร์ไฟฟ้า", carry = 1, w = 38, dmg = 24, weapon = 1, uses = 7, mul = 1.9, reach = 40, bust = "กีตาร์พัง!! ร็อกกก!", cols = ["#c8202c", "#f2efe6", "#8a5a34"]},
	coal = {name = "ถ่านติดไฟ", carry = 1, w = 20, dmg = 20, verb = "ขว้าง", cols = ["#2c2a2a", "#ff8a2a", "#ff4a1a"]},
	bomb = {name = "ระเบิดการ์ตูน", carry = 1, w = 20, dmg = 10, verb = "ขว้าง", cols = ["#222222", "#ff8a2a", "#ffd23f"]},
	cannonball = {name = "ลูกปืนใหญ่", carry = 1, w = 18, dmg = 28, verb = "กลิ้ง", cols = ["#444444", "#777777"]},
	snowball = {name = "ก้อนหิมะ", carry = 1, w = 20, dmg = 12, verb = "ขว้าง", cols = ["#ffffff", "#bfe9ff", "#8fd0ff"]},
	gold = {name = "ถุงทอง", carry = 1, w = 26, dmg = 12, verb = "โยนล่อ", cols = ["#ffd23f", "#fff2a8", "#a8824a"]},
	trident = {name = "สามง่ามปีศาจ", carry = 1, w = 48, dmg = 26, weapon = 1, uses = 10, mul = 1.7, reach = 84, bust = "สามง่ามหัก!", cols = ["#a8283a", "#6a1424"]},
	cat = {name = "แมวดำ", carry = 1, w = 18, pic = "cat_sit", verb = "ปล่อยแมว", cols = ["#222222", "#ffd23f"]},
	cock = {name = "ไก่เดือย", carry = 1, w = 22, pic = "cock_sit", verb = "ปล่อยไก่", cols = ["#f6efdc", "#d8342c", "#d89a2a"]}}
const ANYWHERE := ["redcard", "whistle", "flipflop", "durian"]
const HOME := ["trident", "guitar", "cannonball", "snowball", "coal", "bomb", "toffee", "cat", "cock", "gold", "redcard"]  # by ground (STAGES)
const FREE := ["idle", "walk"]  # a foe who can be drawn off or driven off
const FUSE := 48
const BAG_T := 330  # how long they squabble over the gold
const PET_T := 520  # how long the cat or the rooster stays
const ZONE := {toffee = [150.0, 44.0, 500], stink = [135.0, 48.0, 400]}  # half width, half depth, frames
# where the fist is in the pictures he holds a weapon in, from his feet
const HAND := {c_guard = Vector2(33, -82), c_upper = Vector2(25, -126), c_cross = Vector2(62, -86), c_jab = Vector2(66, -87)}

var g: Node2D
var zones := []
var was := {}  # where each foe stood before this frame's move
var pics := {}
var hushT := 0  # the whistle has gone: they stand there wondering

static func things() -> Dictionary:  # as OBJ entries
	var d := {}
	for k in THINGS:
		d[k] = THINGS[k].duplicate()
		d[k].hp = 1
		d[k].odd = 1
	return d

func setup(game: Node2D) -> void:
	g = game
	for k in ["cat_0", "cat_1", "cat_2", "cat_3", "cat_leap", "cock_0", "cock_1", "cock_2", "cock_3", "cock_peck"]:
		pics[k] = load("res://assets/props/%s.png" % k)

func clear() -> void:
	zones = []
	was = {}
	hushT = 0

# where they lie: the ground's own thing in every room, one of the others in every second one
func place(i: int) -> Array:
	var out := []
	for r in g.ROOM_IMG[i].size():
		var x0: float = g.room_start(r)
		var w: float = g.RW * g.ROOM_N[r]
		out.append(g.mkProp(HOME[i], x0 + w * .34, g.TOP + 40 + 50 * g.hashf(i * 5 + r)))
		if r % 2 == 1: out.append(g.mkProp(ANYWHERE.pick_random(), x0 + w * .66, g.TOP + 40 + 50 * g.hashf(i * 3 + r + 20)))
	return out

func count(k: String) -> void:
	if g.autotest: g.move_count["odd_" + k] = int(g.move_count.get("odd_" + k, 0)) + 1

func say(s: String, x: float, y: float, z := 165.0) -> void:
	g.fx.append({k = "txt", s = s, x = x, y = y, z = z, t = 0})

func up_foe(e) -> bool:  # on his feet and in sight
	return e.hp > 0 and g.onScreen(e) and not e.state in ["down", "dead", "held", "groggy", "enrage"]

func nearest(x: float, y: float):
	var best = null
	var bd := 1e9
	for e in g.foes:
		var d: float = absf(e.x - x) + absf(e.y - y) * 2
		if up_foe(e) and d < bd:
			bd = d
			best = e
	return best

func bash(e, dmg: float, kd: bool, kb: float) -> bool:  # counts as a blow with a thing, not with his fist
	g.prop_hit = true
	var ok: bool = g.hit(g.P, e, dmg, kd, kb)
	g.prop_hit = false
	return ok

# ---- the punch button with one of them in his hands; true: it has been dealt with, false: throw it like a bin
func use(p, o) -> bool:
	match o.ty:
		"redcard":
			var e = nearest(p.x, p.y)
			if e == null:
				g.refuse("ยังไม่มีใครให้แจก")
				return true
			spend(p, o)
			g.whistle()
			g.flash("#ff5a4a", 6)
			if g.is_boss(e):
				say("ใบเหลืองก่อน! เตือนแล้วนะ", e.x, e.y, 185)
				bash(e, 30, false, g.sg1(e.x - p.x) * 3)
				if e.hp > 0 and e.state == "hurt":
					g.setst(e, "dizzy")
					e.t = -40
			else:
				say("ใบแดง! ออกไป!!", e.x, e.y, 185)
				if bash(e, 999, true, g.sg1(e.x - p.x) * 13): e.thrown = true
		"whistle":
			spend(p, o)
			g.whistle()
			g.shake = maxf(g.shake, 5)
			say("ปรี๊ดดดด!!", p.x, p.y, 185)
			hushT = 190
			for i in 3: g.fx.append({k = "ring", x = p.x, y = p.y, t = -i * 5, s = 1.2 + i * .7, col = "#ffd23f"})
			var asked := false
			for e in g.foes:
				if not up_foe(e) or e.state == "frozen" or stand(e): continue
				g.setst(e, "dizzy")
				e.t = -20 if g.is_boss(e) else -130
				e.vx = 0
				if not asked and not g.is_boss(e):
					g.talk(e, "เป่าอะไรครับกรรมการ?", 100)
					asked = true
		"cat", "cock":
			let_go(p, o)
			g.play(g.SFX.throw1, .5, 1.3)
			say("ไปเลยเหมียว!" if o.ty == "cat" else "ลุยเลยเจ้าเดือย!", p.x, p.y)
		"flipflop", "cannonball":
			let_go(p, o)
			o.vx = p.face * (12.5 if o.ty == "flipflop" else 9.0)
			g.play(g.SFX.throw1, .9, 1.1 if o.ty == "flipflop" else .8)
		_: return false
	count(o.ty)
	return true

func stand(e) -> bool:
	return g.stand_on(e)

func spend(p, o) -> void:
	p.carry = null
	o.held = false
	o.st = "broke"

func let_go(p, o) -> void:
	p.carry = null
	o.held = false
	o.st = "odd"
	o.x = p.x + p.face * 24
	o.y = p.y
	o.z = {flipflop = 74.0, cannonball = 46.0}.get(o.ty, 96.0)
	o.vz = 0
	o.vx = 0
	o.face = p.face
	o.t = 0
	o.cd = 0
	o.ns = 0
	o.hs = {}

# ---- thrown like a bin: it has hit someone, or come down
func on_hit(o, e) -> void:
	match o.ty:
		"coal": g.setBurn(e, 220)
		"snowball":
			for f in g.foes:
				if (f == e or (up_foe(f) and absf(f.x - e.x) < 75 and absf(f.y - e.y) < 30)) and f.hp > 0 and not f.state in ["down", "groggy", "enrage", "held"]:
					f.frz = 75 if g.is_boss(f) else 190
					f.burn = 0
					g.setst(f, "frozen")
			g.anim("ice", e.x, e.y + 3, 40, 1.2)
			say("แข็งโป๊ก! ต่อยเลย!", e.x, e.y, 180)
			g.snd(1300, .4, "sine", .05)
			g.breakObj(o)
			count("snowball")
		"toffee", "durian", "gold", "bomb": o.vx *= .4  # drops where it struck

func on_land(o) -> bool:
	match o.ty:
		"durian":
			g.breakObj(o)
			zones.append({k = "stink", x = o.x, y = o.y, t = 0})
			say("กลิ่นมาแล้ว!!", o.x, o.y, 120)
		"toffee":
			g.breakObj(o)
			zones.append({k = "toffee", x = o.x, y = o.y, t = 0})
			g.burst(o.x, o.y, 8, 22, g.GOO_COLS, 7.0)
			say("หนึบ!!", o.x, o.y, 110)
		"coal":
			g.breakObj(o)
			g.anim("fire", o.x, o.y + 4, 34, 1.1)
			for e in g.foes:
				if up_foe(e) and absf(e.x - o.x) < 80 and absf(e.y - o.y) < 34: g.setBurn(e, 160)
		"bomb", "gold":
			o.st = "odd"
			o.t = 0
			o.z = 0
			o.vx = 0
			o.vz = 0
			o.hs = {}
			g.matSnd(o.ty, .6)
			if o.ty == "gold": say("ทองงงง!!", o.x, o.y, 120)
		"snowball": g.breakObj(o)
		_: return false
	if o.ty != "snowball": count(o.ty)
	return true

# ---- each frame, for the things that move by themselves
func step(o) -> void:
	o.t += 1
	if o.cd > 0: o.cd -= 1
	match o.ty:
		"flipflop": slipper(o)
		"cannonball": roll(o)
		"bomb":
			if o.t % 8 == 0: g.snd(1500 + o.t * 12, .04, "square", .03)
			if o.t >= FUSE: boom(o)
		"gold":
			if o.t >= BAG_T: g.breakObj(o)
		_: pet(o)

func slipper(o) -> void:  # out, round, and back to his hand
	var p = g.P
	if o.t < 26: o.vx *= .955
	else:
		if o.t == 26: o.hs = {}  # and hits them again on the way
		var d := Vector2(p.x - o.x, p.y - o.y)
		o.vx = move_toward(o.vx, signf(d.x) * 13, 1.1)
		o.y += clampf(d.y * .15, -4, 4)
		if absf(d.x) < 26 or o.t > 130:
			o.hp = 1
			o.wuse += 1
			if o.wuse >= 3:
				say("รองเท้าขาดแล้ว!", p.x, p.y)
				g.breakObj(o)
			elif p.carry == null and p.wpn == null and p.state in ["idle", "walk", "throw", "atk"] and o.t <= 130:
				o.st = "ground"
				o.held = true
				o.z = 0
				p.carry = o
				say("รับ!", p.x, p.y)
				g.matSnd("cone", .4)
			else:
				o.st = "fly"
				o.vx = 0
				o.vz = 0
				o.thrown = false
			return
	o.x += o.vx
	if o.t % 7 == 0: g.whoosh(1.5)
	for e in g.foes.duplicate():
		if up_foe(e) and not o.hs.has(e) and absf(e.x - o.x) < 34 and absf(e.y - o.y) < 24:
			if bash(e, o.o.dmg, o.t >= 26, g.sg1(o.vx) * 4):
				o.hs[e] = true
				say("แปะ!", e.x, e.y, 150)

func roll(o) -> void:
	if o.z > 0:
		o.z = maxf(0, o.z + o.vz)
		o.vz -= .9
		if o.z <= 0:
			g.thud(1.2)
			g.shake = maxf(g.shake, 8)
			g.mark("crack", o.x, o.y, 50)
	o.x += o.vx
	if o.z <= 0 and o.t % 5 == 0: g.fx.append({k = "dust", x = o.x - g.sg1(o.vx) * 14, y = o.y, t = 0})
	if o.t % 14 == 0: g.snd(70, .16, "sawtooth", .03)
	for e in g.foes.duplicate():
		if e.hp > 0 and not o.hs.has(e) and g.onScreen(e) and o.z < 60 and absf(e.x - o.x) < 36 and absf(e.y - o.y) < 30:
			o.hs[e] = true
			if bash(e, o.o.dmg, true, g.sg1(o.vx) * 7): g.matSnd("keg", .8)
	for q in g.props:
		if q != o and q.st == "ground" and not q.held and not q.o.has("odd") and absf(q.x - o.x) < q.o.w and absf(q.y - o.y) < 24: g.breakObj(q)
	if o.x < g.cam - 60 or o.x > g.cam + g.W + 60: o.st = "broke"

func boom(o) -> void:
	o.st = "broke"
	say("ตูมมม!!", o.x, o.y, 170)
	g.flash("#ffd27a", 9)
	g.shake = maxf(g.shake, 16)
	g.hitstop = maxi(g.hitstop, 5)
	g.thud(1.6)
	g.roar(.7)
	g.snd(50, .7, "sawtooth", .1)
	g.rumble(1.0, .4)
	for i in 3: g.anim("fire", o.x + (i - 1) * 62, o.y + 4, 34, 1.5 - .3 * absi(i - 1), -absi(i - 1) * 4)
	for i in 2: g.fx.append({k = "ring", x = o.x, y = o.y, t = -i * 4, s = 1.4 + i * .5, col = "#ff8a2a"})
	g.burst(o.x, o.y, 30, 30, ["#ffd23f", "#ff8a2a", "#333333"], 10.0)
	g.mark("scorch", o.x, o.y, 150)
	for e in g.foes.duplicate():
		if e.hp > 0 and absf(e.x - o.x) < 145 and absf(e.y - o.y) < 62 and not e.state in ["dead", "groggy", "enrage"]:
			if e.state == "down": g.setst(e, "hurt")  # those he has just floored with it are blown up too
			bash(e, 42, true, g.sg1(e.x - o.x) * 9)
	for q in g.props:
		if q != o and q.st == "ground" and not q.held and not q.o.has("odd") and absf(q.x - o.x) < 120 and absf(q.y - o.y) < 50: g.breakObj(q)

func pet(o) -> void:  # the cat and the rooster pick their own fights
	var cat: bool = o.ty == "cat"
	if o.z > 0 or o.vz > 0:
		o.z = maxf(0, o.z + o.vz)
		o.vz = o.vz - .7 if o.z > 0 else 0.0
	if o.t >= PET_T:
		if o.t == PET_T: say("เมี้ยว~" if cat else "เอ้กอี๊เอ้กเอ้ก~", o.x, o.y, 90)
		o.face = -1
		o.x -= 7
		if o.x < g.cam - 60: o.st = "broke"
		return
	var e = nearest(o.x, o.y)
	if e == null:  # nobody about: trots along at his heels
		var dx: float = g.P.x - g.P.face * 60 - o.x
		o.vx = clampf(dx * .08, -5, 5)
		if absf(o.vx) > .4: o.face = int(g.sg1(o.vx))
		o.x += o.vx
		o.y = clampf(o.y + clampf((g.P.y + 6 - o.y) * .08, -2, 2), g.TOP, g.BOT)
		return
	var d := Vector2(e.x - o.x, e.y + 2 - o.y)
	if absf(d.x) > 4: o.face = int(g.sg1(d.x))
	var v := 6.4 if cat else 4.8
	o.vx = 0
	if absf(d.x) > 34:
		o.vx = o.face * v
		o.x += o.vx
	o.y += clampf(d.y, -v * .6, v * .6)
	if absf(d.x) < 60 and absf(d.y) < 16 and o.cd <= 0:
		o.cd = 34 if cat else 20
		o.ns += 1
		if cat and o.z <= 0: o.vz = 5
		if bash(e, 8 if cat else 6, o.ns % (3 if cat else 4) == 0, o.face * 3):
			say("แคว่ก!" if cat else "จิก!", e.x, e.y, 150)
			g.snd(1900 if cat else 1500, .07, "sawtooth", .03)
			if o.ns == 1 and not g.is_boss(e): g.talk(e, "โอ๊ยยย แมวใครเนี่ย!!" if cat else "ไก่บ้าอะไรเนี่ย!!", 80)

# ---- what holds them, drives them off or draws them; called round the foes' own move
func before() -> void:
	was = {}
	if hushT > 0: hushT -= 1
	if zones.is_empty() and not g.props.any(func(o): return o.st == "odd" and o.ty == "gold"): return
	for e in g.foes: was[e] = Vector2(e.x, e.y)

func inside(z: Dictionary, x: float, y: float) -> bool:
	var s: Array = ZONE[z.k]
	return ((x - z.x) / s[0]) ** 2 + ((y - z.y) / s[1]) ** 2 < 1

func after() -> void:
	for z in zones: z.t += 1
	zones = zones.filter(func(z): return z.t < ZONE[z.k][2])
	if was.is_empty(): return
	for e in g.foes:
		if e.hp <= 0 or e.z > 0 or not was.has(e) or stand(e): continue
		var at: Vector2 = was[e]
		for z in zones:
			if not inside(z, e.x, e.y): continue
			if z.k == "toffee" and not e.state in ["hurt", "down", "held", "dead"]:
				var hold := .55 if g.is_boss(e) else 1.0
				e.x = lerpf(e.x, at.x, hold)
				e.y = lerpf(e.y, at.y, hold)
				if e.sayT <= 0 and randf() < .006: g.talk(e, ["เท้าติด!!", "รองเท้าใหม่ผม!!", "ใครทำหกเนี่ย!"].pick_random(), 80)
			elif z.k == "stink" and e.state in FREE and not g.is_boss(e):
				var away: float = g.sg1(e.x - z.x)
				if e.x < g.cam + 40: away = 1
				if e.x > g.cam + g.W - 40: away = -1
				e.x = at.x + away * 2.6
				e.y = at.y
				e.wd += 2.6
				e.state = "walk"
				e.face = int(away)
				e.cd = maxf(e.cd, 24)
				if e.sayT <= 0 and randf() < .02: g.talk(e, ["เหม็นนน!!", "ทุเรียนใครเนี่ย!", "เปิดหน้าต่างที!"].pick_random(), 70)
	for o in g.props:
		if o.st != "odd" or o.ty != "gold": continue
		var n := 0
		for e in g.foes:
			if e.hp <= 0 or e.z > 0 or g.is_boss(e) or stand(e) or not e.state in FREE or not was.has(e) or absf(e.x - o.x) > 520: continue
			var at: Vector2 = was[e]
			var sd := 1 if n % 2 == 0 else -1
			var to := Vector2(o.x + sd * (34 + 16 * (n / 2)), clampf(o.y - 6 + 9 * (n % 3), g.TOP, g.BOT))
			n += 1
			var d := to - at
			var p := at + d.limit_length(3.4)
			e.wd += p.distance_to(at)
			e.x = p.x
			e.y = p.y
			e.cd = maxf(e.cd, 24)
			e.face = -sd if d.length() < 12 else int(g.sg1(d.x))
			e.state = "walk"
			if d.length() < 12:  # got there: they snatch it from each other
				e.x += sin(g.G * .9 + n) * 1.6
				if (g.G + n * 17) % 46 == 0:
					e.hp = maxf(1, e.hp - 3)
					e.hf = 5
					g.burst(o.x, o.y, 30, 5, ["#ffd23f", "#fff2a8"], 6.0)
					g.snd(1700, .06, "triangle", .04)
					if e.sayT <= 0: g.talk(e, ["ของผม!!", "ผมเห็นก่อน!", "แบ่งครึ่งดิ!", "ปล่อยนะ!!"].pick_random(), 60)

# ---- pictures
func drawZone(z: Dictionary) -> void:
	var s: Array = ZONE[z.k]
	var al := minf(1, minf(z.t / 8.0, (s[2] - z.t) / 50.0))
	var gr: float = 1 - pow(1 - minf(1, z.t / 14.0), 3)
	if z.k == "toffee":
		for q in [[1.0, Color(.36, .18, .04, .9)], [.94, Color(.85, .52, .12, .95)]]:
			for i in 9:
				var an: float = i * TAU / 9 + z.x
				g.ell(z.x + cos(an) * s[0] * .62 * gr, z.y + sin(an) * s[1] * .62 * gr, s[0] * (.3 + .1 * g.hashf(i + z.x)) * q[0] * gr, s[1] * .38 * q[0] * gr, Color(q[1].r, q[1].g, q[1].b, q[1].a * al))
			g.ell(z.x, z.y, s[0] * .72 * q[0] * gr, s[1] * .74 * q[0] * gr, Color(q[1].r, q[1].g, q[1].b, q[1].a * al))
		for i in 6: g.ell(z.x + (g.hashf(i + 3) - .5) * s[0] * 1.3 * gr, z.y + (g.hashf(i + 8) - .5) * s[1] * 1.1 * gr, 13, 3, Color(1, .9, .55, .75 * al))
		return
	g.ell(z.x, z.y, s[0] * gr, s[1] * gr, Color(.62, .7, .12, .22 * al))
	for i in 7:  # the smell itself, rising in waves
		var x: float = z.x + (i - 3) * s[0] * .28
		var w := fposmod(z.t * .012 + g.hashf(i), 1.0)
		var ps := PackedVector2Array()
		for j in 12: ps.append(Vector2(x + 7 * sin(j * .8 + z.t * .1 + i), z.y - w * 46 - j * 5))
		g.draw_polyline(ps, g.cc(Color(.78, .85, .25, .8 * al * sin(w * PI))), 3.5, true)

func draw(o) -> void:  # one that has been let loose
	var c := Vector2(roundf(o.x), roundf(o.y - o.z))
	var tex: Texture2D = g.OIMG[o.ty]
	var r := 0.0
	var s := Vector2.ONE
	g.ell(o.x, o.y, o.o.w, 5, Color(0, 0, 0, .3))
	match o.ty:
		"cat", "cock":
			var n: String = o.ty + "_%d" % (int(g.G / 4.0) % 4)
			if o.cd > (16 if o.ty == "cat" else 10): n = "cat_leap" if o.ty == "cat" else "cock_peck"
			elif absf(o.vx) < .4 and o.t < PET_T: n = ""
			if n != "": tex = pics[n]
			s.x = o.face
		"flipflop": r = o.t * .5
		"cannonball": r = o.x * .06
		"bomb":
			var k: float = 1 + .1 * sin(o.t * .5) * o.t / FUSE
			s = Vector2(k, k)
		"gold": r = .06 * sin(o.t * .7)
	var half := tex.get_size() / 2
	g.xf(Transform2D(r, s, 0, c - Vector2(0, half.y * s.y)))
	g.draw_texture(tex, -half.round(), g.cc(Color(1.5, 1.2, 1.1) if o.ty == "bomb" and o.t % 10 < 4 else Color.WHITE))
	g.xr()
	if o.ty == "bomb":
		var f := c + Vector2(20, -half.y * 2 + 8)
		g.glowPic("flare", f, Vector2(.22, .22) * (1 + .4 * sin(o.t * 1.7)), Color(1, .85, .4, 1))

func twinkle(o, x: float, y: float) -> void:  # lying on the ground: worth picking up
	var k := sin(fposmod(g.G * .02 + o.x * .01, 1.0) * PI)
	g.ells(x, y, o.o.w * 1.15, 7, Color(1, .85, .3, .35 + .4 * k), 2)
	g.glowPic("flare", Vector2(x + o.o.w * .5, y - 34), Vector2(.17, .17) * k, Color(1, .95, .7, k))

# the guitar or the trident in his fist, for whichever picture of him is up
func drawArm(e, k: String) -> void:
	if e.state in ["sp", "morph", "grab", "gthrow", "caught", "down"]: return
	var h: Vector2 = HAND.get(k, HAND.c_guard if k.begins_with("walk") else Vector2(20, -76))
	var axe: bool = e.wpn.ty == "guitar"
	var an := -1.05 if axe else -1.2
	if e.state == "patk":
		if axe: an = -2.3 if e.t < 7 else lerpf(-1.5, .5, clampf((e.t - 7) / 4.0, 0, 1))
		else: an = -.12 if e.t < 7 else 0.0
		if not axe: h.x += -26 if e.t < 7 else (30 if e.t < 14 else 8)
	var tex: Texture2D = g.OIMG[e.wpn.ty]
	var sz := tex.get_size()
	g.xf(Transform2D(0, Vector2(e.face, 1), 0, Vector2(e.x, e.y - e.z)) * Transform2D(an, Vector2(-1 if axe else 1, 1), 0, h))
	g.draw_texture(tex, Vector2(-sz.x * (.8 if axe else .36), -sz.y / 2).round(), g.cc(Color.WHITE))
	g.xr()
