extends RefCounted
# Story mode: "the hunt for the lost VAR clip". The words and the talking scenes. Game.gd owns the flow:
# it calls play() with a list of lines, sends the presses here while on(), and draws the scene on top of the world.
# {me} is the player's own name and {team} the shirt he wears. A line is [who, words] or [who, words, place]:
# who: me, boss, tv (the commentator), pree (Mr Preed), mob (a beaten fan), note (narration)
# place: "" the fight behind them, "home" the living room, "odd" the grounds turning strange, "var" the VAR room,
# "clip" the lost clip on the big screen, "calm" the living room when it is all over

const HOME_OF := {1: 0, 2: 9, 3: 3, 4: 4, 6: 7, 7: 1, 8: 2}  # shirt -> its own team
const RIVALS := {1: [1, 9], 2: [0], 3: [8, 2], 4: [7], 6: [4], 7: [0, 6], 8: [8, 3]}

const CH := ["บุกแดนเหนือ", "บุกลงใต้", "ศึกแมนเชสเตอร์", "ปิดเกม ห้อง VAR"]

const PROLOGUE := [
	["tv", "นาทีสุดท้ายแล้วครับ {team} ได้ลุ้น... ยิงเข้าไปแล้วววว!!", "home"],
	["me", "เข้าแล้วโว้ยยย!! แม่!! ทีมผมชนะแล้ว!!"],
	["tv", "เดี๋ยวครับ... VAR ขอเช็กก่อน"],
	["me", "เช็กอะไร เข้าจะๆ ขนาดนั้น"],
	["tv", "ริบประตูครับ! ส่วนภาพช้า... เอ่อ คลิปหายครับ"],
	["me", "หาย?? หายได้ไง!!"],
	["note", "ทีวีส่งแสงประหลาด สนามทั่วอังกฤษเริ่มเพี้ยน กลายเป็นโรงงานลูกอม เมืองวงร็อก และนรก", "odd"],
	["static", "คลิปถูกแบ่งเป็นสิบชิ้น อยู่กับกัปตันทุกสนาม ใครอยากได้ก็มาเอา ปี๊ดดด!", "home"],
	["me", "ได้... เดี๋ยวไปเอาถึงที่!!"]]

# by team number: what is said before the boss fight and after it is won
const BEFORE := {
	6: [["boss", "มาสมัครงานเหรอน้อง กะดึกว่างอยู่นะ"], ["me", "มาเอาคลิป"], ["boss", "คลิปไม่มี มีแต่ทอฟฟี่ร้อนๆ เอาเข้าปากหรือเอาเข้าหน้าดี"]],
	1: [["boss", "ยินดีต้อนรับสู่คอนเสิร์ต ซื้อบัตรยัง"], ["me", "ไม่ได้มาฟังเพลง มาทวงประตู"], ["boss", "งั้นเพลงนี้ขอมอบให้คนขี้แพ้ หนึ่ง สอง สาม สี่!!"]],
	4: [["boss", "ได้ยินเสียงคนพูด แต่มองไม่เห็นใครเลย"], ["me", "อยู่ข้างล่างนี่!!"], ["boss", "อ๋อ นึกว่ามด งั้นขอเหยียบก่อนนะ"]],
	7: [["boss", "..."], ["me", "พี่ครับ ขอคลิปหน่อยครับ"], ["boss", "...ไม่"], ["me", "คุยกับหินยังสนุกกว่าอีก"]],
	5: [["boss", "ฮ่าๆๆ เดินเข้ากับดักข้าจนได้"], ["me", "ประตูเปิดไว้ มีพรมต้อนรับด้วย"], ["boss", "นั่นแหละกับดัก! ทีนี้เตรียมรับก้นนี้ซะ"]],
	2: [["boss", "นายมาช้ากว่าแผนสี่วินาที"], ["me", "รู้ด้วยเหรอว่าจะมา"], ["boss", "รู้หมด เหลือแค่ไม่รู้ว่าจะได้แชมป์เมื่อไหร่"]],
	8: [["boss", "จับให้ได้ก่อน แล้วค่อยคุย!"], ["me", "วิ่งเร็วขนาดนี้ ทำไมตู้ถ้วยยังโล่งอ่ะ"], ["boss", "...แตะเรื่องถ้วยอีกที มีเจ็บ"]],
	3: [["boss", "บรื๋อ มาทำไมดึกๆ คนจะนอน"], ["me", "ส่งคลิปมา แล้วจะห่มผ้าให้"], ["boss", "ไม่ต้องห่ม เดี๋ยวพี่ก็หนาวเหมือนกัน"]],
	9: [["boss", "ขึ้นเรือต้องซื้อตั๋ว ใบละห้าร้อยล้าน"], ["me", "แพงขนาดนี้ แถมข้อหาด้วยป่ะ"], ["boss", "...โยนมันลงจากเรือ!!"]],
	10: [["pree", "ในที่สุดก็มา ผมดูคุณอยู่ทุกมุมกล้อง", "var"], ["me", "ดูทุกมุม แต่ลูกนั้นบอกไม่เห็นเนี่ยนะ!!"],
		["boss", "คำตัดสินถือเป็นที่สุด ปี๊ดดด!!", ""]],
	0: [["boss", "กรรมการ!! มันยืนหายใจใส่ผม!!"], ["me", "ยังไม่ได้ทำอะไรเลย"], ["boss", "ในนรกนี้ ผมล้มเมื่อไหร่ก็จุดโทษเมื่อนั้น"]]}
const AFTER := {
	10: [["boss", "แว่นผม... ภาพเบลอหมดแล้ว"], ["me", "เอาล่ะ ต่อคลิปครบแล้ว มาดูกันว่าใครผิด"],
		["note", "คลิปเล่นช้าๆ เส้นล้ำหน้าลากผ่านจอ... ล้ำไปหนึ่งหัวแม่เท้า", "clip"], ["me", "..."], ["me", "...อ้าว ล้ำจริงนี่หว่า"],
		["me", "แล้วลบคลิปทำไมเนี่ย!!", ""], ["boss", "ผมกดผิดปุ่ม... แล้วอาย ไม่กล้าบอกใคร"], ["me", "..."], ["me", "ช่างมัน สะใจแล้ว กลับบ้าน"],
		["note", "ทุกสนามกลับเป็นปกติ {me} กลับถึงบ้าน เปิดทีวี", "calm"]],
	6: [["boss", "โอย ฟันหลุด... เอาไป มันติดอยู่ก้นหม้อ"], ["me", "เหนียวเชียว... เห็นแต่หญ้ากับรองเท้าข้างเดียว"]],
	1: [["boss", "สายขาด... ทั้งกีตาร์ ทั้งเอว"], ["me", "ชิ้นนี้เห็นคนยืนในเขตโทษแล้ว แต่ใครวะ ภาพโคตรแตก"]],
	4: [["boss", "ล้มทีสะเทือนทั้งเมือง... คลิปอยู่ในหมวก"], ["me", "มีเงาคนนั่งในห้องมืด ข้างหลังเป็นจอเต็มเลย"]],
	7: [["boss", "...แตก"], ["me", "ได้ยินเสียงด้วย! \"ปี๊ด\" เสียงนกหวีดนี่หว่า"],
		["me", "ในห้องมืดมีคนเป่านกหวีด แปลว่าคลิปไม่ได้หายเอง มีคนตัด!!"], ["mob", "ไปถามทางใต้ดิ พวกลอนดอนรู้ทุกเรื่อง"]],
	5: [["boss", "นั่งไม่ได้ไปอีกเดือน..."], ["me", "มีจดหมายแนบมาด้วย \"ใครเอาคลิปมาคืน จะแจกใบแดงฟรี\""]],
	2: [["boss", "เชื่อใน... กระบวนการ... (สลบ)"], ["me", "ในคลิปเห็นมือคนกดปุ่มลบ ใส่แหวนรูปนกหวีด"]],
	8: [["boss", "หมดแรง... ขาพันกันเอง"], ["me", "ชิ้นนี้มีชื่อบนประตูห้อง อ่านออกแค่ \"มิสเตอร์ ป...\""]],
	3: [["boss", "อุ่นแล้ว... หน้าร้อนเลย"], ["me", "อ่านได้ครบแล้ว \"มิสเตอร์ปรี๊ด\"!!"],
		["pree", "ปี๊ด! คุณ {me} เล่นนอกเกมแล้วนะครับ"], ["me", "แกตัดคลิปทำไม!!"], ["pree", "อยากรู้ก็มาแมนเชสเตอร์ เตรียมใบแดงไว้ให้ทั้งปึก"]],
	9: [["boss", "ฮาไม่ออกแล้ว..."], ["me", "เหลืออีกชิ้นเดียว อยู่ข้างล่างโน่น ทำไมมันมีควันขึ้นวะ"]],
	0: [["boss", "รอบนี้... เจ็บจริง ไม่ได้พุ่ง"], ["me", "ครบสิบชิ้นแล้ว! เอ๊ะ หลังรูปปั้นมีประตู เขียนว่า \"ห้าม {me} เข้า\""]]}

# at his own team's ground the boss is under the VAR room's spell: these take the place of the usual words
const SPELL := ["note", "บอสทีมตัวเองโดนคลื่นจากห้อง VAR สะกดจิต ส่วนพวกข้างนอกคือแฟนตัวปลอม งานนี้มากู้บ้านคืน"]
const OWN_BEFORE := {
	4: [["me", "พี่แดน! ผมเอง แฟนพี่ไง!"], ["boss", "แฟน...? ในจอสั่งให้เหยียบ"]],
	0: [["me", "กัปตัน! ตื่นได้แล้ว!"], ["boss", "แม้แต่แฟนตัวเองยังฟาวล์ผม!!"]],
	9: [["me", "พี่ฮา! เรือเรามันลอยได้ไงเนี่ย!"], ["boss", "ใครไม่มีตั๋ว โยนทิ้งให้หมด"]],
	3: [["me", "น้องหนาว เสื้อเดียวกันนะ!"], ["boss", "เสื้อเหมือนกัน แต่ผมหนาวกว่า"]],
	7: [["me", "พี่หิน! แมวพันธุ์เดียวกันนะ!"], ["boss", "..."], ["me", "เมี้ยว?"], ["boss", "...ไม่ขำ"]],
	2: [["me", "กัปตัน! ผมเชื่อในกระบวนการมาตลอดนะ!"], ["boss", "ในแผนไม่มีชื่อนาย"]],
	1: [["me", "พี่! ผมร้องเพลงทีมได้ทุกท่อนนะ!"], ["boss", "งั้นรับท่อนโซโล่ไปก่อน ใส่หน้าเต็มๆ"]]}
const OWN_AFTER := {  # his first words after the fight
	4: "อ้าวน้อง มายืนทำอะไรตรงนี้ หัวพี่โนได้ไง", 0: "ขอบใจนะ... แต่ขอฟรีคิกก่อนได้ไหม",
	9: "ฮือออ แรงดีนี่... มาเป็นกองหน้าคู่กันไหม", 3: "ขอโทษครับพี่ เมื่อกี้ใจมันเย็นไปหน่อย",
	7: "...เมี้ยว (ขอโทษ)",
	2: "ขอโทษที... ปีหน้าเอาใหม่ แชมป์แน่นอน",
	1: "น้องเองเหรอ... นึกว่าคนมาขอเพลงคู่แข่ง"}
# one more line from a rival, by shirt and team
const RIVAL := {4: {7: "...นก แมวกินนก"}, 7: {0: "หงแดงเหรอ กรรมการ! มันแดงกว่าผม!!", 6: "เพื่อนบ้านแดงมาแล้ว ปิดประตูรั้วเร็ว!"}, 6: {4: "ได้กลิ่นแมว... ในเหมืองนี้ห้ามเลี้ยงสัตว์นะ"}, 8: {8: "เพื่อนบ้านมาแล้ว ซ่อนตู้ถ้วยเร็ว อ้าว ว่างเหมือนกันนี่", 3: "ปืนใหญ่เหรอ ระวังกระสุนหมดกลางฤดูนะ"}, 1: {1: "เสื้อแดงผิดเฉดนะน้อง ของแท้อยู่ทางนี้", 9: "เพื่อนบ้านเสียงดังมาแล้ว อ้าว เดี๋ยวนี้เงียบนี่"},
	2: {0: "เพื่อนบ้านมาเยี่ยม กรรมการ! มันฟ้าเกินไป!!"}, 3: {8: "สิงโตเหรอ ที่นี่ไก่ใหญ่กว่า", 2: "แผนวันนี้มีหน้าเดียว ไล่สิงโต"}}

# the last words of all, back in front of the set, by shirt
const ENDING := {
	4: [["tv", "สาลิกาดงยิงนำแล้วครับ!"], ["me", "...อย่าเพิ่งดีใจ รอ VAR ก่อน"]],
	1: [["tv", "ปีศาจแดงเปลี่ยนโค้ชอีกแล้วครับ"], ["me", "เดี๋ยว คลิปนี้ก็ต้องลบด้วยป่ะ"]],
	2: [["tv", "เรือใบฟ้าชนะห้าศูนย์ครับ"], ["me", "เห็นมั้ย ไม่ต้องบุกก็ได้นี่หว่า"]],
	3: [["tv", "สิงห์บลูซื้อนักเตะใหม่อีกสิบคนครับ"], ["me", "...จำชื่อไม่ทันแล้วโว้ย"]],
	6: [["tv", "ทีมแมวดำพลิกชนะนาทีสุดท้ายครับ!"], ["me", "เก้าชีวิตของจริง... ใช้ไปแปดแล้วนะ"]],
	8: [["tv", "ปืนใหญ่นำเป็นจ่าฝูงแล้วครับ!"], ["me", "ปิดทีวีเลย... ดูทีไรได้ที่สองทุกที"]],
	7: [["tv", "หงแดงตามอยู่สามลูก เหลือครึ่งหลังครับ"], ["me", "สบาย... บทแบบนี้เขียนมาให้เราชัดๆ"]]}

const BOX := Rect2(40, 366, 880, 142)
const PIC := Vector2(270, 196)
const SKIP := Rect2(960 - 150, 14, 136, 40)
const SIZE := 25

var g: Node2D
var lines: Array = []
var i := 0
var t := 0
var place := ""
var placeT := 0  # frames since the scene moved there
var words := ""  # the line being said, with the names filled in and broken to fit
var then := Callable()

func on() -> bool:
	return not lines.is_empty()

func is_home(team: int) -> bool:
	return HOME_OF.get(int(g.SAVE.kit), -1) == team

func is_rival(team: int) -> bool:
	return team in RIVALS.get(int(g.SAVE.kit), [])

func before(team: int) -> Array:
	if is_home(team): return [SPELL] + OWN_BEFORE[team]
	var l: Array = BEFORE[team].duplicate()
	var extra: String = RIVAL.get(int(g.SAVE.kit), {}).get(team, "")
	if extra != "":
		if l[-1][0] == "me": l.append(["boss", extra])  # he gets the last word
		else: l.push_front(["boss", extra])
	return l

func after(team: int) -> Array:
	var l: Array = AFTER[team].duplicate()
	if is_home(team): l[0] = ["boss", OWN_AFTER[team]]
	if team == g.Preed.TEAM: l.append_array(ENDING.get(int(g.SAVE.kit), ENDING[4]))
	return l

func play(l: Array, done := Callable()) -> void:
	lines = l
	then = done
	i = -1
	place = ""
	_next()

func _next() -> void:
	i += 1
	t = 0
	if i >= lines.size():
		stop()
		return
	var l: Array = lines[i]
	if l.size() > 2:
		place = l[2]
		placeT = 0
	words = _fit(String(l[1]).format({me = g.SAVE.name, team = g.KITS[int(g.SAVE.kit)].n}))
	if l[0] in ["pree", "static"]: g.whistle()
	else: g.snd({me = 520, boss = 210, mob = 260, note = 880}.get(l[0], 390), .05, "triangle", .03)

func stop() -> void:
	lines = []
	place = ""
	var f := then
	then = Callable()
	if f.is_valid(): f.call()

# Thai has no spaces between words, so lines only break where the script has one
func _fit(s: String) -> String:
	var out := ""
	var row := ""
	for w in s.split(" "):
		var to := w if row == "" else row + " " + w
		if row != "" and g.FB.get_string_size(to, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x > BOX.size.x - 64:
			out += row + "\n"
			row = w
		else: row = to
	return out + row

func shown() -> int:  # letters on screen so far
	return int(t * .9)

func step() -> void:
	t += 1
	placeT += 1
	var p: Dictionary = g.pressed
	if p.get("p") and t > 8:
		stop()
	elif p.get("e") or p.get("a") or p.get("k") or p.get("b"):
		# he is probably still punching when a scene opens, so its first line waits a moment
		if t < (40 if i == 0 else 8): return
		if shown() < words.length(): t = ceili(words.length() / .9)
		else: _next()

func tap(at: Vector2) -> void:
	if g.tapped(SKIP, at): g.pressed["p"] = true
	else: g.pressed["e"] = true

# ---------------------------------------------------------------- drawing
func _name(who: String) -> String:
	match who:
		"me": return g.SAVE.name
		"boss": return g.STAGES[g.si].boss
		"tv": return "ผู้บรรยาย"
		"static": return "ทีวี"
		"pree": return "มิสเตอร์ปรี๊ด"
		"mob": return "ลูกน้องที่ยังนอนอยู่"
	return ""

func _col(who: String) -> Color:
	match who:
		"me": return Color("#ffd23f")
		"boss": return Color(g.PH2[g.si].c)
		"pree", "static": return Color("#ff5468")
		"tv": return Color("#7fd4ff")
	return Color("#bcd6c8")

func draw() -> void:
	var who: String = lines[i][0]
	match place:
		"home", "calm": _home(who)
		"clip": _clip()
		"odd": _odd()
		"var": _var_room()
		_: g.rect(0, 0, g.W, g.H, Color(.01, .02, .05, .5))
	g.rect(0, 0, g.W, 8, Color.BLACK)
	g.rect(0, g.H - 8, g.W, 8, Color.BLACK)
	if place != "odd" and not (place == "clip" and who == "note"):
		var other := _other(who)
		_me(who == "me")
		if other != "" and not place in ["home", "calm", "var", "clip"]: _panel(other, who == other)
	_box(who)

# whoever he is talking to: the last one to speak, or the next
func _other(who: String) -> String:
	if not who in ["me", "note"]: return who
	for j in range(i, -1, -1):
		if not lines[j][0] in ["me", "note"]: return lines[j][0]
	for l in lines.slice(i):
		if not l[0] in ["me", "note"]: return l[0]
	return ""

func _frame(x: float, talks: bool, c: Color) -> Rect2:
	var y := BOX.position.y - PIC.y - 14 - (8 if talks else 0)
	g.rr(x - 5, y - 5, PIC.x + 10, PIC.y + 10, 12, c if talks else Color(.3, .34, .38))
	g.rect(x, y, PIC.x, PIC.y, Color(c.r * .16, c.g * .15, c.b * .2))
	return Rect2(x, y, PIC.x, PIC.y)

func _me(talks: bool) -> void:
	var q := _frame(BOX.position.x + 10, talks, _col("me"))
	var spr: Sprite2D = g.cut_spr
	var ki := int(g.SAVE.kit)
	spr.texture = g.CUTIN_ART[ki]
	var z := 1.75
	spr.region_rect = Rect2(Vector2({1: 105, 2: 130, 3: 115, 4: 145, 6: 60, 7: 110, 8: 150}[ki], 28), PIC * z)
	spr.scale = Vector2.ONE / z
	spr.position = q.position
	spr.modulate = Color.WHITE if talks else Color(.42, .45, .52)
	spr.visible = true

func _panel(who: String, talks: bool) -> void:
	var q := _frame(BOX.end.x - 10 - PIC.x, talks, _col(who))
	var dim := Color.WHITE if talks else Color(.42, .45, .52)
	match who:
		"boss", "mob":
			var tex: Texture2D
			var won: bool = g.mode != "play"
			if who == "mob": tex = g.FS["g%d" % (g.si + 1)]["hurt"]
			elif g.si == 0: tex = g.B1["hurt" if won and g.B1.has("hurt") else "taunt"]
			else: tex = g.FS["b%d" % (g.si + 1)]["hurt" if won else "taunt"]
			for k in 7:
				g.line(q.position.x + k * 45, q.end.y, q.position.x + k * 45 + 0.0, q.position.y, 2, Color(_col(who), .12))
			if who == "boss" and g.bossFace(won, q, .47, dim): return
			var z := 2.7
			var w := minf(tex.get_width(), PIC.x / z)
			var src := Rect2((tex.get_width() - w) / 2, 0, w, minf(tex.get_height(), (PIC.y - 14) / z))
			g.draw_texture_rect_region(tex, Rect2(q.get_center().x - w * z / 2, q.end.y - src.size.y * z, w * z, src.size.y * z), src, dim)
		"pree":
			_screen(q, g.si)
			_shadow(q.get_center().x, q.end.y, 1.0)

# one monitor: a ground seen by its camera, with lines running down it
func _screen(q: Rect2, team: int) -> void:
	var room: Texture2D = g.ZT[team][0]
	g.draw_texture_rect_region(room, q, Rect2(300, 60, 460, 460 * q.size.y / q.size.x), Color(.35, .6, .75))
	for k in int(q.size.y / 6):
		g.rect(q.position.x, q.position.y + k * 6, q.size.x, 2, Color(0, .02, .05, .35))
	g.rect(q.position.x, q.position.y + fmod(g.G * .8 + team * 31, q.size.y - 8), q.size.x, 8, Color(.7, .95, 1, .1))

# Mr Preed is only ever a shape against his screens, until the last fight: a cap of hair, shoulders, a whistle
func _shadow(x: float, y: float, z: float) -> void:
	var bob := sin(g.G * .05) * 2
	for q in [[3.0, Color(.35, .75, .9, .75)], [0.0, Color(.03, .04, .075)]]:  # a rim of light, then the man
		var o: float = q[0]
		var pts := PackedVector2Array([Vector2(x + 96 * z + o, y), Vector2(x - 96 * z - o, y)])
		for k in 17:
			var a := PI + PI * k / 16.0
			pts.append(Vector2(x + cos(a) * (90 * z + o), y - 22 * z + sin(a) * (50 * z + o)))
		g.draw_colored_polygon(pts, q[1])
		g.rect(x - 17 * z - o, y - 92 * z + bob, 34 * z + o * 2, 34 * z, q[1])
		for s in [-1, 1]: g.ell(x + s * 34 * z, y - 118 * z + bob, 6 * z + o, 10 * z + o, q[1])  # ears
		g.ell(x, y - 120 * z + bob, 33 * z + o, 41 * z + o, q[1])
		g.ell(x + 5 * z, y - 150 * z + bob, 31 * z + o, 14 * z + o, q[1])  # his parting
	for s in [-1, 1]:  # the light of the screens on his glasses
		g.ell(x + s * 14 * z, y - 124 * z + bob, 10 * z, 7 * z, Color(.6, .95, 1, .8))
	g.rect(x - 3 * z, y - 125 * z + bob, 6 * z, 2 * z, Color(.6, .95, 1, .8))
	g.ell(x, y - 93 * z + bob, 9 * z, 7 * z, "#ffd23f")
	g.rect(x, y - 100 * z + bob, 17 * z, 6 * z, "#ffd23f")
	if t < 40:  # he blows it as he starts to speak
		for k in 3: g.ells(x + 12 * z, y - 95 * z + bob, (20 + t * 2 + k * 14) * z, (14 + t * 1.6 + k * 10) * z, Color(1, .85, .3, (1 - t / 40.0) * .7), 2)

func _var_room() -> void:
	g.rect(0, 0, g.W, g.H, Color(.02, .03, .06))
	var order: Array = g.run_order()
	for k in 15:
		var q := Rect2(18 + (k % 5) * 187, 20 + (k / 5) * 116, 176, 106)
		g.rr(q.position.x - 4, q.position.y - 4, q.size.x + 8, q.size.y + 8, 6, "#15191f")
		_screen(q, order[k % order.size()])
	g.rect(0, 0, g.W, g.H, Color(.01, .02, .06, .15))
	_shadow(690, BOX.position.y + 12, 1.55)

# a boot seen from the side, its toe at (x, y) pointing right, the leg out of the top of the picture
func _boot(x: float, y: float, z: float, sock: Color, boot: Color) -> void:
	for q in [[4.0, Color("#12151b")], [0.0, boot]]:
		var o: float = q[0]
		var leg: Color = Color("#12151b") if o > 0 else sock
		g.draw_colored_polygon(PackedVector2Array([Vector2(x - 150 * z - o, 18), Vector2(x - 78 * z + o, 18), Vector2(x - 84 * z + o, y - 50 * z), Vector2(x - 146 * z - o, y - 50 * z)]), leg)
		g.draw_colored_polygon(PackedVector2Array([Vector2(x - 152 * z - o, y - 72 * z - o), Vector2(x - 80 * z + o, y - 76 * z - o), Vector2(x - 52 * z, y - 48 * z - o),
			Vector2(x - 14 * z + o, y - 36 * z - o), Vector2(x + o, y - 18 * z), Vector2(x - 4 * z + o, y + o), Vector2(x - 150 * z - o, y + o)]), q[1])
	g.rect(x - 148 * z, y - 7 * z, 144 * z, 7 * z, "#e9edf2")
	for k in 5: g.rect(x - (138 - k * 28) * z, y, 10 * z, 8 * z, "#c9ced6")
	for k in 3: g.line(x - (66 - k * 13) * z, y - (52 - k * 5) * z, x - (56 - k * 13) * z, y - (38 - k * 4) * z, 4 * z, "#f4f4f4")

# the lost clip: two boots, very slowly, and then the lines
func _clip() -> void:
	g.rect(0, 0, g.W, g.H, "#10141c")
	var q := Rect2(24, 18, g.W - 48, 336)
	g.rr(q.position.x - 8, q.position.y - 8, q.size.x + 16, q.size.y + 16, 8, "#2b3140")
	g.rect(q.position.x, q.position.y, q.size.x, q.size.y, "#17334a")
	for k in 60: g.circ(q.position.x + 14 + fmod(k * 73.0, q.size.x - 28), q.position.y + 16 + fmod(k * 37.0, 120.0), 7, Color(.3 + .3 * g.hashf(k), .35, .5, .5))
	g.rect(q.position.x, 170, q.size.x, 184, "#2f8a4a")
	for k in 6: g.rect(q.position.x + k * 156, 170, 78, 184, "#359752")
	var u := smoothstep(0.0, 1.0, minf(1, placeT / 60.0))
	var K: Dictionary = g.KITS[int(g.SAVE.kit)]
	var his := Color(K.sh) if String(K.sh) != "" else Color("#d8232f")
	_boot(560, 238, .72, Color("#f2efe6"), Color("#d8a92a"))  # the last defender
	_boot(lerpf(470, 588, u), 316, .95, his, Color("#23272f"))  # our man, nearer the camera
	g.circ(lerpf(270, 400, u), 318, 24, "#12151b")
	g.circ(lerpf(270, 400, u), 318, 21, "#ffffff")
	g.circ(lerpf(270, 400, u) - 3, 316, 7, "#23272f")
	var a := clampf((placeT - 66) / 24.0, 0, 1)
	if a > 0:
		for l in [[560.0, Color("#5ab4ff")], [588.0, Color("#ff4438")]]:
			var x: float = lerpf(q.end.x - 10, l[0], a)
			g.rect(x - 1.5, q.position.y, 3, q.size.y, l[1])
	if placeT > 96:
		var z := minf(1, (placeT - 96) / 12.0)
		var c := Vector2(770, 150)
		g.line(588, 300, c.x - 60, c.y + 60, 3, "#ffd23f")
		g.circ(c.x, c.y, 104 * z, "#ffd23f")
		g.circ(c.x, c.y, 98 * z, "#35975a")
		if z >= 1:  # one big toe
			g.rect(c.x - 30, c.y - 90, 5, 180, "#5ab4ff")
			g.rect(c.x + 26, c.y - 90, 5, 180, "#ff4438")
			for o in [[4.0, Color("#12151b")], [0.0, Color("#23272f")]]:
				g.ell(c.x - 22, c.y + 24, 48 + o[0], 28 + o[0], o[1])
				g.rect(c.x - 84 - o[0], c.y - 4 - o[0], 62, 56 + o[0] * 2, o[1])
			g.ell(c.x - 6, c.y + 14, 16, 6, Color(1, 1, 1, .25))
			g.stext("1 หัวแม่เท้า", c.x, c.y - 48, 24, "#ffffff")
	g.rr(q.position.x + 14, q.position.y + 12, 150, 32, 6, Color(0, 0, 0, .65))
	g.text("◀◀ ช้า x0.1", q.position.x + 89, q.position.y + 28, 17, "#ffffff")
	for k in int(q.size.y / 6): g.rect(q.position.x, q.position.y + k * 6, q.size.x, 1.5, Color(0, 0, .05, .16))

func _odd() -> void:
	var pick := [6, 1, 0]
	for k in 3:
		var a := clampf((t - k * 14) / 16.0, 0, 1)
		g.draw_texture_rect_region(g.ZT[pick[k]][0], Rect2(k * 320, 0, 320, 540), Rect2(420, 0, 320, 540), Color(a, a * .85, a))
		g.rect(k * 320, 0, 3, g.H, Color.BLACK)
	if t < 14: g.rect(0, 0, g.W, g.H, Color(1, 1, 1, (1 - t / 14.0) * (.3 if g.SAVE.calm else .8)))

# the living room at night, lit by the set
func _home(who: String) -> void:
	var over := place == "calm"  # the last scene: a quiet evening
	var bad: bool = not over and (who == "static" or i > 6)
	var fl := .8 + .2 * sin(g.G * (.9 if bad else .13)) * (.3 if g.SAVE.calm else 1.0)
	var glow := Color(1, .3, .35) if bad else Color(.45, .75, 1)
	g.rect(0, 0, g.W, g.H, Color("#141a2c"))
	for k in 13: g.rect(k * 80, 0, 38, 390, Color(1, 1, 1, .022))  # wallpaper
	g.rect(0, 390, g.W, 150, Color("#0c0f1a"))
	g.rect(0, 384, g.W, 8, Color("#232b42"))
	# a window with the moon
	g.rr(356, 44, 116, 142, 5, "#2b3450")
	g.rect(364, 52, 100, 126, Color("#0a1330"))
	g.circ(434, 84, 15, Color(1, .96, .8, .9))
	for k in 7: g.rect(366 + k * 14, 178 - 18 - int(g.hashf(k) * 26), 12, 18 + int(g.hashf(k) * 26), Color("#050912"))
	g.rect(412, 52, 4, 126, Color("#2b3450"))
	g.rect(364, 112, 100, 4, Color("#2b3450"))
	# his team's scarf over the set
	var K: Dictionary = g.KITS[int(g.SAVE.kit)]
	for k in 12: g.rect(508 + k * 22, 40, 22, 24, Color(K.sh) if k % 2 else Color(K.get("st", "#f4f4f4")))
	for k in 2: g.rect(503 + k * 267, 36, 4, 34, Color("#c9b48a"))
	# the set
	for k in 5: g.ell(640, 236, (150 + k * 42) * fl, (110 + k * 32) * fl, Color(glow, .05))
	g.rr(498, 352, 284, 60, 6, "#3a2618")
	g.rect(498, 352, 284, 7, Color("#5c3d26"))
	var pic: String = "static" if bad else ("talk" if who == "tv" and t / 12 % 2 == 0 else "calm")
	if who == "me" and i == 1 and not over: pic = "cheer"
	if i == 4 and not bad and not over: pic = "shame"
	var tex: Texture2D = g.FS["tv"][pic]
	var z := 3.0
	var jx: int = (g.G / 2 % 2) * 3 if bad and not g.SAVE.calm else 0
	g.draw_texture_rect(tex, Rect2(640 - tex.get_width() * z / 2 + jx, 354 - tex.get_height() * z, tex.get_width() * z, tex.get_height() * z), false)

func _box(who: String) -> void:
	var c := _col(who)
	g.rr(BOX.position.x - 3, BOX.position.y - 3, BOX.size.x + 6, BOX.size.y + 6, 16, c)
	g.rr(BOX.position.x, BOX.position.y, BOX.size.x, BOX.size.y, 14, Color(.035, .05, .085, .97))
	var rows := words.split("\n")
	var y := BOX.position.y + (56 if who != "note" else 71 - (rows.size() - 1) * 18)
	if who != "note": g.stext(_name(who), BOX.position.x + 32, BOX.position.y + 22, 21, c, "left")
	var n := shown()
	for r in rows:
		var s := r.left(maxi(0, n))
		n -= r.length()
		if who == "note": g.text(s, g.W / 2.0, y, SIZE - 1, "#e7f1ea", "center", 500)
		else: g.text(s, BOX.position.x + 32, y + 6, SIZE, "#ffffff", "left", 600)
		y += 36
	if shown() >= words.length() and g.blink(20): g.text("▼", BOX.end.x - 28, BOX.end.y - 22, 18, c)
	g.text("แตะเพื่อไปต่อ" if g.touch else "%s ไปต่อ" % g.okN(), BOX.end.x - 46, BOX.end.y - 22, 13, "#8fa39a", "right", 500)
	g.drawBtn(SKIP, "ข้าม" if g.touch else "ข้าม (%s)" % ("Start" if g.padDev >= 0 else "Esc"))
