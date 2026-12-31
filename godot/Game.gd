extends Node2D
## ดาร์บี้บรอว์ล บทที่ 1 — Godot port of web/index.html.
## The whole game runs in this one node: a fixed 60 fps step() and an immediate-mode _draw(),
## mirroring the canvas version so both behave the same.

const W := 960
const H := 540
const TOP := 390
const BOT := 526
const ZB := 170
const SAVE_PATH := "user://derbybrawl.cfg"

class Ent:
	var x := 0.0
	var y := 430.0
	var z := 0.0
	var vx := 0.0
	var vz := 0.0
	var face := 1
	var state := "idle"
	var t := 0
	var inv := 0
	var cd := 0.0
	var hf := 0
	var hs := {}
	var combo := 0
	var la := 99
	var h := {}
	var hp := 0.0
	var mx_hp := 1.0
	var f := {}
	var k := ""
	var nm := ""
	var dmg := 0.0
	var oy := 0.0
	var sc := 1.0
	var rage := 0
	var landed := 0
	var jx := 0.0
	var jy := 0.0
	var pk := false
	var gone := false
	var wd := 0.0  # px walked: picks the walk drawing, so slow feet move slowly
	var seen := false  # has walked onto the screen: from then on he stays on it while a fight is locked
	var wv := 0  # which victory pose (win_0..2)
	var lt := 0  # frames left of the jump-landing crouch
	var hk := "hurt"  # hurt pose for the current hit: hurt, hurt_hi or hurt_back
	var gv = null  # player: foe being held
	var wpn = null  # player: steel pipe in hand (a prop)
	var wuse := 0  # hits left before the pipe gives out
	var kn := 0  # player: knees landed in this grab
	var kt := 0  # player: knee animation frames left
	var pcd := 0
	var pp := false
	var stun := 0
	var carry = null
	var jk := false
	var dj := false  # player: this jump came out of a dash (its kick knocks down)
	var rec := 0  # player: frames of recovery left after landing a jump kick
	var look := ""  # stage 4 grunts: which fan look this one wears (g4, g4b, g4c, g4d)
	var slot := Vector2.ZERO  # trio attack: where to stand around the player
	var hb = null  # player: the foe holding him in a bear hug
	var esc := 0  # player: button mashes toward breaking a bear hug
	var stp = null  # player: the downed foe being stomped
	var ns := 0  # stomps taken in this knockdown
	var ph := 1  # boss phase; 2 once it has powered up at half health
	var ucd := 0  # boss phase 2: frames until the next big move
	var cl := 0  # player: level of the charged punch
	var mv := ""  # player: which kick this is ("" plain, "knee", "send", "volley")
	var tvx := 0.0  # the uncle's television: where it stands, how high it is and how fast it falls
	var tvz := 0.0
	var tvv := 0.0
	var tvh := 0.0  # the height it floats at now
	var mood := 0  # the guru's hologram: frames left of cheering (>0) or of fright (<0)
	var burn := 0  # frames left on fire (red super)
	var daze := 0  # gold super: frames of dizziness waiting for him when he gets up
	var flG := -999  # when a full charge last floored him (bosses)
	var drop := false  # storm super: takes a second hit when he lands
	var frz := 110  # how long the ice holds him
	var pois := 0.0  # boss: damage taken since the last knockdown
	var gcd := 0  # โล่น้องรัก: frames until the next shield; คิงหัวโต: until he fixes his hair again
	var near := 0  # คิงหัวโต: frames the player has stood close to him
	var chain := 0  # boss 2: ground slams left in the big move
	var say := ""  # speech bubble
	var sayT := 0  # frames it stays up (negative: waiting to come on screen)
	var mouthy := false  # a minion who teased the player: hitting him is worth extra
	var fin := false  # boss: injury time is over, this is the real knockout
	var uy := 0.0  # boss 1: lane of the next free kick
	# props
	var obj := false
	var ty := ""
	var o := {}
	var st := ""
	var held := false
	var thrown := false
	var one := false  # one of the crowd that falls at one blow (Event.gd)
	var wl := 0  # punched at the edge of the screen with this charge level: flies level until he hits it
	var stk := 0  # frames he still sticks to the edge

# ---------------------------------------------------------------- data
const HERO := {name = "ออยนิว", pos = "แฟนบอลอกหัก เสื้อ 12", no = 12, hp = 110, spd = 3.3, dmg = 10, reach = 60,
	shirt = "#ffd23f", num = "#12305e"}

const ITEM_KINDS := ["pie", "hotdog", "chips"]  # stadium food health pickups (+35)
var ITEMT := {}
const CUTIN_T := 50  # frames the super move cut-in holds the game
# each shirt has its own super, themed like its key art on the title screen
const SUPERS := {
	0: {nm = "แสงอาทิตย์!!", c1 = "#ffd23f", c2 = "#ff9a2a", kind = "sun"},
	1: {nm = "ไฟปีศาจ!!", c1 = "#ff4a2a", c2 = "#ffb03a", kind = "fire"},
	2: {nm = "พายุเรือใบ!!", c1 = "#9fe3ff", c2 = "#ffffff", kind = "storm"},
	3: {nm = "สิงห์น้ำแข็ง!!", c1 = "#bfe9ff", c2 = "#4aa8ff", kind = "ice"},
	4: {nm = "สาลิกาฟาด!!", c1 = "#ffd23f", c2 = "#ff8a2a", kind = "gold"},
	5: {nm = "สายฟ้าดำทอง!!", c1 = "#fff27a", c2 = "#ffd23f", kind = "bolt"},
	6: {nm = "อุ้งเท้าพิฆาต!!", c1 = "#ff6b6b", c2 = "#ffffff", kind = "claw"},
	7: {nm = "นกไฟผงาด!!", c1 = "#ff7a1a", c2 = "#ffd23f", kind = "bird"},
	8: {nm = "ยิงสลุต!!", c1 = "#ff5a3c", c2 = "#ffd23f", kind = "salute"}}
# a transformed hero's own super move, once its pictures (need) have been drawn; face: his portrait in the cut-in; the other forms keep the shirt's
const FORM_SUPERS := {4: {nm = "ไรเดอร์คิก!!", c1 = "#4dff9a", c2 = "#ffffff", kind = "rider", need = "flykick", face = "morph_2", crop = Rect2(0, 0, 589, 484)},
	6: {nm = "สามเหมียว!!", c1 = "#ff6b6b", c2 = "#ffffff", kind = "trio", need = "x_3", face = "close_1", crop = Rect2(300, 0, 640, 392)},
	7: {nm = "ปีกเพลิง!!", c1 = "#ff7a1a", c2 = "#ffd23f", kind = "wings", need = "x_4", face = "close_1", crop = Rect2(300, 0, 740, 454)},
	8: {nm = "หมดแม็ก!!", c1 = "#ff5a3c", c2 = "#8fe8ff", kind = "guns", need = "x_4", face = "close_1", crop = Rect2(400, 0, 640, 374)},
	1: {nm = "ดาบผ่าจอ!!", c1 = "#ff5a2a", c2 = "#ffd27a", kind = "blade", need = "x_slash", face = "close_1", crop = Rect2(60, 0, 1380, 882)},
	3: {nm = "คำรามสิงห์!!", c1 = "#ffd23f", c2 = "#ffffff", kind = "beam", need = "pose", face = "t_2", crop = Rect2(0, 0, 482, 396)},
	# pose: which frame from when; from: where the beam leaves him; hue: its layers from the rim to the core
	2: {nm = "คลื่นเปิดอก!!", c1 = "#38e0d0", c2 = "#b8fff2", kind = "beam", need = "x_3", face = "open", crop = Rect2(0, 0, 611, 440),
		pose = [[0, "x_0"], [12, "x_1"], [25, "x_2"], [40, "x_3"], [98, "x_4"], [114, "x_5"]], from = Vector2(8, 80),
		hue = ["#0a5a9c", "#1cb8c8", "#8af5e6", "#ffffff"]}}
# what the hero turns into on the transform button while he has SP: one look and one power for each kit
const SP_DRAIN := .14  # SP used per frame while transformed: a full bar lasts 12 seconds
const SP_MIN := 30.0  # SP needed to transform
const FORMS := {
	1: {nm = "เกราะอสูรเพลิง!!", tag = "ร่างเกราะอสูร", c1 = "#ff5a2a", c2 = "#ffc23a", pw = "burn", pt = "หมัดติดไฟ เผาทุกคนที่โดน"},
	2: {nm = "เกราะชีวะสมุทร!!", tag = "ร่างเกราะชีวะ", c1 = "#38e0d0", c2 = "#b8fff2", pw = "heal", pt = "เกราะหนาพิเศษ ฟื้นเลือดเอง"},
	3: {nm = "ร่างผมทอง!!", tag = "ร่างผมทอง", c1 = "#ffd23f", c2 = "#fff6b0", pw = "speed", pt = "เร็วขึ้น หมัดมีคลื่นพลัง"},
	4: {nm = "ไรเดอร์สาลิกา!!", tag = "ร่างไรเดอร์", c1 = "#4dff9a", c2 = "#ffffff", pw = "kick", pt = "ลูกเตะส่งศัตรูติดขอบจอ"},
	6: {nm = "เหมียวนินจา!!", tag = "ร่างเหมียวนินจา", c1 = "#ff6b6b", c2 = "#ffffff", pw = "cat", pt = "แมวไม่เคยล้ม หมัดท้ายข่วนสามแถว"},
	7: {nm = "เกราะนกไฟ!!", tag = "ร่างนกไฟ", c1 = "#ff7a1a", c2 = "#ffd23f", pw = "phoenix", pt = "หมดเลือดแล้วฟื้นได้ด่านละครั้ง"},
	8: {nm = "เกราะเหล็ก!!", tag = "ร่างเกราะเหล็ก", c1 = "#ff5a3c", c2 = "#8fe8ff", pw = "iron", pt = "จรวดจิ๋วไล่ยิงศัตรูให้เอง"}}
const CUTIN_ART := {  # one portrait per kit, side edges faded
	1: preload("res://assets/cutin_k1.png"), 2: preload("res://assets/cutin_k2.png"),
	3: preload("res://assets/cutin_k3.png"), 4: preload("res://assets/cutin_k4.png"),
	6: preload("res://assets/cutin_k6.png"), 7: preload("res://assets/cutin_k7.png"), 8: preload("res://assets/cutin_k8.png"),
}
const BOSS_DRAW := 1.3  # draw scale of stage bosses
const MINI_DRAW := 1.15  # draw scale of mini-bosses
# per-look size tweaks: the stocky stage-4 fans read bigger than the slim boss, so shrink them and grow him
const HERO_DRAW := 1.0
const KEY_DRAW := {g4b = .95, g4c = .95, g4d = .95, g2 = 1.1, g2b = 1.1, g2c = 1.1, g3 = 1.04, g3b = 1.04, g3c = 1.04, b5 = 1.06, b7 = 1.04, b6 = 1.06, b8 = 1.06, b9 = 1.04, b10 = 1.1}
const KITS := [
	{n = "ลายเดิม (เหลือง 12)", sh = ""},
	{n = "ปีศาจแดง", sh = "#d8202a", so = "#151515", nu = "#151515"},
	{n = "เรือใบฟ้า", sh = "#8cc4ec", so = "#8cc4ec", nu = "#12305e"},
	{n = "สิงห์บลู", sh = "#1f4fc0", so = "#ffffff", nu = "#ffffff"},
	{n = "สาลิกาดง", sh = "#161616", st = "#f2f2f2", so = "#161616", nu = "#ffffff"},
	{n = "สายฟ้าดำทอง", sh = "#1a1a1a", st = "#e0b530", so = "#e0b530", nu = "#e0b530"},
	{n = "แมวดำแดงขาว", sh = "#e0302a", st = "#f6f6f6", so = "#161616", nu = "#ffffff"},
	{n = "หงแดง", sh = "#c8102e", so = "#c8102e", nu = "#ffffff"},
	{n = "ปืนใหญ่แขนขาว", sh = "#e0302a", sl = "#f6f6f6", so = "#f6f6f6", nu = "#ffffff"}]
# kits the player can pick, in menu order (yellow 0 and black-gold 5 are set aside for now; their art stays)
const KIT_ON := [4, 1, 2, 3, 6, 7, 8]

# step through the pickable kits from the current one
func kit_step(d: int) -> void:
	var i := KIT_ON.find(int(SAVE.kit))
	SAVE.kit = KIT_ON[(maxi(i, 0) + d + KIT_ON.size()) % KIT_ON.size()]
	save_game()

const FOES := {
	g = {name = "กองกลางตัวป่วน", hp = 48, spd = 1.6, dmg = 6, reach = 56, sc = 1.0},
	s = {name = "แบ็กสายเสียบ", hp = 40, spd = 2.2, dmg = 9, reach = 50, sc = .95, dash = 1},
	j = {name = "จ่าหัวโขก", hp = 66, spd = 1.7, dmg = 8, reach = 56, sc = 1.0, butt = 1},
	d = {name = "โล่น้องรัก", hp = 60, spd = 2.1, dmg = 8, reach = 52, sc = 1.0, shield = 1},
	h = {name = "คิงหัวโต", hp = 130, spd = 1.25, dmg = 12, reach = 62, sc = 1.15, header = 1},
	t = {name = "เซียนสถิติ", hp = 66, spd = 1.4, dmg = 7, reach = 60, sc = 1.0},  # argues with numbers, and has a spirit (Newcastle)
	c = {name = "โค้ชคีย์บอร์ด", hp = 58, spd = 1.35, dmg = 8, reach = 58, sc = 1.0},  # shouts orders from his armchair, tears his hair when one falls
	k = {name = "เกรียนคีย์บอร์ด", hp = 38, spd = 2.0, dmg = 6, reach = 62, sc = .97},  # brave from a distance, a coward up close
	a = {name = "ดาราแฟนบอล", hp = 60, spd = 1.6, dmg = 7, reach = 58, sc = 1.0},  # here to be photographed: camera flash, a slap, false tears
	n = {name = "พิธีกรข่าวกีฬา", hp = 62, spd = 1.8, dmg = 7, reach = 58, sc = 1.0},  # microphone on a cable and a shower of scripts
	x = {name = "อดีตนักเตะปากแจ๋ว", hp = 78, spd = 1.3, dmg = 10, reach = 58, sc = 1.0},  # old-school tackles, then his back gives out
	b = {name = "เซ็นเตอร์ฮาล์ฟยักษ์", hp = 125, spd = 1.2, dmg = 12, reach = 62, sc = 1.22},
	M = {name = "", hp = 210, spd = 2.3, dmg = 10, reach = 66, sc = 1.25, dash = 1, boss = 1, mini = 1},
	B = {name = "", hp = 360, spd = 1.8, dmg = 12, reach = 76, sc = 1.35, dash = 1, boss = 1}}

# grunts of stages 2 and 3 with a job of their own (recoloured by tools/make_foe_variants.py)
const LOOK_NM := {g2b = "แบ็กสายสไลด์", g2c = "ต้นเสียงอัฒจันทร์", g3b = "นายทวารหมัดเหล็ก", g3c = "โค้ชกระดานแผน",
	g5 = "ลุงคนงานเหมือง", g5b = "หนุ่มไม่กลัวหนาว", g6 = "บอดี้การ์ดคอหาย", g6b = "พ่อบ้านหน้านิ่ง", g7 = "คนงานอมยิ้ม", g7b = "เด็กส่งลูกอม",
	g8 = "แฟนบอลหูแมว", g8b = "ป้าทาสแมว", g9 = "แฟนบอลหงอนไก่", g9b = "คนเลี้ยงไก่", g10 = "ลูกเรือเศรษฐี", g10b = "กะลาสีถือไม้พาย", g11 = "ผู้ช่วยผู้ตัดสิน", g11b = "ช่างห้อง VAR"}

const CROWD := 5  # most foes on their feet at once: the rest of a wave comes in as places open up
const COACH_ORDER := ["บุกสิวะ!!", "เพรสซิ่งสูงๆ!!", "เปลี่ยนแผน! รุมมัน!!", "ผมคุมในเกมได้แชมป์มาแล้ว!!"]
const COACH_SMASH := ["แผนนี้ผมคิดเอง!!", "เชื่อผม!!", "ผมบอกแล้ว!!"]
const COACH_DESPAIR := ["ผมบอกแล้วให้เปลี่ยนตัว!!", "ไม่ใช่แผนผมนะ!!", "ปลดโค้ช!! เอ๊ะ ผมนี่หว่า", "โอ๊ย! หัวจะปวด!!"]
const TROLL_TYPE := ["พิมพ์แป๊บ...", "ฝากไว้ใต้โพสต์นะ~", "อ่านคอมเมนต์ยังพี่~", "แน่จริงทักแชตมา!!", "แคปไว้แล้วนะ~"]
const TROLL_SHOTS := ["555", "กาก", "แพ้อีก", "อ่อน", "+1"]
const TROLL_COWER := ["เดี๋ยวพี่! ผมแค่พิมพ์เล่น!!", "ตัวจริงใหญ่จัง...", "ลบโพสต์แล้วครับ!!"]
const TROLL_FLEE := ["บล็อก! บล็อกเลย!!", "ออกจากระบบ!!", "เน็ตหลุดๆๆ!!"]

const STAR_FLASH := ["ขอเซลฟี่หน่อย~", "กล้องหน้าพร้อม!!", "มุมนี้ผมหล่อ!!"]
const STAR_KISS := ["จุ๊บๆ แฟนคลับ~", "รับไปเลยหนึ่งดวง~"]
const STAR_SLAP := ["รู้ไหมฉันลูกใคร!!", "อย่ามาจับเสื้อ แพง!!"]
const STAR_CRY := ["หน้าผม! พรุ่งนี้มีถ่าย!!", "ฮือออ ผู้กำกับช่วยด้วย~", "ฮืออ ผมเจ็บจริงนะ~"]
const NEWS_WHIP := ["รายงานสดดดด!!", "ข่าวด่วน!!", "ขอสัมภาษณ์หน่อย!!"]
const NEWS_TOSS := ["อ่านสคริปต์เองเลย!!", "พักเบรกสักครู่!!", "โพยมาครับ โพย!!"]
const EX_SLIDE := ["เล่นที่บอลๆ!!", "สมัยผมไม่ฟาวล์!!", "โดนบอลก่อน!!"]
const EX_KICK := ["สมัยผมนะ!!", "เด็กสมัยนี้อ่อน!!", "ยุคผมไม่มี VAR!!"]
const EX_ACHE := ["โอ๊ย หลังง!!", "ขอยาหม่องที...", "เปลี่ยนตัวๆ!!"]

const STAGES := [
	{name = "โรงละครแห่งฝันร้าย", hint = "ถิ่นเจ้าแดง", city = "แมนเชสเตอร์", boss = "กัปตันขี้บ่น", ember = 1,
		waves = [[0, 430, "gsjk"], [0, 1190, "gdgs"], [0, 1950, "dtgs"], [0, 2700, "sjggs"], [1, 430, "gsdsk"], [1, 1190, "hgsgs"], [1, 1950, "gsgsd"], [1, 2700, "gjdgc"], [2, 430, "dhgsg"], [2, 1000, "Bgsa"]]},
	{name = "เมืองวงร็อกยุค 60", hint = "ถิ่นเจ้าหง", city = "ลิเวอร์พูล", boss = "ยักษ์สีแดง", mini = "ปีกขี้เก๊ก",
		waves = [[0, 430, "gsgk"], [0, 1190, "ggsg"], [0, 1950, "gssc"], [0, 2700, "ggbsc"], [1, 430, "gggk"], [1, 1190, "Mgs"], [1, 1950, "gsgxg"], [1, 2700, "gssn"], [2, 430, "gsssk"], [2, 1000, "Bggk"]]},
	{name = "ป้อมทหารปืนใหญ่", hint = "ถิ่นไอ้ปืน", city = "ลอนดอนเหนือ", boss = "โค้ชทีมนางเอก", mini = "น้องข้าวสวย",
		waves = [[0, 430, "sssa"], [0, 1190, "gska"], [0, 1950, "ggcgk"], [0, 2700, "gggb"], [1, 430, "ggnk"], [1, 1190, "ssak"], [1, 1950, "Mggs"], [1, 2700, "gsgsa"], [2, 430, "sgbsk"], [2, 1000, "Bssc"]]},
	{name = "ปราสาทน้ำแข็งสิงโต", hint = "ถิ่นสิงคาเฟ่", city = "ลอนดอนตะวันตก", boss = "เจ้าหนาว",
		waves = [[0, 430, "ssba"], [0, 1190, "gsga"], [0, 1950, "gscsn"], [0, 2700, "gssa"], [1, 430, "gsssn"], [1, 1190, "sscb"], [1, 1950, "gsgc"], [1, 2700, "sgbga"], [2, 430, "gsgsgs"], [2, 1000, "Bbgs"]]},
	{name = "เมืองถ่านหินสะพานยักษ์", hint = "ถิ่นสาลิกาน้อย", city = "นิวคาสเซิล", boss = "พี่เบิ้มตัวโต",
		waves = [[0, 430, "gssk"], [0, 1190, "gsck"], [0, 1950, "gtsg"], [0, 2700, "sgsgc"], [1, 430, "gssb"], [1, 1190, "gskgk"], [1, 1950, "gtsgs"], [1, 2700, "bgsgx"], [2, 430, "sgsgsk"], [2, 1000, "Bsgs"]]},
	{name = "คฤหาสน์วายร้าย", hint = "ถิ่นคาเฟ่แถวพระราม9", city = "เบอร์มิงแฮม", boss = "หัวหน้าคณะ",
		waves = [[0, 430, "gskk"], [0, 1190, "ssck"], [0, 1950, "gscgk"], [0, 2700, "gsbk"], [1, 430, "gsgsn"], [1, 1190, "gsksa"], [1, 1950, "bgsa"], [1, 2700, "gskggk"], [2, 430, "ssbk"], [2, 1000, "Bgsk"]]},
	{name = "โรงงานลูกอมริมท่าเรือ", hint = "ถิ่นเจ้าท๊อฟฟี่", city = "ลิเวอร์พูล", boss = "ไอ้โหดเปิดหีบ",
		waves = [[0, 430, "ggk"], [0, 1190, "sgsg"], [0, 1950, "ggsgc"], [0, 2700, "bsgg"], [1, 430, "sgskg"], [1, 1190, "ggsgs"], [1, 1950, "sbsgx"], [1, 2700, "gsgsgk"], [2, 430, "gscb"], [2, 1000, "Bgsg"]]},
	{name = "ตรอกแมวดำผีสิง", hint = "ถิ่นไอ้เหมียว", city = "ซันเดอร์แลนด์", boss = "มาเฟียสวิต",
		waves = [[0, 430, "ggkk"], [0, 1190, "gsss"], [0, 1950, "gsssc"], [0, 2700, "ggkb"], [1, 430, "gsgss"], [1, 1190, "gsggk"], [1, 1950, "gsbgn"], [1, 2700, "gskggn"], [2, 430, "sgbgs"], [2, 1000, "Bgsc"]]},
	{name = "สังเวียนไก่ทอง", hint = "ถิ่นเจ้าไก่", city = "ลอนดอนเหนือ", boss = "ไก่ไฟแลบ",
		waves = [[0, 430, "ggkc"], [0, 1190, "sssc"], [0, 1950, "gscsk"], [0, 2700, "gsbn"], [1, 430, "gsksk"], [1, 1190, "gsnsk"], [1, 1950, "gskxb"], [1, 2700, "gskgsk"], [2, 430, "gsbgk"], [2, 1000, "Bsck"]]},
	{name = "เรือทองลอยฟ้า", hint = "ถิ่นเรือหรูหรา", city = "แมนเชสเตอร์", boss = "หัวหน้าไวกิ้ง",
		waves = [[0, 430, "gsnk"], [0, 1190, "sskn"], [0, 1950, "gsagk"], [0, 2700, "sssb"], [1, 430, "gskgn"], [1, 1190, "gsssa"], [1, 1950, "ggbak"], [1, 2700, "gscgsk"], [2, 430, "gsggb"], [2, 1000, "Bssk"]]},
	{name = "ห้องลับ VAR", hint = "ด่านสุดท้าย", city = "ห้อง VAR", boss = "บอสเสื้อดำ",  # one long room; see Preed.gd
		waves = [[0, 430, "ssksn"], [0, 890, "gsggn"], [0, 1350, "gsgsx"], [0, 1810, "gskgx"], [0, 2270, "gbsagk"], [0, 2700, "Bska"]]}]

# Which teams make up each chapter, in playing order. A team keeps its number (its place in STAGES and TEAMS)
# whatever chapter it is in, so moving one is only a change here. Numbers without a STAGES entry
# (or with an empty one) are still to come; ready_at() tells.
const CHAPTERS := [[6, 1, 4, 7], [5, 2, 8, 3], [9, 0], [10]]

# Stage select. at: the ground on assets/map_england.jpg (tools/make_map.py prints these from the real coordinates;
# the London grounds are inside the magnifier). head: where the pin's head stands from there (neighbours lean apart).
# nm: which side of the head the name goes.
const TEAMS := [
	{t = "เจ้าแดง", col = "#d8232f", at = Vector2(285, 221), head = Vector2(-9, -34), nm = "top"},
	{t = "เจ้าหง", col = "#a3121f", at = Vector2(251, 222), head = Vector2(-13, -24), nm = "left"},
	{t = "ไอ้ปืน", col = "#ef4a3a", at = Vector2(541, 146), head = Vector2(-8, -25), nm = "left"},
	{t = "สิงคาเฟ่", col = "#2f62d8", at = Vector2(502, 204), head = Vector2(0, -25), nm = "left"},
	{t = "สาลิกาน้อย", col = "#3a3f46", at = Vector2(319, 94), head = Vector2(-12, -24), nm = "left", name = "รังสาลิกา"},
	{t = "คาเฟ่แถวพระราม9", col = "#7b1f3f", at = Vector2(306, 301), head = Vector2(0, -25), nm = "right", name = "คฤหาสน์วายร้าย"},
	{t = "เจ้าท๊อฟฟี่", col = "#1f4fb0", at = Vector2(249, 226), head = Vector2(-20, 14), nm = "left", name = "ท่าเรือลูกอมสีน้ำเงิน"},
	{t = "ไอ้เหมียว", col = "#e0453a", at = Vector2(331, 99), head = Vector2(20, -14), nm = "right", name = "ตรอกแมวดำผีสิง"},
	{t = "เจ้าไก่", col = "#1c2a55", at = Vector2(564, 112), head = Vector2(5, -20), nm = "top", name = "รังไก่เดือยทอง"},
	{t = "เรือหรูหรา", col = "#4fa3dc", at = Vector2(290, 219), head = Vector2(24, -20), nm = "right", name = "ฟ้าแมนเชสเตอร์ตะวันออก"},
	{t = "ห้องตัดต่อ", col = "#2b2f3a", at = Vector2(172, 160), head = Vector2(0, -26), nm = "top", name = "เกาะลับห้อง VAR"}]
const MAP_CARD := Rect2(640, 70, 290, 390)

const TAUNTS := {b2 = ["ผ่านไปไม่ได้หรอก!!", "มาเลย!!", "ง่ายไป!!"], m2 = ["ชู่ว~", "เงียบไปเลย!!", "ซ้ายเข้าใน!!"],
	b5 = ["ใครอยู่ข้างล่างอ่ะ~", "ตัวแค่นี้เองเหรอ!!", "มองไม่เห็นเลย~"], b6 = ["ชมก้นได้ ฟรี!!", "ซ้อมมาทั้งชีวิต!!", "หลบก้นพ้นเหรอ!!"], b7 = ["ฮ่าๆๆ หวานหมู!!", "มากินลูกอมมา!!", "ติดหนึบแน่!!"],
	b8 = ["ต่อยไปเหอะ เจ็บมือเอง!!", "หัวผมหินแท้!!", "ขยับให้ดูก็ได้..."], b9 = ["เร็วกว่านี้มีอีกมั้ย!!", "เอ้กอี๊เอ้กเอ้ก!!", "ตามทันก็มาดิ!!"], b10 = ["โอมมม...", "กินตับดิบมาแล้ว!!", "ฮ่าๆๆๆ อีก! อีก!!"],
	m3 = ["ใจเย็นๆ!!", "คุมเกมไว้!!", "ฟรีคิกมาแน่!!"], b11 = ["ภาพช้าว่าผมถูก!!", "คำตัดสินเป็นที่สุด!!", "ปี๊ดดด! พูดมาก!!"], b3 = ["เชื่อในกระบวนการ!!", "ไฟต์!!", "ใครทำทีมผมพัง!!"], b4 = ["หนาวจัง~", "ใจเย็นๆ", "ชิลๆ"]}

var OBJ := {
	cone = {name = "กรวยจราจร", hp = 1, carry = 1, dmg = 16, w = 20},
	chair = {name = "เก้าอี้พลาสติก", hp = 1, carry = 1, dmg = 20, w = 26},
	bin = {name = "ถังขยะ", hp = 2, carry = 1, dmg = 26, w = 28, drop = .1},
	cooler = {name = "ตู้น้ำดื่ม", hp = 3, carry = 0, w = 46, drop = .35},
	crate = {name = "ลังเครื่องดื่ม", hp = 2, carry = 0, w = 31, drop = .2},
	board = {name = "ป้ายโฆษณาตั้งพื้น", hp = 2, carry = 0, w = 42, drop = 0.0},
	tyre = {name = "ยางรถเก่า", hp = 2, carry = 1, dmg = 22, w = 24},
	keg = {name = "ถังเบียร์", hp = 3, carry = 1, dmg = 30, w = 19},
	ballbag = {name = "ถุงลูกบอล", hp = 1, carry = 1, dmg = 18, w = 28},
	barrier = {name = "แผงกั้นถนน", hp = 2, carry = 1, dmg = 24, w = 44},
	pipe = {name = "ท่อเหล็ก", hp = 1, carry = 1, weapon = 1, dmg = 20, w = 42},
	mon = {name = "จอ VAR", hp = 2, carry = 0, w = 44, drop = 1.0, drawn = 1},
	tv = {name = "ทีวี", hp = 1, carry = 0, w = 60, drop = 0.0, drawn = 1}}
const OBJC := {cone = ["#ff7a1a", "#ffffff"], chair = ["#d0182b", "#8e0f1c", "#777777"], bin = ["#2f6b3a", "#1f4a28", "#222222"],
	cooler = ["#2a5fa8", "#9fd8ff", "#ffffff", "#e23b3b"], crate = ["#8a5a2b", "#c8925a", "#6e8a6a"], board = ["#eeeeee", "#9aa0a8", "#cccccc"],
	tyre = ["#222222", "#3a3a3a", "#555555"], keg = ["#c8ccd0", "#8e9499", "#e8ecef"], ballbag = ["#ffffff", "#222222", "#c9b48a"],
	barrier = ["#d0202a", "#f2f2f2", "#e8c020"], pipe = ["#9aa0a6", "#6e747a", "#c8ccd0"],
	mon = ["#20242c", "#5fd0ff", "#d8f4ff", "#8a929c"], tv = ["#20242c", "#5fd0ff", "#ffffff", "#ff5468"]}

const TITLE_M := ["บอลแพ้! ขอระบาย", "โหมดเนื้อเรื่อง", "เริ่มเกมใหม่", "แต่งตัวเอก", "เลือกด่าน", "วิธีเล่น", "ตั้งค่า", "ออกจากเกม"]
# ---------------------------------------------------------------- vent mode ("บอลแพ้! ขอระบาย")
const LOSS_T := ["เจ้าแดง", "เจ้าหง", "ไอ้ปืน", "สิงคาเฟ่", "ทีมอื่น", "ทีมตัวเองนั่นแหละ!"]
const REST := [3, 7]  # the last plain fight of the first two rooms is left out: the events (Event.gd) take its time
const VENT_SHORT := [1, 3, 7]  # waves cut down to two men so a vent run stays short
const TEASE := ["แพ้อีกแล้วเหรอ~", "กลับไปดูไฮไลต์ไป๊", "ปีหน้าค่อยว่ากันนะ~", "โดนไปกี่ลูกนะ?", "ร้องไห้ยัง~", "ซื้อเสื้อมาทำไมเนี่ย~", "แบบนี้ทุกปีเลย~"]
const SORRY := ["โอ๊ย! ขอโทษคร้าบ", "ไม่แซวแล้ววว", "ล้อเล่นน่า!!", "พอแล้วๆๆ", "แม่จ๋าาา"]
const PLAYED_BALL := "กรรมการ! เล่นที่บอลๆ!!"
const RUN_FOULS := ["slide", "header", "dash", "butt", "hip", "sprint", "spur"]  # moves where a foe runs in and hits the player
const EXCUSE := ["หญ้ามันยาว!!", "VAR ดูยัง!!", "ลมมันแรง!!", "กรรมการลำเอียง!!", "ลูกบอลมันลื่น!!", "โปรแกรมมันถี่!!", "รองเท้ามันกัด!!"]
# the minions' recorded lines (tools/cut_voice_lines.py), by number in the voice script: what the bubble says
const VO := {
	"1.1": "แพ้อีกแล้วเหรอ~", "1.2": "เสื้อสวยนะ เสียดายทีมไม่สวย", "1.3": "ปีหน้าแชมป์แน่! พูดมากี่ปีแล้วน้า", "1.4": "เจอทีมตัวเองในตารางยังอ่ะ",
	"1.5": "ร้องไห้ยังๆ ขอดูหน่อย", "1.6": "ไม่เป็นไรน้า นัดหน้าก็แพ้อีก", "1.7": "เปิดไฮไลต์ให้ดูเอาป่ะ", "1.8": "ทีมพี่เตะบอล หรือเล่นซ่อนแอบ",
	"2.1": "อุ๊ย เจ็บเหรอ", "2.2": "ว้าย ไม่โดน!", "2.3": "แค่นี้เองเหรอ", "2.4": "ยิงก็ไม่เข้า ต่อยก็ไม่โดน", "2.5": "ไปซ้อมมาใหม่ไป๊", "2.6": "แบร่!",
	"3.1": "เดี๋ยวๆๆ ยังไม่พร้อม!", "3.2": "ล้อเล่นนน ล้อเล่น!", "3.3": "กรรมการ! ใบแดงดิ!", "3.4": "ไม่แซวแล้วครับ ยอมแล้วครับ", "3.5": "แม่จ๋า ช่วยพี่ด้วย", "3.6": "ฝากดูครึ่งหลังด้วยยย",
	"4.1": "มองหัวทำไม มองบอลสิ!", "4.2": "มาๆ เดี๋ยวพี่สอนบอลให้", "4.3": "สมัยลุงนะ ชนะทุกนัด!", "4.4": "โอ๊ย หลังลุง!", "4.5": "แถวตรง! ทีมแพ้ วิดพื้น!", "4.6": "จ่าสั่งลุย!!",
	"4.7": "น้องรักมาแล้วคร้าบ~", "4.8": "ไม่เข้าๆ ไม่เจ็บๆ", "4.9": "อ้าว โล่ผมมม!", "4.10": "ขอเสยผมแป๊บ~", "4.11": "โหม่งเดียวจบ!!", "4.12": "ผมเสียทรงหมดแล้ว!",
	"5.1": "หลงทางเหรอพี่ ทางออกโน่นครับ", "5.2": "ขออนุญาตเสียบ!", "5.3": "โดนบอลนะพี่ โดนบอล!", "5.4": "เอ้า! ใครแพ้ยกมือขึ้น!", "5.5": "แพ้แล้ว! แพ้แล้ว! แพ้แล้ว!", "5.6": "เสียงแหบหมดแล้ววว",
	"6.1": "หนาวใช่ไหม หนาวเพราะแพ้เหรอ", "6.2": "รับลูกนี้ให้ได้นะจ๊ะ", "6.3": "มือกาวครับ มือกาว", "6.4": "ตามแผนเป๊ะ!", "6.5": "อันนี้ไม่มีในแผนนน",
	"7.1": "มา เดี๋ยวกอดปลอบ", "7.2": "ไม่ปล่อยหรอก แบร่~", "7.3": "ลื่นนะจ๊ะ ระวังลื่น", "7.4": "จากสถิติ พี่แพ้ชัวร์", "7.5": "ลุยมัน! ผมดูอยู่ตรงนี้", "7.6": "แว่นแตก! แพงนะเนี่ย!", "7.7": "สามประสาน!!",
	"9.1": "แพ้จนหมาข้างบ้านเปลี่ยนทีมเชียร์แล้วพี่", "9.2": "ประตูทีมพี่ติดเซ็นเซอร์ไว้เหรอ เห็นเปิดเองตลอด", "9.3": "กองหลังพี่ทำงานจากที่บ้านเหรอ",
	"9.4": "ถ้วยล่าสุดของทีมพี่ ถ้วยบะหมี่ป่ะ", "9.5": "กองหน้าพี่ยิงแม่นนะ อัดคนดูทุกลูกเลย", "9.6": "เชียร์ทีมนี้ เบิกประกันได้มั้ยพี่",
	"9.7": "แม่บอกให้เลิกเชียร์ยังอ่ะ", "9.8": "ดูบอลหรือดูหนังผี ปิดตาทั้งเรื่องเลย", "9.9": "อันดับทีมพี่ ต้องเลื่อนจอลงไปดูนะ",
	"9.10": "โค้ชพี่วางแผน หรือเสี่ยงเซียมซี", "9.11": "เสื้อนี้ใส่นอนเหรอ เห็นดูบอลแล้วหลับ", "9.12": "VAR ยังช่วยทีมพี่ไม่ไหวเลย",
	"9.13": "อุ๊ย มือลั่น", "9.14": "นวดแผนไทย คิดครึ่งราคา", "9.15": "ตบยุงเหรอพี่", "9.16": "พัดลมเหรอ เย็นดีจัง",
	"11.1": "หนึ่ง!", "11.2": "สอง!", "11.3": "สาม!", "11.4": "เปรี้ยง!", "11.5": "ตู้ม!", "11.6": "ตู้มม!", "11.7": "นี่!",  # the hero, stomping
	"11.8": "บอลแพ้ แต่ตีนไม่แพ้นะ!", "11.9": "อุ๊ย ตีนลั่น!", "11.10": "ผมนวดให้ฟรี ไม่ต้องทิป!"}
const STOMP_N := ["11.1", "11.2", "11.3"]  # counted out, one for each stomp
const STOMP_CRY := ["11.4", "11.5", "11.6", "11.7"]
const STOMP_LINE := ["11.8", "11.9", "11.10"]  # one of these over the whole stomping
const VO_TEASE := ["1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8",
	"9.1", "9.2", "9.3", "9.4", "9.5", "9.6", "9.7", "9.8", "9.9", "9.10", "9.11", "9.12"]
const VO_HIT := ["2.1", "2.3", "2.5", "2.6", "9.13", "9.14"]  # just hit the player
const VO_MISS := ["2.2", "2.4", "9.15", "9.16"]  # the player punched thin air
const VO_KO := ["3.1", "3.2", "3.3", "3.4", "3.5", "3.6"]
# lines only one look says, by sprite set
const VO_OWN := {g1 = ["4.1", "4.2"], g1b = ["4.3"], gj = ["4.5"], g2 = ["5.1"], g3 = ["6.1"], g3b = ["6.3"], g4d = ["7.4"]}
const VO_OWN_KO := {g1b = "4.4", g2c = "5.6", g4d = "7.6"}
# the statistics guru: what the spirit claims, and the figure that comes flying
const STATS := [["ครองบอล 78% แต่แพ้... แค่ดวงไม่ดี!", "78%"], ["xG เรา 3.2 นะครับ! ยิงจริง 0 ไม่เกี่ยว!", "xG 3.2"], ["วิ่งรวม 112 กม.! ...วิ่งไล่บอลล้วนๆ", "112 กม."],
	["โอกาสพี่ชนะผม 0.4% ครับ", "0.4%"], ["จ่ายบอลแม่น 91%! คืนหลังทั้งนั้น", "91%"], ["ค่าเฉลี่ย 5 ปีหลัง พี่เศร้าทุกปี", "5 ปีซ้อน"]]
const STAND_OUT := 40  # frames he spends calling the spirit
const STAND_BEAT := 110  # frames from one claim to the next
const STAND_N := 4  # claims per visit
const STAND_S := .72  # drawn size: smaller than its owner
const STAND_CHEER := ["เฮ!! สะใจ!!", "เฮ!! ตรงตามโมเดล!", "เฮ!! เห็นมั้ย สถิติไม่โกหก!", "เฮ!! โดนเต็ม xG!"]
const STAND_PANIC := ["เฮ้ย!! นอกโมเดล!", "เฮ้ย!! ไม่มีในข้อมูล!", "เฮ้ย!! ค่าผิดปกติ!", "เฮ้ย!! กราฟตก!"]
const TV_UP := 84.0  # how high the television floats; it rises over anyone it would cover
const TV_NM := "ลุงรีโมต"
const TV_LINES := [["ปีนี้แชมป์แน่นอนครับพี่น้อง!!", "แชมป์ 100%"], ["แพ้ห้านัดเอง ยังลุ้นแชมป์ได้สบาย!", "ยังทัน!"], ["ที่แปดของตาราง คือการพักเหนื่อยครับ!", "ที่ 8"],
	["นัดนี้เราแพ้... แต่ชนะใจกรรมการ!", "ใจล้วนๆ"], ["ฤดูกาลหน้าของเราชัวร์! พูดมาสิบปีแล้ว!", "ปีหน้า!"], ["ครองบอลแดนตัวเอง 80% ใครจะสู้เรา!", "80%"],
	["ซื้ออีกสามร้อยล้าน เดี๋ยวก็ลงตัวครับ!", "300 ล้าน"], ["ยิงไม่เข้า เพราะประตูมันแคบไป!", "ประตูแคบ"]]
const TV_CHEER := ["เฮ!! แบบนี้แชมป์ชัวร์!!", "เฮ!! สวยงามครับท่านผู้ชม!", "เฮ!! ขอดูภาพช้าอีกที!!", "เฮ!! ฟอร์มแชมป์มาแล้ว!"]
const TV_PANIC := ["เฮ้ย!! ตัดเข้าโฆษณาก่อน!!", "เฮ้ย!! กรรมการ!! ฟาวล์!!", "เฮ้ย!! อย่าตีคนดูผม!", "เฮ้ย!! ใครกดรีโมต!!"]
const STAND_UP := 54.0  # how high the picture hangs over its projector

const INJ_T := 300  # injury time: five seconds of free hits on the beaten boss
var vent := false
var lossI := 0  # picked opponent (LOSS_T)
var lossN := 3  # goals lost by
var lossStep := 0
var goalF := 0
var goalT := 0  # frames left of the goal banner
var goalMsg := ""
var waves := []  # this run's waves
var ventI := 0
var savedT := 0  # frames left of the "picture saved" note
var injT := 0
var injN := 0
var hotT := 0  # transformed: frames left, worked out from the SP that remain
var sp := 0.0  # 0-100, filled by landing hits, drained by the transformed look
var spWarn := false
var cutForm := false  # the cut-in on screen is the transformation, not the super move
var formSeen := false
var formDone := {}  # shirts whose whole scene has played since the game was opened
var morphT := 0.0  # clock of the full transformation scene
var morph: Node2D  # draws it (Morph.gd)
var oni: Node2D  # ... and the horned armour's (OniMorph.gd)
const Story := preload("res://Story.gd")
var tale := Story.new()  # the talking scenes
const Odd := preload("res://Odd.gd")
const Preed := preload("res://Preed.gd")
const Reds := preload("res://Reds.gd")
const Cat := preload("res://Cat.gd")
const Bird := preload("res://Bird.gd")
const Iron := preload("res://Iron.gd")
var iron := Iron.new()  # the white-sleeved shirt's moves
var bird := Bird.new()  # the all-red shirt's moves
var cat := Cat.new()  # the red-and-white shirt's moves
var preed := Preed.new()  # the last boss
var reds := Reds.new()  # Liverpool's four extra men
const Event := preload("res://Event.gd")
const Trip := preload("res://Trip.gd")
var trip := Trip.new()  # the walk over the map from one ground to the next
var mapZ := 1.0  # how far the map is zoomed in, and where its corner then lies
var mapC := Vector2.ZERO
var ev := Event.new()  # the turn of events in the middle of a ground
var calmBG := 0.0  # 0..1, how far the street is dimmed behind a fight
var evW := {}  # which of this run's waves is one
var odd := Odd.new()  # the strange things to pick up
var story := false  # this run is the story, not a single ground picked off the map
var custNew := false  # the name and shirt screen is the first step of a new story
var birdm: Node2D  # ... the fire bird's (BirdMorph.gd)
var ironm: Node2D  # ... the steel suit's (IronMorph.gd)
var catm: Node2D  # ... the ninja cat's (CatMorph.gd)
var goldm: Node2D  # ... and the golden hair's (GoldMorph.gd)
var biom: Node2D  # ... and the living armour's (BioMorph.gd)
var cutTex: ImageTexture  # the picture on screen when the blade went through it
var poseT := 0  # frames he holds the pose after it
var stillN := 0  # frames he has been standing about while transformed
var hotCd := 0  # frames before the button works again
var slowT := 0
var dimT := 0  # the street goes dark behind a super or a boss's big move
var flashT := 0  # one short flash of flashC over the picture
var flashC := Color.WHITE
var bcut := 0  # boss cut-in: the world waits while his big move is announced
var bcutE = null
var gooT := 0  # feet stuck in toffee: frames left
var prop_hit := false  # the hit being dealt comes from a thrown prop
var sayCd := 0
var mapT := 0  # stage select: frames since this pin was picked
var map_spr: Sprite2D
var mapClouds := []
var voP: AudioStreamPlayer  # the one recorded line being spoken; never two at once
var voE = null  # who is speaking
var voEnd := 0  # the frame his line ends on
var voPr := 0  # how much it matters (0 tease, 1 cry, 2 a move being announced)
var stompWay := ""  # how he shouts through this one: "n" counting, "cry", "line"
var voLast := []  # the last few lines, so they don't come round again too soon
var nSw := 0  # punches and kicks thrown this stage, and how many landed: the statistics guru keeps count
var nLand := 0
var nHit := 0  # tallies for the end-of-stage receipt
var nStomp := 0
var nBroke := 0
var nThrow := 0

# ---------------------------------------------------------------- state
var mode := "title"
var paused := false
var koG := -99  # when a foe last cried out on a knockout
var owG := -99  # ... and on a plain hit
var G := 0
var P: Ent = null
var foes: Array = []
var balls: Array = []
var items: Array = []
var fx: Array = []
var haz: Array = []
var props: Array = []
var spawnQ: Array = []
var vanW := -1  # the wave whose first men have been sent ahead, and how many
var vanN := 0
var emptyN := 0  # autotest: frames without a foe on the screen (now, in all, the longest stretch)
var emptyAll := 0
var emptyMax := 0
var look_i := 0  # stages 2 to 4: hands out the fan looks in turn (in stage 4 so the trio shows up together)
var trio_cd := 0
var trio_g := 0  # frames spent getting into position
var trio_ready := false
var trio_watch := true  # autotest only
var cam := 0.0
var lock = null
var wi := 0
var meter := 0.0
var score := 0
var shake := 0.0
var trail := []  # hero afterimages while dashing: {x, y, z, k, f}
var hitstop := 0
var banner := 0
var go := 0
var mt := 0
var si := 0
var ss := 0
var lastFoe = null
var lastT := 0
var intro = null
var comboN := 0
var st_combo := 0  # best combo this stage (grade)
var st_taken := 0.0  # damage taken this stage (grade)
var grade := ""  # S / A / B / C after a stage clear
var grade_bonus := 0
var cutin := 0  # frames left of the super move cut-in (the game waits while it shows)
var tapG := {"l": -99, "r": -99}  # frame of the last left/right tap (double tap = dash)
var grabT := 0  # frames the player has been pushing into a foe (grab after a few)
var comboG := -999
var chant := 0
var menuI := 0
var muted := false
var voices := {}  # the streams that are someone's voice (their own volume slider)
var setOpen := false  # the sound and gamepad settings, over the title or the pause menu
var setI := 0
# down the left column, then down the right one
const SET_K := ["v_music", "v_fight", "v_voice", "mute", "rumble", "hard", "calm", "full", "keys", "back"]
const SET_L := ["เพลง", "เสียงต่อสู้", "เสียงร้อง", "เสียงทั้งหมด", "จอยหรือมือถือสั่น", "ความยาก", "ลดภาพสั่น แสงวาบ", "เต็มจอ", "ตั้งปุ่มเอง", "กลับ"]
const SET_V := ["v_music", "v_fight", "v_voice"]
const HARD_N := ["ง่าย", "ปกติ", "โหด"]
const ACTS := ["a", "k", "j", "g", "s", "f"]  # the moves whose button can be changed
const ACT_N := {a = "ต่อย", k = "เตะ", j = "กระโดด", g = "ปัด", s = "ไม้ตาย", f = "แปลงร่าง"}
var keyOpen := false  # the "own buttons" panel, over the settings
var keyI := 0
var keyWait := false  # the next button pressed is the new one
const TOUCH_N := {a = "ต่อย", k = "เตะ", g = "ปัด", s = "ไม้ตาย", j = "โดด", f = "แปลงร่าง"}  # the buttons on the glass (Touch.gd)
var touch := false  # playing on a touch screen
var padDev := -1  # the gamepad in use; -1 while playing on the keyboard
var rumT := 0  # when the current rumble ends (msec) and how strong it is
var rumP := 0.0
const REVIVES := 2  # per stage; no limit in vent mode
var revives := 0  # used in this stage
var toldBoss := -1  # the ground whose boss has had his say
var score0 := 0  # score when the stage began, put back when it is restarted
var pauseI := 0
const PAUSE_L := ["เล่นต่อ", "วิธีเล่น", "ตั้งค่า", "เริ่มด่านนี้ใหม่", "กลับเมนูหลัก"]
var pauseArm := -1  # row waiting for a second press (restart and quit throw the run away)
var helpOpen := false  # the controls list over the pause menu
var altKeys := false  # playing with Z X C V B instead of J K Space I L
var stick := {}  # directions held down by the analog stick
var quietT := 0  # result screens: frames since the last button press
var sinceP := 0  # result screens: frames since any press, never latched
var resArm := false  # "main menu" pressed once
var supT := 0  # frames a press of the super button is remembered
var refG := -99  # when an action was last refused
var focusMs := -1000  # when the window got the focus back
var goW := 0  # frames without getting any further along the street
var goX := 0.0
var supSeen := false  # cut-ins already shown in full this stage
var bcutSeen := false
var swell := 0.0
var SAVE := {cleared = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], best = 0, name = "ออยนิว", kit = 4,  # default kit: สาลิกาดง
	v_music = 8, v_fight = 8, v_voice = 8, mute = false, rumble = true, tips = {},
	full = false, calm = false, last = 6,  # last: the ground last played, by team
	story = -1, sscore = 0,  # sscore: the score the story goes on with
	hard = 1, km = {}, jm = {}}  # 0 easy, 1 normal, 2 hard; the player's own keys and gamepad buttons  # how many grounds the story has behind it; -1 = never begun

var keys := {}
var pressed := {}
var acc := 0.0

# assets
var META := {}
var TUM := {}
var KITTEX := {}
var KITAB := {}
var B1 := {}
var FS := {}
var OIMG := {}
var ZT := []  # ZT[stage][room] = room background (one painting, no joins)
# Each stage is a row of rooms, one per wave. A room scrolls across its own picture;
# moving to the next room is a cut to black and back.
const ROOM_IMG := [["stage1_bg", "stage1_tunnel", "stage1_goal"], ["stage2_bg1", "stage2_bg2", "stage2_bg3"],
	["stage3_bg1", "stage3_bg2", "stage3_bg3"], ["stage4_bg1", "stage4_bg2", "stage4_bg3"],
	["stage5_bg1", "stage5_bg2", "stage5_bg3"], ["stage6_bg1", "stage6_bg2", "stage6_bg3"],
	["stage7_bg1", "stage7_bg2", "stage7_bg3"], ["stage8_bg1", "stage8_bg2", "stage8_bg3"],
	["stage9_bg1", "stage9_bg2", "stage9_bg3"], ["stage10_bg1", "stage10_bg2", "stage10_bg3"], ["stage11_bg1"]]  # painted ones may still be locked (see STAGES)
const RW := 1672.0  # room width in world px (= picture width)
const ROOM_N := [2, 2, 1]  # each room is this many pictures wide (every other one mirrored, so they join up)
const CUT_T := 44  # frames of the black cut between rooms
var rm := 0  # current room
var cut := 0  # >0 while cutting to the next room
var camv := 0.0  # camera speed, px/frame
var cam_hold := 0  # frames the camera stays put after a wave is cleared
var cam_acc_max := 0.0  # autotest: biggest one-frame change of camera speed (jerk check)
var FB: Font
var FX: Font
var FM: Font
var SFX := {}
var beeps := {}
const PREBEEPS := [[1250, .12, "square", .05], [140, .2, "square", .06], [150, .8, "triangle", .06], [180, .5, "sawtooth", .05], [200, .06, "square", .04], [200, .2, "sawtooth", .03], [220, .15, "sawtooth", .04], [300, .08, "triangle", .04], [300, .2, "triangle", .04], [300, .3, "sawtooth", .03], [320, .12, "square", .05], [392, .5, "triangle", .04], [440, .03, "triangle", .03], [440, .1, "triangle", .03], [500, .3, "square", .04], [520, .04, "triangle", .03], [60, .5, "sawtooth", .08], [620, .18, "triangle", .05], [660, .06, "triangle", .04], [660, .3, "triangle", .05], [70, .45, "sawtooth", .08], [70, .6, "sawtooth", .07], [700, .04, "triangle", .03], [880, .15, "triangle", .05], [900, .4, "sine", .04], [990, .4, "triangle", .05]]
var players: Array = []
var pidx := 0
var crowdP: AudioStreamPlayer
var musicP: AudioStreamPlayer
var MUSIC := {}
var music_want := ""  # track that should be playing ("" = silence)
var musicV := 0.0
var crowdV := 0.0
var sb := StyleBoxFlat.new()
var sbs := StyleBoxFlat.new()
var le: LineEdit

# drawing state
var T := Transform2D.IDENTITY
var ga := 1.0

# autotest
var autotest := false
var shots := false
var shot_dir := ""
var test_log := []
var stage_frames := 0
var last_shot := 0

func _snap(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir + "/" + nm + ".png")

# ---------------------------------------------------------------- utils
func clampf2(v: float, a: float, b: float) -> float:
	return a if v < a else (b if v > b else v)

func rnd(a: float, b: float) -> float:
	return a + randf() * (b - a)

func pick(a: Array):
	return a[randi() % a.size()]

func hashf(i: float) -> float:
	var s := sin(i * 12.9898) * 43758.5453
	return s - floor(s)

func fl(v: float) -> int:
	return int(floor(v))

func sg1(v: float) -> float:
	return -1.0 if v < 0 else 1.0

func fmt(n) -> String:
	var s := str(int(n))
	var neg := s.begins_with("-")
	if neg:
		s = s.substr(1)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out

var shot_tags := {}
var move_count := {}  # autotest: how often each new move was used per stage
func setst(e: Ent, s: String) -> void:
	if autotest and e == P and s in ["dash", "dashatk", "grab", "gthrow", "sp", "patk", "throw", "stomp"]:
		move_count[s] = int(move_count.get(s, 0)) + 1
	if autotest and e != P and s in ["butt", "hug", "slide", "order", "enrage", "ult", "slam", "shield", "header", "preen", "scorpion", "shoot", "smash", "toss", "quake", "leap", "fling", "swing", "stats", "hip", "tray", "bow", "sprint", "spur", "shout", "flash", "cry"]:
		move_count["f_" + s] = int(move_count.get("f_" + s, 0)) + 1
	if autotest and e == P and s == "idle" and P.state == "caught":
		move_count["escaped"] = int(move_count.get("escaped", 0)) + 1
	if s == "win":
		e.wv = randi() % 3
	e.state = s
	e.t = 0
	e.hs = {}

# ---------------------------------------------------------------- setup
func _ready() -> void:
	randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ua := OS.get_cmdline_user_args()
	autotest = ua.has("--autotest")
	shots = ua.has("--shots")
	touch = OS.has_feature("mobile") or ua.has("--touch")
	get_tree().quit_on_go_back = false
	var tp: CanvasLayer = load("res://Touch.gd").new()
	tp.g = self
	add_child(tp)
	if shots:
		shot_dir = ProjectSettings.globalize_path("user://shots")
		DirAccess.make_dir_recursive_absolute(shot_dir)
	META = JSON.parse_string(FileAccess.get_file_as_string("res://assets/meta.json"))
	for k in META.tum.base:
		TUM[k] = load("res://assets/tum/%s.png" % k)
	for k in META.boss1.base:
		B1[k] = load("res://assets/boss1/%s.png" % k)
	for key in META.foes:
		FS[key] = {}
		for fr in META.foes[key].base:
			FS[key][fr] = load("res://assets/foes/%s/%s.png" % [key, fr])
	OBJ.merge(Odd.things())
	odd.setup(self)
	for k in OBJ:
		if OBJ[k].get("drawn", 0): continue
		OIMG[k] = load("res://assets/props/%s.png" % OBJ[k].get("pic", k))
	for k in ITEM_KINDS:
		ITEMT[k] = load("res://assets/items/%s.png" % k)
	for i in ROOM_IMG.size():
		var rooms := []
		for f in ROOM_IMG[i]:
			rooms.append(load("res://assets/stages/%s.jpg" % f))
		ZT.append(rooms)
	_prebeep()
	# Title key art (สาลิกาดง kit): its own node so it can use smooth filtering
	title_spr = Sprite2D.new()
	title_spr.texture = load("res://assets/title_art.png")
	title_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	title_spr.centered = false
	title_spr.scale = Vector2(.75, .75)
	title_spr.position = Vector2(W - 432, 0)
	title_spr.visible = false
	add_child(title_spr)
	# title art life: a glow copy that flickers, and a layer of lightning, sparks and embers on top
	title_glow = Sprite2D.new()
	title_glow.texture = load("res://assets/title_glow.png")
	title_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	title_glow.centered = false
	var addm := CanvasItemMaterial.new()
	addm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	title_glow.material = addm
	title_glow.visible = false
	add_child(title_glow)
	title_fx = Node2D.new()
	var addm2 := CanvasItemMaterial.new()
	addm2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	title_fx.material = addm2
	title_fx.draw.connect(_draw_title_fx)
	add_child(title_fx)
	cut_spr = Sprite2D.new()
	cut_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cut_spr.centered = false
	cut_spr.region_enabled = true
	cut_spr.visible = false
	add_child(cut_spr)
	boss_spr = cut_spr.duplicate()
	add_child(boss_spr)
	morph = Morph.new()
	add_child(morph)
	morph.setup(self)
	oni = OniMorph.new()
	add_child(oni)
	oni.setup(self)
	tale.g = self
	preed.g = self
	reds.g = self
	ev.g = self
	trip.g = self
	cat.g = self
	bird.g = self
	iron.g = self
	goldm = GoldMorph.new()
	add_child(goldm)
	goldm.setup(self)
	biom = BioMorph.new()
	add_child(biom)
	biom.setup(self)
	catm = CatMorph.new()
	add_child(catm)
	catm.setup(self)
	birdm = BirdMorph.new()
	add_child(birdm)
	birdm.setup(self)
	ironm = IronMorph.new()
	add_child(ironm)
	ironm.setup(self)
	# the map has twice the game's resolution: its own node, drawn behind everything, for smooth filtering
	map_spr = Sprite2D.new()
	map_spr.texture = load("res://assets/map_england.jpg")
	map_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	map_spr.centered = false
	map_spr.scale = Vector2(.5, .5)
	map_spr.show_behind_parent = true
	map_spr.visible = false
	add_child(map_spr)
	mapClouds = [load("res://assets/map_cloud1.png"), load("res://assets/map_cloud2.png")]
	FB = load("res://assets/fonts/Kanit-Bold.ttf")
	FX = load("res://assets/fonts/Kanit-ExtraBold.ttf")
	FM = load("res://assets/fonts/Kanit-Medium.ttf")
	for n in ["punch1", "punch2", "punch3", "punch_l1", "punch_l2", "block", "heavy1", "heavy2", "whoosh1", "whoosh2",
			"grunt_a", "grunt_b", "grunt_c", "grunt_boss", "ko_1", "ko_2", "ko_3", "ko_boss", "ow_1", "ow_2", "ow_3", "ow_4", "ow_boss", "hurt_p", "hurt_p2", "whistle", "crowd",
			"punch_h1", "punch_h2", "punch_h3", "kd_boom1", "kd_boom2", "fall1", "fall2", "roar",
			"clang1", "clang2", "clack1", "clack2", "knock1", "knock2", "crash1", "crash2", "throw1", "pick1"]:
		SFX[n] = load("res://assets/sfx/%s.wav" % n)
		if n.begins_with("ko_") or n.begins_with("ow_") or n.begins_with("grunt") or n.begins_with("hurt_p"):
			voices[SFX[n]] = true
	for id in VO:
		var vf := "res://assets/sfx/vo/v%s.wav" % id.replace(".", "_")
		SFX["v" + id] = load(vf) if ResourceLoader.exists(vf) else null
	voP = AudioStreamPlayer.new()
	add_child(voP)
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	crowdP = AudioStreamPlayer.new()
	crowdP.stream = SFX.crowd
	crowdP.volume_db = -80
	add_child(crowdP)
	crowdP.finished.connect(func(): crowdP.play())
	crowdP.play()
	# music: one looping track per stage, a boss track once the boss walks in
	musicP = AudioStreamPlayer.new()
	musicP.volume_db = -80
	add_child(musicP)
	for m in ["stage1", "stage2", "stage3", "stage4", "stage5", "stage6", "stage7", "stage8", "stage9", "stage10", "stage11", "boss"]:
		var ms: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % m)
		ms.loop = true
		MUSIC[m] = ms
	sbs.draw_center = false
	sbs.anti_aliasing = true
	sb.anti_aliasing = true
	load_game()
	if SAVE.full and not autotest: applyFull()
	Input.joy_connection_changed.connect(padChanged)
	_make_name_box()
	if autotest:
		SAVE.kit = 4
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--kit="):
				SAVE.kit = int(a.substr(6))
		test_log.append("autotest start")

func _make_name_box() -> void:
	le = LineEdit.new()
	le.position = Vector2(72, 304)
	le.size = Vector2(330, 44)
	le.max_length = 12
	le.placeholder_text = "พิมพ์ชื่อตัวเอก"
	le.add_theme_font_override("font", FB)
	le.add_theme_font_size_override("font_size", 22)
	le.visible = false
	le.text_changed.connect(func(tx: String):
		SAVE.name = tx.strip_edges().left(12)
		save_game())
	le.text_submitted.connect(func(_tx): le.release_focus())
	add_child(le)

func load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		SAVE.cleared = cf.get_value("save", "cleared", [0, 0, 0, 0])
		SAVE.best = cf.get_value("save", "best", 0)
		SAVE.name = cf.get_value("save", "name", "ออยนิว")
		SAVE.kit = cf.get_value("save", "kit", 4)
		if not KIT_ON.has(int(SAVE.kit)): SAVE.kit = 4
		for k in ["v_music", "v_fight", "v_voice"]:
			SAVE[k] = clampi(int(cf.get_value("save", k, 8)), 0, 10)
		SAVE.rumble = bool(cf.get_value("save", "rumble", true))
		SAVE.full = bool(cf.get_value("save", "full", false))
		SAVE.calm = bool(cf.get_value("save", "calm", false))
		SAVE.last = int(cf.get_value("save", "last", 6))
		if not ready_at(SAVE.last): SAVE.last = 6
		SAVE.story = clampi(int(cf.get_value("save", "story", -1)), -1, run_order().size())
		SAVE.sscore = int(cf.get_value("save", "sscore", 0))
		SAVE.hard = clampi(int(cf.get_value("save", "hard", 1)), 0, 2)
		SAVE.km = cf.get_value("save", "km", {})
		SAVE.jm = cf.get_value("save", "jm", {})
		SAVE.tips = cf.get_value("save", "tips", {})
		SAVE.mute = bool(cf.get_value("save", "mute", false))
		muted = SAVE.mute
	while SAVE.cleared.size() < TEAMS.size():
		SAVE.cleared.append(0)
	if SAVE.name == "ตั้ม":
		SAVE.name = "ออยนิว"

func save_game() -> void:
	if autotest:
		return
	var cf := ConfigFile.new()
	for k in SAVE:
		cf.set_value("save", k, SAVE[k])
	cf.save(SAVE_PATH)

# carry / steel pipe frames (drawn kits only); the old yellow kit borrows the nearest old frame
const XFR := ["lift", "cwalk1", "cwalk2", "othrow", "p_ready", "p_wind", "p_swing", "p_smash",
	"cwalk_0", "cwalk_1", "cwalk_2", "cwalk_3", "cwalk_4", "pwalk_0", "pwalk_1", "pwalk_2", "pwalk_3", "pwalk_4"]
const XFB := {lift = "block", cwalk1 = "gwk_1", cwalk2 = "gwk_pass", othrow = "throw",
	cwalk_0 = "gwk_1", cwalk_1 = "gwk_pass", cwalk_2 = "gwk_2", cwalk_3 = "gwk_2", cwalk_4 = "gwk_pass",
	pwalk_0 = "gwk_1", pwalk_1 = "gwk_pass", pwalk_2 = "gwk_2", pwalk_3 = "gwk_2", pwalk_4 = "gwk_pass",
	p_ready = "c_guard", p_wind = "c_guard", p_swing = "c_cross", p_smash = "c_upper"}
func has_xfr() -> bool:
	var ki: int = int(SAVE.kit)
	return ResourceLoader.exists("res://assets/kits/%d/lift.png" % maxi(ki, 0))

# grab / throw / bear-hug / run frames: kits that have them drawn use them, others fall back to older frames
const GFR := {g_hold = "c_guard", g_knee = "knee", g_throw = "throw", caught = "hurt", run_0 = "gwk_1", run_1 = "gwk_2",
	sup_0 = "super", sup_1 = "super", sup_2 = "release",
	walk6_0 = "gwk_1", walk6_1 = "gwk_pass", walk6_2 = "gwk_pass", walk6_3 = "gwk_2", walk6_4 = "gwk_2", walk6_5 = "gwk_2",
	hurt_hi = "hurt", hurt_back = "hurt", land = "c_guard", win_0 = "win", win_1 = "win", win_2 = "win", stomp = "knee"}
# super poses drawn in mid-air: lifted off the ground while shown
const SUP_AIR := {"1:sup_1": 34, "4:sup_1": 8, "4:sup_2": 34}
var gfr_ok := {}
var GTEX := {}
var GAB := {}

func gfr(k: String) -> String:
	var ki: int = maxi(0, int(SAVE.kit))
	var key := "%d:%s" % [ki, k]
	if not gfr_ok.has(key):
		gfr_ok[key] = ResourceLoader.exists("res://assets/kits/%d/%s.png" % [ki, k])
	return k if gfr_ok[key] else GFR[k]

# ---- the transformed look: assets/kits/<kit>/form holds whatever frames have been drawn for it
# a sheet does not have to cover every pose: the missing ones borrow the nearest drawn frame
const FORM_FB := {br2 = "c_guard", gwk_1 = "walk6_0", gwk_pass = "walk6_2", gwk_2 = "walk6_3", run_0 = "walk6_0", run_1 = "run_0",
	knee = "g_knee", g_knee = "knee", g_hold = "release", g_throw = "release", throw = "release", othrow = "release", caught = "hurt",
	hurt_hi = "hurt", hurt_back = "hurt", fall = "hurt", getup = "super", land = "c_guard", stomp = "knee",
	sup_0 = "super", sup_1 = "c_upper", sup_2 = "release", win = "super", win_0 = "win", win_1 = "win", win_2 = "win",
	lift = "c_upper", cwalk_0 = "c_upper", cwalk_1 = "c_upper", cwalk_2 = "c_upper", cwalk_3 = "c_upper", cwalk_4 = "c_upper"}
var FORMAB := {}  # kit -> {frame: [anchor, base]}
var FORMTEX := {}

func formOf() -> Dictionary:
	return FORMS.get(int(SAVE.kit), FORMS[3])

func hasPower(pw: String) -> bool:
	return hotT > 0 and formOf().pw == pw

# the drawn frame of the transformed look for pose k, or "" while there is none
func formFrame(k: String) -> String:
	if hotT <= 0 or mode != "play": return ""
	var ki: int = int(SAVE.kit)
	if not FORMAB.has(ki):
		var f := "res://assets/kits/%d/form/meta.json" % ki
		FORMAB[ki] = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else {}
	for i in 4:
		if FORMAB[ki].has(k): return k
		if not FORM_FB.has(k): return ""
		k = FORM_FB[k]
	return ""

func formHas(k: String) -> bool:
	return formFrame(k) == k

# landing blows fills the bar; much less while it is being used up, so the form always ends
func addSp(v: float) -> void:
	var was := sp
	sp = minf(100, sp + v * (.15 if hotT > 0 else 1.0))
	if hotT <= 0 and ((was < SP_MIN and sp >= SP_MIN) or (was < 100 and sp >= 100)):
		fx.append({k = "txt", s = "SP %s กด %s แปลงร่าง!" % ["เต็ม!" if sp >= 100 else "พร้อม!", kb_name("f")], x = P.x, y = P.y, z = 175.0, t = 0})
		snd(660, .15, "triangle", .06)

# the transform button: on, and off again to save what is left of the bar
func formButton(p: Ent) -> void:
	if hotCd > 0 or p.state in ["sp", "caught", "down", "charge", "cpunch", "grab", "gthrow", "morph"] or p.z > 0 or cut > 0 or injT > 0: return
	if hotT > 0: endForm()
	elif sp < SP_MIN: refuse("SP ยังไม่พอ")
	else: startForm()

func startForm() -> void:
	hotT = ceili(sp / SP_DRAIN)
	hotCd = 40
	spWarn = false
	stillN = 0
	if formSeen:  # the scene plays once for each shirt; after that he changes on the pitch, in the middle of the fight
		P.carry = null
		setst(P, "morph")
	else:
		cutForm = true
		morphT = 0
		cutin = sceneLen() if hasScene() else CUTIN_T
	if piped(P) and formHas("c_guard") and not formHas("p_ready"): dropWpn(false)  # nobody has drawn him with the pipe
	roar(1.0)
	snd(110, .7, "sawtooth", .06)
	snd(330, .6, "triangle", .06)
	if autotest: move_count["hot"] = int(move_count.get("hot", 0)) + 1

# the change itself: a blast of power that floors whoever stands near
func formBlast() -> void:
	cutForm = false
	formSeen = true
	formDone[int(SAVE.kit)] = true
	var F := formOf()
	flash(F.c2, 12)
	shake = maxf(shake, 16)
	hitstop = maxi(hitstop, 6)
	for i in 3: fx.append({k = "ring", x = P.x, y = P.y, t = 0, s = .6 + .6 * i, col = F.c1})
	burst(P.x, P.y, 60, 30, [F.c1, F.c2, "#ffffff"], 9.0)
	mark("crack", P.x, P.y, 120.0)
	fx.append({k = "txt", s = F.pt, x = P.x, y = P.y, z = 185.0, t = 0})
	thud(1.4)
	snd(60, .5, "triangle", .1)
	snd(880, .35, "triangle", .06)
	rumble(.9, .4)
	P.inv = maxi(P.inv, 40)
	poseT = 34
	for e in foes.duplicate():
		if e.hp > 0 and not is_boss(e) and e.state != "down" and absf(e.x - P.x) < 170 and absf(e.y - P.y) < 70:
			hit(P, e, 6, true, sg1(e.x - P.x) * 9)

# the quick change: the same poses at his own size, while the world goes on. Nothing can touch him meanwhile.
const QUICK := [[0, "belt_1"], [9, "belt_2"], [18, "belt_3"], [25, "belt_5"], [31, "step_0"], [36, "step_1"], [42, "step_2"], [48, "step_3"], [54, "step_4"], [60, "step_5"]]
const QUICK_T := 68

func quickStep(p: Ent) -> void:
	p.inv = maxi(p.inv, 2)
	if p.t in [2, 10]: whoosh(1.0)
	if p.t == 19:
		matSnd("pipe", .8)
		thud(1.0)
	if p.t == 31: whoosh(1.6)
	for i in range(5, QUICK.size()):
		if p.t == QUICK[i][0]:
			snd(330 + 110 * (i - 4), .16, "triangle", .05)
			burst(p.x, p.y, (i - 4) * 24.0, 5, [formOf().c1, formOf().c2, "#ffffff"], 4.0)
			rumble(.3, .08)
	if p.t >= QUICK_T:
		setst(p, "idle")
		formBlast()

func quickFrame(t: int) -> String:
	var k := "belt_1"
	for q in QUICK:
		if t >= q[0]: k = q[1]
	if formHas("s" + k): return "s" + k
	return "super" if t < 31 else ("c_upper" if t < 60 or not formHas("pose") else "pose")

# a ring of light climbs him from the boots to the head
func drawQuick(e: Ent, front: bool) -> void:
	var c := Color(formOf().c1)
	var o := Vector2(e.x, e.y - 62)
	if not front:
		var s := minf(1, e.t / 20.0)
		glowPic("glow", o, Vector2(1.5, 1.7) * s, Color(c.r, c.g, c.b, .55))
		if e.t >= 31: glowPic("rays", o, Vector2(.42, .42), Color(c.r, c.g, c.b, .6), e.t * .03)
		return
	if e.t >= 18 and e.t < 31: glowPic("flare", o + Vector2(e.face * 2, 2), Vector2(.4, .4) * (1 - (e.t - 18) / 16.0), Color(1, 1, 1, .95))
	if e.t >= 34 and e.t < 64:
		var y := e.y - (e.t - 34) * 4.3
		glowPic("glow", Vector2(e.x, y), Vector2(1.3, .14), Color(c.r, c.g, c.b, .95))
		glowPic("flare", Vector2(e.x, y), Vector2(.32, .22), Color(1, 1, 1, .9))

# the sounds of the full transformation scene; Morph.gd has its pictures and its clock
const Morph := preload("res://Morph.gd")
const OniMorph := preload("res://OniMorph.gd")
const GoldMorph := preload("res://GoldMorph.gd")
const BioMorph := preload("res://BioMorph.gd")
const CatMorph := preload("res://CatMorph.gd")
const BirdMorph := preload("res://BirdMorph.gd")
const IronMorph := preload("res://IronMorph.gd")

func hasScene() -> bool:
	return formHas({1: "t_7", 2: "last", 3: "t_3", 6: "e_8", 7: "e_8", 8: "e_8"}.get(int(SAVE.kit), "step_5"))

func sceneLen() -> int:
	return {1: OniMorph.LAST, 2: BioMorph.LAST, 3: GoldMorph.LAST, 6: CatMorph.LAST, 7: BirdMorph.LAST, 8: IronMorph.LAST}.get(int(SAVE.kit), Morph.END)

func goldStep() -> void:
	var was := morphT
	morphT = GoldMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(3.0): snd(55, 1.4, "sawtooth", .05)
	if at.call(30.0): snd(70, 1.2, "sawtooth", .06)
	if at.call(float(GoldMorph.RAGE)):
		roar(.7)
		snd(82, 1.4, "sawtooth", .07)
	for i in GoldMorph.FLICK.size():
		if at.call(float(GoldMorph.FLICK[i][0])):
			whoosh(1.2 + .2 * i)
			snd(220 * pow(1.26, i), .3, "sawtooth", .05)
			snd(1400 + 200 * i, .12, "square", .03)
			thud(.7)
			rumble(.4 + .1 * i, .12)
	if at.call(GoldMorph.HUSH + 3.0): snd(1760, .5, "triangle", .06)
	if at.call(float(GoldMorph.BURST)):
		thud(1.6)
		roar(1.0)
		whoosh(2.2)
		snd(48, 1.4, "sawtooth", .1)
		snd(880, .6, "triangle", .06)
		rumble(1.0, .7)
	for i in 4:
		if at.call(GoldMorph.BURST + 18.0 + 20 * i): snd(60 + 6 * i, .7, "sawtooth", .06)
	if at.call(GoldMorph.EYE + 10.0): snd(1320, .6, "triangle", .07)
	if at.call(float(GoldMorph.LAST_POSE)):
		whoosh(1.8)
		thud(1.3)
		rumble(.7, .25)
	if at.call(GoldMorph.LAST_POSE + 20.0): thud(1.0)

func bioStep() -> void:
	var was := morphT
	morphT = BioMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(3.0): snd(58, 1.2, "sawtooth", .05)
	if at.call(16.0): whoosh(1.5)
	for i in 3:
		if at.call(BioMorph.EGG + 4.0 + i * 9):  # it beats like a heart
			snd(52, .22, "triangle", .12)
			thud(.5)
	if at.call(float(BioMorph.SPREAD)):
		roar(.8)
		snd(170, .7, "sawtooth", .06)
		whoosh(1.4)
	if at.call(BioMorph.LUNGE + 2.0): whoosh(2.0)
	if at.call(float(BioMorph.SLAM)):
		thud(1.5)
		snd(70, .6, "sawtooth", .08)
		rumble(.9, .3)
	for i in 3:
		if at.call(BioMorph.SLAM + 10.0 + i * 9): whoosh(1.0 + .2 * i)
	if at.call(float(BioMorph.ARM)):
		thud(.9)
		snd(140, .8, "sawtooth", .05)
	if at.call(float(BioMorph.WRAP)):
		roar(.8)
		thud(1.0)
	if at.call(float(BioMorph.SKIN)): snd(90, .7, "sawtooth", .06)
	if at.call(float(BioMorph.FACE)):
		thud(1.0)
		snd(210, .6, "sawtooth", .05)
	for i in 2:
		if at.call(BioMorph.STILL + 5.0 + i * 13): snd(48, .3, "triangle", .14)
	if at.call(float(BioMorph.HATCH)):
		matSnd("pipe", .8)
		thud(1.5)
		whoosh(2.0)
		rumble(1.0, .5)
	for i in 4:
		if at.call(BioMorph.HATCH + 7.0 + i * 6): matSnd("pipe", .45)
	if at.call(float(BioMorph.BEAST)):
		thud(1.2)
		roar(1.0)
		snd(62, 1.0, "sawtooth", .09)
	if at.call(BioMorph.BEAST + 10.0): snd(1180, .5, "triangle", .07)
	if at.call(float(BioMorph.LAST_POSE)):
		whoosh(1.8)
		thud(1.4)
		rumble(.8, .3)
	if at.call(BioMorph.LAST_POSE + 20.0): thud(1.0)

func catStep() -> void:
	var was := morphT
	morphT = CatMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	for i in 3:
		if at.call(8.0 + i * 13): snd(1760 if i % 2 == 0 else 2093, .5, "triangle", .06)
	if at.call(CatMorph.ROLL + 2.0): snd(62, .6, "sawtooth", .06)
	if at.call(CatMorph.ROLL + 20.0): thud(1.0)
	if at.call(CatMorph.HOP + 6.0): whoosh(1.5)
	if at.call(CatMorph.HOP + 30.0):
		thud(.8)
		snd(300, .16, "triangle", .07)
	for i in 7:
		if at.call(CatMorph.PEEK + 2.0 + i * 6): snd(2600 + 300 * (i % 2), .06, "square", .012)
	if at.call(CatMorph.AIM + 6.0): matSnd("pipe", .5)
	if at.call(float(CatMorph.FIRE)):
		thud(1.7)
		roar(1.0)
		snd(46, 1.2, "sawtooth", .1)
		rumble(1.0, .5)
	if at.call(float(CatMorph.FLY)): whoosh(2.2)
	for i in 4:
		if at.call(CatMorph.SPIN + 4.0 + i * 15): whoosh(1.0 + .15 * i)
	if at.call(float(CatMorph.DON)):
		matSnd("pipe", 1.0)
		thud(1.4)
		rumble(.9, .3)
	if at.call(float(CatMorph.FACE)):
		matSnd("pipe", .8)
		thud(1.1)
	if at.call(CatMorph.FACE + 12.0): snd(1180, .5, "triangle", .07)
	if at.call(float(CatMorph.DIVE)): whoosh(2.0)
	if at.call(float(CatMorph.LAND)):
		thud(1.6)
		roar(1.0)
		snd(55, .9, "sawtooth", .09)
		rumble(1.0, .4)
	if at.call(CatMorph.LAND + 15.0): whoosh(1.7)
	if at.call(CatMorph.LAND + 30.0): snd(1760, .6, "triangle", .06)

func birdStep() -> void:
	var was := morphT
	morphT = BirdMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(8.0): snd(70, 1.0, "sawtooth", .05)
	if at.call(float(BirdMorph.KNEEL)):
		thud(1.1)
		matSnd("pipe", .5)
	for i in 4:
		if at.call(BirdMorph.KNEEL + 6.0 + i * 8): snd(90 + i * 22, .2, "sawtooth", .05)
	if at.call(float(BirdMorph.GRIP)): matSnd("pipe", .8)
	if at.call(BirdMorph.PULL + 5.0):
		matSnd("pipe", 1.0)
		thud(1.6)
		roar(.9)
		rumble(1.0, .4)
	if at.call(BirdMorph.WAKE + 4.0):
		whoosh(.6)
		snd(55, 1.0, "sawtooth", .08)
	if at.call(float(BirdMorph.SOAR)):
		snd(880, .5, "sawtooth", .05)
		whoosh(.8)
	if at.call(BirdMorph.SOAR + 18.0): whoosh(1.1)
	if at.call(float(BirdMorph.FLOAT)):
		matSnd("pipe", .8)
		whoosh(1.6)
	for i in 3:
		if at.call(float([BirdMorph.LEGS, BirdMorph.CHEST, BirdMorph.HELM][i])):
			matSnd("pipe", .8 + .1 * i)
			thud(1.0 + .2 * i)
			rumble(.7, .2)
	if at.call(BirdMorph.FACE + 10.0): snd(1180, .5, "triangle", .07)
	if at.call(float(BirdMorph.BLAZE)):
		thud(1.7)
		roar(1.0)
		snd(46, 1.2, "sawtooth", .1)
		snd(990, .6, "sawtooth", .05)
		rumble(1.0, .5)
	if at.call(BirdMorph.BLAZE + 22.0): whoosh(1.7)

func ironStep() -> void:
	var was := morphT
	morphT = IronMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(8.0): snd(65, 1.0, "sawtooth", .04)
	if at.call(22.0): snd(990, .3, "triangle", .05)
	if at.call(IronMorph.PRESS + 13.0):
		matSnd("pipe", .6)
		snd(1400, .3, "square", .05)
		thud(1.0)
	for i in 8:
		if at.call(IronMorph.STAND + 4.0 + i * 3): snd(520 + 60 * i, .06, "square", .025)
	if at.call(IronMorph.STAND + 8.0): snd(95, .8, "sawtooth", .05)
	for i in 4:
		var k: float = [IronMorph.BOOTS, IronMorph.LEGS, IronMorph.CHEST, IronMorph.GUNS][i]
		if at.call(k - 9): snd(140 + 30 * i, .2, "sawtooth", .04)
		if at.call(k):
			matSnd("pipe", .8 + .1 * i)
			thud(1.0 + .15 * i)
			rumble(.6, .18)
		if at.call(k + 6) or at.call(k + 11): snd(2400 + 200 * i, .05, "square", .02)
	if at.call(float(IronMorph.SHUT)):
		matSnd("pipe", 1.0)
		thud(1.4)
		rumble(.8, .2)
	if at.call(IronMorph.SHUT + 8.0): snd(1180, .5, "triangle", .07)
	if at.call(IronMorph.LIFT + 4.0):
		whoosh(.6)
		snd(80, 1.2, "sawtooth", .08)
	if at.call(IronMorph.LIFT + 28.0):
		whoosh(1.6)
		rumble(.8, .3)
	if at.call(IronMorph.LAND + 4.0):
		thud(1.7)
		roar(1.0)
		rumble(1.0, .4)
	for k in IronMorph.SHOTS:
		if at.call(float(k)):
			thud(1.5)
			snd(52, .6, "sawtooth", .08)
			rumble(.7, .15)

func oniStep() -> void:
	var was := morphT
	morphT = OniMorph.LAST - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(3.0): snd(70, .7, "triangle", .08)
	if at.call(26.0):
		snd(1480, .5, "triangle", .07)
		thud(.7)
	if at.call(OniMorph.FIRE + 12.0):
		roar(.9)
		snd(90, .8, "sawtooth", .06)
	if at.call(OniMorph.RISE + 1.0):
		whoosh(1.6)
		for i in 3: snd(220 * (i + 2), .6, "triangle", .04)
	for i in 5:
		if at.call(OniMorph.RISE + 14.0 + i * 13): snd(330 * pow(1.19, i), .3, "triangle", .05)
	for k in OniMorph.HIT:
		if at.call(OniMorph.HIT[k] - 22.0): whoosh(1.3)
		if at.call(float(OniMorph.HIT[k])):
			matSnd("pipe", .8 if k != "helmet" else 1.0)
			thud(.9 if k != "helmet" else 1.3)
			rumble(.4, .1)
	if at.call(OniMorph.FACE + 8.0): snd(990, .5, "triangle", .07)
	if at.call(OniMorph.FALL + 1.0): whoosh(2.0)
	if at.call(float(OniMorph.LAND)):
		thud(1.5)
		snd(55, .8, "sawtooth", .09)
		rumble(1.0, .4)
	if at.call(float(OniMorph.STAND)):
		roar(1.0)
		snd(110, .7, "sawtooth", .06)
	if at.call(OniMorph.STAND + 28.0): thud(.9)

func morphStep() -> void:
	var was := morphT
	morphT = Morph.END - cutin
	var at := func(t: float) -> bool: return was < t and morphT >= t
	if at.call(3.0): snd(70, .7, "triangle", .08)
	if at.call(10.0): snd(1760, .3, "triangle", .05)
	for i in 4:
		if at.call(Morph.POSE[i]): whoosh(1.0 + .15 * i)
	if at.call(Morph.POSE[1] + 8): snd(1480, .35, "triangle", .06)
	if at.call(Morph.POSE[2] + 5): matSnd("pipe", .4)
	if at.call(Morph.LOCK + 5):
		matSnd("pipe", .9)
		thud(1.2)
		rumble(.8, .2)
	if at.call(Morph.LOCK + 16): snd(990, .5, "triangle", .06)
	if at.call(Morph.SWEEP): whoosh(1.4)
	if at.call(Morph.SHOUT):
		whoosh(1.7)
		thud(1.0)
	for i in 5:
		if at.call(Morph.SHOUT + 6 + i * 7): snd(330 + 110 * i, .18, "triangle", .05)
	for i in 4:
		if at.call(Morph.STEPS[i] + 2): whoosh(1.0)
		if at.call(Morph.STEPS[i] + 17):
			matSnd("pipe", .6)
			thud(1.0)
			rumble(.6, .15)
	if at.call(Morph.MASK): whoosh(1.2)
	if at.call(Morph.SNAP):
		matSnd("pipe", 1.0)
		thud(1.3)
		rumble(.9, .2)
	if at.call(Morph.DARK + 9): snd(990, .4, "triangle", .07)
	if at.call(Morph.BANG):
		thud(1.5)
		roar(1.0)
		rumble(1.0, .5)
		snd(60, .7, "triangle", .1)
		snd(880, .5, "triangle", .06)
	if at.call(Morph.BANG + 24): thud(.9)

# back to his own shirt
func endForm() -> void:
	iron.rockets.clear()
	var F := formOf()
	hotT = 0
	hotCd = 40
	burst(P.x, P.y, 60, 16, [F.c1, F.c2], 5.0)
	fx.append({k = "ring", x = P.x, y = P.y, t = 0, s = .6, col = F.c1})
	fx.append({k = "txt", s = "คืนร่าง" if sp > 0 else "SP หมด!", x = P.x, y = P.y, z = 160.0, t = 0})
	snd(300, .3, "triangle", .05)
	if autotest: move_count["unform"] = int(move_count.get("unform", 0)) + 1

# once per frame while transformed
func formStep() -> void:
	if not P.state in ["sp", "morph"]: sp = maxf(0, sp - SP_DRAIN)  # the super move is on the house
	iron.step()
	if hasPower("heal") and G % 24 == 0 and P.hp > 0: P.hp = minf(P.mx_hp, P.hp + 1)
	if sp <= 0 or P.hp <= 0:
		endForm()
		return
	hotT = ceili(sp / SP_DRAIN)
	if poseT > 0: poseT -= 1
	stillN = stillN + 1 if P.state == "idle" else 0
	if hotT < 120 and not spWarn:
		spWarn = true
		snd(500, .12, "square", .04)

func kit_tex(k: String) -> Texture2D:
	var ff := formFrame(k)
	if ff != "":
		var fk := "%d:%s" % [int(SAVE.kit), ff]
		if not FORMTEX.has(fk): FORMTEX[fk] = load("res://assets/kits/%d/form/%s.png" % [int(SAVE.kit), ff])
		return FORMTEX[fk]
	var ki: int = int(SAVE.kit)
	if GFR.has(k):
		var key := "%d:%s" % [maxi(0, ki), k]
		if not GTEX.has(key):
			GTEX[key] = load("res://assets/kits/%d/%s.png" % [maxi(0, ki), k])
		return GTEX[key]
	if XFB.has(k) and not has_xfr():
		k = XFB[k]
	if ki <= 0:
		if XFB.has(k):  # the old yellow kit's carry / pipe frames
			if not KITTEX.has(0):
				var d0 := {}
				for fr in XFR:
					d0[fr] = load("res://assets/kits/0/%s.png" % fr)
				KITTEX[0] = d0
				KITAB[0] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kits/0/meta.json"))
			return KITTEX[0][k]
		return TUM[k]
	if not KITTEX.has(ki):
		var d := {}
		for fr in TUM:
			d[fr] = load("res://assets/kits/%d/%s.png" % [ki, fr])
		if has_xfr():
			for fr in XFR:
				d[fr] = load("res://assets/kits/%d/%s.png" % [ki, fr])
		KITTEX[ki] = d
		KITAB[ki] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kits/%d/meta.json" % ki))
	return KITTEX[ki][k]

# anchor/base of frame k for the current kit (each drawn kit has its own frame sizes)
func kit_ab(k: String) -> Vector2:
	var ff := formFrame(k)
	if ff != "":
		var fm: Array = FORMAB[int(SAVE.kit)][ff]
		return Vector2(fm[0], fm[1])
	var ki: int = int(SAVE.kit)
	if GFR.has(k):
		if not GAB.has(maxi(0, ki)):
			GAB[maxi(0, ki)] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kits/%d/meta.json" % maxi(0, ki)))
		var m: Array = GAB[maxi(0, ki)][k]
		return Vector2(m[0], m[1])
	if XFB.has(k) and not has_xfr():
		k = XFB[k]
	if ki <= 0 and XFB.has(k):
		kit_tex(k)  # loads kit 0's extra frames and their anchors
		var q: Array = KITAB[0][k]
		return Vector2(q[0], q[1])
	if ki <= 0 or not KITAB.has(ki):
		return Vector2(META.tum.anchor[k], META.tum.base[k])
	var p: Array = KITAB[ki][k]
	return Vector2(p[0], p[1])

# ---------------------------------------------------------------- audio
# the settings screen's sliders go 0-10; 8 is the level the game was mixed at
func volOf(k: String) -> float:
	return float(SAVE[k]) / 8.0

func play(st: AudioStream, vol := 1.0, pitch := 1.0) -> void:
	if muted or st == null:
		return
	vol *= volOf("v_voice" if voices.has(st) else "v_fight")
	if speaking(): vol *= .25 if voices.has(st) else .5  # make room for the line being spoken
	if vol <= 0:
		return
	var best: AudioStreamPlayer = null
	for p in players:
		if not p.playing:
			best = p
			break
	if best == null:
		best = players[pidx]
		pidx = (pidx + 1) % players.size()
	best.stream = st
	best.volume_db = linear_to_db(maxf(vol, 0.0001))
	best.pitch_scale = pitch
	best.play()

func punch(v := 1.0) -> void:
	if v >= .9:
		play(SFX[pick(["punch_h1", "punch_h2", "punch_h3"])], v, rnd(.95, 1.06) * punchP)
	elif v >= .6:
		play(SFX[pick(["punch_l1", "punch_l2"])], v / .75, rnd(.95, 1.06) * punchP)
	else:
		play(SFX.block, v / .5)

# the sound an object makes when it hits something, by what it is made of
const MAT := {bin = "clang", cone = "clack", chair = "clack", cooler = "clack", crate = "knock", board = "knock",
	tyre = "knock", keg = "clang", ballbag = "knock", barrier = "clack", pipe = "clang",
	redcard = "clack", whistle = "clack", flipflop = "clack", toffee = "clang", trident = "clang", cannonball = "clang", bomb = "clang"}
func matSnd(ty: String, v := 1.0) -> void:
	var m: String = MAT.get(ty, "knock")
	play(SFX[m + pick(["1", "2"])], v, rnd(.94, 1.08))

# gamepad rumble; a weak one never cuts a strong one short
func rumble(p: float, sec: float) -> void:
	if (padDev < 0 and not touch) or not SAVE.rumble or autotest:
		return
	var now := Time.get_ticks_msec()
	if now < rumT and p < rumP:
		return
	rumT = now + int(sec * 1000)
	rumP = p
	if padDev < 0:
		if p >= .3: Input.vibrate_handheld(int(clampf(sec, .03, .25) * 1000), minf(1, p))
		return
	Input.start_joy_vibration(padDev, minf(1, p * .8), p, sec)

func heavy(v := 1.0) -> void:
	# the boom alone is all bass: the punch on top gives the knockdown its crack
	play(SFX[pick(["kd_boom1", "kd_boom2"])], v * .6, rnd(.96, 1.04))
	play(SFX[pick(["punch_h1", "punch_h2", "punch_h3"])], v * .9, rnd(.93, 1.02))

func roar(v := 1.0) -> void:
	play(SFX.roar, v, rnd(.97, 1.03))

func whoosh(v := 1.0) -> void:
	play(SFX[pick(["whoosh1", "whoosh2"])], v, rnd(.94, 1.08))

func thud(v := 1.0) -> void:
	if v >= 1.2:
		heavy(v / 1.25)
	else:
		punch(v)

func whistle() -> void:
	play(SFX.whistle)

func grunt_hit(t: Ent, kd: bool, kb := 0.0) -> void:
	var boss: bool = t.f.get("boss", 0) == 1
	if t == P:
		play(SFX.hurt_p2 if kd else SFX.hurt_p, 1.0, rnd(.97, 1.04))
	elif t.hp <= 0:
		if boss:
			play(SFX.ko_boss)
		else:
			# a group knocked out by one blow: the first cries out loud, the rest quieter
			var vol := .85 if G - koG > 12 else .4
			koG = G
			# sent flying: the long falling cry
			play(SFX["ko_3" if t.thrown or absf(kb) >= 6 or P.state == "sp" else pick(["ko_1", "ko_2"])], vol, rnd(.88, 1.14))
	elif G - owG >= 4:  # one blow on several foes: one voice is enough
		owG = G
		# a long combo makes them squeal higher and higher
		var up := 1.0 + minf(.35, maxf(0, comboN - 1) * .02)
		if boss:
			play(SFX.ow_boss, .75 if kd else .5, rnd(.94, 1.05))
		elif kd:
			play(SFX[pick(["ow_3", "ow_4"])], .75, rnd(.94, 1.08) * up)
		else:
			play(SFX[pick(["ow_1", "ow_2"])], .5, rnd(.94, 1.08) * up)

func snd(f: float, d := .08, type := "square", v := .04) -> void:
	if muted:
		return
	var key := "%s|%s|%s|%s" % [f, d, type, v]
	if not beeps.has(key):
		beeps[key] = _mkbeep(f, d, type, v)
	play(beeps[key])

# build every fixed beep up front so the first KO / stage clear doesn't stall on synthesis
func _prebeep() -> void:
	for b in PREBEEPS:
		var key := "%s|%s|%s|%s" % [float(b[0]), float(b[1]), b[2], float(b[3])]
		if not beeps.has(key):
			beeps[key] = _mkbeep(b[0], b[1], b[2], b[3])

func _mkbeep(f: float, d: float, type: String, v: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int((d + .02) * sr)
	var data := PackedByteArray()
	data.resize(n * 2)
	var f1 := maxf(30.0, f * .5)
	var ph := 0.0
	for i in n:
		var t := float(i) / sr
		var u := minf(t / d, 1.0)
		ph += f * pow(f1 / f, u) / sr
		ph -= floor(ph)
		var s := 0.0
		match type:
			"sine": s = sin(TAU * ph)
			"square": s = 1.0 if ph < .5 else -1.0
			"sawtooth": s = 2.0 * ph - 1.0
			_: s = 1.0 - 4.0 * absf(ph - .5)
		var g := v * pow(.0001 / v, u) if t < d else 0.0
		data.encode_s16(i * 2, int(clampf(s * g * 2.0, -1.0, 1.0) * 32767))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = sr
	st.stereo = false
	st.data = data
	return st

func crowdTick() -> void:
	voP.stream_paused = paused or mode != "play"
	swell *= .985
	var on := mode == "play" and not paused and not muted
	# the crowd gets louder with the combo: a long combo makes the stands roar
	var cb := minf(.08, maxf(0, comboN - 2) * .008) if G - comboG < 75 else 0.0
	var tg := (.035 + minf(.16, swell) + cb + .012 * sin(G * .02)) if on else 0.0
	if speaking(): tg *= .4
	crowdV += (tg - crowdV) * .23
	crowdP.volume_db = linear_to_db(maxf(crowdV * .9 * volOf("v_fight"), 0.00001))
	musicTick()

func musicTick() -> void:
	var want := music_want if (mode in ["play", "clear", "over"] and not muted and not tale.place in ["home", "odd"]) else ""  # the living room is quiet
	if setOpen and want == "" and not muted:
		want = "stage1"  # something to set the music level by
	if want != "" and (musicP.stream != MUSIC[want] or not musicP.playing):
		if musicP.stream != MUSIC[want] and musicV > .02:
			musicV *= .9  # fade the old track out first
		else:
			musicP.stream = MUSIC[want]
			musicP.play()
	var tg := 0.0
	if want != "" and musicP.stream == MUSIC[want]:
		tg = .32 if setOpen or (mode == "play" and not paused) else .18
		if speaking(): tg *= .22  # the music steps right back behind a voice
	musicV += (tg - musicV) * (.3 if speaking() else .05)
	musicP.volume_db = linear_to_db(maxf(musicV * volOf("v_music"), 0.00001))

# ---------------------------------------------------------------- input
const KM := {KEY_LEFT: "l", KEY_A: "l", KEY_RIGHT: "r", KEY_D: "r", KEY_UP: "u", KEY_W: "u", KEY_DOWN: "d", KEY_S: "d",
	KEY_J: "a", KEY_K: "k", KEY_SPACE: "j", KEY_L: "s", KEY_I: "g", KEY_U: "g", KEY_ENTER: "e", KEY_KP_ENTER: "e", KEY_P: "p", KEY_ESCAPE: "p",
	KEY_Z: "a", KEY_X: "k", KEY_C: "j", KEY_V: "g", KEY_B: "s", KEY_O: "f", KEY_N: "f"}  # the second row suits the arrow keys
# the right trigger (R2) is an axis: see _input. L1 is a spare for the parry
const JB := {JOY_BUTTON_X: "a", JOY_BUTTON_B: "k", JOY_BUTTON_A: "j", JOY_BUTTON_RIGHT_SHOULDER: "g", JOY_BUTTON_Y: "f",
	JOY_BUTTON_LEFT_SHOULDER: "g", JOY_BUTTON_START: "p", JOY_BUTTON_DPAD_LEFT: "l", JOY_BUTTON_DPAD_RIGHT: "r",
	JOY_BUTTON_DPAD_UP: "u", JOY_BUTTON_DPAD_DOWN: "d"}

const PAD_R2 := 100  # the triggers are axes; here they pass for buttons
const PAD_L2 := 101
const PAD_N := {JOY_BUTTON_X: "X", JOY_BUTTON_B: "B", JOY_BUTTON_A: "A", JOY_BUTTON_Y: "Y", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", PAD_R2: "R2", PAD_L2: "L2"}

# what a key or a gamepad button does: the player's own choice first, then the usual one unless he moved that move away
func key_act(code: int) -> String:
	for k in SAVE.km:
		if int(SAVE.km[k]) == code: return k
	var d: String = KM.get(code, "")
	return "" if SAVE.km.has(d) else d

func pad_act(b: int) -> String:
	for k in SAVE.jm:
		if int(SAVE.jm[k]) == b: return k
	var d: String = "s" if b == PAD_R2 else JB.get(b, "")
	return "" if SAVE.jm.has(d) else d

func take_key(code: int) -> void:
	var was := key_act(code)
	if was != "" and not was in ACTS: return refuse_key()  # walking, pausing and confirming stay where they are
	padDev = -1
	_take(SAVE.km, code, was)

func take_pad(b: int) -> void:
	keyWait = false
	stick = {}
	if not PAD_N.has(b): return refuse_key()
	_take(SAVE.jm, b, pad_act(b))

func refuse_key() -> void:
	snd(180, .15, "square", .04)

func _take(m: Dictionary, code: int, was: String) -> void:
	var k: String = ACTS[keyI]
	if was != "" and was != k:  # it did something else: the two change places
		m[was] = pad_code(k) if is_same(m, SAVE.jm) else key_code(k)
	m[k] = code
	clearPressed()
	releaseAll()
	save_game()
	snd(780, .08, "triangle", .05)

func key_code(k: String) -> int:
	return int(SAVE.km.get(k, {a = KEY_J, k = KEY_K, j = KEY_SPACE, g = KEY_I, s = KEY_L, f = KEY_O}[k]))

func pad_code(k: String) -> int:
	return int(SAVE.jm.get(k, {a = JOY_BUTTON_X, k = JOY_BUTTON_B, j = JOY_BUTTON_A, g = JOY_BUTTON_RIGHT_SHOULDER, s = PAD_R2, f = JOY_BUTTON_Y}[k]))

func kdn(k: String) -> void:
	if not keys.get(k, false):
		pressed[k] = true
	keys[k] = true

func kup(k: String) -> void:
	keys[k] = false

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		if not ev.pressed:
			if key_act(code) != "": kup(key_act(code))
			return
		if ev.echo:
			return
		if le.visible and le.has_focus():
			if code in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_UP, KEY_DOWN]:
				le.release_focus()
				get_viewport().set_input_as_handled()
			return
		if code == KEY_F11:
			SAVE.full = DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN
			applyFull()
			save_game()
			return
		if keyWait:
			if code != KEY_ESCAPE: take_key(code)
			keyWait = false
			return
		if key_act(code) != "":
			padDev = -1
			touch = false
			if code in [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N]: altKeys = true
			elif code in [KEY_J, KEY_K, KEY_L, KEY_I, KEY_U, KEY_O, KEY_SPACE]: altKeys = false
			kdn(key_act(code))
			if code in [KEY_ENTER, KEY_KP_ENTER]: pressed["ok"] = true
			if code == KEY_ESCAPE: pressed["b"] = true
	elif ev is InputEventJoypadButton:
		padDev = ev.device
		touch = false
		if keyWait:
			if ev.pressed: take_pad(ev.button_index)
			return
		if pad_act(ev.button_index) != "":
			if ev.pressed:
				kdn(pad_act(ev.button_index))
				if ev.button_index == JOY_BUTTON_A:
					pressed["e"] = true
					pressed["ok"] = true
				elif ev.button_index == JOY_BUTTON_B:
					pressed["b"] = true
			else:
				kup(pad_act(ev.button_index))
	elif ev is InputEventJoypadMotion:
		if absf(ev.axis_value) > .45:
			padDev = ev.device
			touch = false
		if ev.axis == JOY_AXIS_LEFT_X:
			_axis("l", "r", ev.axis_value)
		elif ev.axis == JOY_AXIS_LEFT_Y:
			_axis("u", "d", ev.axis_value)
		elif ev.axis in [JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]:
			var b := PAD_R2 if ev.axis == JOY_AXIS_TRIGGER_RIGHT else PAD_L2
			if keyWait:
				if ev.axis_value > .6: take_pad(b)
			else: _axis("", pad_act(b), ev.axis_value)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if touch and mode == "play" and not paused and not tale.on(): return  # Touch.gd has this finger
		if Time.get_ticks_msec() - focusMs < 250 and paused:
			return  # the click that brought the window back is not a choice
		var m: Vector2 = make_input_local(ev).position  # not the mouse cursor: a phone has none
		if le.visible and Rect2(le.position, le.size).has_point(m):
			return
		if le.has_focus():
			le.release_focus()
		pointer(m.x, m.y)

# the stick only lets go of what it pressed itself, so its jitter never stops the keyboard or the D-pad
func _axis(neg: String, pos: String, v: float) -> void:
	for q in [[neg, -v], [pos, v]]:
		if q[0] == "": continue  # a trigger only goes one way
		if q[1] > .45 and not stick.get(q[0], false):
			stick[q[0]] = true
			kdn(q[0])
		elif q[1] < .35 and stick.get(q[0], false):
			stick[q[0]] = false
			kup(q[0])

func releaseAll() -> void:
	stick = {}
	for k in keys:
		keys[k] = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		releaseAll()
		autoPause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focusMs = Time.get_ticks_msec()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android's back gesture
		if mode == "title" and not setOpen and not helpOpen: get_tree().quit()
		else: pressed["p" if mode in ["play", "stages", "loss", "help", "cust"] else "b"] = true

func padChanged(dev: int, on: bool) -> void:
	if not on and dev == padDev:
		padDev = -1
		releaseAll()
		autoPause()

# the player has gone: hold the fight until he is back
func autoPause() -> void:
	if mode == "play" and not paused and not autotest and not tale.on():
		paused = true
		pauseI = 0
		pauseArm = -1

func applyFull() -> void:
	if OS.has_feature("mobile"): return  # always full screen there
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if SAVE.full else DisplayServer.WINDOW_MODE_WINDOWED)

func okN() -> String:
	return "A" if padDev >= 0 else "Enter"

# "press Enter or click to ...", or just "tap to ..."
func tapTo(s: String, k: String) -> String:
	return "แตะจอเพื่อ" + s if touch else "กด %s หรือคลิกเพื่อ%s" % [k, s]

func backN() -> String:
	return "B" if padDev >= 0 else "Esc"

func blink(n: float) -> bool:
	return SAVE.calm or fl(G / n) % 2 == 1

func _title_rect(i: int) -> Rect2:
	if touch:
		if i < 2: return Rect2(70, 148 + i * 66, 400, 63)
		return Rect2(70 + (i % 2) * 203, 148 + (i / 2 + 1) * 66, 197, 63)
	if i < 2: return Rect2(70, 236 + i * 46, 400, 42)
	return Rect2(70 + (i % 2) * 203, 236 + (i / 2 + 1) * 46, 197, 42)

# up and down stay in their column; from the two wide ones at the top the way goes down the left
func title_next(i: int, k: String) -> int:
	var n := TITLE_M.size()
	match k:
		"u":
			if i == 0: return n - 2
			return i - 1 if i <= 2 else (1 if i == 3 else i - 2)
		"d":
			if i < 2: return i + 1
			return i + 2 if i + 2 < n else 0
	return i if i < 2 else (i ^ 1)

const THUMB := 64.0  # the least a finger gets, however small the button is drawn
func tapped(q: Rect2, at: Vector2) -> bool:
	if touch: q = q.grow_individual(maxf(0, THUMB - q.size.x) / 2, maxf(0, THUMB - q.size.y) / 2, maxf(0, THUMB - q.size.x) / 2, maxf(0, THUMB - q.size.y) / 2)
	return q.has_point(at)

func _back_rect() -> Rect2:
	return Rect2(W / 2.0 - 80, 486, 160, 40)

func pause_y() -> float:
	return 150.0 if touch else H / 2.0 - 70

func pause_row() -> float:
	return 68.0 if touch else 54.0

func _quit_rect() -> Rect2:  # "main menu" on the result screens
	return Rect2(W - 196, 12, 184, 42)

func drawBtn(q: Rect2, s: String) -> void:
	rr(q.position.x, q.position.y, q.size.x, q.size.y, 12, Color(.08, .1, .1, .95))
	rrs(q.position.x, q.position.y, q.size.x, q.size.y, 12, Color(1, 1, 1, .5), 1.5)
	text(s, q.get_center().x, q.get_center().y, 17, "#ffffff")

func pointer(x: float, y: float) -> void:
	if tale.on():
		tale.tap(Vector2(x, y))
		return
	if helpOpen:
		helpOpen = false
		return
	if setOpen:
		if keyOpen:
			keyWait = false
			for i in ACTS.size() + 2:
				if _key_rect(i).has_point(Vector2(x, y)):
					keyI = i
					keyGo()
			return
		for i in SET_L.size():
			var q := _set_rect(i)
			if q.has_point(Vector2(x, y)):
				setI = i
				if i < 3:
					if x > q.position.x + 150: setVol(i, ceili((x - q.position.x - 170) / 20.0))
				else:
					setAct(i, 0)
		return
	if mode == "title":
		for i in TITLE_M.size():
			if _title_rect(i).has_point(Vector2(x, y)):
				menuI = i
				menuAct(i)
				return
		return
	if mode == "cust":
		if tapped(Rect2(70, 462, 180, 46), Vector2(x, y)):
			closeCust(true)
			return
		if custNew and tapped(Rect2(264, 462, 110, 46), Vector2(x, y)):
			closeCust()
			return
		for j in KIT_ON.size():
			if tapped(_swatch_rect(j), Vector2(x, y)):
				SAVE.kit = KIT_ON[j]
				save_game()
				snd(520, .04, "triangle", .03)
				return
		if y > 205 and y < 295 and x > 470 and x < 530: kit_step(-1)
		elif y > 205 and y < 295 and x > W - 70: kit_step(1)
		return
	if mode == "trip":
		trip.tap(Vector2(x, y))
		return
	if mode == "stages":
		var at := Vector2(x, y)
		if tapped(_back_rect_map(), at):
			mode = "title"
		elif tapped(_go_rect_map(), at):
			map_go()
		else:
			var hit_i := -1
			var bd := 32.0 if touch else 30.0
			for i in TEAMS.size():
				var d: float = at.distance_to(TEAMS[i].at + TEAMS[i].head)
				if d < bd:
					bd = d
					hit_i = i
			if hit_i == ss: map_go()
			elif hit_i >= 0: map_pick(hit_i)
		return
	if mode == "loss":
		for i in (lossList().size() if lossStep == 0 else 5):
			if _loss_rect(i).has_point(Vector2(x, y)):
				if lossStep == 0: lossI = i
				else: lossN = i + 1
				lossGo()
				return
		if tapped(_back_rect(), Vector2(x, y)): lossBack()
		return
	if mode == "clear" and vent:
		for i in 2:
			if _vent_btn(i).grow_individual(0, 14 if touch else 0, 0, 2).has_point(Vector2(x, y)):
				ventI = i
				pressed["e"] = true
		if Rect2(W / 2.0 - 220, 508, 440, 28).has_point(Vector2(x, y)) and resReady(): saveReceipt()
		return
	if mode == "help":
		mode = "title"
		return
	if mode == "play" and paused:
		var i := fl((y - pause_y()) / pause_row())
		if x > W / 2.0 - 160 and x < W / 2.0 + 160 and i >= 0 and i < PAUSE_L.size():
			pauseI = i
			pauseAct(i)
		return
	if mode in ["clear", "over", "chapter"] and tapped(_quit_rect(), Vector2(x, y)):
		pressed["b"] = true
		return
	pressed["e"] = true

# ---------------------------------------------------------------- game flow
func startGame(v := false, st := false) -> void:
	vent = v
	story = st
	score = 0
	toldBoss = -1
	meter = 100 if vent else 0
	sp = 100.0 if vent else 0.0
	var h := HERO.duplicate()
	h.name = SAVE.name if SAVE.name != "" else "ออยนิว"
	var K: Dictionary = KITS[int(SAVE.kit)]
	if K.sh != "":
		h.shirt = K.sh
		h.num = K.nu
		h.pos = "แฟน" + K.n
	P = Ent.new()
	P.h = h
	P.hp = h.hp
	P.mx_hp = h.hp
	if autotest:  # --stage=N jumps straight to stage N (1-based) for quicker checks
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--stage="):
				ss = int(a.substr(8)) - 1
				if not ready_at(ss): ss = 0
		if story and not vent: SAVE.story = run_order().find(ss)
	startStage(ss)

func room_start(r: int) -> float:
	var x := 0.0
	for i in r:
		x += RW * ROOM_N[i]
	return x

func stage_len(i: int) -> float:
	return room_start(ROOM_IMG[i].size())

func room_x0() -> float:
	return room_start(rm)

func room_w() -> float:
	return RW * ROOM_N[rm]

func startStage(i: int) -> void:
	si = i
	if not vent and int(SAVE.last) != i:
		SAVE.last = i
		save_game()
	goW = 0
	goX = 0
	supSeen = false
	formSeen = formDone.has(int(SAVE.kit))
	bcutSeen = false
	quietT = 0
	revives = 0
	bird.used = false
	iron.rockets = []
	score0 = score
	foes = []
	intro = null
	haz = []
	chant = 0
	props = mkProps(i)
	odd.clear()
	preed.clear()
	reds.clear()
	balls = []
	items = []
	fx = []
	music_want = "stage%d" % (i + 1)
	st_combo = 0
	nSw = 0
	nLand = 0
	st_taken = 0.0
	grade = ""
	cutin = 0
	cam = 0
	camv = 0
	cam_hold = 0
	cam_acc_max = 0.0
	phase_t = 0
	musicP.pitch_scale = 1.0
	waves = []
	evW = {}
	ev.clear()
	for w in STAGES[i].waves.size():
		var wv: Array = STAGES[i].waves[w]
		if STAGES[i].waves.size() >= 10 and w in REST: continue
		if ev.at(i, w) != "": evW[waves.size()] = ev.at(i, w)
		waves.append([wv[0], wv[1], wv[2].left(2)] if vent and w in VENT_SHORT else wv)
	goalF = 0
	goalT = 0
	injT = 0
	hotT = 0
	hotCd = 0
	cutForm = false
	slowT = 0
	dimT = 0
	flashT = 0
	bcut = 0
	bcutE = null
	sayCd = 0
	voStop()
	voLast = []
	nHit = 0
	nStomp = 0
	nBroke = 0
	nThrow = 0
	rm = 0
	cut = 0
	lock = null
	wi = 0
	spawnQ = []
	helpN = 0
	helpT = 0
	vanW = -1
	emptyN = 0
	emptyAll = 0
	emptyMax = 0
	go = 0
	lastFoe = null
	P.x = 120
	P.y = 440
	P.z = 0
	P.vx = 0
	P.vz = 0
	P.face = 1
	P.inv = 60
	P.carry = null
	P.wpn = null
	P.stun = 0
	setst(P, "idle")
	banner = 170
	mode = "play"
	paused = false
	stage_frames = 0
	if autotest:
		test_log.append("stage %d start" % (i + 1))

# how hard the player wants it; letting off steam has no hard way
func level() -> int:
	return mini(int(SAVE.hard), 1) if vent else int(SAVE.hard)

func mkFoe(k: String, x: float, y: float) -> Ent:
	var f: Dictionary = FOES[k]
	var S: Dictionary = STAGES[si]
	var m: float = (1 + lv() * .12) * [.8, 1.0, 1.15][level()]
	var e := Ent.new()
	e.x = x
	e.y = y
	e.f = f
	e.k = k
	e.hp = round(f.hp * m)
	e.mx_hp = e.hp
	e.nm = S.boss if k == "B" else (S.get("mini", "") if k == "M" else f.name)
	e.dmg = f.dmg * (1 + lv() * .06) * [.6, 1.0, 1.35][level()]
	e.cd = rnd(30, 80)
	e.oy = rnd(-14, 14)
	e.sc = f.sc
	e.face = 1 if x < P.x else -1
	e.mouthy = "gsjbdh".contains(k) and (randf() < .3 or (vent and wi == 0 and foes.is_empty()))
	if si == 3 and "gsb".contains(k):
		e.look = ["g4b", "g4c", "g4d", "g4"][look_i % 4]
		look_i += 1
	elif si >= 4 and "gsb".contains(k):  # two kinds: the slim one takes the full-backs' place and every other fan's
		e.look = "g%d" % (si + 1)
		if k == "s" or (k == "g" and look_i % 2 == 1): e.look += "b"
		if k == "g": look_i += 1
		e.nm = LOOK_NM[e.look]
		e.f = f.duplicate()
		e.f.erase("dash")
	elif k == "t":
		e.look = "gtv" if si == 0 else "gst"
		if e.look == "gtv": e.nm = TV_NM
		e.cd = 25
	elif k == "c" or k == "k":
		e.look = "gkc" if k == "c" else "gkt"
	elif "anx".contains(k):
		e.look = {a = "gcel", n = "gnews", x = "gex"}[k]
	elif si == 1 and (k == "s" or k == "g"):
		e.look = reds.look(k)
		if e.look == "g2": e.look = ""
		else:
			e.nm = LOOK_NM.get(e.look, Reds.NAMES.get(e.look, ""))
			e.f = f.duplicate()
			e.f.erase("dash")
			if Reds.HP.has(e.look):
				e.hp = round(Reds.HP[e.look] * m)
				e.mx_hp = e.hp
	elif si == 2:
		if k == "s":
			e.look = "g3b"
		elif k == "b":
			e.look = "g3c"
		elif k == "g":  # every third one, starting with the second
			if look_i % 3 == 1: e.look = "g3c"
			look_i += 1
		if e.look != "":
			e.nm = LOOK_NM[e.look]
			e.f = f.duplicate()
			e.f.erase("dash")  # their own move instead
			if e.look == "g3c": e.f.shield = 1
	return e

func queue(s: String) -> void:
	var L: float = lock
	for i in s.length():
		var side := 1 if i % 2 else -1
		spawnQ.append({k = s[i], d = i * 22 + 6, x = L + W + 30 if side > 0 else L - 30, y = rnd(TOP + 12, BOT - 12)})

const BACKUP := 6  # a fight brings no more than these, so nobody can farm points here
const BACKUP_GAP := 300  # frames with too little company before the next one comes
var helpN := 0  # come so far
var helpT := 0

# the boss is never left alone for long in phase 2: one fan at a time runs in to help him
func backup(_e: Ent) -> void:
	if helpN >= BACKUP or not spawnQ.is_empty() or foes.filter(func(o): return o.hp > 0 and not is_boss(o)).size() >= 2:
		helpT = 0
		return
	helpT += 1
	if helpT < BACKUP_GAP: return
	helpT = 0
	queue("gsgksg"[helpN])
	spawnQ[-1].x = lock + W + 30 if helpN % 2 else lock - 30
	helpN += 1

func is_boss(e) -> bool:
	return e is Ent and e.f.get("boss", 0) == 1

func strike(a: Ent, ts: Array, reach: float, dmg: float, kd: bool, yr := 26.0) -> void:
	for t in ts:
		if a.hs.has(t):
			continue
		var dx: float = (t.x - a.x) * a.face
		if dx < -12 or dx > reach:
			continue
		if absf(t.y - a.y) > yr:
			continue
		if absf(t.z - a.z) > 60:
			continue
		if hit(a, t, dmg, kd, a.face * (5 if kd else 3)):
			a.hs[t] = true

func hit(a, t: Ent, dmg: float, kd: bool, kb: float) -> bool:
	if t.inv > 0 or t.state == "dead":
		return false
	if t.state == "down" and t.z <= 0 and t.vz <= 0 and t.t > 6:
		return false
	var ouch := ""  # what he cries if this blow spoils his own trick
	# a kick from a standing jump only staggers, unless he was already reeling
	if jump_hit and not P.dj and t.state != "hurt":
		kd = false
	if t.state == "preen" and a == P:
		dmg *= 1.5
		t.gcd = 300
		fx.append({k = "txt", s = "ผมเสียทรง!!", x = t.x, y = t.y, z = 170.0, t = 0})
		ouch = "4.12"
	if t.state == "frozen" and a is Ent and a == P and P.state != "sp":
		dmg *= 2
		kd = true
		t.pois = 999
		t.state = "hurt"  # before the splinters fly, so a chain of frozen foes can't loop back to him
		shatter(t)
	if t.state == "shield" and a == P and hotT <= 0 and int(sign(kb)) == -t.face:
		if P.state in ["atk", "patk", "dashatk", "jump"]:  # from the front: bounces off
			P.vx = 0
			P.x -= sg1(kb) * 9
			t.hf = 3
			t.ns += 1
			hitstop = 4
			shake = maxf(shake, 3)
			matSnd("keg", .9)
			fx.append({k = "hit", x = t.x + t.face * 26, y = t.y, z = 70.0, t = 0})
			fx.append({k = "txt", s = "กันไว้ได้! เตะ %s ให้แตก!" % kb_name("k"), x = t.x, y = t.y, z = 165.0, t = 0})
			if t.ns >= 3:  # punched the shield enough: he answers with a slide, the coach with a punch
				setst(t, "atk" if t.look == "g3c" else "slide")
			return true
		if P.state in ["kick", "cpunch"] or P.state == "throw" or P.state == "idle" or P.state == "walk":
			kd = true
			dmg *= 1.3
			matSnd("keg", 1.0)
			fx.append({k = "txt", s = "กระดานแตก!!" if t.look == "g3c" else "โล่แตก!!", x = t.x, y = t.y, z = 165.0, t = 0})
			ouch = "6.5" if t.look == "g3c" else "4.9"
	if t.state == "groggy":
		return injuryHit(t, dmg, kb) if a == P else false
	if a is Ent and a == P and hotT > 0 and t != P:
		dmg *= 1.5
		if not is_boss(t) and not iron.hitting and not P.state in ["grab", "sp"] and not (P.state == "atk" and P.combo < 2):  # hot-headed: the end of a combo and every kick send minions flying into each other
			kd = true
			kb = sg1(kb) * 7
			if hasPower("burn"): setBurn(t, 150)
			t.thrown = true
	if t == P and P.state == "parry":
		var perfect := P.t <= 10
		tipDone("g")
		P.vx = sign(kb) * 2
		if perfect:
			P.pp = true
			P.t = 0
			P.pcd = 0
			P.inv = 12
			hitstop = 9
			shake = maxf(shake, 5)
			meter = minf(100, meter + 14)
			swell += .06
			fx.append({k = "ring", x = P.x, y = P.y, t = 0, s = .5, col = "#bfe9ff"})
			fx.append({k = "txt", s = "ปัด!!", x = P.x, y = P.y, z = 150.0, t = 0})
			snd(1250, .12, "square", .05)
			snd(620, .18, "triangle", .05)
			if a is Ent and a != P and a.f.size() > 0 and absf(a.x - P.x) < 160 and a.state != "down":
				setst(a, "hurt")
				a.t = -30 if is_boss(a) else -46
				a.vx = -sign(kb) * 4
				a.hf = 8
				fx.append({k = "txt", s = "เสียหลัก!", x = a.x, y = a.y, z = 140.0, t = 0})
			return true
		dmg = round(dmg * .3)
		P.hp = maxf(1, P.hp - dmg)
		P.hf = 4
		thud(.5)
		fx.append({k = "txt", s = "กัน", x = P.x, y = P.y, z = 140.0, t = 0})
		return true
	if a is Ent and a != P and a.rage > 0 and (si == 1 or si == 3 or a.k == "h"):  # ordered in by the glasses fan or the cheer leader: hits harder
		dmg *= 1.25
	if t == P and kd and hasPower("cat") and P.hp > dmg * .5:  # a cat always lands on its feet
		kd = false
		fx.append({k = "txt", s = "ลงสี่ขา!!", x = P.x, y = P.y, z = 170.0, t = 0})
	if t == P and armoured(P) and P.hp > dmg:
		kd = false
		dmg *= .6
	dmg = round(dmg * ((.3 if hasPower("heal") else .5) if t == P and hotT > 0 else 1.0))
	if t != P and t.k == "B" and not t.fin and t.hp - dmg <= 0:
		if t.ph == 1:  # never skips phase 2, however hard the blow
			dmg = maxf(0, t.hp - 10)
		else:
			comboG = G
			startInjury(t)
			return true
	if t == P:
		var was := meter  # getting hit feeds the anger too
		meter = minf(100, meter + 8)
		if meter >= 100 and was < 100:
			fx.append({k = "txt", s = "แค้นนี้ต้องชำระ!!", x = P.x, y = P.y, z = 170.0, t = 0})
		st_taken += minf(dmg, t.hp)
	if t == P and dmg >= P.hp and bird.rise(P): return true
	t.hp = maxf(0, t.hp - dmg)
	t.hf = 6
	if t == P and P.carry != null:
		dropObj()
	if t == P and P.wpn != null and (kd or t.hp <= 0):
		dropWpn(false)
	if t == P and P.gv != null:
		if P.gv.state == "held":
			setst(P.gv, "hurt")
		P.gv = null
	var mine: bool = a == P and P.state == "atk"
	punchP = 1.0 + .08 * P.combo if mine else 1.0
	fx.append({k = "hit", x = t.x - sign(kb) * 12, y = t.y, z = t.z + 62 * t.sc, t = 0, b = (1.9 if P.combo == 2 else (1.5 if beat else 1.2)) if mine else 1.0})
	if a == P:
		meter = minf(100, meter + (1 if P.state == "sp" or iron.hitting else 6))  # a super must not refill itself
		if not iron.hitting: addSp(1.0 if P.state == "sp" else 3.0 + minf(2, comboN * .2))
		score += int(dmg * 10)
		lastFoe = t
		lastT = 160
		comboN = comboN + 1 if G - comboG < 75 else 1
		comboG = G
		st_combo = maxi(st_combo, comboN)
		nHit += 1
		var teased := t.say != ""
		if voE == t: voStop()  # shut him up
		if teased and not is_boss(t):
			t.say = ""
		if t.mouthy:
			t.mouthy = false
			meter = minf(100, meter + 10)
			shout({k = "txt", s = "ปากดีนัก!", x = t.x, y = t.y, z = 175.0, t = 0})
		if t.hp <= 0 and not is_boss(t):
			if teased or randf() < .3: sorry(t)
		elif t.k == "B" and randf() < .16 and t.sayT <= 0:
			talk(t, pick(EXCUSE), 80)
		if comboN >= 5:
			swell += .015
		if comboN >= 5 and comboN % 5 == 0:
			roar(.55 + minf(.4, comboN * .02))
	if a is Ent and a == P and is_boss(t) and t.hp > 0:  # bosses stay up until enough damage has built up
		t.pois += dmg
		if kd and P.state != "sp" and not prop_hit and t.pois < (45 if t.k == "M" else 60):
			kd = false
			kb *= 1.6
			t.cd = minf(t.cd, 16)
			fx.append({k = "dust", x = t.x, y = t.y, t = 0})
		if kd: t.pois = 0
	var hugged: bool = t == P and P.state == "caught" and not kd and t.hp > 0
	# the hero hit from behind lurches forward instead of turning round
	var broken: bool = t == P and P.state == "charge" and not kd and t.hp > 0
	if broken:
		P.stun = CHARGE_STUN
		heldA = -999  # the button has to be let go first
		fx.append({k = "txt", s = "ชาร์จหลุด! มึน!", x = P.x, y = P.y, z = 165.0, t = 0})
		snd(220, .3, "sawtooth", .05)
		if autotest: move_count["charge_broken"] = int(move_count.get("charge_broken", 0)) + 1
	var from_back: bool = t == P and not kd and t.hp > 0 and kb != 0 and int(sign(kb)) == P.face
	if t == P:
		P.hk = "hurt_back" if from_back else ("hurt_hi" if dmg >= 10 else "hurt")
	if not hugged and not from_back:
		t.face = -1 if kb > 0 else 1
	if ouch != "" and t.hp > 0: quip(t, [ouch], [], 60, 2)
	elif t == P and a is Ent and a != P and not is_boss(a) and a.hp > 0 and P.hp > 0 and not hugged:
		# "I played the ball!": he runs in, floors the player and pleads with the referee, who often lets it go
		if a.state == "slide" and si == 1 and randf() < .3: quip(a, ["5.3"], [PLAYED_BALL], 60, 2)
		elif a.state in RUN_FOULS or (a.state == "smash" and randf() < .5): played_ball(a)
		elif randf() < .25 and a.ucd <= 0: quip(a, VO_HIT)
	stand_feels(t)
	grunt_hit(t, kd, kb)
	if t == P and (kd or t.hp <= 0):
		P.hb = null
	if t != P and t.hp <= 0:
		leader_down(t)
	if hugged:  # held in a bear hug: hits land but don't free him
		shake = maxf(shake, 3)
		thud(.75)
	elif t.hp <= 0 or kd:
		setst(t, "down")
		t.ns = 0
		t.vz = 6.5
		# a foe who will get up again lands closer, within reach of a stomp
		t.vx = kb * (.8 if a == P and t.hp > 0 and not t.thrown else 1.2)
		# the wave's last KO gets a lighter freeze, so clearing a wave doesn't read as a hitch
		var last := t != P and t.hp <= 0 and spawnQ.is_empty() and foes.filter(func(o): return o.hp > 0).is_empty()
		var boss_ko: bool = t.k == "B" and t.hp <= 0  # the blow the whole stage was for: hold it longest
		shake = maxf(shake, 16.0 if boss_ko else (3.0 if last else 7.0))
		hitstop = 16 if boss_ko else (2 if last else (8 if mine else 5))
		thud(1.25)
		if t == P:
			rumble(.8, .3)
		elif boss_ko:
			rumble(1.0, .6)
		elif a == P:
			rumble(.45, .15)
		if a == P:
			swell += .1 if t.hp <= 0 else .05
		elif t == P:
			swell += .04
	elif t == P and not broken and (hotT > 0 or armoured(P)) and P.state != "down":  # too angry to flinch
		thud(.75)
		shake = maxf(shake, 3)
	elif t.state == "rewind" and a == P and preed.holds(t):  # it takes a few to break off the check
		thud(.8)
		hitstop = 4
	elif t.state == "header" and a == P:  # too hard-headed to be stopped by a light punch
		thud(.75)
	elif t.state == "trio" and not trio_ready:  # the trio shrugs off light hits while closing in
		t.hf = 6
		thud(.75)
	else:
		if t.state == "rewind": preed.spoil(t)
		setst(t, "hurt")
		t.vx = kb
		shake = maxf(shake, 3)
		hitstop = 4 + mini(3, comboN / 6) if a == P else 3  # the longer the combo, the heavier each blow
		thud(.95 if dmg >= 13 else .75)
		if t == P: rumble(.5, .18)
		elif a == P and dmg >= 13: rumble(.3, .1)
	return true

# stage 4: when the one giving orders goes down, the others lose heart
func leader_down(t: Ent) -> void:
	if t.look == "g2c":  # stage 2: no more chanting, so the others calm down
		if foes.any(func(o): return o != t and o.rage > 0):
			for o in foes:
				o.rage = 0
			fx.append({k = "txt", s = "เสียงเชียร์เงียบ!", x = t.x, y = t.y, z = 160.0, t = 0})
		return
	if t.look != "g4d":
		return
	for o in foes:
		if o != t and o.hp > 0 and o.look in ["g4b", "g4c"]:
			o.dmg *= .8
			o.rage = 0
	fx.append({k = "txt", s = "หัวหน้าล้มแล้ว!", x = t.x, y = t.y, z = 160.0, t = 0})

# ---- stomping: a foe lying at the player's feet, unless someone standing in front should be hit first
func stompTgt(p: Ent):
	if p.carry != null or p.z > 0:
		return null
	var best = null
	var bd := 60.0
	for e in foes:
		if e.state == "down":
			if e.z <= 0 and e.vz <= 0 and e.t > 8 and e.hp > 0 and e.ns < (1 if is_boss(e) else 3) and absf(e.y - p.y) < 20 and absf(e.x - p.x) < bd:
				bd = absf(e.x - p.x)
				best = e
		elif e.state != "dead" and absf(e.y - p.y) < 22 and (e.x - p.x) * p.face > -6 and (e.x - p.x) * p.face < p.h.reach:
			return null
	return best

# what he shouts with it: nothing to do with what the foe said, just the joy of it
func stompCry(e: Ent) -> void:
	if e.ns == 1:
		var q := randf()
		stompWay = "line" if q < .3 else ("cry" if q < .6 or is_boss(e) else "n")
	var from: Array = [STOMP_N[mini(e.ns, 3) - 1]] if stompWay == "n" else (STOMP_LINE if stompWay == "line" else STOMP_CRY)
	if stompWay == "line" and e.ns > 1: return
	var fresh := from.filter(func(i): return not i in voLast)
	if voE == P: voStop()  # the next word takes over from the last
	sayLine(P, pick(fresh if not fresh.is_empty() else from), 2)

func stompHit(e: Ent) -> void:
	e.ns += 1
	stompCry(e)
	nStomp += 1
	var fin := e.ns >= 3
	var dmg: float = round(P.h.dmg * (1.2 if fin else .8))
	e.hp = maxf(1.0 if is_boss(e) else 0.0, e.hp - dmg)  # a boss has to be finished with a real hit
	e.hf = 6
	e.t = 12 if e.hp <= 0 else (maxi(e.t, 70) if fin else mini(e.t, 50))  # winded: stays down a little longer
	fx.append({k = "hit", x = e.x, y = e.y, z = 18.0, t = 0})
	for sd in [-1, 1]:
		fx.append({k = "dust", x = e.x + sd * 26, y = e.y + 2, t = 0})
	fx.append({k = "txt", s = "จมดิน!!" if fin or e.hp <= 0 else "กระทืบ!", x = e.x, y = e.y, z = 150.0, t = 0})
	meter = minf(100, meter + 5)
	score += int(dmg * 10)
	lastFoe = e
	lastT = 160
	comboN = comboN + 1 if G - comboG < 75 else 1
	comboG = G
	st_combo = maxi(st_combo, comboN)
	shake = maxf(shake, 9.0 if fin else 6.0)
	hitstop = 6 if fin else 4
	thud(1.25)
	stand_feels(e)
	grunt_hit(e, true)
	swell += .04
	if e.hp <= 0:
		if randf() < .5: sorry(e)
		leader_down(e)

func goal(msg: String) -> void:
	goalT = 130
	goalMsg = msg
	whistle()
	roar(1.0)
	swell += .2
	for i in 40:
		fx.append({k = "cf", x = cam + rnd(80, W - 80), y = rnd(TOP, BOT), z = rnd(260, 420), vx = rnd(-2, 2), vz = rnd(-1, 3), col = pick(["#ffd23f", "#ffffff", "#ff5468", "#3dfcff"]), t = 0})

func speaking() -> bool:
	return G < voEnd and voP.playing

func voStop() -> void:
	voP.stop()
	voE = null
	voEnd = 0

# e speaks one recorded line; false if someone with something as important to say is still talking
func sayLine(e: Ent, id: String, prio := 0, bubble := true) -> bool:
	if G < voEnd and prio <= voPr:
		return false
	voStop()
	var st: AudioStream = SFX["v" + id]
	var pt := 1.0 + clampf(e.oy, -14, 14) * .004  # each foe a slightly different voice
	var n := int(st.get_length() / pt * 60) if st != null else 66
	if bubble: talk(e, VO[id], n + 24)
	voE = e
	voPr = prio
	voEnd = G + n
	voLast.push_front(id)
	if voLast.size() > 7: voLast.pop_back()
	if autotest: move_count["vo" + id] = int(move_count.get("vo" + id, 0)) + 1
	if st != null and not muted and volOf("v_voice") > 0:
		voP.stream = st
		voP.volume_db = linear_to_db(volOf("v_voice") * 1.5)
		voP.pitch_scale = pt
		voP.play()
	return true

# one of several recorded lines, or a written one when nobody can be heard over the current speaker
func quip(e: Ent, ids: Array, written := [], n := 110, prio := 0) -> void:
	var fresh := ids.filter(func(i): return not voLast.has(i))
	if not fresh.is_empty() and sayLine(e, pick(fresh), prio): return
	if not written.is_empty():
		talk(e, pick(written), n)

func played_ball(e: Ent) -> void:
	talk(e, PLAYED_BALL, 90)
	if randf() < .4:
		whistle()
		fx.append({k = "txt", s = pick(["ไม่ฟาวล์! เล่นต่อ!", "โดนบอลก่อน! เล่นต่อ!", "กรรมการมองไม่เห็น!"]), x = P.x, y = P.y, z = 205.0, t = 0})
	if autotest: move_count["played_ball"] = int(move_count.get("played_ball", 0)) + 1

# ---- the statistics guru's hologram: hangs over his shoulder and argues. It hurts nobody and nothing touches it;
# e.ucd is how long it stays, e.uy its eased distance from him.
func stand_on(e: Ent) -> bool:
	return e.k == "t" and e.ucd > 0

# the uncle's television drops out of the sky and floats at his shoulder; harmless like the hologram.
# e.tvz is how far it is above the height it floats at
func tvFall(e: Ent) -> void:
	if e.tvz <= 0 and e.tvv == 0: return
	e.tvv -= 1.5
	e.tvz += e.tvv
	if e.tvz > 0: return
	e.tvz = 0
	var hard := e.tvv < -12
	e.tvv = 6.0 if hard else 0.0
	if hard:
		thud(1.0)
		matSnd("bin", .5)
		shake = maxf(shake, 4)
		for sd in [-1, 1]: fx.append({k = "dust", x = e.tvx + sd * 24, y = e.y, t = 0})

func tvFollow(e: Ent) -> void:
	var to := clampf(e.x + (90 if e.x > P.x else -90), cam + 64, cam + W - 64)  # on the far side of him, away from the fight
	var cross := absf(to - e.tvx) > 40  # changing sides: up and over the heads first
	if e.mood >= 0 and (not cross or e.tvh > 125): e.tvx += clampf((to - e.tvx) * .06, -5, 5)
	var up := 150.0 if cross else TV_UP
	for o in [P] + foes:
		if o.hp > 0 and absf(o.x - e.tvx) < 74: up = maxf(up, minf(196, e.y - o.y + 142 + o.z))
	e.tvh = lerpf(maxf(e.tvh, TV_UP), up, .16)
	if e.tvz <= 0 and e.tvv == 0 and e.mood > 0: e.tvv = 5.5  # jumps for joy
	if e.tvz > 0 or e.tvv > 0:
		e.tvv -= .8
		e.tvz += e.tvv
		if e.tvz <= 0:
			e.tvz = 0
			e.tvv = 0
	e.uy = e.tvx - e.x

func standX(e: Ent) -> float:
	return e.tvx if e.look == "gtv" else e.x + e.uy * 1.4

func upStand(e: Ent) -> void:
	if e.look == "gtv":
		if e.state != "stats": tvFollow(e)
		else: e.uy = e.tvx - e.x
	else: e.uy = lerpf(e.uy, -e.face * 50.0, .1)
	if e.hp <= 0:
		stand_gone(e)
		return
	if e.mood != 0:
		e.mood -= signi(e.mood)
		if e.mood > 0 and e.mood % 12 == 0:
			burst(standX(e) + rnd(-34, 34), e.y, 140 + rnd(0, 30), 4, ["#7ff6ff", "#ffffff", "#ffd23f"], 2.6)
	elif not e.state in ["down", "stats"]:
		var beat := (STAND_BEAT * STAND_N - e.ucd) % STAND_BEAT
		if beat == (50 if e.look == "gtv" and e.ucd > STAND_BEAT * (STAND_N - 1) else 8):  # the set has to land first
			var st: Array = pick(TV_LINES) if e.look == "gtv" else stat_line()
			talk(e, st[0], STAND_BEAT - 14)
			e.ty = st[1]
		elif beat == 34 and e.ty != "":
			fx.append({k = "txt", s = e.ty, x = e.x + e.uy, y = e.y, z = 225.0, t = 0})
			snd(880, .08, "square", .025)
	if e.ucd == 1: stand_gone(e, false)

# somebody was just hit: every hologram on the pitch cheers when it is the player, and panics when it is its owner
func stand_feels(t: Ent) -> void:
	for e in foes:
		if not stand_on(e) or e.hp <= 0: continue
		if t == P:
			if e.mood == 0:
				talk(e, pick(TV_CHEER if e.look == "gtv" else STAND_CHEER), 54)
				snd(660, .1, "square", .03)
				snd(990, .16, "square", .03)
			if e.mood >= 0: e.mood = 60
		elif t == e:
			if e.mood >= 0: talk(e, pick(TV_PANIC if e.look == "gtv" else STAND_PANIC), 44)
			e.mood = -46
		else: continue
		e.ty = ""  # the claim he was making is forgotten
		if autotest:
			var m := "stand_cheer" if t == P else "stand_panic"
			move_count[m] = int(move_count.get(m, 0)) + 1

# broken: the owner is beaten and the picture falls to pieces; otherwise it is simply switched off
func stand_gone(e: Ent, broken := true) -> void:
	if e.look == "gtv":
		tvGone(e, broken)
		return
	fx.append({k = "stand", x = e.x + e.uy * 1.4, y = e.y, z = 64.0, t = 0, n = 90 if broken else 20, f = e.face, br = broken})
	e.ucd = 0
	e.mood = 0
	if broken:
		snd(420, .5, "sawtooth", .04)
		snd(1500, .3, "square", .02)
		for i in 5: burst(e.x + e.uy * 1.4 + rnd(-30, 30), e.y, 60 + i * 18, 5, ["#7ff6ff", "#2fc4e0", "#ffffff"], 3.4)
	if autotest: move_count["stand_gone"] = int(move_count.get("stand_gone", 0)) + 1

func tvGone(e: Ent, broken: bool) -> void:
	e.ucd = 0
	e.mood = 0
	fx.append({k = "tv", x = e.tvx, y = e.y, z = e.tvz + maxf(e.tvh, TV_UP), t = 0, n = 120 if broken else 40, br = broken, bang = false})
	if not broken: snd(500, .2, "triangle", .04)
	if autotest: move_count["stand_gone"] = int(move_count.get("stand_gone", 0)) + 1

# it shakes and smokes for a moment, then goes up
func tvBang(f: Dictionary) -> void:
	f.bang = true
	flash("#fff2c0", 8)
	shake = maxf(shake, 16)
	hitstop = maxi(hitstop, 5)
	thud(1.4)
	matSnd("keg", 1.0)
	matSnd("cooler", .9)
	snd(60, .5, "triangle", .1)
	rumble(.8, .35)
	burst(f.x, f.y, f.z + 40, 26, FIRE_COLS, 9.0)
	burst(f.x, f.y, f.z + 40, 18, ["#dff4ff", "#9fd8ff", "#d8322c", "#3a3a3e"], 10.0)
	fx.append({k = "ring", x = f.x, y = f.y, t = 0, s = 1.1, col = "#ffb03a"})
	fx.append({k = "txt", s = "ตู้ม!!", x = f.x, y = f.y, z = f.z + 100, t = 0})
	if autotest: move_count["tv_bang"] = int(move_count.get("tv_bang", 0)) + 1

# a claim and its figure; about half of them are about how the player is really doing
func stat_line() -> Array:
	var mine := []
	if nSw >= 8:
		var acc := roundi(nLand * 100.0 / nSw)
		mine.append(["พี่ออกอาวุธ %d ที โดนแค่ %d%% เองนะ" % [nSw, acc], "%d%%" % acc] if acc < 70 else ["พี่ออกอาวุธโดน %d%%... แต่คู่แข่งอ่อน!" % acc, "%d%%" % acc])
	if st_taken >= 20: mine.append(["พี่เสียเลือดไปแล้ว %d แต้ม ผมจดไว้" % roundi(st_taken), "-%d" % roundi(st_taken)])
	if st_combo >= 2: mine.append(["คอมโบสูงสุดพี่แค่ %d ค่าเฉลี่ยลีกสูงกว่านี้" % st_combo, "%d HIT" % st_combo])
	return pick(mine) if not mine.is_empty() and randf() < .5 else pick(STATS)

# begging, at the moment he is beaten
func sorry(e: Ent) -> void:
	if e.k == "t":
		talk(e, "ทีวี... ยังผ่อนไม่หมดเลย..." if e.look == "gtv" else "กลุ่มตัวอย่าง... น้อยเกินไป...", 90)
		return
	var own: String = VO_OWN_KO.get(foeKey(e), "")
	quip(e, [own] if own != "" and randf() < .6 else VO_KO, SORRY, 60, 1)

func talk(e: Ent, s: String, n := 110) -> void:
	if voE == e: voStop()
	e.say = s
	e.sayT = n

# ---- the boss is beaten: the whistle goes, his helpers drop, and he stands there dazed for five seconds
func startInjury(e: Ent) -> void:
	e.hp = 1
	setst(e, "groggy")
	e.vx = 0
	injT = INJ_T
	injN = 0
	spawnQ = []
	haz = []
	balls = []
	phase_t = 0
	for o in foes:
		if o != e and o.hp > 0:
			if P.gv == o: P.gv = null
			o.hp = 0
			o.inv = 0
			setst(o, "down")
			o.vz = 6
			o.vx = sg1(o.x - e.x) * 4
	P.hb = null
	P.stun = 0
	if P.state in ["caught", "grab"]: setst(P, "idle")
	whistle()
	roar(1.0)
	hitstop = 14
	shake = 14
	if autotest: move_count["injury"] = int(move_count.get("injury", 0)) + 1

# free hits during injury time; once the clock is up the next one sends him flying
func injuryHit(e: Ent, dmg: float, kb: float) -> bool:
	injN += 5 if dmg >= 20 else 1
	nHit += 1
	comboN = comboN + 1 if G - comboG < 75 else 1
	comboG = G
	st_combo = maxi(st_combo, comboN)
	score += 100
	e.hf = 5
	e.face = -1 if kb > 0 else 1
	swell += .02
	fx.append({k = "hit", x = e.x - sign(kb) * 12 + rnd(-14, 14), y = e.y, z = rnd(60, 120), t = 0})
	if injT > 0:
		shake = maxf(shake, 4)
		hitstop = 2
		thud(.95)
		if injN % 6 == 0: talk(e, pick(EXCUSE), 70)
	else:
		lastPunch(e, kb)
	return true

func lastPunch(e: Ent, kb: float) -> void:
	e.fin = true
	e.hp = 0
	e.say = ""
	setst(e, "down")
	e.vz = 12
	e.vx = sg1(kb) * 11
	injT = 0
	hitstop = 16
	slowT = 75
	shake = 18
	thud(1.25)
	grunt_hit(e, true)
	roar(1.0)
	fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.6, col = "#ffd23f"})
	fx.append({k = "txt", s = "ส่งกลับห้องแต่งตัว!!", x = clampf(P.x, cam + 150, cam + W - 150), y = P.y, z = 190.0, t = 0})

# how much anger is left after this stage, for the receipt
func heatLeft() -> int:
	return clampi(int(62 - nHit * .14 - nStomp * .5 - nBroke * .6 - nThrow * .6), 3, 45)

# Stage grade from time, damage taken and best combo (S best). Bonus points go to the score.
func calcGrade() -> void:
	var pts := 0
	var secs := stage_frames / 60.0
	pts += 2 if secs < 290 else (1 if secs < 390 else 0)
	pts += 2 if st_taken < 90 else (1 if st_taken < 220 else 0)
	pts += 2 if st_combo >= 10 else (1 if st_combo >= 6 else 0)
	grade = "S" if pts >= 5 else ("A" if pts >= 3 else ("B" if pts >= 1 else "C"))
	# speed and combos can't hide a beating (a full health bar is 110)
	if st_taken > 720: grade = "C"
	elif st_taken > 430 and grade != "C": grade = "B"
	elif st_taken >= 140 and grade == "S": grade = "A"
	grade_bonus = {"S": 5000, "A": 3000, "B": 1000, "C": 0}[grade]
	score += grade_bonus
	if autotest:
		test_log.append("stage %d grade %s (%.0fs, taken %d, combo %d)" % [si + 1, grade, secs, st_taken, st_combo])

func die(e: Ent) -> void:
	score += 3000 if is_boss(e) else 300
	for o in foes:  # the armchair coach takes it badly
		if o != e and o.look == "gkc" and o.hp > 0 and o.z == 0 and o.state in ["idle", "walk"] and not is_boss(e) and randf() < .6:
			setst(o, "despair")
			talk(o, pick(COACH_DESPAIR), 80)
	if is_boss(e) or randf() < .1:
		items.append({x = clampf(e.x, room_x0() + 40, room_x0() + room_w() - 40), y = clampf(e.y, TOP + 6, BOT), t = 0, k = pick(ITEM_KINDS)})
	if is_boss(e):
		swell += .25
		roar(1.0)
		snd(70, .6, "sawtooth", .07)
		for i in 46:
			fx.append({k = "cf", x = e.x, y = e.y, z = 80.0, vx = rnd(-5, 5), vz = rnd(4, 11), col = pick(["#ffd23f", "#ffffff", "#ff5468", "#3dfcff"]), t = 0})

func fall(e: Ent) -> void:
	if e.z > 0 or e.vz > 0:
		e.z += e.vz
		e.vz -= .6
		e.x += e.vx
		if e.z <= 0:
			e.z = 0
			e.vz = 0
			e.vx = 0
			shake = maxf(shake, 3)
			play(SFX[pick(["fall1", "fall2"])], 1.0 if is_boss(e) else .8, rnd(.9, 1.1) * (.85 if is_boss(e) else 1.0))

func busy() -> int:
	var n := 0
	for e in foes:
		if e.state == "atk" or e.state == "dash":
			n += 1
	return n

# ---------------------------------------------------------------- player
const CHAIN_T := 36  # frames after a blow in which the next one still belongs to the same combo
const LAUNCH_VZ := 9.5  # how hard the uppercut lifts a foe (the volley meets him near the top)
const BEAT_DMG := 1.35  # a punch thrown in rhythm: one press, just as the last one lands (mashing works as before, without this)
var beat := false  # this punch came in rhythm
var beatN := 0  # presses since the last punch started
var beatAt := 0  # and when the first of them came
var punchP := 1.0  # each blow of the combo sounds a little higher
var chainHit := false  # the last blow of the combo landed
const BUF_T := 12  # frames an early press is remembered
var buf := ""
var bufT := 0
var jump_hit := false  # true while a jump kick is landing

# ---- teaching: one move at a time, each until it has been done a few times
# ---- the charged punch: hold the punch button, let go. Below the third level it is only a harder punch; the third
# sends them flying. A blow that lands while he gathers strength breaks it and leaves him dazed.
const CHARGE_HOLD := 13  # frames the button must be held before he starts to gather strength
const CHARGE_AT := [18, 46, 80]  # frames at which each level is reached
const CHARGE_DMG := [1.6, 2.4, 5.5]
const CHARGE_STUN := 75
const CHARGE_COL := ["#ffd23f", "#ff8a2a", "#ff3a1a"]
const CHARGE_TXT := ["หมัดหนัก!", "หมัดเดือด!!", "หมัดล้างแค้น!!!!"]
var heldA := 0  # frames the punch button has been down

func chargeLv(p: Ent) -> int:
	if p.state == "cpunch": return p.cl
	if p.state != "charge": return 0
	var n := 0
	for a in CHARGE_AT:
		if p.t >= a: n += 1
	return n

func canCharge(p: Ent) -> bool:
	return heldA >= CHARGE_HOLD and p.wpn == null and p.carry == null and p.z <= 0 and p.stun <= 0 and injT <= 0

func chargeStep(p: Ent, mx: int, my: int) -> void:
	if mx != 0: p.face = mx
	p.x += mx * p.h.spd * .45
	p.y += my * p.h.spd * .35
	walkD = walkD + p.h.spd * (.45 if mx != 0 else .35) if mx != 0 or my != 0 else 0.0  # he gets up and really steps
	var lv0 := chargeLv(p)
	if p.t in CHARGE_AT:
		fx.append({k = "ring", x = p.x, y = p.y, t = 0, s = .35 + .3 * lv0, col = CHARGE_COL[lv0 - 1]})
		burst(p.x, p.y, 30, 5 + 5 * lv0, ROCK_COLS, 4.0 + lv0)
		shake = maxf(shake, 3.0 * lv0)
		snd(330 * lv0, .16, "square", .04)
		snd(495 * lv0, .22, "triangle", .05)
		rumble(.2 * lv0, .15)
		if lv0 == 3:
			flash("#ff9a4a", 7)
			roar(.6)
			fx.append({k = "txt", s = "เต็มแม็กซ์!!", x = p.x, y = p.y, z = 178.0, t = 0})
	elif p.t % 9 == 0:
		snd(90 + minf(p.t, 90) * 3, .1, "sawtooth", .012 + .006 * lv0)
		if lv0 > 0: burst(p.x + rnd(-30, 30), p.y, 4, lv0, ROCK_COLS, 2.0 + lv0)
	if lv0 == 3: shake = maxf(shake, 1.6)
	if not keys.get("a", false):
		heldA = 0
		if lv0 == 0:  # let go too early: an ordinary cross
			p.combo = 1
			p.la = 0
			setst(p, "atk")
			whoosh(.8)
			return
		p.cl = lv0
		p.la = CHAIN_T
		setst(p, "cpunch")
		if autotest: move_count["charge%d" % lv0] = int(move_count.get("charge%d" % lv0, 0)) + 1
		whoosh(1.4)
		mark("crack", p.x, p.y, 30.0 + 26 * lv0)
		for sd in [-1, 1]: fx.append({k = "dust", x = p.x - p.face * 20 + sd * 10, y = p.y, t = 0})

# he shoots forward behind his fist and everyone in the way goes flying
func chargePunch(p: Ent) -> void:
	var run := 9 + 3 * p.cl
	if p.t <= run and (p.cl == 3 or p.hs.is_empty()):  # only the full one runs on through them
		p.x += p.face * (7.0 + 2.4 * p.cl) * (1.0 - .6 * p.t / float(run))
		if p.t % 2 == 0:
			trail.push_front({x = p.x, y = p.y, z = 0.0, k = tumFrame(p), f = p.face})
			if trail.size() > 4: trail.pop_back()
	if p.t >= 2 and p.t <= run + 3:
		var before: Array = p.hs.keys()
		if p.cl == 3:
			for e in foes:
				if is_boss(e) and not p.hs.has(e) and G - e.flG > 600:  # a full charge floors even a boss, once in a while
					e.pois = 99
					e.flG = G
		strikeP(p, p.h.reach + 6 + 8 * p.cl, p.h.dmg * CHARGE_DMG[p.cl - 1], p.cl == 3, 30.0)
		var got := p.hs.keys().filter(func(o): return not before.has(o) and o in foes)
		for e in got:
			if e.state == "down" and p.cl == 3:  # a full charge sends even the boss
				e.thrown = true
				e.wl = p.cl
				e.vx = p.face * (15.0 + 4.0 * p.cl)
				e.vz = 5.0
			burst(e.x, e.y, 70, 6 + 5 * p.cl, FIRE_COLS, 6.0 + p.cl)
		if not got.is_empty() and before.filter(func(o): return o in foes).is_empty():  # the first one takes the full weight
			var c: Ent = got[0]
			hitstop = maxi(hitstop, [6, 8, 18][p.cl - 1])
			shake = maxf(shake, [5.0, 8.0, 20.0][p.cl - 1])
			thud(1.4)
			thud(1.2)
			snd(55, .4, "triangle", .09)
			rumble(.4 + .2 * p.cl, .2 + .1 * p.cl)
			roar(.4 + .25 * p.cl)
			fx.append({k = "txt", s = CHARGE_TXT[p.cl - 1], x = c.x, y = c.y, z = 176.0, t = 0})
			fx.append({k = "ring", x = c.x, y = c.y, t = 0, s = .4 + .35 * p.cl, col = CHARGE_COL[p.cl - 1]})
			mark("crack", c.x, c.y, 40.0 + 40 * p.cl)
			if p.cl == 3:
				flash("#fff2c0", 9)
				slowT = 26
				for e in foes:  # the shock wave takes the feet from under those standing close
					if not p.hs.has(e) and e.hp > 0 and not is_boss(e) and absf(e.x - c.x) < 130 and absf(e.y - c.y) < 50 and hit(p, e, p.h.dmg * 1.2, true, sg1(e.x - c.x) * 5):
						p.hs[e] = true
						if e.state == "down":
							e.thrown = true
							e.wl = 2
							e.vx = sg1(e.x - p.x) * 20.0
							e.vz = 5
	if p.t == run + 3:
		nSw += 1
		if not p.hs.is_empty(): nLand += 1
	if p.t >= run + 16:
		setst(p, "idle")

func wallSplat(e: Ent) -> void:
	var right := e.x > cam + W / 2.0
	e.x = cam + W - 52 if right else cam + 52
	e.stk = 10 + 6 * e.wl
	e.vx = 0
	e.vz = 0
	e.hf = 8
	if e.hp > 0: e.hp = maxf(1, e.hp - 4 * e.wl)
	fx.append({k = "glass", x = e.x + (46 if right else -46), y = e.y, z = e.z + 66, t = 0, n = 70, s = 60.0 + 38 * e.wl, d = -1 if right else 1, seed = randi() % 1000})
	if not foes.any(func(o): return o != e and o.stk > 0): fx.append({k = "txt", s = "แปะ!!", x = e.x + (-60 if right else 60), y = e.y, z = e.z + 120, t = 0})
	burst(e.x, e.y, e.z + 50, 8 + 6 * e.wl, ["#ffffff", "#dff4ff", "#9fd8ff"], 6.0 + e.wl)
	hitstop = maxi(hitstop, 4 + 3 * e.wl)
	shake = maxf(shake, 12.0 + 4 * e.wl)
	thud(1.4)
	matSnd("cooler", 1.0)
	rumble(.8, .3)
	roar(.7)
	if autotest: move_count["splat"] = int(move_count.get("splat", 0)) + 1

func armoured(p: Ent) -> bool:
	return p.state == "cpunch" and p.cl == 3

# ---- the kicks that belong to a combo: J K = knee in the stomach, J J K (or J K K) = sent flying into the others,
# J J J K = the uppercut's victim is volleyed out of the air
func chainKick(p: Ent) -> String:
	if p.la >= CHAIN_T or not chainHit or p.wpn != null or p.carry != null: return ""
	match p.combo:
		0: return "knee"
		1: return "send"
		2: return "volley" if airTgt(p) != null else ""
	return ""

func startChainKick(p: Ent) -> void:
	p.mv = chainKick(p)
	p.combo = 1  # after the knee both the uppercut and the long kick are open
	p.la = 0 if p.mv == "knee" else CHAIN_T
	chainHit = false
	p.cd = 12
	bufT = 0
	setst(p, "kick")
	if autotest: move_count["c_" + p.mv] = int(move_count.get("c_" + p.mv, 0)) + 1

func airTgt(p: Ent):
	for e in foes:
		if e.state == "down" and e.z > 8 and (e.x - p.x) * p.face > -24 and (e.x - p.x) * p.face < p.h.reach + 74 and absf(e.y - p.y) < 30:
			return e
	return null

# every blow of a combo takes a step after the foe the last one pushed back, or the second punch would miss
func stepIn(p: Ent) -> void:
	if p.combo == 0 and p.state == "atk": return
	var near := 999.0
	for e in foes:
		var dx: float = (e.x - p.x) * p.face
		if e.hp > 0 and not e.state in ["down", "dead"] and absf(e.y - p.y) < 26 and dx > 0: near = minf(near, dx)
	if near > 42 and near < p.h.reach + 46: p.x += p.face * minf(5.0, near - 42)

func onBeat(p: Ent, fin: bool) -> void:
	fx.append({k = "txt", s = "เป๊ะ!!" if fin else "เป๊ะ!", x = p.x + p.face * 46, y = p.y, z = 150.0, t = 0})
	fx.append({k = "ring", x = p.x + p.face * 44, y = p.y, t = 0, s = .75 if fin else .4, col = "#fff2a8"})
	meter = minf(100, meter + 3)
	snd(990 if fin else 740, .09, "triangle", .05)
	if autotest: move_count["beat"] = int(move_count.get("beat", 0)) + 1

func launch(p: Ent) -> void:
	for e in p.hs:
		if e in foes and e.state == "down" and not is_boss(e) and not e.thrown and e.t <= 1:
			e.vz = LAUNCH_VZ
			e.vx = p.face * 1.6
			if beat:  # all three in rhythm: he goes sideways instead, through whoever stands behind him
				e.vz = 6.5
				e.vx = p.face * 8.0
				e.thrown = true

func chainStrike(p: Ent) -> void:
	var before: Array = p.hs.keys()
	var d: float = p.h.dmg
	match p.mv:
		"knee": strikeP(p, p.h.reach + 6, d * 1.2, false)
		"send": strikeP(p, p.h.reach + 26, d * 1.9, true)
		"volley":
			var e = airTgt(p)
			if e != null and not p.hs.has(e):
				if hit(p, e, d * 2.4, true, p.face * 6): p.hs[e] = true
			elif p.hs.is_empty(): strikeP(p, p.h.reach + 20, d * 1.5, true)
	var got := p.hs.keys().filter(func(o): return not before.has(o) and o in foes)
	if got.is_empty(): return
	var c: Ent = got[0]
	match p.mv:
		"knee":  # doubled up and seeing stars: time for the rest of the combo
			for e in got:
				if e.state == "hurt" and not is_boss(e):
					e.t = -34
					e.vx = 0
			fx.append({k = "txt", s = "จุก!!", x = c.x, y = c.y, z = 150.0, t = 0})
		"send", "volley":
			var vol := p.mv == "volley"
			for e in got:
				if e.state == "down" and not is_boss(e):
					e.thrown = true
					e.vx = p.face * (13.0 if vol else 11.0)
					e.vz = 5.0 if vol else 6.0
			fx.append({k = "txt", s = "วอลเลย์!!!" if vol else "เตะส่งกลับบ้าน!!", x = c.x, y = c.y, z = 170.0, t = 0})
			fx.append({k = "ring", x = c.x, y = c.y, t = 0, s = .8 if vol else .5, col = "#ffd23f"})
			burst(c.x, c.y, c.z + 60, 14 if vol else 8, ["#ffd23f", "#ffffff", "#ff8a3a"], 7.0)
			hitstop = maxi(hitstop, 13 if vol else 8)
			shake = maxf(shake, 13 if vol else 9)
			thud(1.4 if vol else 1.25)
			roar(.9 if vol else .6)
			rumble(.7, .22)
			meter = minf(100, meter + (10 if vol else 5))
			score += 300 if vol else 120

# seeing stars: missed his own trick, was parried, took the knee, or is the beaten boss
func dazed(e: Ent) -> bool:
	return e.hp > 0 and e.z <= 0 and (e.state in ["dizzy", "groggy"] or (e.state == "hurt" and e.t < 0)) or e.state == "groggy" or (e == P and P.stun > 0)

func dazeLean(e: Ent) -> float:
	return (sin(G * .1 + e.y) * .22 + sin(G * .23) * .06) if dazed(e) else 0.0

const TIPS := {a = 4, g = 2, grab = 1, jump = 1, dash = 1, k = 1}  # how often before a tip goes away for good
const TIP_MAX := 1500  # a tip nobody follows goes away after this many frames
var tipK := ""  # tip on screen now
var tipT := 0
var tipOk := 0  # frames left of the tick after a move is learned
var tipSeen := {}

func tipLeft(k: String) -> bool:
	return int(SAVE.tips.get(k, 0)) < TIPS[k]

func tipDone(k: String) -> void:
	if tipK != k or not tipLeft(k):
		return
	SAVE.tips[k] = int(SAVE.tips.get(k, 0)) + 1
	if not tipLeft(k):
		tipOk = 60
		snd(880, .1, "triangle", .04)
		snd(1320, .16, "triangle", .04)
		save_game()

func stepTips() -> void:
	if tipOk > 0:
		tipOk -= 1
		return
	var was := tipK
	tipK = ""
	if banner > 0 or (ev.kind != "" and ev.t < 130) or intro != null or injT != 0 or phase_t > 0 or goalT > 0 or P.hp <= 0 or dimT > 0 or P.state in ["sp", "morph"] or foes.any(is_boss):
		return
	var near := foes.filter(func(o): return o.hp > 0 and absf(o.x - P.x) < 330)
	if tipLeft("k") and near.any(func(o): return o.state == "shield" or (was == "k" and o.f.get("shield", 0))):
		tipK = "k"
	elif not near.is_empty():
		for k in ["a", "g", "grab", "jump"]:
			if tipLeft(k):
				tipK = k
				break
	elif go > 0 and tipLeft("dash"):
		tipK = "dash"
	tipT = tipT + 1 if tipK == was else 0
	if tipK != "":
		tipSeen[tipK] = int(tipSeen.get(tipK, 0)) + 1
		if tipSeen[tipK] > TIP_MAX:
			SAVE.tips[tipK] = TIPS[tipK]
			save_game()

func tipText(k: String) -> String:
	match k:
		"a": return "กด %s รัวๆ ต่อยเป็นคอมโบ" % kb_name("a")
		"g": return "เห็น ! บนหัวศัตรู กด %s ปัดหมัด" % kb_name("g")
		"grab": return "เดินดันศัตรูค้างไว้เพื่อจับตัว แล้วกด %s ทุ่ม" % kb_name("k")
		"jump": return "กด %s กระโดด แล้วกด %s กลางอากาศ เตะ" % [kb_name("j"), kb_name("k")]
		"dash": return "ดันก้านไปทางเดิม 2 ครั้งเร็วๆ = วิ่งพุ่ง" if touch else "แตะ → → วิ่งพุ่ง"
		"k": return "ต่อยไม่เข้า! กด %s เตะให้แตก" % kb_name("k")
	return ""

func drawTip() -> void:
	if tipK == "":
		return
	ga = 1.0 if tipOk <= 0 else minf(1, tipOk / 15.0)
	if tipOk <= 0: ga = minf(1, tipT / 10.0)
	rr(W / 2.0 - 215, 110, 430, 38, 12, Color(.07, .38, .2, .9) if tipOk > 0 else Color(0, 0, 0, .72))
	text("เยี่ยม! ทำได้แล้ว" if tipOk > 0 else tipText(tipK), W / 2.0, 130, 19, "#ffffff" if tipOk > 0 else "#ffd23f")
	ga = 1

# the name of a button on whatever is being played with
func kb_name(k: String) -> String:
	if touch: return TOUCH_N[k]
	if padDev >= 0: return PAD_N[pad_code(k)]
	if SAVE.km.has(k): return OS.get_keycode_string(key_code(k))
	if altKeys:
		return {a = "Z", k = "X", g = "V", s = "B", j = "C", f = "N"}[k]
	return {a = "J", k = "K", g = "I", s = "L", j = "Space", f = "O"}[k]

func upPlayer() -> void:
	var p := P
	var h := p.h
	p.t += 1
	p.la += 1
	if p.lt > 0: p.lt -= 1
	if p.sayT > 0:
		p.sayT -= 1
		if p.sayT == 0: p.say = ""
	if p.inv > 0: p.inv -= 1
	if p.cd > 0: p.cd -= 1
	if p.pcd > 0: p.pcd -= 1
	if p.hf > 0: p.hf -= 1
	if p.stun > 0:
		p.stun -= 1
		if p.state == "idle" or p.state == "walk":
			p.state = "idle"
			return
	var mx := (1 if keys.get("r", false) else 0) - (1 if keys.get("l", false) else 0)
	var my := (1 if keys.get("d", false) else 0) - (1 if keys.get("u", false) else 0)
	if keys.get("a", false): heldA += 1
	else: heldA = 0
	if hasPower("kick") and p.state in ["kick", "jump", "dashatk"]:
		for e in p.hs:
			if e is Ent and e in foes and e.state == "down" and e.t < 3 and e.wl == 0 and e.stk == 0 and not is_boss(e):
				e.thrown = true
				e.wl = 1
				e.vx = p.face * 20.0
				e.vz = 5
	if p.rec > 0:
		p.rec -= 1
	# the super comes out of almost any move; a press that comes too early waits a little
	if supT > 0: supT -= 1
	if pressed.get("s", false):
		if p.carry != null: refuse("มือไม่ว่าง")
		elif meter >= 100: supT = 40
		elif p.state != "sp": refuse("เกจยังไม่เต็ม")
	if pressed.get("f", false):
		formButton(p)
		if cutForm: return
	if p.carry != null and p.state in ["idle", "walk"] and (pressed.get("j", false) or pressed.get("g", false)):
		refuse("มือไม่ว่าง")
	if supT > 0 and meter >= 100 and p.carry == null and cut == 0 and p.z <= 0 \
			and p.state in ["idle", "walk", "atk", "patk", "kick", "dash", "dashatk", "parry", "stomp", "grab", "gthrow", "charge"]:
		p.gv = null
		p.stp = null
		p.rec = 0
		startSuper(p)
		return
	# input buffer: a button pressed a moment too early still comes out as soon as he is free
	if bufT > 0: bufT -= 1
	if cut > 0 or p.state in ["caught", "down", "sp"]:
		bufT = 0
	elif not (p.state == "jump" and not p.jk):
		for k in ["a", "k", "g", "j"]:
			if pressed.get(k, false) and not (k == "j" and p.state == "jump"):
				buf = k
				bufT = BUF_T
				if k == "a" and p.state == "atk":
					beatN += 1
					if beatN == 1: beatAt = p.t
	if p.rec > 0 and p.state in ["idle", "walk"]:
		p.state = "idle"
		return
	if bufT > 0 and p.state in ["idle", "walk", "grab"]:
		pressed[buf] = true
	var st0 := p.state
	var t0 := p.t
	var pr := func(k): return pressed.get(k, false)
	match p.state:
		"caught":  # bear hug: mash any button (or wiggle) to break free
			for k in ["a", "j", "k", "g", "l", "r", "u", "d"]:
				if pr.call(k):
					p.esc += 1
			if p.hb == null or p.hb.state != "hug" or p.hb.hp <= 0:
				p.hb = null
				setst(p, "idle")
			elif p.esc >= 9:
				var e: Ent = p.hb
				p.hb = null
				setst(p, "idle")
				p.inv = 30
				hit(p, e, 6, true, -e.face * 5)
				fx.append({k = "txt", s = "หลุด!!", x = p.x, y = p.y, z = 170.0, t = 0})
		"idle", "walk":
			if mx != 0:
				p.face = mx
			var spd: float = h.spd * (.42 if gooT > 0 else 1.0) * (1.35 if hasPower("speed") else 1.0) * reds.pace()
			p.x += mx * spd
			p.y += my * spd * .7
			p.state = "walk" if (mx != 0 or my != 0) else "idle"
			walkD = walkD + spd * (1.0 if mx != 0 else .85) if p.state == "walk" else 0.0
			# double tap left/right = dash
			var dashed := false
			for d in ["l", "r"]:
				if pr.call(d):
					if G - tapG[d] < (24 if touch else 14) and p.carry == null:
						p.face = -1 if d == "l" else 1
						setst(p, "dash")
						tipDone("dash")
						whoosh(.9)
						dashed = true
					tapG[d] = G
			# walking into a grunt for a moment = grab him
			var gfoe = null
			if mx != 0 and p.carry == null and not dashed:
				for e in foes:
					if not is_boss(e) and e.state in ["idle", "walk", "hurt"] and e.z <= 0 and absf(e.y - p.y) < 12 \
							and (e.x - p.x) * mx > 0 and absf(e.x - p.x) < 38:
						gfoe = e
						break
			grabT = grabT + 1 if gfoe != null else 0
			if dashed:
				pass
			elif grabT >= 8:
				grabT = 0
				setst(p, "grab")
				p.gv = gfoe
				p.kn = 0
				p.kt = 0
				setst(gfoe, "held")
				snd(300, .08, "triangle", .04)
			elif canCharge(p):
				setst(p, "charge")
				walkD = 0
			elif pr.call("g") and p.pcd <= 0 and p.carry == null:
				setst(p, "parry")
				p.pcd = 26
				snd(700, .04, "triangle", .03)
			elif p.carry != null and (pr.call("a") or pr.call("k")):
				setst(p, "throw")
			elif (pr.call("a") or pr.call("k")) and stompTgt(p) != null:
				p.stp = stompTgt(p)
				setst(p, "stomp")
			elif p.wpn != null and pr.call("a"):
				p.combo = (p.combo + 1) % 3 if p.la < 44 else 0
				p.la = 0
				setst(p, "patk")
				whoosh(1.0)
			elif p.wpn != null and pr.call("k"):
				setst(p, "throw")
				p.t = 5
				p.carry = p.wpn
				p.wpn = null
			elif pr.call("a") and tryPick(p):
				bufT = 0
			elif pr.call("a"):
				beat = p.la < CHAIN_T and chainHit and p.combo < 2 and ((beatN == 0 and p.la <= 20) or (beatN == 1 and beatAt >= 8))
				p.combo = (p.combo + 1) % 3 if p.la < CHAIN_T else 0
				p.la = 0
				beatN = 0
				setst(p, "atk")
				whoosh(1.1 if beat else .8)
			elif pr.call("k") and chainKick(p) != "":
				startChainKick(p)
			elif pr.call("k") and p.cd <= 0:
				p.mv = ""
				chainHit = false
				setst(p, "kick")
				p.cd = 28
			elif pr.call("j") and p.carry == null:
				setst(p, "jump")
				p.vz = 10
				p.jx = mx * h.spd * 1.1
				p.jk = false
				p.dj = false
				snd(440, .1, "triangle", .03)
		"charge":
			if pr.call("g") and p.pcd <= 0:
				heldA = -999
				setst(p, "parry")
				p.pcd = 26
			else: chargeStep(p, mx, my)
		"cpunch": chargePunch(p)
		"morph": quickStep(p)
		"stomp":
			var v = p.stp
			var ok: bool = v != null and v.state == "down" and v.z <= 0 and v.hp > 0
			if ok and p.t < 9:  # step over him
				if absf(v.x - p.x) > 3: p.face = 1 if v.x > p.x else -1
				p.x += clampf(v.x - p.face * 12 - p.x, -6, 6)
				p.y += clampf(v.y + 1 - p.y, -3, 3)
			if p.t == 9 and ok:
				stompHit(v)
			if p.t >= 15 and (pr.call("a") or pr.call("k")) and stompTgt(p) != null:
				p.stp = stompTgt(p)
				setst(p, "stomp")
			elif p.t >= 20:
				p.stp = null
				setst(p, "idle")
		"patk":
			var smash := p.combo == 2
			if p.t >= 7 and p.t <= 11:
				var before := p.hs.size()
				strikeP(p, h.reach + (34 if p.wpn == null else p.wpn.o.get("reach", 34)), h.dmg * (2.2 if smash else 1.6) * (1.0 if p.wpn == null else p.wpn.o.get("mul", 1.6) / 1.6), smash)
				if p.hs.size() > before:
					matSnd("pipe", .4)  # under the punch, not over it
					if p.wpn != null and p.wpn.ty == "guitar":  # a chord with every blow
						for q in [[147, 220, 294], [165, 247, 330], [110, 165, 220]][p.combo]: snd(q, .35, "sawtooth", .03)
					if p.wpn != null and p.wpn.o.has("odd"): odd.count(p.wpn.ty)
					p.wuse -= 1
					if p.wuse <= 0:
						dropWpn(true)
			if p.t >= (30 if smash else 22):
				setst(p, "idle")
		"atk":
			var fin := p.combo == 2
			if p.t < 7: stepIn(p)
			if p.t >= 5 and p.t <= 9:
				var had := p.hs.size()
				if hasPower("speed") and p.t == 5: fx.append({k = "wave", x = p.x + p.face * 40, y = p.y, t = 0, n = 13, f = p.face, col = formOf().c1})
				strikeP(p, h.reach + (8 if fin else 0) + (70 if hasPower("speed") else 0), h.dmg * (1.6 if fin else 1.0) * (BEAT_DMG if beat else 1.0), fin)
				if had == 0 and p.hs.size() > 0: tipDone("a")
				if fin and p.t == 9 and hasPower("cat"): cat.rake(p)
				if had == 0 and beat and p.hs.size() > 0: onBeat(p, fin)
				if fin and had < p.hs.size(): launch(p)
			if p.t == 9:
				nSw += 1
				chainHit = p.hs.size() > 0
				if chainHit: nLand += 1
			if pr.call("g") and p.t >= 6 and p.pcd <= 0:
				setst(p, "parry")
				p.pcd = 26
			elif p.t >= (13 if fin else 10) and bufT > 0 and buf == "k" and chainKick(p) != "":  # a landed punch flows straight into the kick
				startChainKick(p)
			elif p.t >= ((10 if injT > 0 else (15 if hasPower("speed") else 20)) if fin else (10 if injT > 0 or hasPower("speed") else 14)):
				if p.hs.is_empty() and sayCd <= 0 and randf() < .3: missed(p)
				setst(p, "idle")
		"dash":
			if p.t % 3 == 0:
				trail.push_front({x = p.x, y = p.y, z = p.z, k = tumFrame(p), f = p.face})
				if trail.size() > 4: trail.pop_back()
			p.x += p.face * (7.5 if p.t < 16 else 7.5 - (p.t - 16) * .9)
			if p.t % 4 == 0:
				fx.append({k = "dust", x = p.x - p.face * 14, y = p.y, t = 0})
			if pr.call("a") or pr.call("k"):
				setst(p, "dashatk")
				whoosh(1.2)
			elif pr.call("j"):
				setst(p, "jump")
				p.vz = 10
				p.jx = p.face * h.spd * 1.9
				p.jk = false
				p.dj = true
			elif p.t >= 22:
				setst(p, "idle")
		"dashatk":
			p.x += p.face * maxf(0, 7 - p.t * .35)
			if p.t >= 3 and p.t <= 10:
				strikeP(p, h.reach + 14, h.dmg * 1.4, true)
			if p.t >= 26:
				setst(p, "idle")
		"grab":
			var v = p.gv
			if v == null or v.state != "held" or v.hp <= 0:
				p.gv = null
				setst(p, "idle")
			else:
				var vx: float = p.x + p.face * 30
				if vx < cam + 28:
					p.x += minf(3.0, cam + 28 - vx)
				elif vx > cam + W - 28:
					p.x -= minf(3.0, vx - (cam + W - 28))
				if p.kt > 0:
					p.kt -= 1
				if p.kt == 0 and (pr.call("a") and p.kn < 3):
					p.kt = 14
					bufT = 0
					p.kn += 1
					hit(p, v, h.dmg * .6, false, 0)
					fx.append({k = "hit", x = v.x, y = v.y, z = 50.0, t = 0})
					if v.hp > 0:
						v.state = "held"
						v.vx = 0
					else:
						p.gv = null
						setst(p, "idle")
				elif p.kt == 0 and ((pr.call("a") and p.kn >= 3) or pr.call("k") or pr.call("j")):
					# throw him over the shoulder: he lands behind and bowls over anyone there
					setst(p, "gthrow")
					p.inv = maxi(p.inv, 24)  # nobody punishes him for it
					p.gv = null
					v.x = p.x - p.face * 18
					v.thrown = true
					nThrow += 1
					tipDone("grab")
					hit(p, v, h.dmg * 2.2, true, -p.face * 7)
					v.vz = 8.5
					whoosh(1.2)
				elif p.t >= 120:
					p.gv = null
					setst(v, "hurt")
					setst(p, "idle")
		"gthrow":
			if p.t >= 22:
				setst(p, "idle")
		"parry":
			p.x += p.vx
			p.vx *= .8
			if p.t >= (8 if p.pp else 22):
				p.pp = false
				setst(p, "idle")
		"throw":
			if p.t == 6:
				throwObj(p)
			if p.t >= 18:
				setst(p, "idle")
		"kick":
			if p.t == 5:
				whoosh(1.1)
			if p.t < 8 and p.mv in ["knee", "send"]: stepIn(p)
			if p.t >= 7 and p.t <= 11:
				if tipK == "k" and foes.any(func(o): return o.state == "shield" and absf(o.x - p.x) < 110): tipDone("k")
				if p.mv == "": strikeP(p, h.reach + 26, h.dmg * 1.5, true)
				else: chainStrike(p)
				if p.t == 11:
					nSw += 1
					chainHit = p.hs.size() > 0 and p.mv == "knee"
					if p.hs.size() > 0: nLand += 1
			if p.mv == "volley":  # hops up to meet him
				p.z = 34 * sin(minf(p.t, 22) / 22.0 * PI)
				if p.t < 8: p.x += p.face * 4.5
			if p.t >= (16 if p.mv == "knee" else 22):
				p.z = 0
				setst(p, "idle")
		"jump":
			p.z += p.vz
			p.vz -= .6
			p.x += p.jx
			p.jx += (mx * h.spd * 1.1 - p.jx) * .12
			p.y += my * h.spd * .35
			if (pr.call("a") or pr.call("k")) and not p.jk:
				p.jk = true
				tipDone("jump")
				p.hs = {}
				whoosh(1.1)
			if p.jk:
				jump_hit = true
				strikeP(p, h.reach, h.dmg * (1.5 if p.dj else 1.3), true)
				jump_hit = false
			if p.z <= 0:
				p.z = 0
				setst(p, "idle")
				p.lt = 12 if p.jk else 8
				if p.jk: p.rec = 10
				for sd in [-1, 1]:
					fx.append({k = "dust", x = p.x + sd * 16, y = p.y, t = 0})
		"sp":
			superStep(p)
			if p.t >= spLen():
				setst(p, "idle")
		"hurt":
			p.x += p.vx
			p.vx *= .85
			if p.t >= 16 and p.z <= 0:
				setst(p, "idle")
		"down":
			fall(p)
			if p.z == 0 and p.t > 65:
				if p.hp <= 0:
					mode = "over"
					mt = 0
					quietT = 0
					sinceP = 0
					resArm = false
					snd(150, .8, "triangle", .06)
				else:
					setst(p, "idle")
					p.inv = 70
	if not p.state in ["idle", "walk"] and (p.state != st0 or p.t < t0):
		bufT = 0  # the press has been used
	# hit, hugged or stunned in mid-air: he still has to come down (jump and down have their own fall)
	if p.z > 0 and not p.state in ["jump", "down"]:
		p.vz = minf(p.vz, 2) - .6
		p.z = maxf(0, p.z + p.vz)
		if p.z <= 0: p.vz = 0
	p.y = clampf(p.y, TOP, BOT)
	p.x = clampf(p.x, maxf(room_x0() + 24, cam + 24), minf(room_x0() + room_w() - 24, cam + W - 24))

func startSuper(p: Ent) -> void:
	supT = 0
	bufT = 0
	meter = 0
	setst(p, "sp")
	p.inv = spLen() + 8
	dimT = spLen()
	cutin = CUTIN_T
	cutForm = false
	roar(.7)
	snd(180, .5, "sawtooth", .05)

# a button that can't do anything right now says why
func refuse(msg: String) -> void:
	if G - refG < 45:
		return
	refG = G
	fx.append({k = "txt", s = msg, x = P.x, y = P.y, z = 150.0, t = 0})
	snd(170, .08, "square", .03)

func superOf() -> Dictionary:
	if hotT > 0 and FORM_SUPERS.has(int(SAVE.kit)) and formHas(FORM_SUPERS[int(SAVE.kit)].need): return FORM_SUPERS[int(SAVE.kit)]
	return SUPERS.get(maxi(0, int(SAVE.kit)), SUPERS[4])

# the wind-up pose holds this many frames after the cut-in before the move plays out
const SP_LEAD := 12
const SP_LEN := {salute = 104, wings = 164, guns = 160, trio = 132, bird = 112, claw = 74, beam = 136, rider = 112, blade = 142, gold = 70, fire = 72, storm = 82, ice = 54}  # frames after the lead-in; the others take 44
const GOLD_BEATS := [8, 24, 42]

func spLen() -> int:
	return SP_LEAD + int(SP_LEN.get(superOf().kind, 44))

# a word over the fight, unless the same one is still standing there
func shout(f: Dictionary) -> void:
	for o in fx:
		if o.k == "txt" and o.s == f.s and o.t < 25 and absf(o.x - f.x) < 150: return
	fx.append(f)

var flashes: Array = []  # when the last ones were: never more than three in a second (photosensitivity)
func flash(c, n := 8) -> void:
	flashes = flashes.filter(func(q): return clockN - q < 62)
	if flashes.size() >= 3: return
	flashes.append(clockN)
	flashC = Color(c)
	flashT = n

# coloured bits thrown up from a point
func burst(x: float, y: float, z: float, n: int, cols: Array, v := 6.0) -> void:
	for i in n:
		fx.append({k = "cf", x = x + rnd(-14, 14), y = y + rnd(-5, 5), z = z, vx = rnd(-v, v), vz = rnd(v * .5, v * 1.5), col = pick(cols), t = 0, r = rnd(4, 9), n = 60})

# a mark left on the ground: crack, scorch or frost
func mark(kind: String, x: float, y: float, size: float, n := 110) -> void:
	fx.append({k = "mark", m = kind, x = x, y = y, s = size, t = 0, n = n, seed = randi() % 1000})

const GOO_COLS := ["#ffd56a", "#e09a2a", "#a8611a"]
const ICE_COLS := ["#ffffff", "#bfe9ff", "#7fd4ff"]
const FIRE_COLS := ["#ffd23f", "#ff8a2a", "#ff4a2a"]
const ROCK_COLS := ["#8a7a66", "#5f564a", "#b8a88e", "#ffb03a"]

# a frozen foe is hit: the ice bursts and the splinters hurt whoever stands close
func shatter(t: Ent) -> void:
	fx.append({k = "txt", s = "แตกกระจาย!!", x = t.x, y = t.y, z = 175.0, t = 0})
	fx.append({k = "ring", x = t.x, y = t.y, t = 0, s = .8, col = "#bfe9ff"})
	burst(t.x, t.y, 60, 26, ICE_COLS, 7.0)
	snd(1500, .14, "triangle", .06)
	snd(2100, .1, "square", .03)
	shake = maxf(shake, 9)
	for o in foes.duplicate():
		if o != t and o.hp > 0 and o.state != "dead" and absf(o.x - t.x) < 95 and absf(o.y - t.y) < 40:
			hit(P, o, 14, true, sg1(o.x - t.x) * 5)

func onScreen(e: Ent) -> bool:
	return e.hp > 0 and e.state != "dead" and e.x > cam - 10 and e.x < cam + W + 10

func setBurn(e: Ent, n: int) -> void:
	if e.hp > 0 and not e.state in ["dead", "groggy", "enrage"]: e.burn = maxi(e.burn, n)

# the rider's kick: a gust herds everyone together, he leaps, hangs on open wings, comes down feet first
# through all of them, and strikes a pose with his back to the explosion
const RK_UP := 16
const RK_HANG := 34
const RK_DIVE := 54
const RK_LAND := 68
const RK_BANG := 84
var rkX := 0.0  # where the kick lands

func riderKick(p: Ent, t: int) -> void:
	var lo := maxf(room_x0() + 30, cam + 30)
	var hi := minf(room_x0() + room_w() - 30, cam + W - 30)
	if t == 0:
		rkX = clampf(p.x + p.face * 250, lo + 60, hi - 60)
		whoosh(1.4)
		snd(140, .7, "sawtooth", .05)
	if t < RK_DIVE:  # the gust
		for e in foes:
			if not onScreen(e) or e.inv > 0 or e.state in ["groggy", "enrage", "down"] or absf(e.y - p.y) > 130: continue
			if not is_boss(e):
				if not e.state in ["hurt", "dizzy"]: setst(e, "hurt")
				e.t = mini(e.t, 5)
				e.vx = 0
			var to := rkX + (foes.find(e) % 5 - 2) * 26.0
			e.x += clampf((to - e.x) * .07, -9, 9) * (.4 if is_boss(e) else 1.0)
			e.y += (p.y - e.y) * .05
			e.face = -p.face
	if t == RK_UP:
		thud(.9)
		whoosh(1.6)
		mark("crack", p.x, p.y, 70)
		for sd in [-1, 1]: fx.append({k = "dust", x = p.x + sd * 18, y = p.y, t = 0})
	if t >= RK_UP and t < RK_DIVE:
		var q := (t - RK_UP) / float(RK_HANG - RK_UP)
		p.z = 165.0 * (1 - pow(1 - minf(1, q), 2.4)) + (4 * sin(t * .3) if q > 1 else 0.0)
	if t == RK_HANG:
		snd(1320, .5, "triangle", .07)
		snd(1760, .4, "sine", .04)
	if t == RK_DIVE:
		p.hs = {}
		whoosh(2.0)
		roar(.8)
		snd(90, .6, "sawtooth", .07)
	if t >= RK_DIVE and t < RK_LAND:
		var q := (t - RK_DIVE + 1) / float(RK_LAND - RK_DIVE)
		p.x += (rkX + p.face * 110 - p.x) / float(RK_LAND - t)
		p.z = 165.0 * (1 - q * q)
		shake = maxf(shake, 5)
		if p.z < 120:
			for e in foes.duplicate():
				if onScreen(e) and not p.hs.has(e) and absf(e.x - p.x) < 105 and absf(e.y - p.y) < 85:
					p.hs[e] = true
					if hit(p, e, 34, true, p.face * 15) and e.state == "down" and not is_boss(e) and e.wl == 0:
						e.thrown = true
						e.wl = 1
						e.vx = p.face * 21.0
						e.vz = 5
					burst(e.x, e.y, 80, 10, ["#4dff9a", "#ffffff"], 9.0)
	if t == RK_LAND:
		p.z = 0
		hitstop = maxi(hitstop, 9)
		thud(1.5)
		mark("crack", p.x, p.y, 150)
		fx.append({k = "ring", x = p.x, y = p.y, t = 0, s = 1.5, col = "#4dff9a"})
		for i in 4: fx.append({k = "dust", x = p.x - p.face * i * 34, y = p.y, t = -i * 2})
	if t == RK_BANG:  # he does not look back
		var cx := p.x - p.face * 190
		superBang("#d8ffe8")
		mark("scorch", cx, p.y, 170)
		anim("sun", cx, p.y - 90, 34, 2.0, 0, Color(.7, 1, .8))
		for i in 5: anim("fire", cx + (i - 2) * 66, p.y - 12, 38, 1.9 - absf(i - 2) * .25, -absi(i - 2) * 2)
		burst(cx, p.y, 50, 44, ["#4dff9a", "#ffffff", "#ffd23f"], 11.0)
		for e in foes.duplicate():
			if onScreen(e) and absf(e.y - p.y) < 140: hit(p, e, 49 if is_boss(e) else 24, true, sg1(e.x - cx) * 8)

# the burning blade: hand on the hilt, one step through everybody, and the picture itself falls in two.
# Nobody feels it until the sword clicks back into its sheath.
const BL_DRAW := 26
const BL_DASH := 34
const BL_CUT := 44
const BL_GRAB := 47  # the picture is taken here ...
const BL_OPEN := 52  # ... the halves slide ...
const BL_DROP := 82  # ... and fall away
const BL_SHEATH := 102
const BL_CLICK := 114
var blX := Vector2.ZERO  # where the dash begins and ends
var blY := 0.0

func bladeSuper(p: Ent, t: int) -> void:
	var lo := maxf(room_x0() + 50, cam + 50)
	var hi := minf(room_x0() + room_w() - 50, cam + W - 50)
	if t == 0:
		if (hi - p.x if p.face > 0 else p.x - lo) < 260: p.face = -p.face
		blX = Vector2(p.x, clampf(p.x + p.face * 560, lo, hi))
		blY = p.y
		cutTex = null
		snd(80, .8, "sawtooth", .05)
	if t < BL_CLICK:  # nobody moves
		for e in foes:
			if not onScreen(e) or e.inv > 0 or e.state in ["groggy", "enrage", "down", "dead"] or is_boss(e): continue
			if not e.state in ["hurt", "dizzy"]: setst(e, "hurt")
			e.t = mini(e.t, 5)
			e.vx = 0
	if t == 8: snd(2200, .25, "triangle", .05)
	if t == BL_DRAW: matSnd("pipe", .6)
	if t == BL_DASH:
		whoosh(2.2)
		rumble(.6, .15)
	if t >= BL_DASH and t < BL_CUT:
		p.x = lerpf(blX.x, blX.y, 1 - pow(1 - (t - BL_DASH + 1) / float(BL_CUT - BL_DASH), 2))
		if t % 2 == 0: anim("fire", p.x - p.face * 30, p.y + 2, 26, .7)
	if t == BL_CUT:
		snd(2600, .5, "triangle", .08)
		whoosh(1.8)
		flash("#fff2d0", 6)
	if t == BL_GRAB: grabScreen()
	if t == BL_OPEN:
		thud(1.0)
		snd(48, .9, "sawtooth", .08)
		rumble(.5, .3)
	if t == BL_DROP: whoosh(1.4)
	if t == BL_CLICK:
		matSnd("pipe", 1.0)
		cutTex = null
		superBang("#ffd9a0")
		for i in 9: anim("fire", cam + 60 + i * 105, p.y + (8 if i % 2 else -10), 44, 1.5 + .5 * hashf(i), -absi(i - 4) * 2)
		anim("sun", (blX.x + blX.y) / 2, p.y - 90, 34, 1.9, 0, Color(1, .75, .5))
		mark("scorch", (blX.x + blX.y) / 2, p.y, 210)
		burst((blX.x + blX.y) / 2, p.y, 60, 44, FIRE_COLS, 11.0)
		for e in foes.duplicate():
			if onScreen(e) and e.state != "dead" and not e.state in ["groggy", "enrage"]:  # nobody ducks this one, not even lying down
				e.inv = 0
				if e.state == "down": setst(e, "hurt")
				hit(p, e, 58, true, sg1(e.x - (blX.x + blX.y) / 2) * 9)

# the roaring wave: he gathers light until the ground shakes, then lets it all go down the street
const BM_FIRE := 40
const BM_END := 98
func beamSuper(p: Ent, t: int) -> void:
	if t == 0:
		var side := 0  # towards the thicker crowd
		for e in foes:
			if onScreen(e): side += 1 if e.x > p.x else -1
		if side != 0: p.face = 1 if side > 0 else -1
		snd(65, 1.0, "sawtooth", .06)
	if t < BM_FIRE:
		if t % 8 == 0: snd(200 + t * 14, .16, "sawtooth", .03)
		shake = maxf(shake, t * .12)
		for e in foes:  # the pull of it holds them in the street
			if onScreen(e) and e.inv <= 0 and not e.state in ["groggy", "enrage", "down"] and not is_boss(e):
				if not e.state in ["hurt", "dizzy"]: setst(e, "hurt")
				e.t = mini(e.t, 5)
				e.vx = 0
				e.y += clampf((p.y - e.y) * .06, -3, 3)
	if t == BM_FIRE:
		flash(superOf().c2, 8)
		roar(1.0)
		thud(1.5)
		whoosh(2.2)
		snd(52, 1.5, "sawtooth", .1)
		rumble(1.0, .9)
		mark("crack", p.x, p.y, 120)
		for i in 5: fx.append({k = "dust", x = p.x - p.face * i * 22, y = p.y, t = -i * 2})
		for e in foes:  # those on the ground are swept up into it
			if onScreen(e) and e.state == "down" and not is_boss(e) and (e.x - p.x) * p.face > 0:
				e.inv = 0
				setst(e, "hurt")
		for e in foes.duplicate():  # nobody stays behind his back either
			if onScreen(e) and (e.x - p.x) * p.face < 0 and absf(e.x - p.x) < 200 and absf(e.y - p.y) < 90: hit(p, e, 26, true, -p.face * 9)
	if t >= BM_FIRE and t < BM_END:
		shake = maxf(shake, 5)
		p.x -= p.face * .35  # it pushes him back
		for e in foes.duplicate():
			if not onScreen(e) or (e.x - p.x) * p.face < 0 or absf(e.y - p.y) > 78 or e.state in ["groggy", "enrage"]: continue
			if not is_boss(e): e.x += p.face * 2.2
			if t % 9 == 4:
				if e.state == "down": continue
				hit(p, e, 5, false, 0)
				burst(e.x, e.y, 70, 4, [superOf().c1, "#ffffff"], 7.0)
	if t == BM_END:
		superBang(superOf().c2)
		if superOf().has("hue"):
			for i in 5:
				fx.append({k = "ring", x = p.x + p.face * (150 + i * 150), y = p.y, t = -i * 3, s = 1.1, col = "#38e0d0"})
				burst(p.x + p.face * (150 + i * 150), p.y, 60, 9, ["#38e0d0", "#b8fff2", "#1c7ab8"], 9.0)
		else:
			for i in 5: anim("sun", p.x + p.face * (150 + i * 150), p.y - 70, 26, 1.1, -i * 3)
		mark("scorch", p.x + p.face * 300, p.y, 200)
		for e in foes.duplicate():
			if onScreen(e) and (e.x - p.x) * p.face > 0 and absf(e.y - p.y) < 130 and not e.state in ["groggy", "enrage", "dead"]:
				e.inv = 0
				if e.state == "down": setst(e, "hurt")
				hit(p, e, 30, true, p.face * 14)

func drawBeam(e: Ent) -> void:
	var t := e.t - SP_LEAD
	var c := Color(superOf().c1)
	var S := superOf()
	var chest: bool = S.has("hue")
	var hue: Array = S.hue.map(func(q): return Color(q)) if chest else [Color(1, .5, .08), Color(1, .78, .2), Color(1, .95, .6), Color.WHITE]
	var from: Vector2 = S.get("from", Vector2(72, 82))
	var o := Vector2(e.x + e.face * from.x, e.y - from.y)
	if t < BM_FIRE:
		var k := clampf(t / float(BM_FIRE), 0, 1)
		if not chest: o = Vector2(e.x + e.face * 30, e.y - 66)
		elif t < 14: return  # the chest is still shut
		for i in 16:  # light streams in from all sides
			var q := fposmod(t * .045 + hashf(i), 1.0)
			var an := hashf(i + 9) * TAU
			glowPic("streak", o + Vector2(cos(an), sin(an) * .8) * 190 * (1 - q), Vector2(.22, .4) * k, Color(c.r, c.g, c.b, q), an)
		glowPic("glow", o, Vector2(1.5, 1.5) * k * (.7 if chest else 1.0), Color(c.r, c.g, c.b, .8))
		glowPic("glow", o, Vector2(.6, .6) * k * (1 + .15 * sin(G * .9)), Color(1, 1, .9, 1) if not chest else Color(.8, 1, .97, 1))
		return
	if t >= BM_END + 12: return
	var al := 1.0 if t < BM_END else 1 - (t - BM_END) / 12.0
	var h := 40.0 * minf(1, (t - BM_FIRE + 2) / 5.0) * (1 + .07 * sin(G * 1.3)) * (1.0 if t < BM_END else .3 + .7 * al)
	var far := minf(1100, (t - BM_FIRE + 1) * 130.0)
	ell(e.x + e.face * (70 + far / 2), e.y + 4, far / 2, 17, Color(hue[1].r, hue[1].g, hue[1].b, .32 * al))
	for q in [[1.35, hue[0], .4], [1.0, hue[1], .85], [.66, hue[2], .95], [.36, hue[3], 1.0]]:
		var up := PackedVector2Array()
		var dn := PackedVector2Array()
		for i in 29:
			var u := i / 28.0
			var x := o.x + e.face * far * u
			var w: float = h * q[0] * (1 - pow(1 - minf(1, u * 11), 2) * .75) * (1 + .13 * sin(u * 46 - G * 1.5) + .1 * (hashf(i + fl(G / 2.0) * 3) - .5))
			if far < 1100: w *= sqrt(maxf(.02, 1 - pow(u, 8)))
			up.append(Vector2(x, o.y - w))
			dn.append(Vector2(x, o.y + w))
		dn.reverse()
		up.append_array(dn)
		draw_colored_polygon(up, cc(Color(q[1].r, q[1].g, q[1].b, q[2] * al)))
	if chest:  # two currents winding round it, and bubbles
		for sd in [-1, 1]:
			var ps := PackedVector2Array()
			for i in 61:
				var u := i / 60.0
				ps.append(Vector2(o.x + e.face * far * u, o.y + sd * h * 1.25 * minf(1, u * 9) * sin(u * 30 - G * .55)))
			draw_polyline(ps, cc(Color(.75, 1, .95, .8 * al)), 4, true)
		for i in 26:
			var u := fposmod(G * (.012 + .012 * hashf(i)) + hashf(i + 4), 1.0)
			if u * 1100 < far: ells(o.x + e.face * u * 1100, o.y + (hashf(i + 60) - .5) * h * 3.2 - u * 26, 3 + 5 * hashf(i + 8), 3 + 5 * hashf(i + 8), Color(.8, 1, .97, .8 * al), 2)
	for i in 5:  # rings running along it
		var u := fposmod(G * .05 + i * .2, 1.0)
		if u * 1100 > far: continue
		ells(o.x + e.face * u * 1100, o.y, 11, h * (1.35 + .3 * u), Color(hue[2].r, hue[2].g, hue[2].b, .75 * al * (1 - u * .5)), 3)
	glowPic("glow", o, Vector2(1.9, 1.9), Color(c.r, c.g, c.b, .8 * al) if chest else Color(1, .85, .4, .8 * al))
	glowPic("flare", o, Vector2(.9, .8) * (1 + .2 * sin(G * 1.1)), Color(1, 1, .9, al))

func grabScreen() -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if P != null and P.state == "sp": cutTex = ImageTexture.create_from_image(get_viewport().get_texture().get_image())

# the sword's light: a glint at the hilt, the streak of the dash, and the long cut
func drawBlade(e: Ent) -> void:
	var t := e.t - SP_LEAD
	var c := Color(superOf().c1)
	var o := Vector2(e.x, e.y - 58)
	if t < BL_DASH:
		var k := sin(clampf((t - 6) / 16.0, 0, 1) * PI)
		if k > 0: glowPic("flare", o + Vector2(e.face * 30, -4), Vector2(.6, .5) * k, Color(1, .95, .8, k))
		glowPic("glow", o, Vector2(1.4, 1.5) * minf(1, maxf(t, 0) / 20.0), Color(c.r, c.g, c.b, .5))
	if t >= BL_DASH and t < BL_OPEN:
		var al := 1.0 if t < BL_CUT else 1 - (t - BL_CUT) / float(BL_OPEN - BL_CUT)
		var x0 := blX.x - e.face * 80
		var x1 := e.x + e.face * (40 if t < BL_CUT else 420)
		for q in [[34.0, Color(c.r, c.g, c.b, .5)], [18.0, Color(1, .75, .25, .8)], [7.0, Color(1, 1, .92, 1)]]:
			var y := e.y - 78
			var m := (x0 + x1) / 2
			draw_colored_polygon(PackedVector2Array([Vector2(x0, y + 12), Vector2(m, y - q[0] + 4), Vector2(x1, y - 14), Vector2(m, y + q[0] * .7 + 4)]), cc(Color(q[1].r, q[1].g, q[1].b, q[1].a * al)))
	if t >= BL_SHEATH and t < BL_CLICK + 8:
		var k := sin(clampf((t - BL_SHEATH - 4) / 14.0, 0, 1) * PI)
		if k > 0: glowPic("flare", o + Vector2(e.face * 18, 0), Vector2(.7, .5) * k, Color(1, .95, .8, k))

# the picture in two halves along the cut, fire showing between them
func drawCutScreen() -> void:
	if cutTex == null or P == null or P.state != "sp" or superOf().kind != "blade": return
	var t := P.t - SP_LEAD
	if t < BL_OPEN - 3 or t >= BL_DROP + 14: return
	var f := P.face
	var ym := clampf(blY - 78, 150, 400)
	var yl := ym + 62 * f
	var yr := ym - 62 * f
	var d := Vector2(W, yr - yl).normalized()
	var n := Vector2(d.y, -d.x)  # upwards
	var q := 1 - pow(1 - clampf((t - BL_OPEN) / 22.0, 0, 1), 3)
	var gap := 15.0 * q + .5
	var slip := 34.0 * q * f
	var drop := pow(clampf((t - BL_DROP) / 14.0, 0, 1), 2) * 560
	if drop <= 0:
		rect(0, 0, W, H, "#120302")
		var mid := Vector2(W / 2, ym)
		line(mid.x - d.x * 600, mid.y - d.y * 600, mid.x + d.x * 600, mid.y + d.y * 600, gap * 3 + 4, "#c23a08")
		for i in 26:  # flames along the slit
			var p := mid + d * (i - 12.5) * 44
			var h := (.5 + .5 * hashf(i + fl(G / 3.0))) * gap * 2.4 + 4
			draw_colored_polygon(PackedVector2Array([p - d * 34, p + n * h, p + d * 34, p - n * h * .8]), cc(Color(1, .35 + .3 * hashf(i), .08)))
		line(mid.x - d.x * 600, mid.y - d.y * 600, mid.x + d.x * 600, mid.y + d.y * 600, 4 + gap * .5, "#fff0b8")
	var to_px := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	var sz := cutTex.get_size()
	for up in [true, false]:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, yr), Vector2(0, yl)] if up else [Vector2(0, yl), Vector2(W, yr), Vector2(W, H), Vector2(0, H)])
		var mv := (n * gap + d * slip - Vector2(0, drop)) if up else (-n * gap - d * slip + Vector2(0, drop))
		var at := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in pts:
			at.append(p + mv)
			uv.append((to_px * p) / sz)
		draw_colored_polygon(at, Color.WHITE, uv, cutTex)
		line(0 + mv.x, yl + mv.y, W + mv.x, yr + mv.y, 3, Color(1, .75, .35, .95))

func superStep(p: Ent) -> void:
	var S := superOf()
	var t := p.t - SP_LEAD
	match S.kind:
		"claw":
			cat.super_step(p, t)
			return
		"trio":
			cat.trio_step(p, t)
			return
		"salute":
			iron.super_step(p, t)
			return
		"guns":
			iron.guns_step(p, t)
			return
		"wings":
			bird.wings_step(p, t)
			return
		"bird":
			bird.super_step(p, t)
			return
		"rider":
			riderKick(p, t)
			return
		"blade":
			bladeSuper(p, t)
			return
		"beam":
			beamSuper(p, t)
			return
		"storm":  # the wind picks everyone up, spins them round, then flings them and the street's junk away
			var cx := p.x + p.face * 80
			if t == 8:
				for sd in [-1, 1]:
					anim("storm", p.x + sd * 170, p.y + 4, 40, 1.1)
				snd(140, .8, "sawtooth", .05)
			if t == 20: anim("storm", cx, p.y + 8, 44, 1.45)
			if t >= 12 and t < 54:
				var n := 0
				for e in foes:
					if onScreen(e) and e.inv <= 0 and not e.state in ["groggy", "enrage"] and absf(e.x - p.x) < 460:
						if e.state != "swirl": setst(e, "swirl")
						var a := G * .24 + n * 1.7
						e.x += (cx + cos(a) * 95 - e.x) * .16
						e.y += (p.y + sin(a) * 16 - e.y) * .16
						e.z += ((44.0 if is_boss(e) else 84.0) + 22 * sin(a * .7) - e.z) * .14
						e.face = 1 if fl(G / 5.0) % 2 else -1
						n += 1
			if t in [22, 30, 38, 46]:
				for e in foes.duplicate():
					if e.state == "swirl":
						hit(p, e, 5, false, 0)
						if e.hp > 0 and e.state == "hurt": e.state = "swirl"
				burst(cx, p.y, 70, 8, ["#ffffff", "#9fe3ff"], 8.0)
			if t == 54:
				anim("storm", cx, p.y + 8, 34, 1.75)
				superBang("#dff4ff")
				for e in foes.duplicate():
					if e.state == "swirl":
						e.state = "hurt"
						if hit(p, e, 24, true, sg1(e.x - cx) * 9) and e.state == "down":
							e.thrown = true
							e.drop = true
							e.vz = 9
				var n := 0
				for o in props:
					if n < 4 and o.st == "ground" and not o.held and o.o.carry and absf(o.x - p.x) < 420:
						o.st = "fly"
						o.thrown = true
						o.hs = {}
						o.z = 60
						o.vx = (1 if n % 2 else -1) * rnd(7, 10)
						o.vz = 5
						n += 1
			return
		"gold":  # three slams, each ring wider; whoever is left gets up dizzy
			var b := GOLD_BEATS.find(t)
			if b < 0: return
			var R: float = [150.0, 270.0, 1000.0][b]
			anim("gold", p.x, p.y, 28, [.9, 1.5, 2.5][b])
			fx.append({k = "ring", x = p.x, y = p.y, t = 0, s = [.7, 1.3, 2.6][b], col = "#ffd23f"})
			mark("crack", p.x, p.y, [60.0, 100.0, 190.0][b])
			burst(p.x, p.y, 8, 10 + b * 10, ["#ffd23f", "#ffffff", "#ff9a2a"], 6.0 + b * 2)
			shake = maxf(shake, 8.0 + b * 3)
			thud(1.1)
			if b == 2:
				superBang("#ffe9a0")
				for i in 6:
					anim("sun", p.x + (i - 2.5) * 150, p.y - 60, 24, .55, -absi(i * 2 - 5))
			for e in foes.duplicate():
				if onScreen(e) and absf(e.x - p.x) < R and absf(e.y - p.y) < 70 + b * 60:
					hit(p, e, [14, 14, 28][b], b == 2, sg1(e.x - p.x) * (3 + b * 2))
					if b == 2: e.daze = 45 if is_boss(e) else 120
			return
		"fire":  # a wall of fire runs down the street, then it all blows up; foes keep burning
			for i in 8:
				if t == 10 + i * 3:
					var x := p.x + p.face * (50 + i * 58)
					anim("fire", x, p.y + rnd(-5, 5), 40, 1.45 + .06 * i)
					mark("scorch", x, p.y, 40)
					shake = maxf(shake, 6)
					snd(110, .2, "sawtooth", .05)
					for e in foes.duplicate():
						if onScreen(e) and not p.hs.has(e) and absf(e.x - x) < 40 and absf(e.y - p.y) < 75:
							p.hs[e] = true
							hit(p, e, 14, false, p.face * 2)
							setBurn(e, 180)
			if t == 10: anim("fire", p.x - p.face * 60, p.y - 4, 36, 1.1)
			if t == 44:
				var cx := p.x + p.face * 230
				superBang("#ffb03a")
				anim("sun", cx, p.y - 80, 30, 1.7, 0, Color(1, .62, .4))
				for i in 7:
					anim("fire", cx + (i - 3) * 78, p.y + rnd(-14, 14), 36, 1.9 - absf(i - 3) * .2, -absi(i - 3) * 2)
				burst(cx, p.y, 40, 40, FIRE_COLS, 10.0)
				mark("scorch", cx, p.y, 150)
				for e in foes.duplicate():
					if onScreen(e) and absf(e.x - cx) < 330 and absf(e.y - p.y) < 90:
						hit(p, e, 26, true, sg1(e.x - cx) * 6)
						setBurn(e, 180)
			return
		"ice":  # the whole street freezes; punch a frozen foe and he bursts
			if t == 14:
				superBang("#dff4ff")
				mark("frost", p.x, p.y, 420, 170)
				for i in 5:
					for sd in [-1, 1]:
						anim("ice", p.x + sd * (70 + i * 105), p.y + rnd(-26, 26), 46, 1.15 + rnd(0, .5), -i * 3)
				burst(p.x, p.y, 60, 34, ICE_COLS, 9.0)
				snd(1300, .5, "sine", .05)
				for e in foes.duplicate():
					if onScreen(e) and hit(p, e, 40, false, sg1(e.x - p.x) * 2) and e.hp > 0 and not e.state in ["groggy", "down"]:
						e.frz = 85 if is_boss(e) else 200
						e.burn = 0
						setst(e, "frozen")
			if t == 34: fx.append({k = "txt", s = "ต่อยให้แตก!!", x = p.x, y = p.y, z = 175.0, t = 0})
			return
		"bolt":  # lightning finds up to five foes anywhere on screen
			if t == 16:
				var n := 0
				for e in foes.duplicate():
					if n < 5 and e.hp > 0 and e.state != "dead" and e.x > cam and e.x < cam + W:
						anim("bolt", e.x, e.y + 4, 26, 1.0, -n * 3)
						hit(p, e, 30, true, sg1(e.x - p.x) * 5)
						n += 1
				if n == 0:  # nobody on screen: still strike in front so the move reads
					anim("bolt", p.x + p.face * 120, p.y + 4, 26, 1.0)
				shake = 16
			return
	if t != 16:
		return
	shake = 14
	match S.kind:
		"sun":  # a burst of sunlight that also patches you up
			anim("sun", p.x + p.face * 30, p.y - 80, 30, 1.0)
			anim("gold", p.x, p.y, 26, .9)
			P.hp = minf(P.mx_hp, P.hp + P.mx_hp * .12)
			fx.append({k = "txt", s = "+พลัง", x = p.x, y = p.y, z = 170.0, t = 0})
			for e in foes.duplicate():
				if absf(e.x - p.x) < 190 and absf(e.y - p.y) < 70:
					hit(p, e, 26, true, sg1(e.x - p.x) * 6)

# the last beat of a super: flash, a moment of slow motion, and the stand goes wild
func superBang(c: String) -> void:
	rumble(1.0, .4)
	flash(c, 9)
	slowT = 24
	shake = 20
	roar(1.0)
	thud(1.25)
	snd(60, .6, "sawtooth", .08)

func anim(nm: String, x: float, y: float, n: int, sc := 1.0, t0 := 0, tint := Color.WHITE) -> void:
	fx.append({k = "anim", a = nm, x = x, y = y, t = t0, n = n, s = sc, c = tint, mir = 1 if randf() < .5 else -1})

var FXT := {}
var FXM := {}
func fx_tex(nm: String) -> Array:
	if not FXT.has(nm):
		if FXM.is_empty():
			FXM = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fx/meta.json"))
		var a := []
		for i in 6:
			a.append(load("res://assets/fx/%s_%d.png" % [nm, i]))
		FXT[nm] = a
	return FXT[nm]

# ---------------------------------------------------------------- foes
func _boss_special(e: Ent, adx: float, ady: float) -> bool:
	if si == 1 and adx > 90:
		setst(e, "slam")
		return true
	if si == 2:
		setst(e, "call")
		return true
	if si == 3:
		setst(e, "curl" if (adx > 170 and ady < 60) else "chill")
		return true
	if si == 4:
		setst(e, "leap" if (adx > 110 and ady < 40 and randf() < .6) else "quake")
		return true
	if si == 5:
		setst(e, "slam" if (adx > 60 and adx < 260 and randf() < .45) else "hip")
		return true
	if si == 6:
		setst(e, "swing" if (adx < 130 and ady < 30 and randf() < .6) else "fling")
		return true
	if si == 7:  # closes up like a rock, puts his head down, or brings both fists down
		if e.gcd <= 0 and adx < 130 and randf() < .4:
			e.gcd = 300
			setst(e, "shield")
		else: setst(e, "header" if (adx > 110 and ady < 40 and randf() < .55) else "quake")
		return true
	if si == 8:
		setst(e, "sprint")
		return true
	if si == 9:
		setst(e, "shout" if (adx < 230 and ady < 40 and randf() < .6) else "header")
		return true
	if si == Preed.TEAM: return preed.special(e, adx, ady)
	return false

# phase 2: colour of the aura and what the boss shouts
const BCUT_T := 46
const ULT_NM := ["ฟรีคิกเพลิงแค้น!!", "กำแพงถล่มปฐพี!!", "ระดมยิงปืนใหญ่!!", "หนาวสะท้านโลก!!", "แผ่นดินเหล็กไหว!!", "ก้นเด้งล้างบาง!!", "พายุทอฟฟี่เดือด!!", "ภูผาถล่มเมือง!!", "เดือยทองสายฟ้า!!", "คำรามสะเทือนฟ้า!!", "ล้ำหน้าทั้งสนาม!!"]
const PH2 := [{c = "#ff3a2a", s = "กรรมการ!! พอกันที!!"}, {c = "#ffb03a", s = "กำแพงนี้ไม่มีวันล้ม!!"},
	{c = "#ff4a6a", s = "ขั้นสุดท้ายของกระบวนการ!!"}, {c = "#7fd4ff", s = "ทีนี้หนาวจริงแล้วนะ!!"},
	{c = "#ff8a3a", s = "เหยียบให้จมดินเลย!!"}, {c = "#ff5a9a", s = "ก้นนี้ประกันไว้ร้อยล้าน!!"}, {c = "#ffc23f", s = "เคี้ยวให้แหลกเลย!!"}, {c = "#ff7a5a", s = "แตกแล้ว... ยิ่งแข็ง!!"},
	{c = "#ffd23f", s = "เอ้กอี๊เอ้กเอ้กกก!!"}, {c = "#6fd0ff", s = "โอดินนน!! ขอพลัง!!"}, {c = "#ff4438", s = "ปี๊ดดด!! ไล่ออกให้หมด!!"}]
var phase_t := 0  # frames left of the phase 2 banner
var phase_nm := ""

# The big phase 2 moves (boss 2's is three slams in a row, handled in "slam"). Each one leaves the boss tired after.
func _boss_ult(e: Ent) -> void:
	var done := false
	match si:
		0:  # three free kicks, each down the lane the player was in when it was lined up
			for i in 3:
				var at := 36 + i * 24
				if e.t == at - 22:
					e.uy = P.y
					e.face = 1 if P.x > e.x else -1
					whistle()
				if e.t > at - 22 and e.t <= at:
					e.y += clampf(e.uy - e.y, -7, 7)
				if e.t == at:
					balls.append(mkball(e, e.x + e.face * 24, e.uy, 22, e.face * 11, e.dmg * .9, i == 2, false))
					balls[-1].fire = 1.0 if i < 2 else 1.7
					burst(e.x + e.face * 20, e.uy, 20, 12, FIRE_COLS, 6.0)
					shake = maxf(shake, 6)
					snd(320, .12, "square", .05)
					snd(100, .3, "sawtooth", .06)
			done = e.t >= 104
		2:  # shells march across the whole screen; one column is left safe
			if e.t == 16:
				var gap := randi_range(1, 5)
				var ltr := randf() < .5
				for i in 7:
					if i == gap:
						continue
					for yy in [TOP + 22, (TOP + BOT) / 2.0, BOT - 22]:  # the full depth of the street
						haz.append({x = cam + 80 + i * 133, y = yy, t = -(i if ltr else 6 - i) * 11, src = e, done = false})
				snd(500, .4, "square", .05)
			done = e.t >= 100
		3:  # ice bursts up where the player stands, five times
			for i in 5:
				if e.t == 18 + i * 17:
					haz.append({x = P.x, y = P.y, t = 0, src = e, done = false, kind = "ice"})
					snd(1100, .12, "sine", .04)
			done = e.t >= 120
		4:  # four stomps: each sends a ring along the ground, and shakes burning coal loose over the player
			for i in 4:
				var at := 24 + i * 32
				if e.t == at:
					stompQuake(e, true)
					haz.append({x = P.x, y = P.y, t = 0, src = e, done = false})
			done = e.t >= 150
		5:  # bounces from one edge of the screen to the other, backside first, a new lane each time
			if e.t == 1:
				e.chain = 5
				e.face = 1 if P.x > e.x else -1
			if e.t >= 26:
				if e.t % 40 == 26: whoosh(1.3)
				e.x += e.face * 13.0
				e.y += clampf(P.y - e.y, -1.1, 1.1)
				e.z = 10 + 8 * absf(sin(e.t * .2))
				if e.t % 3 == 0: fx.append({k = "dust", x = e.x - e.face * 30, y = e.y, t = 0})
				strike(e, [P], 58, e.dmg * 1.2, true, 24.0)
				if (e.x > cam + W - 60 and e.face > 0) or (e.x < cam + 60 and e.face < 0):
					e.x = clampf(e.x, cam + 60, cam + W - 60)
					fx.append({k = "txt", s = "ดึ๋ง!!", x = e.x - e.face * 50, y = e.y, z = 130.0, t = 0})
					shake = maxf(shake, 9)
					thud(1.1)
					matSnd("tyre", 1.0)
					e.face = -e.face
					e.hs.clear()
					e.chain -= 1
					if e.chain <= 0:
						e.z = 0
						done = true
		6:  # seven lumps of boiling toffee; the puddles stay, so the way out gets narrower
			for i in 7:
				if e.t == 14 + i * 13:
					e.face = 1 if P.x > e.x else -1
					flingGoo(e, P.x + (0.0 if i % 2 == 0 else rnd(-130, 130)), P.y + (0.0 if i % 2 == 0 else rnd(-40, 40)))
			done = e.t >= 124
		7:  # four hammer blows; every one shakes boulders loose from the roof
			for i in 4:
				if e.t == 28 + i * 34:
					e.face = 1 if P.x > e.x else -1
					stompQuake(e, true)
					for d in ([0] if i % 2 == 0 else [-1, 1]):
						haz.append({x = clampf(P.x + d * 95, cam + 30, cam + W - 30), y = P.y, t = 0, src = e, done = false, kind = "rock", seed = randi() % 100})
			done = e.t >= 160
		8:  # five sprints across the whole screen; each time his lane lights up first
			var u := (e.t - 1) % 54
			if u == 0:
				e.face = (1 if P.x > e.x else -1) if e.t == 1 else (1 if e.x < cam + W / 2 else -1)
				e.uy = P.y
				e.hs.clear()
				whistle()
			if u < 26: e.y += clampf(e.uy - e.y, -7, 7)
			if u == 26:
				whoosh(1.5)
				rumble(.3, .1)
			if u >= 26:
				var to: float = cam + W - 60 if e.face > 0 else cam + 60
				e.x = move_toward(e.x, to, 38)
				if e.x != to: strike(e, [P], 60, e.dmg * 1.15, true, 20.0)
				if u % 2 == 0: fx.append({k = "dust", x = e.x - e.face * 20, y = e.y, t = 0})
			done = e.t >= 54 * 5
		9:  # three roars; each shakes a ring out of the deck and brings a bolt down on the player
			for i in 3:
				var at := 30 + i * 46
				if e.t == at - 24: e.face = 1 if P.x > e.x else -1
				if e.t == at:
					roarWave(e)
					haz.append({x = e.x, y = e.y, t = 0, src = e, done = false, kind = "wave"})
					for d in [0, 1, -1]: haz.append({x = clampf(P.x + d * 170, cam + 30, cam + W - 30), y = P.y, t = -absi(d) * 8, src = e, done = false, kind = "bolt"})
			done = e.t >= 176
		Preed.TEAM: done = preed.ult(e)
		_:
			done = true
	if done:
		tired(e)

# powering up at half health: each boss's own element bursts out of the ground around him
func bossBlast(e: Ent) -> void:
	for i in 5:
		var x := e.x + (i - 2) * 62
		match si:
			0: anim("fire", x, e.y + 4, 36, 1.5 - absf(i - 2) * .25, -absi(i - 2) * 3)
			1, 7: burst(x, e.y, 4, 10, ROCK_COLS, 10.0)
			2: anim("bolt", x, e.y + 4, 26, .9, -i * 4, Color(1, .5, .5))
			4: anim("fire", x, e.y + 4, 36, 1.2 - absf(i - 2) * .2, -absi(i - 2) * 3, Color(1, .8, .7))
			5: burst(x, e.y, 10, 9, ["#ff5a9a", "#ffd23f", "#8fd0ff"], 9.0)
			6: burst(x, e.y, 20, 9, GOO_COLS, 8.0)
			8: burst(x, e.y, 20, 10, ["#ffd23f", "#ffffff", "#ff8a2a"], 10.0)
			9: anim("bolt", x, e.y + 4, 26, 1.0, -absi(i - 2) * 4, Color(.7, .9, 1))
			10: burst(x, e.y, 30, 9, ["#e8352e", "#ffd23f", "#ffffff"], 10.0)
			3: anim("ice", x, e.y + 4, 44, 1.7 - absf(i - 2) * .3, -absi(i - 2) * 3)
	mark({0: "scorch", 1: "crack", 2: "scorch", 3: "frost", 4: "crack", 5: "crack", 6: "goo", 7: "crack", 8: "crack", 9: "scorch", 10: "crack"}[si], e.x, e.y, 150)

# เจมส์'s toffee: flies in an arc to where the player was, then lies there and holds his feet
func flingGoo(e: Ent, x: float, y: float) -> void:
	haz.append({x = clampf(x, cam + 20, cam + W - 20), y = clampf(y, TOP + 4, BOT), t = 0, src = e, done = false, kind = "goo", sx = e.x + e.face * 40.0, seed = randi() % 1000})
	whoosh(1.1)
	snd(260, .14, "triangle", .05)

# แดน's boot comes down: a ring runs out along the ground (jump it)
func stompQuake(e: Ent, big := false) -> void:
	shake = maxf(shake, 13)
	snd(58, .5, "sawtooth", .08)
	thud(1.2)
	fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.2, col = "#ffb06a"})
	mark("crack", e.x + e.face * 20, e.y, 130 if big else 90)
	burst(e.x + e.face * 20, e.y, 6, 20, ROCK_COLS, 8.0)
	haz.append({x = e.x, y = e.y, t = 0, src = e, done = false, kind = "wave"})
	if P.hp > 0 and absf(P.x - e.x) < 95 and absf(P.y - e.y) < 40 and P.z < 25:
		hit(e, P, e.dmg * 1.2, true, sg1(P.x - e.x) * 6)

# เออร์ลิ่ง's roar: rings of sound rush out of his mouth (drawRoar); they blow the player back unless he guards
func roarWave(e: Ent) -> void:
	shake = maxf(shake, 13)
	roar(1.0)
	snd(75, .6, "sawtooth", .08)
	fx.append({k = "roar", x = e.x + e.face * 50, y = e.y, z = 112.0, f = e.face, t = 0, n = 26})

func tired(e: Ent) -> void:
	setst(e, "taunt")
	e.t = -30  # stands there longer than a normal taunt: the time to hit back
	fx.append({k = "txt", s = "หอบ... แฮ่กๆ", x = e.x, y = e.y, z = 190.0, t = 0})
	e.cd = 30
	e.ucd = 420

# frame on which a minion's punch lands: a long wind-up at first, a little shorter each stage
func hitAt() -> int:
	return maxi(16, 18 - lv() / 4) + (4 if level() == 0 else 0)  # nobody reacts in less than about 16 frames

# the frame a plain punch lands on: a boss winds up long enough to be read, a little quicker in phase 2
func atkAt(e: Ent) -> int:
	if not is_boss(e): return hitAt()
	return (24 if e.ph == 1 else 20) + (5 if level() == 0 else 0)

func upFoe(e: Ent) -> void:
	var f := e.f
	e.t += 1
	if e.state == "held":
		if P.state != "grab" or P.gv != e:
			setst(e, "hurt")
		else:
			e.x = P.x + P.face * 30
			e.y = P.y
			e.z = 0
			e.face = -P.face
			return
	if ev.runs(e): return
	if e.z > 0 and e.state in ["idle", "walk", "frozen"]:  # stopped in mid-air: drop to the ground
		e.z = maxf(0, e.z + minf(e.vz, 0) - .6)
		e.vz = minf(e.vz, 0) - .6 if e.z > 0 else 0.0
	if e.stk > 0:  # flat against the edge of the screen; then it spits him out
		e.stk -= 1
		e.z = maxf(20, e.z - .5)
		if e.stk == 0:
			var away := 1 if e.x < cam + W / 2.0 else -1
			e.vx = away * (11.0 + 2.5 * e.wl)
			e.vz = 6.5 + 1.2 * e.wl
			e.wl = 0
			e.thrown = true
			for o in foes: o.hs.erase(e)  # he can bowl over the same people again on the way back
			if not foes.any(func(o): return o != e and o.stk > 0): fx.append({k = "txt", s = "เด้ง!!", x = e.x + away * 70, y = e.y, z = e.z + 110, t = 0})
			snd(180, .25, "sine", .1)
			snd(520, .2, "triangle", .06)
			shake = maxf(shake, 8)
		return
	if e.wl > 0:
		if e.state != "down": e.wl = 0
		else:
			e.vz = .6 if e.z > 34 else 2.0  # no gravity until the edge
			if G % 2 == 0: fx.append({k = "dust", x = e.x, y = e.y, t = 0})
			if (e.vx > 0 and e.x > cam + W - 34) or (e.vx < 0 and e.x < cam + 34):
				wallSplat(e)
				return
	if e.thrown:
		if e.z <= 0 and e.vz <= 0:
			e.thrown = false
		else:
			if e.state == "down" and absf(e.vx) > 8 and ((e.x > cam + W - 26 and e.vx > 0) or (e.x < cam + 26 and e.vx < 0)):  # off the edge of the screen like off a wall
				e.vx *= -.35
				e.vz = maxf(e.vz, 4)
				fx.append({k = "hit", x = e.x, y = e.y, z = e.z + 40, t = 0})
				shout({k = "txt", s = "โครม!!", x = e.x + sg1(e.vx) * 50, y = e.y, z = 150.0, t = 0})
				shake = maxf(shake, 10)
				thud(1.25)
			for o in foes:
				if o != e and o.state != "down" and o.state != "dead" and o.state != "held" and absf(o.x - e.x) < 34 and absf(o.y - e.y) < 18 and not o.hs.has(e):
					o.hs[e] = true
					hit(P, o, 10, true, sg1(e.vx) * 5)
					if e.wl > 0 and o.state == "down" and not is_boss(o):  # swept along to the edge with him
						o.thrown = true
						o.wl = e.wl
						o.vx = e.vx * .85
						o.vz = 5
	if e.inv > 0: e.inv -= 1
	if e.cd > 0: e.cd -= 1
	if e.hf > 0: e.hf -= 1
	if e.rage > 0: e.rage -= 1
	if e.ucd > 0: e.ucd -= 1
	if e.k == "B" and e.ph == 1 and e.hp > 0 and e.hp < e.mx_hp * .5 and e.z <= 0 and P.hp > 0 \
			and (e.state in ["idle", "walk", "taunt"] or (e.state == "hurt" and e.t >= 6)):
		setst(e, "enrage")
		if voE == e: voStop()  # the roar is what is heard and read now
		e.say = ""
		e.sayT = 0
	if e.k == "B" and e.ph == 2 and e.hp > 0 and not e.fin and e.state != "groggy" and lock != null: backup(e)
	if e.gcd > 0: e.gcd -= 1
	if e.burn > 0:
		e.burn -= 1
		if e.hp <= 0 or e.state in ["dead", "groggy", "frozen"]: e.burn = 0
		elif e.burn % 20 == 0:
			e.hp = maxf(1, e.hp - 2)  # the fire hurts, but the last hit is the player's
			burst(e.x, e.y, 70, 2, FIRE_COLS, 3.0)
			for o in foes:  # and it jumps to whoever stands too close
				if o != e and o.burn <= 0 and e.burn > 60 and absf(o.x - e.x) < 44 and absf(o.y - e.y) < 18:
					setBurn(o, e.burn - 40)
	if stand_on(e): upStand(e)
	if si == Preed.TEAM and e.k == "B": preed.tick(e)
	if e.sayT > 0:
		e.sayT -= 1
		if e.sayT == 0: e.say = ""
	elif e.mouthy and e.say == "" and sayCd <= 0 and absf(e.x - cam - W / 2.0) < W / 2.0 - 60 and e.state in ["idle", "walk"] and intro == null:
		var own: Array = VO_OWN.get(foeKey(e), [])
		quip(e, own if not own.is_empty() and randf() < .4 else VO_TEASE, TEASE, 130)
		sayCd = 110 if story and tale.is_rival(si) else 200  # a rival's fans never shut up
	var pdx := P.x - e.x
	var pdy := P.y - e.y
	var adx := absf(pdx)
	var ady := absf(pdy)
	var pdown := P.hp <= 0
	var boss := is_boss(e)
	if e.k == "h":
		e.near = e.near + 1 if adx < 80 and ady < 24 else maxi(0, e.near - 2)
	match e.state:
		"idle", "walk":
			if pdown:
				e.state = "idle"
			else:
				e.face = 1 if pdx > 0 else -1
				if e.ph == 2 and e.cd <= 0 and e.ucd <= 0 and P.state != "down" and e.x > cam + 12 and e.x < cam + W - 12:
					e.chain = 3
					setst(e, "slam" if si == 1 else "ult")
					bcut = BCUT_T
					bcutE = e
					dimT = {0: 115, 1: 200, 2: 130, 3: 130, 4: 160, 5: 220, 6: 140, 7: 170, 8: 270, 9: 180, 10: 190}[si]
					snd(90, .5, "sawtooth", .07)
					roar(.7)
				elif e.k == "B" and si == 0 and e.cd <= 0 and adx < 380 and randf() < .02:
					setst(e, "flop")
				elif e.k == "B" and si > 0 and e.cd <= 0 and adx < 440 and randf() < .03 and _boss_special(e, adx, ady):
					pass
				elif e.look != "" and e.cd <= 0 and not foes.any(func(o): return o.state == "trio") and _fan_special(e, adx, ady):
					pass
				elif f.get("shield", 0) and e.gcd <= 0 and P.state in ["atk", "patk", "dash", "dashatk"] and adx < 130 and ady < 26 and randf() < .2:
					setst(e, "shield")
					sayLine(e, "6.4" if e.look == "g3c" else "4.8", 1, false)  # no bubble: the "kick it" hint goes there
					e.ns = 0
				elif e.k == "d" and e.cd <= 0 and ady < 14 and adx > 120 and adx < 300 and randf() < .03 and e.x > cam + 12 and e.x < cam + W - 12:
					setst(e, "slide")
					quip(e, ["4.7"], ["น้องรักมาแล้วคร้าบ~"], 70, 2)
				elif f.get("header", 0) and e.near > 70 and e.cd <= 25 and P.state != "down":
					setst(e, "scorpion")
					e.near = 0
				elif f.get("header", 0) and e.gcd <= 0 and adx > 90 and randf() < .02 and e.x > cam + 40 and e.x < cam + W - 40:
					setst(e, "preen")
					quip(e, ["4.10"], ["ขอเสยผมแป๊บ~"], 70, 2)
				elif f.get("header", 0) and e.cd <= 0 and ady < 18 and adx > 52 and adx < 320 and randf() < .06 and e.x > cam + 12 and e.x < cam + W - 12:
					setst(e, "header")
					quip(e, ["4.11"], ["โหม่งเดียวจบ!!"], 60, 2)
				elif f.get("butt", 0) and e.cd <= 0 and ady < 18 and adx > 110 and adx < 330 and randf() < .03 and e.x > cam + 12 and e.x < cam + W - 12:
					setst(e, "butt")
				elif f.get("dash", 0) and e.cd <= 0 and ady < 16 and adx > 130 and adx < 300 and randf() < .04 and e.x > cam + 12 and e.x < cam + W - 12:
					setst(e, "dash")
				elif adx < f.reach + 6 and ady < 14 and e.cd <= 0 and busy() < 2 and P.state != "down" and e.x > cam + 12 and e.x < cam + W - 12:
					setst(e, "atk")
				else:
					var side := -1 if pdx > 0 else 1
					var tx: float = P.x + side * (f.reach - 6)
					if tx < cam + 40 or tx > cam + W - 40:  # never fight from off-screen: take the other side
						tx = P.x - side * (f.reach - 6)
					var ty := P.y + (e.oy if adx > f.reach + 30 else 0.0)
					var dx := tx - e.x
					var dy := ty - e.y
					var d := sqrt(dx * dx + dy * dy * 1.96)
					var sp: float = f.spd * (1.35 if e.ph == 2 else 1.0) * (1.4 if e.rage > 0 else 1.0)
					if e.x < cam + 20 or e.x > cam + W - 20: sp = maxf(sp, 3.6)  # he runs onto the screen
					if d > 3:
						e.x += dx / d * sp
						e.y += dy / d * sp * .75
						e.wd += sp
						e.state = "walk"
					else:
						e.state = "idle"
		"groggy":
			injT -= 1
			if e.t > 20 and e.t % 24 == 0: e.face = -e.face
			if injT <= -100:  # nobody threw the last punch: he topples by himself
				lastPunch(e, sg1(e.x - P.x))
		"enrage":  # boss at half health: roars, can't be hurt, then comes back stronger
			e.inv = 4
			if e.t == 1:
				phase_t = 110
				phase_nm = e.nm
				snd(120, .6, "sawtooth", .06)
			if e.t < 40 and e.t % 5 == 0:
				shake = maxf(shake, 3)
				fx.append({k = "dust", x = e.x + rnd(-40, 40), y = e.y + rnd(-6, 6), t = 0})
			if e.t == 40:
				e.ph = 2
				musicP.pitch_scale = 1.08
				shake = 15
				roar(1.0)
				thud(1.25)
				fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.6, col = PH2[si].c})
				flash(PH2[si].c, 8)
				bossBlast(e)
				if adx < 170 and ady < 60 and P.z <= 0 and P.state in ["idle", "walk", "atk", "patk", "kick", "parry", "dash", "dashatk", "stomp", "charge"]:
					setst(P, "hurt")  # blown back, no damage
					P.hk = "hurt"
					P.vx = sg1(P.x - e.x) * 12
				if lock != null:
					queue("gs" if si in [2, 4, 6] else "g")
			if e.t >= 78:
				setst(e, "idle")
				e.cd = 20
				e.ucd = 60
		"ult":
			_boss_ult(e)
		"blow", "deal", "offside", "rewind": preed.step(e)
		"poach", "whirl", "blast", "tale", "mags", "wipe": reds.step(e)
		"atk":
			var at := atkAt(e)
			if e.t >= at and e.t <= at + 3:
				strike(e, [P], f.reach, e.dmg, false)
			if boss and e.t == at + 8:
				e.hs = {}
			if boss and e.t >= at + 12 and e.t <= at + 15:
				strike(e, [P], f.reach + 6, e.dmg * 1.2, true)
			if e.t >= at + (24 if boss else 16):
				setst(e, "idle")
				e.cd = rnd(40, 110) * (.4 if e.ph == 2 else (.6 if boss else 1.0))
				if boss and randf() < .35:
					setst(e, "taunt")
		"dash":
			if e.t == 8:
				snd(200, .2, "sawtooth", .03)
			if e.t >= 8:
				e.x += e.face * 7 * maxf(0, 1 - (e.t - 8) / 30.0)
				strike(e, [P], 40, e.dmg, true)
			if e.t >= 40:
				setst(e, "idle")
				e.cd = rnd(90, 160)
				if boss and randf() < .5:
					setst(e, "taunt")
		"hugrun":  # stocky fan: charges in to grab the player in a bear hug
			if e.t >= 12:
				e.x += e.face * 5.5
				e.y += clampf(P.y - e.y, -1.5, 1.5)
				if P.state in ["idle", "walk", "atk", "parry"] and P.z <= 0 and P.inv <= 0 and absf(P.x - e.x) < 34 and absf(P.y - e.y) < 16 and P.hb == null:
					setst(e, "hug")
					voStop()
					quip(e, ["7.2"], [], 60, 2)
					setst(P, "caught")
					P.hb = e
					P.esc = 0
					fx.append({k = "txt", s = "ล็อกตัว!! กดรัวๆ!", x = P.x, y = P.y, z = 170.0, t = 0})
					snd(260, .2, "square", .05)
			if e.state == "hugrun" and e.t >= 44:
				setst(e, "idle")
				e.cd = rnd(80, 140)
		"hug":
			if P.state != "caught" or P.hb != e:
				setst(e, "idle")
				e.cd = rnd(120, 180)
			else:
				e.face = P.face  # from behind: he stands at the player's back, facing the same way
				e.x = P.x - P.face * 22
				e.y = P.y - 1
				if e.t % 50 == 49:
					P.hp -= 2
					P.hf = 6
					thud(.6)
				if e.t >= 170 or P.hp <= 0:  # squeezed too long: thrown down
					P.hb = null
					setst(P, "idle")
					hit(e, P, e.dmg * 1.4, true, e.face * 5)
					setst(e, "idle")
					e.cd = rnd(140, 200)
		"slide":  # slim fan: low sliding tackle along the row; jump over it
			if e.t >= 10 and e.t < 40:
				e.x += e.face * 7.5 * (1.0 - (e.t - 10) / 45.0)
				e.x = clampf(e.x, cam - 30, cam + W + 30)
				if P.z < 8:
					strike(e, [P], 42, e.dmg * 1.3, true, 18.0)
			if e.look == "gex" and e.t == 44: talk(e, pick(EX_ACHE), 70)
			if e.t >= (112 if e.look == "gex" else 56):  # the old man's back gives out: he is open for a good second
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"flash":  # the star's selfie: whoever looks into the camera sees stars. Block, turn away or get out of reach
			if e.t < 30: e.face = 1 if pdx > 0 else -1
			if e.t == 12 or e.t == 24: snd(1400, .05, "square", .04)
			if e.t == 38:
				snd(2400, .08, "square", .05)
				flash(Color.WHITE, 6)
				fx.append({k = "ring", x = e.x + e.face * 40, y = e.y - 60, t = 0, s = .9, col = "#ffffff"})
				if pdx * e.face > 0 and absf(pdx) < 190 and absf(pdy) < 46 and P.face == -e.face and P.inv <= 0 and P.hb == null and hotT <= 0 and P.state in ["idle", "walk", "run"]:
					P.stun = 46
					setst(P, "idle")
					talk(e, "แชะ!! ลงสตอรี่~", 60)
			if e.t >= 72:
				setst(e, "idle")
				e.cd = rnd(110, 180)
		"cry":  # false tears; leave him alone and the slap comes
			e.face = 1 if pdx > 0 else -1
			if e.t >= 62:
				if absf(pdx) < 90 and absf(pdy) < 20:
					setst(e, "smash")
					e.t = 14
					talk(e, "ตัดฉาก!! หลอกน่ะ!!", 60)
				else:
					setst(e, "idle")
					e.cd = 40
		"shoot":  # stage 3 goalkeeper: tosses a ball up and punches it down the row
			if e.t < 30:
				e.face = 1 if pdx > 0 else -1
			if e.t == 34:
				balls.append(mkball(e, e.x + e.face * 34, e.y, 58, e.face * 6.0, e.dmg, false, false))
				whoosh(1.2)
				snd(300, .1, "square", .04)
			if e.t >= 58:
				setst(e, "idle")
				e.cd = rnd(110, 190)
		"smash":  # shovel or lollipop: a long wind-up, then a blow with a lot of reach
			if e.t < 24:
				e.face = 1 if pdx > 0 else -1
			if e.t == 28: whoosh(1.3)
			if e.t >= 30 and e.t <= 34:
				strike(e, [P], {gcel = 74.0, gnews = 132.0, g11b = 132.0, gex = 88.0, g2g = 84.0}.get(e.look, 100.0), e.dmg * (1.2 if e.look in ["gnews", "g11b"] else 1.5), true, 16.0 if e.look in ["gnews", "g11b"] else 24.0)
			if e.t == 31 and e.look == "g7":
				shake = maxf(shake, 5)
				thud(1.0)
				mark("crack", e.x + e.face * 78, e.y, 34)
			if e.t >= 60:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"toss":  # a handful of sweets: three rows of them, so step right out of the way or jump
			if e.t < 24:
				e.face = 1 if pdx > 0 else -1
			if e.t == 28:
				whoosh(1.0)
				if e.look == "g9b":  # one egg, straight at his face
					balls.append(mkball(e, e.x + e.face * 46, e.y, 66, e.face * 7.5, e.dmg * .9, false, false))
					balls[-1].egg = 1
				elif e.look == "g8b":  # the cat, claws out
					balls.append(mkball(e, e.x + e.face * 50, e.y, 60, e.face * 6.5, e.dmg * .9, false, true))
					balls[-1].cat = 1
					snd(900, .3, "sawtooth", .03)
				elif e.look == "gcel":  # a kiss, slow, and it follows the lane he stands in
					balls.append(mkball(e, e.x + e.face * 44, e.y, 74, e.face * 4.2, e.dmg * .9, false, false))
					balls[-1].heart = 1
				else: for i in 3:
					balls.append(mkball(e, e.x + e.face * (34 - absi(i - 1) * 12), e.y + (i - 1) * 24, 46, e.face * 5.5, e.dmg * .7, false, false))
					balls[-1].candy = ["#ff5a7a", "#5fd0ff", "#ffd23f"][i]
					if e.look == "g10": balls[-1].coin = 1
					if e.look == "gnews": balls[-1].page = i
			if e.t >= 54:
				setst(e, "idle")
				e.cd = rnd(110, 180)
		"quake":  # แดน lifts his boot high, then stamps
			if e.t < 26:
				e.face = 1 if pdx > 0 else -1
			if e.t == 28: stompQuake(e)
			if e.t >= 66:
				setst(e, "idle")
				e.cd = rnd(110, 170)
		"leap":  # ... or throws himself at the player, arms spread like a bridge
			if e.t < 18:
				e.face = 1 if pdx > 0 else -1
				e.y += clampf(pdy, -1.5, 1.5)
			if e.t == 18:
				e.vz = 5
				whoosh(1.4)
			if e.t >= 18 and (e.vz > 0 or e.z > 0):
				e.z = maxf(0, e.z + e.vz)
				e.vz -= .42
				e.x = clampf(e.x + e.face * 10, cam - 30, cam + W + 30)
				if P.z < 70: strike(e, [P], 74, e.dmg * 1.4, true, 26.0)
				if e.z <= 0:
					e.vz = 0
					shake = maxf(shake, 9)
					thud(1.1)
					for i in 4: fx.append({k = "dust", x = e.x + rnd(-40, 40), y = e.y, t = 0})
			if e.t >= 74:
				e.z = 0
				setst(e, "idle")
				e.cd = rnd(110, 170)
		"fling":  # เจมส์: a lump of toffee at the player's feet
			if e.t < 22:
				e.face = 1 if pdx > 0 else -1
			if e.t == 24: flingGoo(e, P.x, P.y)
			if e.t >= 50:
				setst(e, "idle")
				e.cd = rnd(100, 160)
		"hip":  # จอห์น แม็กก้น: turns round and flies in backside first
			if e.t == 1: e.landed = 0
			if e.t < 26:
				e.face = 1 if pdx > 0 else -1
				e.y += clampf(pdy, -1.6, 1.6)
			if e.t == 26: whoosh(1.4)
			if e.t >= 26 and e.t < 54:
				e.x = clampf(e.x + e.face * 10.5, cam - 30, cam + W + 30)
				e.z = 26 * sin((e.t - 26) / 28.0 * PI)
				strike(e, [P], 56, e.dmg * 1.4, true, 24.0)
				if e.hs.size() > 0 and e.landed == 0:
					e.landed = 1
					shake = maxf(shake, 11)
					fx.append({k = "txt", s = "ดึ๋ง!!", x = P.x, y = P.y, z = 165.0, t = 0})
			if e.t == 54: e.z = 0
			if e.t >= 66:
				e.landed = 0
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"sprint":  # มิคกี้: down on his marks, then a run too fast to follow; in phase 2 he turns and comes back
			if e.t == 1 and e.chain <= 0: e.chain = 2 if e.ph == 2 else 1
			if e.t < 32:
				e.face = 1 if pdx > 0 else -1
				e.y += clampf(pdy, -1.8, 1.8)
			if e.t == 32: whoosh(1.5)
			if e.t >= 32 and e.t < 62:
				e.x += e.face * 17.0
				if e.t % 2 == 0: fx.append({k = "dust", x = e.x - e.face * 20, y = e.y, t = 0})
				strike(e, [P], 54, e.dmg * 1.3, true, 20.0)
				if (e.face > 0 and e.x > cam + W - 70) or (e.face < 0 and e.x < cam + 70):
					e.x = clampf(e.x, cam + 70, cam + W - 70)
					e.t = 62
			if e.t >= 62 and e.t < 76: e.x = clampf(e.x + e.face * (76 - e.t) * .5, cam + 50, cam + W - 50)
			if e.t == 80 and e.chain > 1:
				e.chain -= 1
				setst(e, "sprint")
				e.t = 12
			elif e.t >= 104:
				e.chain = 0
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"shout":  # เออร์ลิ่ง fills his chest, then roars
			if e.t < 30: e.face = 1 if pdx > 0 else -1
			if e.t == 36: roarWave(e)
			if e.t >= 38 and e.t <= 50: strike(e, [P], 70 + (e.t - 38) * 16, e.dmg * 1.3, true, 34.0)
			if e.t >= 78:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"spur":  # the rooster fan: flaps up into the air, then comes down heels first
			if e.t < 18:
				e.face = 1 if pdx > 0 else -1
				e.y += clampf(pdy, -1.4, 1.4)
			if e.t == 18:
				e.vz = 5.6
				whoosh(1.2)
			if e.t >= 18 and (e.vz > 0 or e.z > 0):
				e.z = maxf(0, e.z + e.vz)
				e.vz -= .38
				e.x = clampf(e.x + e.face * 6.4, cam - 30, cam + W + 30)
				if e.t >= 24 and P.z < 70: strike(e, [P], 58, e.dmg * 1.3, true, 20.0)
				if e.z <= 0:
					e.vz = 0
					for i in 2: fx.append({k = "dust", x = e.x + rnd(-20, 20), y = e.y, t = 0})
			if e.t >= 74:
				e.z = 0
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"tray":  # the butler's silver tray: out, and back again to his hand
			if e.t < 24: e.face = 1 if pdx > 0 else -1
			if e.t == 26:
				whoosh(1.2)
				balls.append(mkball(e, e.x + e.face * 44, e.y, 62, e.face * 8.5, e.dmg * .9, false, false))
				balls[-1].tray = -e.face * .13
				balls[-1].life = 150
			if e.t >= 74:
				setst(e, "idle")
				e.cd = rnd(110, 180)
		"bow":  # a deep bow, very polite, with the head as a hammer
			if e.t < 14: e.face = 1 if pdx > 0 else -1
			if e.t == 21: whoosh(1.0)
			if e.t >= 22 and e.t <= 26: strike(e, [P], 74, e.dmg * 1.4, true, 20.0)
			if e.t >= 60:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"swing":  # ... or his own giant lollipop, all the way round
			if e.t == 20: whoosh(1.4)
			if e.t >= 22 and e.t <= 27:
				strike(e, [P], 122, e.dmg * 1.5, true, 30.0)
			if e.t >= 54:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"despair":  # one of his team fell: hands on his head, wide open
			if e.t >= 70:
				setst(e, "idle")
				e.cd = rnd(40, 90)
		"type":  # the troll types away, and the comment flies out of the keyboard
			e.face = 1 if pdx > 0 else -1
			if e.t < 50 and e.t % 6 == 0: snd(rnd(1500, 2100), .025, "square", .025)
			if e.t == 50:
				whoosh(1.2)
				balls.append(mkball(e, e.x + e.face * 40, e.y, 48, e.face * 4.6, e.dmg * .8, false, false))
				balls[-1].say = pick(TROLL_SHOTS)
			if e.t >= 84:
				setst(e, "idle")
				e.cd = rnd(110, 180)
		"bat":  # both hands on the keyboard, like a bat
			if e.t < 16: e.face = 1 if pdx > 0 else -1
			if e.t == 19: whoosh(1.2)
			if e.t >= 21 and e.t <= 25:
				strike(e, [P], 90, e.dmg * 1.5, true, 22.0)
			if e.t >= 52:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"cower":  # hides behind the keyboard, then runs for it
			e.face = 1 if pdx > 0 else -1
			if e.t >= 44:
				if absf(pdx) < 170:
					setst(e, "flee")
					talk(e, pick(TROLL_FLEE), 60)
				else:
					setst(e, "idle")
		"flee":
			if e.t == 1: e.face = (-1 if pdx > 0 else 1)
			e.x += e.face * 3.3
			if e.x < cam + 40 or e.x > cam + W - 40 or e.t >= 75:
				e.x = clampf(e.x, cam + 40, cam + W - 40)
				setst(e, "idle")
				e.face = -e.face
				e.cd = 20
		"order":  # glasses fan: glint, then point and order the others in (they get faster and hit harder)
			if e.t == 24:
				var n := 0
				for o in foes:
					if o != e and o.hp > 0 and o.state != "dead" and not is_boss(o):
						o.rage = maxi(o.rage, 360)
						n += 1
				if n > 0:
					snd(900, .12, "square", .05)
			if e.t >= 56:
				setst(e, "idle")
				e.cd = rnd(240, 360)
		"stats":  # the statistics guru calls his spirit, then goes on fighting with it at his shoulder
			if e.look == "gtv":
				if e.t == 6: snd(1250, .06, "square", .04)  # click
				if e.t == 12: e.ucd = STAND_BEAT * STAND_N  # from here on a blow does not make it vanish
				if e.t > 12: tvFall(e)
			elif e.t == 26:
				snd(180, .5, "sawtooth", .06)
				shake = maxf(shake, 5)
			if e.t >= STAND_OUT:
				e.uy = -e.face * 50.0
				if e.look != "gtv": fx.append({k = "ring", x = e.x + e.uy, y = e.y, t = 0, s = .5, col = "#7fe8d8"})
				e.ucd = STAND_BEAT * STAND_N
				setst(e, "idle")
				e.gcd = e.ucd + 260
				e.cd = 30
		"trio":  # the three Chelsea fans: surround the player, warn, then all punch at once
			var tg := trioTarget(e)
			if e.t >= 49 and not trio_ready:
				e.t = 49
			if e.t < 80:  # keep closing in until the punch: walking away doesn't escape it
				var dx := tg.x - e.x
				var dy := tg.y - e.y
				var d := sqrt(dx * dx + dy * dy)
				var sp := 4.5 if e.t < 50 else 3.0
				if d > 3:
					e.x += dx / d * minf(sp, d)
					e.y += dy / d * minf(sp * .75, d)
			e.face = 1 if P.x > e.x else (-1 if P.x < e.x else e.face)
			if e.t >= 80 and e.t <= 84 and P.z < 24:
				strike(e, [P], 96, e.dmg * 1.7, true, 60.0)
			if e.t >= 104:
				setst(e, "idle")
				e.cd = rnd(60, 110)
		"shield":  # โล่น้องรัก: blocks everything from the front; kick it, or get round behind him
			if e.t >= 75:
				setst(e, "idle")
				e.gcd = randi_range(150, 260)
				e.cd = minf(e.cd, 15)
		"header":  # คิงหัวโต: lines up the header, then charges head first; light hits don't stop him
			if e.t < 34:
				e.face = 1 if pdx > 0 else -1
				e.y += clampf(pdy, -1.2, 1.2)
			if e.t == 34:
				snd(150, .3, "sawtooth", .06)
			if e.t >= 34 and e.t < 64:
				e.x = clampf(e.x + e.face * 7.5, cam - 30, cam + W + 30)
				if e.t % 4 == 0: fx.append({k = "dust", x = e.x - e.face * 16, y = e.y, t = 0})
				strike(e, [P], 46, e.dmg * 1.5, true, 22.0)
				if e.hs.size() > 0:
					shake = maxf(shake, 11)
					fx.append({k = "txt", s = "โป๊ก!!" if e.k == "h" or boss else "ดึ๋ง!!", x = P.x, y = P.y, z = 165.0, t = 0})
					setst(e, "idle")
					e.cd = rnd(110, 170)
			if boss: e.z = 16 * sin(clampf((e.t - 34) / 30.0, 0, 1) * PI) if e.state == "header" else 0.0
			if e.state == "header" and e.t >= 64:
				if boss: tired(e)
				else: setst(e, "dizzy")
		"preen":  # คิงหัวโต fixes his hair: free hits, but let him finish and he comes back sure of himself
			if e.t >= 80:
				setst(e, "idle")
				e.gcd = randi_range(420, 640)
				e.cd = 10
				e.rage = 300
				talk(e, "หล่อแล้ว ลุย!!", 60)
				snd(1200, .18, "sine", .05)
		"scorpion":  # dives forward and whips both heels over: hits in front and behind
			if e.t == 16:
				e.vz = 7
				whoosh(1.2)
			if e.t >= 16 and (e.vz > 0 or e.z > 0):
				e.z = maxf(0, e.z + e.vz)
				e.vz -= .6
				e.x += e.face * 2.5
				if e.z <= 0: e.vz = 0
			if e.t >= 20 and e.t <= 32 and not e.hs.has(P) and adx < 78 and ady < 28 and P.z < 60:
				if hit(e, P, e.dmg * 1.4, true, sg1(pdx) * 6):
					e.hs[P] = true
			if e.t >= 62:  # has to pick himself up afterwards
				e.z = 0
				e.vz = 0
				setst(e, "idle")
				e.cd = rnd(90, 140)
		"butt":  # จ่าเม้ง: push the shades up (tell), then a flying headbutt along the row
			if e.t == 1:
				quip(e, ["4.6"], ["จ่าสั่งลุย!!"], 60, 2)
				snd(900, .1, "square", .04)
			if e.t >= 32 and e.t < 58:
				if e.t == 32:
					snd(220, .25, "sawtooth", .04)
				e.x += e.face * 8.5
				e.x = clampf(e.x, cam - 30, cam + W + 30)
				strike(e, [P], 44, e.dmg * 1.5, true, 22.0)
				if e.hs.size() > 0:
					setst(e, "idle")
					e.cd = rnd(100, 160)
			if e.t >= 58:
				setst(e, "dizzy")
		"frozen":  # iced by the blue super: stands still until it thaws (or is hit)
			if e.t >= e.frz:
				burst(e.x, e.y, 50, 10, ICE_COLS, 4.0)
				setst(e, "idle")
				e.cd = 20
		"swirl":  # spinning in the storm super, which moves him; if it ends early he just drops
			if P.state != "sp":
				setst(e, "down")
				e.vz = 1
				e.vx = 0
		"dizzy":  # missed: stumbles and stands there, open to a counter
			if e.t >= 50:
				setst(e, "idle")
				e.cd = rnd(90, 150)
		"taunt":
			if e.t >= 70:
				setst(e, "idle")
				e.cd = 20
		"slam":
			if e.t == 1:
				e.landed = 0
			if e.t == 14:
				e.vz = 11
				e.jx = clampf((P.x - e.x) / 36.0, -7, 7)
				e.jy = clampf((P.y - e.y) / 36.0, -3, 3)
				snd(300, .2, "triangle", .04)
			if e.t > 14 and not e.landed:
				e.z += e.vz
				e.vz -= .6
				e.x += e.jx
				e.y += e.jy
				if e.z <= 0:
					e.z = 0
					e.landed = e.t
					shake = 13
					snd(60, .5, "sawtooth", .08)
					fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.2, col = "#ffd23f"})
					anim("gold", e.x, e.y, 26, .9 if e.ph == 1 else 1.3, 0, Color(1, .8, .55))
					mark("crack", e.x, e.y, 90 if e.ph == 1 else 140)
					burst(e.x, e.y, 6, 18 if e.ph == 1 else 32, ROCK_COLS, 8.0)
					if e.ph == 2: flash("#ffcf80", 5)
					if e.ph == 2:  # the ground ripples outward: jump over it
						haz.append({x = e.x, y = e.y, t = 0, src = e, done = false, kind = "wave"})
					if P.hp > 0 and absf(P.x - e.x) < 125 and absf(P.y - e.y) < 52 and P.z < 25:
						hit(e, P, e.dmg * 1.3, true, sg1(P.x - e.x) * 6)
			if e.landed and e.t > e.landed + 22:
				e.landed = 0
				if e.chain > 1 and e.ph == 2 and P.hp > 0:
					e.chain -= 1
					setst(e, "slam")
					e.face = 1 if P.x > e.x else -1
				elif e.chain == 1:
					e.chain = 0
					tired(e)
				else:
					setst(e, "idle")
					e.cd = rnd(110, 170)
		"flop":
			if e.t == 1:
				snd(300, .3, "sawtooth", .03)
			if e.t == 38:
				whistle()
				swell += .08
			if e.t == 50:
				var gs := []
				for o in foes:
					if o != e and o.hp > 0 and o.state != "down" and o.state != "dead":
						gs.append(o)
				for o in gs:
					o.face = 1 if P.x > o.x else -1
					balls.append(mkball(o, o.x + o.face * 20, o.y, 22, o.face * 8, 9, true, true))
				if gs.is_empty():
					e.pk = true
					e.face = 1 if P.x > e.x else -1
			if e.pk and e.t == 74:
				balls.append(mkball(e, e.x + e.face * 24, e.y, 22, e.face * 10, e.dmg * 1.2, true, false))
				snd(320, .12, "square", .05)
			if e.t >= (90 if e.pk else 80):
				e.pk = false
				setst(e, "idle")
				e.cd = rnd(140, 200)
		"call":
			if e.t == 1:
				snd(500, .3, "square", .04)
			if e.t == 18 or e.t == 30 or e.t == 42:
				var n := e.t == 18
				haz.append({x = P.x + (0.0 if n else rnd(-70, 70)), y = clampf(P.y + (0.0 if n else rnd(-25, 25)), TOP, BOT), t = 0, src = e, done = false})
			if e.t >= 62:
				setst(e, "idle")
				e.cd = rnd(140, 200)
		"curl":
			if e.t == 18:
				balls.append(mkball(e, e.x + e.face * 24, e.y, 26, e.face * 6.5, e.dmg * 1.1, true, true))
				balls[-1].ice = 1.0
				snd(320, .12, "square", .05)
			if e.t >= 34:
				setst(e, "idle")
				e.cd = rnd(80, 130)
		"chill":
			if e.t == 30:
				fx.append({k = "ring", x = e.x, y = e.y, t = 0, s = 1.6, col = "#bfe9ff"})
				flash("#bfe9ff", 7)
				shake = maxf(shake, 7)
				mark("frost", e.x, e.y, 280, 130)
				for i in 12:
					var a := i * TAU / 12
					var q := 130 if i % 2 else 235
					anim("ice", e.x + cos(a) * q, clampf(e.y + sin(a) * q * .4, TOP, BOT + 20), 38, .8 + .3 * (i % 2), -(i % 2) * 6)
				burst(e.x, e.y, 80, 24, ICE_COLS, 9.0)
				snd(900, .4, "sine", .04)
				if P.hp > 0 and Vector2(P.x - e.x, (P.y - e.y) * 2).length() < 290 and P.inv <= 0 and P.z <= 12 and P.state != "parry":
					P.stun = 75
					fx.append({k = "txt", s = "มึน!", x = P.x, y = P.y, z = 150.0, t = 0})
			if e.t >= 62:
				setst(e, "idle")
				e.cd = rnd(150, 210)
		"hurt":
			e.x += e.vx
			e.vx *= .85
			if e.z > 0 or e.vz > 0:
				fall(e)
			if e.t >= (10 if boss else 23) and e.z <= 0:
				setst(e, "idle")
		"down":
			fall(e)
			if e.drop and e.z <= 0 and e.vz <= 0:
				e.drop = false
				if e.hp > 0: e.hp = maxf(1, e.hp - 8)
				e.hf = 6
				shake = maxf(shake, 7)
				mark("crack", e.x, e.y, 34)
				fx.append({k = "hit", x = e.x, y = e.y, z = 14.0, t = 0})
			if e.z == 0 and e.t > 18 and e.hp <= 0:
				setst(e, "dead")
				die(e)
			elif e.z == 0 and e.t > (80 if boss else 108) and e.hp > 0:
				setst(e, "idle")
				e.inv = 40
				e.cd = 40
				if e.daze > 0:
					setst(e, "dizzy")
					e.t = 50 - e.daze
					e.daze = 0
					e.inv = 0
		"dead":
			if e.t > 48:
				e.gone = true
	e.y = clampf(e.y, TOP, BOT)
	e.x = clampf(e.x, room_x0() - 60, room_x0() + room_w() + 60)
	if lock != null:
		if e.seen: e.x = clampf(e.x, cam + 24, cam + W - 24)
		elif e.x > cam + 24 and e.x < cam + W - 24: e.seen = true

func mkball(src: Ent, x: float, y: float, z: float, vx: float, dmg: float, kd: bool, curve: bool) -> Dictionary:
	return {src = src, x = x, y = y, z = z, vx = vx, dmg = dmg, kd = kd, curve = curve, life = 130 if curve else 120, r = 0.0, done = false}

func upBalls() -> void:
	for b in balls:
		b.life -= 1
		b.x += b.vx
		b.r += b.vx * .06
		if b.has("heavy"): reds.ball(b)
		if b.has("tray"):
			b.vx += b.tray
			if absf(b.vx) < .2: b.hit2 = true  # on the way back it can hit once more
			if b.has("hit2") and is_instance_valid(b.src) and absf(b.x - b.src.x) < 26: b.done = true
		if b.curve:
			b.y += clampf(P.y - b.y, -1.3, 1.3)
		if not b.done and not b.has("spent") and absf(P.x - b.x) < 22 and absf(P.y - b.y) < 20 and P.z < 70 and P.hp > 0:
			if hit(b.src, P, b.dmg, b.kd, sign(b.vx) * 4):
				b.done = not b.has("tray")
				if b.has("tray"): b.spent = true
				if b.has("egg"):
					burst(P.x, P.y, 80, 14, ["#ffffff", "#ffd23f", "#ffb02a"], 4.0)
					fx.append({k = "txt", s = "แผละ!!", x = P.x, y = P.y, z = 165.0, t = 0})
				if b.has("cat"):
					burst(P.x, P.y, 80, 8, ["#ff5468", "#ffffff"], 5.0)
					fx.append({k = "txt", s = "แง้ว!! ข่วน!!", x = P.x, y = P.y, z = 165.0, t = 0})
				if b.has("card"):
					burst(P.x, P.y, 80, 8, ["#e8352e", "#ffffff"], 5.0)
					fx.append({k = "txt", s = "โดนใบแดง!!", x = P.x, y = P.y, z = 165.0, t = 0})
				if b.has("coin"): burst(P.x, P.y, 60, 6, ["#ffd23f", "#fff2a8"], 5.0)
				if b.has("fire"):
					anim("fire", P.x, P.y + 3, 30, .8 * b.fire)
					burst(P.x, P.y, 50, 18, FIRE_COLS, 7.0)
					shake = maxf(shake, 9 * b.fire)
				elif b.has("ice"):
					burst(P.x, P.y, 50, 14, ICE_COLS, 5.0)
		if b.life <= 0 or b.x < cam - 80 or b.x > cam + W + 80:
			b.done = true
	balls = balls.filter(func(b): return not b.done)

func upItems() -> void:
	for it in items:
		it.t += 1
		if absf(P.x - it.x) < 30 and absf(P.y - it.y) < 20 and P.hp > 0 and P.hp < P.mx_hp and P.z < 20:
			it.done = true
			P.hp = minf(P.mx_hp, P.hp + 35)
			snd(880, .15, "triangle", .05)
			fx.append({k = "txt", x = it.x, y = it.y, z = 60.0, s = "+35", t = 0})
	items = items.filter(func(i): return not i.get("done", false))

func sep() -> void:
	for i in foes.size():
		for j in range(i + 1, foes.size()):
			var a: Ent = foes[i]
			var b: Ent = foes[j]
			if a.state == "held" or b.state == "held":
				continue
			var dx := b.x - a.x
			var dy := b.y - a.y
			if absf(dx) < 28 and absf(dy) < 12:
				var s := 1.0 if dx >= 0 else -1.0
				a.x -= s * .8
				b.x += s * .8

const GOO_FLY := 30  # frames a lump of toffee is in the air

func waveR(t: int) -> float:
	return 24 + t * 6.5

func upHaz() -> void:
	if gooT > 0: gooT -= 1
	reds.tick()
	for h in haz:
		h.t += 1
		var kind: String = h.get("kind", "")
		if kind == "wave":
			var d := Vector2(P.x - h.x, (P.y - h.y) * 3).length()
			if h.t > 14 and absf(d - waveR(h.t)) < 16 and P.z < 12 and hit(h.src, P, 11, true, sg1(P.x - h.x) * 4):
				h.done = true
			if h.t >= 56:
				h.done = true
		elif kind == "goo":
			if h.t == GOO_FLY:
				burst(h.x, h.y, 8, 16, GOO_COLS, 6.0)
				snd(130, .2, "triangle", .07)
				thud(.7)
				if P.hp > 0 and absf(P.x - h.x) < 40 and absf(P.y - h.y) < 22 and P.z < 40: hit(h.src, P, 9, false, sg1(P.x - h.x) * 2)
			elif h.t > GOO_FLY and P.z <= 0 and ((P.x - h.x) / 54) ** 2 + ((P.y - h.y) / 19) ** 2 < 1:
				if gooT <= 0:
					fx.append({k = "txt", s = "หนึบ!! กระโดดหนี!", x = P.x, y = P.y, z = 165.0, t = 0})
				gooT = 4
			if h.t >= GOO_FLY + 260:
				h.done = true
		elif kind == "ice":
			if h.t == 42:
				h.done = true
				anim("ice", h.x, h.y + 3, 40, 1.6)
				for sd in [-1, 1]:
					anim("ice", h.x + sd * 34, h.y + 1, 34, .8, -4)
				burst(h.x, h.y, 20, 14, ICE_COLS, 7.0)
				mark("frost", h.x, h.y, 70)
				snd(700, .25, "triangle", .06)
				shake = maxf(shake, 6)
				if P.hp > 0 and absf(P.x - h.x) < 46 and absf(P.y - h.y) < 24 and P.z < 40 and hit(h.src, P, 10, false, sg1(P.x - h.x) * 3):
					P.stun = 40
		elif kind == "bolt":
			if h.t == 44:
				h.done = true
				shake = maxf(shake, 9)
				snd(90, .4, "sawtooth", .08)
				thud(.9)
				anim("bolt", h.x, h.y + 4, 24, 1.5, 0, Color(.75, .92, 1))
				burst(h.x, h.y, 10, 10, ["#ffffff", "#9fe3ff", "#ffd23f"], 8.0)
				mark("scorch", h.x, h.y, 56)
				if P.hp > 0 and absf(P.x - h.x) < 50 and absf(P.y - h.y) < 24 and P.z < 60: hit(h.src, P, 12, true, sg1(P.x - h.x) * 4)
		elif kind == "line": preed.step_line(h)
		elif kind == "rock":
			if h.t == 52:
				h.done = true
				shake = maxf(shake, 9)
				thud(1.1)
				burst(h.x, h.y, 14, 16, ["#9aa0a8", "#6e747c", "#c8ccd2"], 7.0)
				mark("crack", h.x, h.y, 64)
				if P.hp > 0 and absf(P.x - h.x) < 52 and absf(P.y - h.y) < 26 and P.z < 60: hit(h.src, P, 13, true, sg1(P.x - h.x) * 4)
		elif h.t == 56:
			h.done = true
			shake = maxf(shake, 11)
			snd(70, .45, "sawtooth", .08)
			fx.append({k = "ring", x = h.x, y = h.y, t = 0, s = .75, col = "#ffd23f"})
			anim("fire", h.x, h.y + 4, 30, 1.0)
			anim("sun", h.x, h.y - 24, 16, .5, 0, Color(1, .7, .45))
			burst(h.x, h.y, 10, 8, ["#ffd23f", "#ff6a2a", "#4a4038"], 7.0)
			mark("scorch", h.x, h.y, 52)
			var tl := [P]
			tl.append_array(foes)
			for t in tl:
				if t == h.src or t.hp <= 0:
					continue
				if absf(t.x - h.x) < 58 and absf(t.y - h.y) < 30 and t.z < 40:
					hit(h.src, t, 18 if t == P else 30, true, sg1(t.x - h.x) * 5)
	haz = haz.filter(func(h): return not h.done)

func stepStage() -> void:
	var S: Dictionary = STAGES[si]
	upHaz()
	if chant > 0:
		chant -= 1
	if si == 1 and lock != null and foes.size() > 1 and G % 1200 == 600:
		chant = 150
		snd(392, .5, "triangle", .04)
		for e in foes:
			e.rage = 420
	if autotest and cut == 0 and P.hp > 0:
		var none := not foes.any(func(o): return o.hp > 0 and o.x > cam and o.x < cam + W)
		emptyN = emptyN + 1 if none else 0
		emptyAll += 1 if none else 0
		emptyMax = maxi(emptyMax, emptyN)
	var x0 := room_x0()
	# waves are [room, x in room, foes]. The last men of the next wave run ahead of it, so the walk there is never empty
	if lock == null and cut == 0 and wi < waves.size() and int(waves[wi][0]) == rm and vanW != wi:
		vanW = wi
		var ahead: String = waves[wi][2]
		vanN = 0 if ev.alone(evW.get(wi, "")) else clampi(ahead.length() - 2, 0, 2)
		for i in vanN: spawnQ.append({k = ahead[ahead.length() - 1 - i], d = (25 if P.x < x0 + 200 else 5) + i * 25, x = INF, y = rnd(TOP + 12, BOT - 12)})
	if lock == null and wi < waves.size() and int(waves[wi][0]) == rm and P.x >= x0 + waves[wi][1]:
		# lock where the camera already is (it follows at P.x - 0.42W), so it never swings back
		lock = clampf(maxf(cam, x0 + waves[wi][1] - W * .42), x0, x0 + room_w() - W)
		var ek: String = evW.get(wi, "")
		if ek != "": ev.start(ek)
		if ek == "thief": queue(waves[wi][2].left(2))
		elif not ev.alone(ek): queue(waves[wi][2].left(waves[wi][2].length() - vanN))
	calmBG = move_toward(calmBG, 1.0 if lock != null else 0.0, .03)
	ev.step()
	for q in spawnQ:
		q.d -= 1
	while spawnQ.size() > 0 and spawnQ[0].d <= 0 and foes.filter(func(o): return o.hp > 0).size() < CROWD:
		var q: Dictionary = spawnQ.pop_front()
		var e := mkFoe(q.k, cam + W + 30 if q.x == INF else q.x, q.y)
		foes.append(e)
		if (q.k == "B" or q.k == "M") and intro == null:
			intro = {e = e, t = 0, boss = q.k == "B"}
			if q.k == "B":
				music_want = "boss"
				if story and toldBoss != si: tale.play(tale.before(si))
				toldBoss = si  # said once, not again at every try
			whistle()
			P.inv = maxi(P.inv, 70)
			for o in foes:
				o.cd = maxf(o.cd, 70)
			swell += .12
	if intro != null:
		intro.t += 1
		if intro.t > 110:
			intro = null
	if lock != null and spawnQ.is_empty() and foes.is_empty() and P.hp > 0 and not ev.holding():
		lock = null
		wi += 1
		if wi >= waves.size():
			calcGrade()
			roar(.9)
			SAVE.cleared[si] = 1
			SAVE.best = maxi(int(SAVE.best), score)
			if not vent: SAVE.last = next_team(si) if next_team(si) >= 0 else (next_chapter(si) if next_chapter(si) >= 0 else si)
			if story:
				SAVE.story = maxi(int(SAVE.story), stage_no(si))
				SAVE.sscore = score
				tale.play(tale.after(si))
			save_game()
			mode = "chapter" if next_team(si) < 0 and not vent else "clear"
			ventI = 0
			if vent:
				goalF = lossN + 1
			mt = 0
			quietT = 0
			sinceP = 0
			resArm = false
			P.z = 0
			setst(P, "win")
			snd(660, .3, "triangle", .05)
			get_tree().create_timer(.18).timeout.connect(func(): snd(990, .4, "triangle", .05))
			if autotest:
				test_log.append("stage %d clear in %d frames, score %d, hp %d, max cam speed change %.2f" % [si + 1, stage_frames, score, P.hp, cam_acc_max])
				test_log.append("stage %d empty street %.0fs, longest %.1fs" % [si + 1, emptyAll / 60.0, emptyMax / 60.0])
				test_log.append("stage %d moves %s" % [si + 1, str(move_count)])
				move_count = {}
				cam_acc_max = 0.0
		else:
			go = 170
			if vent:  # win the match back goal by goal; level just before the boss
				var g := mini(lossN, int(wi * lossN / float(waves.size() - 1)))
				if g > goalF:
					goalF = g
					goal("เสมอแล้ว! นาทีที่ 90 เหลือบอสคนเดียว!!" if wi == waves.size() - 1 else "ยังไม่จบ ไล่ต่อ!")
	# street clear but going nowhere: point the way again
	if P.x > goX + 40 or lock != null or cut > 0:
		goX = P.x if P.x > goX else goX
		goW = 0
	else:
		goW += 1
		if goW >= 240 and foes.is_empty() and P.hp > 0 and mode == "play":
			goW = 0
			go = 120
	# room cleared: walk off the right edge to cut to the next room
	var room_done: bool = wi >= waves.size() or int(waves[wi][0]) > rm
	# the empty end of the street is skipped, once he has had a moment to pick things up and walks on
	var walks_on: bool = go < 80 and P.face > 0 and P.state in ["walk", "dash"] and wi > 0 and P.x >= x0 + waves[wi - 1][1] + 340
	if cut == 0 and lock == null and room_done and rm < ROOM_IMG[si].size() - 1 and (walks_on or P.x >= x0 + room_w() - 40):
		cut = 1
	if cut > 0:
		cut += 1
		if cut == CUT_T / 2:
			rm += 1
			x0 = room_x0()
			P.x = x0 + 90
			P.vx = 0
			cam = x0
			camv = 0
			cam_hold = 0
			items = []
			haz = []
			balls = []
			fx = []
			go = 0
		if cut >= CUT_T:
			cut = 0
	# The camera has a speed that changes gently (no sudden start/stop), and waits a moment
	# after a wave ends, so the last KO doesn't turn straight into a lurching pan.
	var camv_was := camv
	var tgt := cam
	if lock != null:
		tgt = lock
		cam_hold = 24
	elif cam_hold > 0:
		cam_hold -= 1
		if P.x > cam + W - 80 and keys.get("r", false):
			cam_hold = 0  # don't pin a player who is already pushing at the right edge
	else:
		tgt = maxf(cam, clampf(P.x - W * .42, x0, x0 + room_w() - W))
	var d := tgt - cam
	var want := clampf(d * .08, -7.0, 7.0)
	if absf(want) < minf(absf(d), 1.0):  # finish at a steady 1 px/frame, no sub-pixel crawl
		want = signf(d) * minf(absf(d), 1.0)
	camv = move_toward(camv, want, .3)
	cam += camv
	if absf(tgt - cam) < .3 and absf(camv) < .35:
		cam = tgt
		camv = 0
	var cc := clampf(cam, x0, x0 + room_w() - W)
	if cc != cam:
		cam = cc
		camv = 0
	if cut == 0 or cut > CUT_T / 2:
		cam_acc_max = maxf(cam_acc_max, absf(camv - camv_was))

const TXT_MAX := 2  # floating words on screen at once: the newest win
const CF_MAX := 70  # bits in the air at once
func tidyText() -> void:
	var seen := []
	var bits := 0
	for i in range(fx.size() - 1, -1, -1):
		var f: Dictionary = fx[i]
		if f.k == "txt":
			if seen.size() >= TXT_MAX or f.s in seen: f.t = 999
			else: seen.append(f.s)
		elif f.k == "cf":
			bits += 1
			if bits > CF_MAX: f.t = 999

func fxStep() -> void:
	for f in fx:  # a new pop-up text steps above any fresh one close by
		if f.k == "txt" and f.t == 0:
			for o in fx:
				if is_same(o, f): break
				if o.k == "txt" and o.t < 24 and absf(o.x - f.x) < 120 and absf((o.y - o.z) - (f.y - f.z)) < 24:
					f.z = f.y - (o.y - o.z) + 24
	tidyText()
	for f in fx:
		f.t += 1
		if f.k == "cf":
			f.x += f.vx
			f.z += f.vz
			f.vz -= .35
			if f.z < 0:
				f.z = 0
				f.vx *= .6
				f.vz = 0
		if f.k == "tv" and f.br and not f.bang and f.t >= 34: tvBang(f)
		if f.k == "txt":
			f.z += .8
	fx = fx.filter(func(f): return f.t < f.get("n", FX_LIFE.get(f.k, 10)))

# ---------------------------------------------------------------- props
func mkProps(i: int) -> Array:
	var out := []
	var types := ["bin", "pipe", "tyre", "crate", "chair", "keg", "cooler", "barrier", "cone", "pipe", "ballbag", "board", "chair", "crate"]
	var n := 0
	var x := 300.0
	var L := stage_len(i)
	while x < L - 200:
		var rx := fmod(x, RW)
		if rx < 160 or rx > RW - 160:  # keep room doorways clear
			x += 120
			continue
		var ty: String = types[(n + i * 3) % types.size()]
		var o := Ent.new()
		o.obj = true
		o.ty = ty
		o.o = OBJ[ty]
		o.x = x
		o.y = TOP + 14 + hashf(i * 7 + n * 3) * (BOT - TOP - 28)
		o.hp = OBJ[ty].hp
		o.st = "ground"
		out.append(o)
		x += 210 + hashf(i * 9 + n) * 140
		n += 1
	for q in [[1.0, 0], [.62, 1]]:  # a VAR screen by the touchline in the first two rooms
		out.append(mkProp("mon", room_start(q[1]) + RW * q[0] + 40, TOP + 10))
	for o in odd.place(i):  # nothing else lies on top of them
		out = out.filter(func(q): return absf(q.x - o.x) > 90 or q.ty == "mon")
		out.append(o)
	if vent:
		out.append(mkProp("tv", 330, 430))
	return out

func mkProp(ty: String, x: float, y: float) -> Ent:
	var o := Ent.new()
	o.obj = true
	o.ty = ty
	o.o = OBJ[ty]
	o.x = x
	o.y = y
	o.hp = OBJ[ty].hp
	o.st = "ground"
	return o

func nearObj(p: Ent, carry: bool):
	var best = null
	var bd := 1e9
	for o in props:
		if o.st != "ground" or o.held:
			continue
		if carry and not o.o.carry:
			continue
		var dx: float = (o.x - p.x) * p.face
		var dy: float = absf(o.y - p.y)
		if dx < -14 or dx > 44 or dy > 20:
			continue
		if dx < bd:
			bd = dx
			best = o
	return best

# what the punch button would pick up now; with a foe close by it punches instead
func pickTgt(p: Ent):
	if p.wpn != null or p.carry != null:
		return null
	var o = nearObj(p, true)
	if o == null:
		return null
	for e in foes:
		if e.state == "dead" or absf(e.y - p.y) >= 26:
			continue
		var dx: float = (e.x - p.x) * p.face
		if (dx > -12 and dx < p.h.reach) if e.state == "down" else (dx > -50 and dx < 95):
			return null
	return o

func tryPick(p: Ent) -> bool:
	var o = pickTgt(p)
	if o == null:
		return false
	if o.ty == "pipe" and formHas("c_guard") and not formHas("p_ready"): return false
	o.held = true
	play(SFX.pick1, .8, rnd(.95, 1.05))
	if o.o.get("weapon", 0) == 1:
		p.wpn = o
		p.wuse = o.o.get("uses", 10)
		matSnd(o.ty, .5)
		return true
	p.carry = o
	matSnd(o.ty, .35)
	return true

# let go of the pipe: dropped when knocked down, or worn out (it bends and breaks)
func dropWpn(broken: bool) -> void:
	var o = P.wpn
	if o == null:
		return
	P.wpn = null
	o.held = false
	o.st = "fly"
	o.x = P.x
	o.y = P.y
	o.z = 60
	o.vx = -P.face * 3
	o.vz = 4
	o.thrown = false
	if broken:
		fx.append({k = "txt", s = o.o.get("bust", "ท่อพัง!"), x = P.x, y = P.y, z = 150.0, t = 0})
		breakObj(o)

func throwWpn(p: Ent) -> void:
	var o = p.wpn
	p.wpn = null
	p.carry = o
	throwObj(p)

func dropObj() -> void:
	var o = P.carry
	if o == null:
		return
	o.held = false
	o.st = "fly"
	o.x = P.x
	o.y = P.y
	o.z = 60
	o.vx = -P.face * 2
	o.vz = 3
	o.thrown = false
	P.carry = null

func piped(e: Ent) -> bool:  # the steel pipe is painted into his pictures; the other weapons are laid over them
	return e.wpn != null and e.wpn.ty == "pipe"

func throwObj(p: Ent) -> void:
	var o = p.carry
	if o == null:
		return
	if o.o.has("odd") and odd.use(p, o): return
	p.carry = null
	o.held = false
	o.st = "fly"
	o.x = p.x + p.face * 20
	o.y = p.y
	o.z = 100
	o.vx = p.face * 11
	o.vz = 2.5
	o.thrown = true
	o.hs = {}
	play(SFX.throw1, .9, rnd(.92, 1.05))

func breakObj(o: Ent) -> void:
	if o.st == "broke":
		return
	o.st = "broke"
	nBroke += 1
	score += 150
	if o.ty == "mon":
		fx.append({k = "txt", s = "ไม่ล้ำหน้า! ประตูเป็นประตู!!", x = o.x, y = o.y, z = 150.0, t = 0})
		meter = minf(100, meter + 30)
		roar(.8)
	elif o.ty == "tv":
		fx.append({k = "txt", s = "เพล้ง!! เดี๋ยวแก้ผลเอง!", x = o.x, y = o.y, z = 150.0, t = 0})
		roar(.8)
	shake = maxf(shake, 6)
	play(SFX[pick(["crash1", "crash2"])], .9, rnd(.92, 1.08))
	matSnd(o.ty, .6)
	var cols: Array = o.o.get("cols", OBJC.get(o.ty, []))
	for i in 14:
		fx.append({k = "cf", x = o.x, y = o.y, z = o.z + 20, vx = rnd(-4, 4), vz = rnd(3, 8), col = pick(cols), t = 0})
	if randf() < o.o.get("drop", 0.0):
		items.append({x = o.x, y = o.y, t = 0, k = pick(ITEM_KINDS)})

func propHit(a: Ent, reach: float, yr := 26.0) -> void:
	for o in props:
		if o.st != "ground" or o.held or a.hs.has(o) or o.o.has("odd"):
			continue
		var dx: float = (o.x - a.x) * a.face
		if dx < -12 or dx > reach + o.o.w / 2.0 or absf(o.y - a.y) > yr:
			continue
		a.hs[o] = true
		o.hp -= 99 if hotT > 0 else 1
		o.hf = 6
		fx.append({k = "hit", x = o.x, y = o.y, z = 30.0, t = 0})
		if o.hp <= 0:
			if o.o.carry and o.ty != "bin":
				o.st = "fly"
				o.vx = a.face * 7
				o.vz = 5
				o.thrown = true
				o.hs = {}
				o.hp = 1
			else:
				breakObj(o)
		else:
			shake = maxf(shake, 3)
		matSnd(o.ty, .8)

# a foe who watched the punch miss has something to say about it
func missed(p: Ent) -> void:
	for e in foes:
		if not is_boss(e) and e.hp > 0 and e.state in ["idle", "walk"] and e.say == "" and absf(e.x - p.x) < 170 and absf(e.y - p.y) < 60:
			quip(e, VO_MISS)
			sayCd = 200
			return

func strikeP(p: Ent, reach: float, dmg: float, kd: bool, yr := 26.0) -> void:
	strike(p, foes.duplicate(), reach, dmg, kd, yr)
	propHit(p, reach, yr)

func upProps() -> void:
	for o in props:
		if o.hf > 0:
			o.hf -= 1
		if o.st == "odd": odd.step(o)
		elif o.st == "fly":
			o.x += o.vx
			o.z += o.vz
			o.vz -= .5
			if o.thrown:
				for e in foes.duplicate():
					if o.hs.has(e) or e.state == "dead":
						continue
					if absf(e.x - o.x) < maxf(28, o.o.w) and absf(e.y - o.y) < 24 and o.z < 110:
						prop_hit = true
						var landed := hit(P, e, o.o.get("dmg", 12) * (1 + si * .05), o.ty != "snowball", sg1(o.vx) * 6)
						prop_hit = false
						if landed:
							o.hs[e] = true
							matSnd(o.ty, .5 if MAT.get(o.ty, "") == "clang" else .8)
							if o.o.has("odd"): odd.on_hit(o, e)
							fx.append({k = "hit", x = e.x, y = e.y, z = 60.0, t = 0})
				for q in props:
					if q == o or q.st != "ground" or q.held or q.o.carry:
						continue
					if absf(q.x - o.x) < q.o.w and absf(q.y - o.y) < 22:
						q.hp = 0
						breakObj(q)
						o.vx *= .4
			if o.st == "fly" and o.z <= 0:
				o.z = 0
				o.x = clampf(o.x, room_x0() + 20, room_x0() + room_w() - 20)
				if o.thrown and o.o.has("odd") and odd.on_land(o): pass
				elif o.thrown and (o.ty == "chair" or o.ty == "bin" or absf(o.vx) > 6):
					breakObj(o)
				else:
					if o.thrown or absf(o.vx) > 2:
						matSnd(o.ty, .5)
					o.st = "ground"
					o.vx = 0
					o.vz = 0
					o.thrown = false
	props = props.filter(func(o): return o.st != "broke" and o.x > -200)

# ---------------------------------------------------------------- menus
func menuAct(i: int) -> void:
	snd(660, .06, "triangle", .04)
	if i == 0:
		mode = "loss"
		lossStep = 0
	elif i == 1:
		if storyLeft():
			ss = run_order()[int(SAVE.story)]
			trip.go(-1, ss, true)
		else:
			openCust(true)
	elif i == 2:
		openCust(true)
	elif i == 3:
		openCust()
	elif i == 4:
		mode = "stages"
		ss = int(SAVE.last)
		mapT = 0
	elif i == 5:
		mode = "help"
	elif i == 6:
		openSettings()
	elif not autotest:
		get_tree().quit()

# ---------------------------------------------------------------- the story
func run_order() -> Array:
	var l := []
	for c in CHAPTERS: l.append_array(c)
	return l

# begun and not finished: there is something to go on with
func storyLeft() -> bool:
	return int(SAVE.story) >= 0 and int(SAVE.story) < run_order().size()

func storySub() -> String:
	if not storyLeft(): return "ตามหาคลิป VAR ที่หายไป" if int(SAVE.story) < 0 else "ได้คลิปครบแล้ว เล่นใหม่ได้"
	return "ต่อด่าน %d %s" % [int(SAVE.story) + 1, STAGES[run_order()[int(SAVE.story)]].name]

# from the top: only the place in the story is forgotten. Grounds beaten, name, shirt, best score and settings stay
func newStory() -> void:
	SAVE.story = 0
	SAVE.sscore = 0
	save_game()
	trip.go(-1, run_order()[0], true)  # behind the opening scene, and there when it is over
	tale.play(Story.PROLOGUE)

func openSettings() -> void:
	setOpen = true
	setI = 0
	snd(660, .06, "triangle", .04)

func closeSettings() -> void:
	setOpen = false
	save_game()

# change row i by d; d = 0 means it was picked (switches flip, "back" closes)
func setAct(i: int, d: int) -> void:
	if i >= 3 and i < 9 and SET_K[i] != "rumble": snd(520, .04, "triangle", .03)
	match SET_K[i]:
		"v_music", "v_fight", "v_voice":
			if d != 0: setVol(i, int(SAVE[SET_V[i]]) + d)
		"rumble":
			SAVE.rumble = not SAVE.rumble
			rumble(.8, .3)
			snd(520, .04, "triangle", .03)
		"mute":
			muted = not muted
			SAVE.mute = muted
		"full":
			SAVE.full = not SAVE.full
			if not autotest: applyFull()
		"calm": SAVE.calm = not SAVE.calm
		"hard": SAVE.hard = (int(SAVE.hard) + (d if d != 0 else 1) + 3) % 3
		"keys":
			keyOpen = true
			keyWait = false
			keyI = 0
		"back":
			if d == 0: closeSettings()
	save_game()

# ---- his own buttons
func _key_rect(i: int) -> Rect2:
	if i >= ACTS.size(): return Rect2(W / 2.0 - 270 + (i - ACTS.size()) * 280, 426, 260, 64)
	return Rect2(W / 2.0 - 270, 104 + i * 53, 540, 48)

func keyGo() -> void:
	if keyI < ACTS.size():
		keyWait = true
		snd(520, .04, "triangle", .03)
	elif keyI == ACTS.size():
		(SAVE.jm if padDev >= 0 else SAVE.km).clear()
		save_game()
		snd(660, .08, "triangle", .04)
	else: keyOpen = false

func stepKeys() -> void:
	if keyWait: return
	var n := ACTS.size()
	if pressed.get("u"): keyI = (keyI + n + 1) % (n + 2) if keyI <= n else n - 1
	if pressed.get("d"): keyI = keyI + 1 if keyI < n else 0
	if keyI >= n and (pressed.get("l") or pressed.get("r")): keyI = n if keyI == n + 1 else n + 1
	if pressed.get("e") or pressed.get("a"): keyGo()
	elif pressed.get("p") or pressed.get("b"): keyOpen = false

func drawKeys() -> void:
	rect(0, 0, W, H, Color(.01, .05, .04, .97))
	stext("ตั้งปุ่มเอง", W / 2.0, 52, 40, "#ffd23f")
	text("กำลังตั้งปุ่มของ" + ("จอยเกม" if padDev >= 0 else "คีย์บอร์ด") + " · กดปุ่มจากอีกอุปกรณ์เพื่อสลับ", W / 2.0, 86, 15, "#bcd6c8", "center", 500)
	for i in ACTS.size() + 2:
		var q := _key_rect(i)
		var on := i == keyI
		if i < ACTS.size():
			var v: String = PAD_N[pad_code(ACTS[i])] if padDev >= 0 else OS.get_keycode_string(key_code(ACTS[i]))
			menuItem(ACT_N[ACTS[i]], q.position.x, q.position.y, q.size.x, on, "กดปุ่มที่ต้องการ..." if on and keyWait else v, q.size.y, 19)
		else:
			menuItem(["คืนปุ่มเดิม", "เสร็จแล้ว"][i - ACTS.size()], q.position.x, q.position.y, q.size.x, on, "", q.size.y)
	text("ปุ่มเดินและปุ่มหยุดเกมเปลี่ยนไม่ได้ · ปุ่มที่ซ้ำกันจะสลับที่ให้เอง", W / 2.0, 508, 15, "#bcd6c8", "center", 500)

func setVol(i: int, v: int) -> void:
	SAVE[SET_V[i]] = clampi(v, 0, 10)
	save_game()
	if i == 1: punch(.95)
	elif i == 2: play(SFX.ko_1, .85)

func stepSettings() -> void:
	if keyOpen: return stepKeys()
	if pressed.get("u"): setI = (setI + SET_L.size() - 1) % SET_L.size()
	if pressed.get("d"): setI = (setI + 1) % SET_L.size()
	if pressed.get("l"): setAct(setI, -1)
	elif pressed.get("r"): setAct(setI, 1)
	elif pressed.get("e") or pressed.get("a"): setAct(setI, 0)
	elif pressed.get("p") or pressed.get("k") or pressed.get("b"): closeSettings()

func _set_rect(i: int) -> Rect2:
	return Rect2(40 + (i / 5) * 450, 104 + (i % 5) * 76, 430, 66)

func drawSettings() -> void:
	rect(0, 0, W, H, Color(.01, .05, .04, .93))
	stext("ตั้งค่า", W / 2.0, 58, 44, "#ffd23f")
	for i in SET_L.size():
		var q := _set_rect(i)
		var on := i == setI
		var v := ""
		match SET_K[i]:
			"rumble": v = "เปิด" if SAVE.rumble else "ปิด"
			"mute": v = "ปิด" if muted else "เปิด"
			"calm": v = "เปิด" if SAVE.calm else "ปิด"
			"full": v = "เต็มอยู่แล้ว" if OS.has_feature("mobile") else ("เปิด" if SAVE.full else "ปิด")
			"hard": v = HARD_N[int(SAVE.hard)]
			"keys": v = "คีย์บอร์ดและจอย"
		menuItem(SET_L[i], q.position.x, q.position.y, q.size.x, on, v, q.size.y, 17)
		if i < 3:
			var n := int(SAVE[SET_V[i]])
			for k in 10:
				var c := Color(.1, .1, .1, .9 if k < n else .22) if on else Color(1, .82, .25, 1.0 if k < n else .2)
				rr(q.position.x + 170 + k * 20, q.position.y + 19, 15, 28, 4, c)
			text(str(n), q.end.x - 18, q.position.y + 34, 18, "#1b1b1b" if on else "#ffffff", "right")
	text("ความยากมีผลกับศัตรูที่ออกมาใหม่", W / 2.0, 490, 14, "#bcd6c8", "center", 500)
	text(("แตะที่แถบเพื่อปรับ" if touch else "↑ ↓ เลือก · ← → ปรับ · %s ตกลง · %s กลับ · คลิกที่แถบก็ได้" % [okN(), backN()]), W / 2.0, 512, 15, "#bcd6c8", "center", 500)
	if keyOpen: drawKeys()

func openCust(fresh := false) -> void:
	mode = "cust"
	custNew = fresh
	le.text = SAVE.name
	le.visible = true
	if fresh and not touch and padDev < 0: le.grab_focus()

# go: he is done here (and with a new story, sets off)
func closeCust(go_on := false) -> void:
	if SAVE.name == "":
		SAVE.name = "ออยนิว"
	save_game()
	le.release_focus()
	le.visible = false
	mode = "title"
	if go_on and custNew: newStory()

func stepCust() -> void:
	if pressed.get("l") or pressed.get("u"):
		kit_step(-1)
	if pressed.get("r") or pressed.get("d"):
		kit_step(1)
	if pressed.get("p") or pressed.get("b"):
		closeCust()
	elif pressed.get("ok") or (not custNew and (pressed.get("e") or pressed.get("a"))):  # a new story takes a clear yes: Enter or A
		closeCust(true)

func stepTitle() -> void:
	titleFxStep()
	for k in ["u", "d", "l", "r"]:
		if pressed.get(k):
			var to := title_next(menuI, k)
			if to != menuI: snd(440, .03, "triangle", .03)
			menuI = to
	if pressed.get("e") or pressed.get("a"):
		menuAct(menuI)
	elif pressed.get("b"):  # points at "quit" rather than closing the game by accident
		menuI = TITLE_M.size() - 1

func _go_rect_map() -> Rect2:
	return Rect2(MAP_CARD.position.x + 16, MAP_CARD.end.y - 58, MAP_CARD.size.x - 32, 44)

func _back_rect_map() -> Rect2:
	return Rect2(MAP_CARD.get_center().x - 60, 474, 120, 34)

# the stage number the player sees: its place in the running order
func stage_no(i: int) -> int:
	var n := 0
	for c in CHAPTERS:
		if c.has(i): return n + c.find(i) + 1
		n += c.size()
	return 0

# is this team's ground in the game yet
func ready_at(i: int) -> bool:
	return i >= 0 and i < STAGES.size() and not STAGES[i].is_empty()

func ready_list() -> Array:
	return range(STAGES.size()).filter(ready_at)

# how far into the running order this stage is, from 0: foes get tougher with it
func lv() -> int:
	return mini(stage_no(si) - 1, 3) if vent else stage_no(si) - 1  # letting off steam is never the hard way

# the first ground that can be played in the chapters after this team's, or -1
func next_chapter(i: int) -> int:
	for c in range(chapter_of(i) + 1, CHAPTERS.size()):
		for j in CHAPTERS[c]:
			if ready_at(j): return j
	return -1

func chapter_of(i: int) -> int:
	for c in CHAPTERS.size():
		if CHAPTERS[c].has(i): return c
	return 0

# the next team in the same chapter that can be played, or -1 at the chapter's end
func next_team(i: int) -> int:
	var c: Array = CHAPTERS[chapter_of(i)]
	for j in range(c.find(i) + 1, c.size()):
		if ready_at(c[j]): return c[j]
	return -1

# the nearest pin in the direction pressed: far to the side counts against it
func map_next(k: String) -> int:
	var dir: Vector2 = {l = Vector2.LEFT, r = Vector2.RIGHT, u = Vector2.UP, d = Vector2.DOWN}[k]
	var from: Vector2 = TEAMS[ss].at + TEAMS[ss].head
	var best := -1
	var bd := INF
	for i in TEAMS.size():
		var v: Vector2 = TEAMS[i].at + TEAMS[i].head - from
		var ahead := v.dot(dir)
		if i == ss or ahead < 6: continue
		var side := absf(v.dot(dir.orthogonal()))
		if side > ahead * 2.2: continue
		var d := ahead + side * 1.8
		if d < bd:
			bd = d
			best = i
	return best

func map_go() -> void:
	if ready_at(ss):
		startGame()
	else:
		snd(160, .12, "square", .04)

func map_pick(i: int) -> void:
	ss = i
	mapT = 0
	snd(520, .04, "triangle", .03)

func stepStages() -> void:
	mapT += 1
	for k in ["l", "r", "u", "d"]:
		if pressed.get(k):
			var to := map_next(k)
			if to >= 0: map_pick(to)
			break
	if pressed.get("e") or pressed.get("a"):
		map_go()
	elif pressed.get("p") or pressed.get("k"):
		mode = "title"

func lossList() -> Array:
	return range(6 if Story.HOME_OF.has(int(SAVE.kit)) else 5)

func stepLoss() -> void:
	var n := lossList().size()
	if lossStep == 0:
		if pressed.get("l"): lossI = (lossI + n - 1) % n
		if pressed.get("r"): lossI = (lossI + 1) % n
		if pressed.get("u") or pressed.get("d"): lossI = (lossI + 3) % 6 if (lossI + 3) % 6 < n else lossI
	else:
		if pressed.get("l") or pressed.get("d"): lossN = maxi(1, lossN - 1)
		if pressed.get("r") or pressed.get("u"): lossN = mini(5, lossN + 1)
	if pressed.get("e") or pressed.get("a"):
		lossGo()
	elif pressed.get("p") or pressed.get("k"):
		lossBack()

func lossBack() -> void:
	if lossStep == 0: mode = "title"
	else: lossStep = 0

func lossGo() -> void:
	snd(660, .06, "triangle", .04)
	if lossStep == 0:
		lossStep = 1
		return
	ss = lossI if lossI < 4 else (ready_list().pick_random() if lossI == 4 else int(Story.HOME_OF.get(int(SAVE.kit), 0)))
	startGame(true)

func _loss_rect(i: int) -> Rect2:
	if lossStep == 0:
		return Rect2(W / 2.0 - 435 + (i % 3) * 295, 180 + (i / 3) * 120, 280, 100)
	return Rect2(W / 2.0 - 435 + i * 177, 200, 162, 150)

func drawLoss() -> void:
	stext("วันนี้แพ้ใครมา?" if lossStep == 0 else "แพ้กี่ลูก?", W / 2.0, 84, 50, "#ffd23f")
	text("เลือกมาเลย เดี๋ยวไปเอาคืนให้ถึงถิ่น" if lossStep == 0 else "เราจะเริ่มที่ 0-%d แล้วไล่ทวงคืนทีละลูก" % lossN, W / 2.0, 134, 19, "#e7f1ea", "center", 600)
	for i in (lossList().size() if lossStep == 0 else 5):
		var q := _loss_rect(i)
		var on: bool = i == (lossI if lossStep == 0 else lossN - 1)
		rr(q.position.x, q.position.y, q.size.x, q.size.y, 16, Color(1, 210 / 255.0, 63 / 255.0, .95) if on else Color(0, 0, 0, .62))
		var ink := "#1b1b1b" if on else "#ffffff"
		var c := q.get_center()
		if lossStep == 0:
			text(LOSS_T[i], c.x, c.y - 10, 25, ink)
			text(STAGES[i].name if i < 4 else ("สุ่มสนามให้" if i == 4 else "ซัดทีมรักให้หายแค้น"), c.x, c.y + 24, 14, "#3a2c00" if on else "#bcd6c8", "center", 500)
		else:
			text(str(i + 1), c.x, c.y - 14, 64, ink)
			text(["เจ็บนิดๆ", "เจ็บ", "เจ็บมาก", "ยับ", "ไม่อยากพูดถึง"][i], c.x, c.y + 46, 15, "#3a2c00" if on else "#bcd6c8", "center", 500)
	drawBtn(_back_rect(), "กลับ")
	text(("แตะเลือกได้เลย" if touch else "ลูกศรเลือก · %s ตกลง · %s กลับ · คลิกก็ได้" % [okN(), backN()]), W / 2.0, 462, 15, "#bcd6c8", "center", 500)

func stepHelp() -> void:
	if pressed.get("e") or pressed.get("a") or pressed.get("p") or pressed.get("k"):
		mode = "title"

func revLeft() -> int:
	return 99 if vent else REVIVES - revives

# the same stage again from its start, with the score it was entered with
func restartStage() -> void:
	P.hp = P.mx_hp
	meter = 100 if vent else 0
	sp = 100.0 if vent else 0.0
	P.carry = null
	score = score0
	startStage(si)

func pauseAct(i: int) -> void:
	if i == 1:
		helpOpen = true  # these two stay paused underneath
		return
	if i == 2:
		openSettings()
		return
	if i > 2 and pauseArm != i:
		pauseArm = i
		snd(440, .05, "triangle", .03)
		return
	pauseArm = -1
	paused = false
	if i == 3:
		restartStage()
	elif i == 4:
		mode = "title"
		menuI = 1 if story else 0

# result screens: a mashed button must not close them. Ready once the screen has been up for a while
# and the buttons have been quiet for a moment (or after a longer wait, for the impatient)
func resReady() -> bool:
	return autotest or (mt > resGate() and (quietT >= 20 or mt > 240))

func resGate() -> int:
	return 60 if mode == "over" else 110

# ---------------------------------------------------------------- main loop
func _process(delta: float) -> void:
	if autotest:
		var n := 6 if shots else 40
		for i in n:
			_bot()
			if trio_watch and mode == "play" and foes.any(func(o): return o.state == "trio"):
				keys = {}  # first trio of the run: stand still so the shots show the whole attack
				pressed = {}
			step()
			if trio_watch and foes.any(func(o): return o.state == "trio" and o.t >= 100):
				trio_watch = false
			if not autotest:
				break
		queue_redraw()
		if shots and G - last_shot >= 240:
			last_shot = G
			_snap("%05d_%s_s%d" % [G, mode, si + 1])
		if shots and P != null:
			var tag := ""
			if mode == "play" and foes.any(func(o): return o.state == "groggy" and o.t > 90): tag = "injury"
			elif mode == "play" and slowT > 0 and slowT < 55 and P.state != "sp": tag = "lastpunch"
			elif mode == "play" and goalT > 0 and goalT < 100: tag = "goal"
			elif mode == "play" and hotT > 0 and hotT < 340: tag = "hot"
			elif mode == "play" and foes.any(func(o): return o.state == "shield" and o.t > 8 and o.x > cam + 60 and o.x < cam + W - 60): tag = "shield"
			elif mode == "play" and foes.any(func(o): return o.state == "preen" and o.t > 30): tag = "preen"
			elif mode == "play" and foes.any(func(o): return o.state == "scorpion" and o.t > 22): tag = "scorpion"
			elif mode == "play" and foes.any(func(o): return o.state == "header" and o.t > 38): tag = "header"
			elif mode == "play" and foes.any(func(o): return o.state == "header" and o.t > 16 and o.t < 30): tag = "headprep"
			elif mode == "play" and foes.any(func(o): return o.sayT > 0 and o.sayT < 100 and o.hp > 0 and not is_boss(o)): tag = "tease"
			elif mode == "play" and foes.any(func(o): return o.sayT > 0 and o.sayT < 70 and o.k == "B"): tag = "excuse"
			elif mode == "play" and props.any(func(o): return o.ty == "mon" and absf(o.x - P.x) < 200): tag = "var"
			elif mode == "play" and cutin <= CUTIN_T - 12 and cutin > 20: tag = "cutin"
			elif mode == "play" and P.state == "stomp" and P.t >= 6 and P.t < 16: tag = "stomp%d" % (0 if P.t < 9 else 1)
			elif mode == "play" and foes.any(func(o): return o.state == "enrage" and o.t > 30): tag = "enrage"
			elif mode == "play" and foes.any(func(o): return (o.state == "ult" and o.t > 24) or (o.ph == 2 and o.state == "slam" and o.t > 14)): tag = "ult"
			elif mode == "play" and P.state == "grab" and P.t >= 16: tag = "grab"
			elif mode == "play" and P.state == "dash" and P.t >= 6: tag = "dash"
			elif mode == "play" and P.state == "patk" and P.t >= 9: tag = "pipe"
			elif mode == "play" and P.carry != null and P.state == "walk": tag = "carry"
			elif mode in ["clear", "chapter"] and mt >= 115: tag = mode
			if tag == "" and mode == "play" and si == 3 and foes.any(func(o): return o.k == "B" and o.hp > 0) and foes.any(func(o): return o.look in ["g4b", "g4c", "g4d"] and o.hp > 0 and o.x > cam and o.x < cam + W): tag = "bossmix"
			if mode == "play" and P.state == "sp" and P.t >= 20 + SP_LEAD and P.t < 40 + SP_LEAD and not shot_tags.has("spfx" + str(si)): tag = "spfx"
			for q in [["smash", 14, 27], ["smash", 31, 44], ["toss", 14, 26], ["toss", 34, 42], ["quake", 12, 26], ["quake", 32, 44], ["leap", 24, 40], ["fling", 10, 22], ["fling", 34, 44], ["swing", 23, 40], ["stats", 28, 38]]:
				if tag == "" and mode == "play" and not shot_tags.has(q[0] + str(q[1]) + str(si)) and foes.any(func(o): return o.state == q[0] and o.t >= q[1] and o.t < q[2] and o.x > cam + 60 and o.x < cam + W - 60): tag = q[0] + str(q[1])
			if tag == "" and mode == "play" and haz.any(func(h): return h.get("kind", "") == "goo" and h.t > 50): tag = "goo"
			if tag == "" and mode == "play" and foes.any(func(o): return o.state == "hug" and o.t >= 20 and o.t < 40): tag = "hug"
			if not shot_tags.has("slide" + str(si)) and mode == "play" and foes.any(func(o): return o.state == "slide" and o.t >= 11 and o.t < 40): tag = "slide"
			if tag == "" and mode == "play" and foes.any(func(o): return o.state == "order" and o.t >= 30 and o.t < 50): tag = "order"
			if tag == "" and mode == "play" and foes.any(func(o): return o.state == "trio" and o.t >= 66 and o.t < 80): tag = "trio"
			if tag == "" and mode == "play" and foes.any(func(o): return o.state == "trio" and o.t >= 86 and o.t < 96): tag = "triohit"
			if tag == "" and mode == "play" and si == 3 and G % 20 == 0 and foes.filter(func(o): return o.hp > 0 and foeKey(o) in ["g4b", "g4c", "g4d"]).size() >= 2: tag = "g4mix"
			if tag == "" and mode == "play" and foes.any(func(o): return o.k == "j" and o.state == "butt" and o.t >= 36): tag = "jbutt"
			if tag == "" and mode == "play" and foes.any(func(o): return o.k == "j" and o.state == "butt" and o.t >= 14 and o.t < 30): tag = "jprep"
			if tag == "" and mode == "play" and si == 0 and foes.any(func(o): return o.k == "B" and o.state == "walk" and absf(o.x - P.x) > 120 and G % 30 == 0): tag = "bwalk"
			if tag != "" and int(shot_tags.get(tag + str(si), 0)) < 1:
				shot_tags[tag + str(si)] = int(shot_tags.get(tag + str(si), 0)) + 1
				_snap("%s_s%d_%05d" % [tag, si + 1, G])
		return
	acc += minf(.1, delta)
	var n := 0
	while acc >= 1.0 / 60 and n < 6:
		step()
		acc -= 1.0 / 60
		n += 1
	queue_redraw()

func clearPressed() -> void:
	pressed.clear()

var clockN := 0  # real frames, whatever the world does

func step() -> void:
	clockN += 1
	G += 1
	if G % 4 == 0:
		crowdTick()
	if pressed.get("j") and (mode != "play" or paused):
		pressed["e"] = true  # Space confirms in menus
	if tale.on():  # the world waits while they talk
		tale.step()
		clearPressed()
		return
	if helpOpen:
		if pressed.get("e") or pressed.get("a") or pressed.get("k") or pressed.get("p") or pressed.get("b"): helpOpen = false
		clearPressed()
		return
	if setOpen:
		stepSettings()
		clearPressed()
		return
	if mode == "play" and pressed.get("p"):
		paused = not paused
		pauseI = 0
		pauseArm = -1
		clearPressed()
		return
	if paused:
		if pressed.get("u"):
			pauseI = (pauseI + PAUSE_L.size() - 1) % PAUSE_L.size()
			pauseArm = -1
		if pressed.get("d"):
			pauseI = (pauseI + 1) % PAUSE_L.size()
			pauseArm = -1
		if pressed.get("e") or pressed.get("a"):
			pauseAct(pauseI)
		elif pressed.get("b"):  # Esc is the pause key too and has closed the menu above; this is the gamepad's B
			paused = false
		clearPressed()
		return
	if flashT > 0: flashT -= 1  # fades in real time, also through hit-stop and slow motion
	if hitstop > 0:
		hitstop -= 1
		return
	if slowT > 0 and mode == "play":  # slow motion for the last punch
		slowT -= 1
		if slowT % 3 != 0:
			return
	match mode:
		"title": stepTitle()
		"stages": stepStages()
		"trip": trip.step()
		"loss": stepLoss()
		"help": stepHelp()
		"cust": stepCust()
		"play":
			if dimT > 0: dimT -= 1
			if bcut > 0:
				bcut = maxi(0, bcut - (2 if bcutSeen else 1))
				if bcut == 0: bcutSeen = true
				clearPressed()
				return
			if cutin > 0:  # the world waits while the super move cut-in shows
				if cutForm and (pressed.get("f", false) or pressed.get("e", false)) and cutin < sceneLen() - 12: cutin = mini(cutin, 1)
				cutin = maxi(0, cutin - (2 if supSeen and not cutForm else 1))
				if cutForm and hasScene():
					match int(SAVE.kit):
						1: oniStep()
						2: bioStep()
						3: goldStep()
						6: catStep()
						7: birdStep()
						8: ironStep()
						_: morphStep()
				if cutin == 0:
					if cutForm: formBlast()
					else: supSeen = true
				clearPressed()
				return
			stage_frames += 1
			if cut > 0:  # no control while the screen cuts to the next room
				var kk := keys
				var pp := pressed
				keys = {}
				pressed = {}
				upPlayer()
				keys = kk
				pressed = pp
			else:
				upPlayer()
			odd.before()
			for e in foes.duplicate():
				upFoe(e)
			odd.after()
			foes = foes.filter(func(e): return not e.gone)
			stepTips()
			trioStep()
			sep()
			upBalls()
			upProps()
			upItems()
			stepStage()
			if go > 0: go -= 1
			if banner > 0: banner -= 1
			if lastT > 0: lastT -= 1
			if phase_t > 0: phase_t -= 1
			if goalT > 0: goalT -= 1
			if hotT > 0:
				formStep()
			if hotCd > 0: hotCd -= 1
			if sayCd > 0: sayCd -= 1
		_:
			mt += 1
			if savedT > 0: savedT -= 1
			var ready := resReady()
			var ok: bool = ready and (pressed.get("e", false) or pressed.get("a", false))
			if ready: quietT = 999  # once open, it stays open
			elif pressed.is_empty(): quietT += 1
			else: quietT = 0
			var calmB := sinceP >= 12  # a mashed kick (B on the gamepad) never leads out of here
			sinceP = sinceP + 1 if pressed.is_empty() else 0
			if pressed.get("e") or pressed.get("a"): resArm = false
			if ready and pressed.get("b") and calmB and mode == "clear" and vent:
				ventI = 0
			elif ready and pressed.get("b") and calmB and not resArm and (mode != "chapter" or next_chapter(si) >= 0):
				resArm = true
				snd(440, .05, "triangle", .03)
			elif ready and pressed.get("b") and calmB:
				mode = "title"
				menuI = 1 if story else 0
			elif mode == "clear" and vent:
				if pressed.get("l") or pressed.get("r"):
					ventI = 1 - ventI
					snd(440, .03, "triangle", .03)
				if pressed.get("f" if padDev >= 0 else "k") and ready: saveReceipt()
				if ok and mt > 60:
					if ventI == 0:
						vent = false
						mode = "title"
						menuI = 0
					else:
						P.hp = P.mx_hp
						meter = 100
						var rl := ready_list()
						startStage(rl[(rl.find(si) + 1) % rl.size()])
			elif mode == "clear" and ((autotest and mt > 480) or (ok and mt > 40)):
				P.hp = minf(P.mx_hp, P.hp + 40)
				trip.go(si, next_team(si))
			elif mode == "over" and ok and mt > 40 and revLeft() <= 0:
				restartStage()
			elif mode == "over" and ok and mt > 40:
				revives += 1
				P.hp = P.mx_hp
				meter = 50
				mode = "play"
				setst(P, "sp")
				P.z = 0
				P.vz = 0
				P.inv = 150
				injT = 0
				P.stun = 0
				shake = 12
				swell += .2
				fx.append({k = "ring", x = P.x, y = P.y, t = 0, s = 1.4, col = "#ffd23f"})
				fx.append({k = "txt", s = "ฟื้นแล้ว! ลุยต่อ!!", x = P.x, y = P.y, z = 170.0, t = 0})
				for e in foes:
					if e.hp > 0:
						setst(e, "down")
						e.vz = 6
						e.vx = sg1(e.x - P.x) * 7
						e.inv = 0
				clearPressed()
			elif mode == "chapter" and ok and mt > 90:
				if next_chapter(si) >= 0:
					P.hp = P.mx_hp
					trip.go(si, next_chapter(si))
				else:
					mode = "title"
					menuI = 0
	fxStep()
	shake *= .85
	if shake < .3:
		shake = 0
	clearPressed()

# ---------------------------------------------------------------- autotest bot
var bot_phase := 0
func _bot() -> void:
	if tale.on():
		if shots and tale.t % 10 == 9 and tale.shown() >= tale.words.length(): _snap("tale_s%d_%s_%d" % [si + 1, mode, tale.i])
		if tale.t % 10 == 9: pressed["e"] = true
		return
	for k in ["l", "r", "u", "d", "a"]:
		keys[k] = false
	if shots and bot_phase % 20 == 10 and mode in ["title", "cust", "stages", "help", "loss"]:
		_snap("menu_" + mode)
	if mode == "title":
		bot_phase += 1
		if OS.get_cmdline_user_args().has("--titleshots"):
			var order := [4, 1, 2, 3, 5, 0]
			SAVE.kit = order[mini(bot_phase / 60, 5)]
			if bot_phase % 60 >= 30 and bot_phase % 6 == 0: _snap("title_k%d_%03d" % [SAVE.kit, bot_phase])
			if bot_phase >= 360: get_tree().quit()
			return
		if bot_phase == 5:
			mode = "loss"
			return
		# visit every menu once so their draw code runs, then start
		if bot_phase == 20: openCust(true)
		return
	if mode == "loss":
		bot_phase += 1
		if bot_phase == 12: lossStep = 1
		if shots and bot_phase == 16: _snap("menu_loss2")
		if bot_phase == 18: mode = "title"
		return
	if mode == "cust":
		bot_phase += 1
		if bot_phase == 40: closeCust(); mode = "stages"
		return
	if mode == "stages":
		bot_phase += 1
		if bot_phase == 60: mode = "help"
		return
	if mode == "help":
		bot_phase += 1
		if bot_phase == 62: openSettings()
		if bot_phase in [64, 66]: pressed["d"] = true
		if bot_phase == 68: pressed["l"] = true
		if shots and bot_phase == 76: _snap("menu_settings")
		if bot_phase == 78: setOpen = false
		if bot_phase == 80:
			ss = 0
			var v := OS.get_cmdline_user_args().has("--vent")
			startGame(v, not v)
			if story: tale.play(Story.PROLOGUE)
		return
	if mode == "clear":
		if vent and si == 3 and mt > 160:  # vent runs loop: stop after stage 4
			test_log.append("vent run complete %d-%d" % [goalF, lossN])
			_finish(true)
		elif mt > (160 if vent else 50):
			ventI = 1
			pressed["e"] = true
		return
	if mode == "trip":
		if trip.t == 1: test_log.append("trip %d > %d" % [trip.from + 1, trip.to + 1])
		if trip.arrived(): pressed["e"] = true
		return
	if mode == "over":
		if mt == 1: test_log.append("game over at stage %d (revive)" % (si + 1))
		if mt > 50: pressed["e"] = true
		return
	if mode == "chapter":
		if mt > 140:
			test_log.append("chapter complete, score %d" % score)
			_finish(true)
		return
	if mode != "play":
		return
	if stage_frames > 60 * 60 * 8:
		test_log.append("TIMEOUT in stage %d" % (si + 1))
		test_log.append("  wave %d/%d lock %s player %s at %d,%d cam %d queue %d foes %s" % [wi, waves.size(), str(lock), P.state, P.x, P.y, cam, spawnQ.size(), str(foes.map(func(o): return "%s %s %d,%d hp%d" % [o.look, o.state, o.x, o.y, o.hp]))])
		_finish(false)
		return
	if P.hp < 40:
		P.hp = 60  # keep the bot alive; we test flow, not skill
	if G % 900 == 450 and paused == false and stage_frames < 1000:
		pressed["p"] = true  # pause and resume once
	if paused:
		pressed["p"] = true
		return
	var tgt = null
	var bd := 1e9
	for e in foes:
		if e.hp > 0 and e.state != "dead":
			var d: float = absf(e.x - P.x) + absf(e.y - P.y) * 2
			if d < bd:
				bd = d
				tgt = e
	if tgt == null:
		keys["r"] = true
		return
	# go get a steel pipe or something to throw now and then
	if P.wpn == null and P.carry == null and G % 1500 < 500:
		for o in props:
			if o.st == "ground" and not o.held and (o.ty == "pipe" or (G % 3000 < 1500 and o.o.carry)) and absf(o.x - P.x) < 320:
				var ox: float = o.x - P.x
				var oy: float = o.y - P.y
				if absf(oy) > 6: keys["d" if oy > 0 else "u"] = true
				if absf(ox) > 20: keys["r" if ox > 0 else "l"] = true
				elif G % 4 == 0: pressed["a"] = true
				if absf(ox) <= 20 and sign(ox) != P.face and absf(ox) > 2: keys["r" if ox > 0 else "l"] = true
				return
	var dx: float = tgt.x - P.x
	var dy: float = tgt.y - P.y
	# dash in when the target is far: tap twice
	if absf(dx) > 180 and absf(dy) < 30 and P.state in ["idle", "walk"]:
		var dk := "r" if dx > 0 else "l"
		var ph := G % 200
		if ph == 0 or ph == 6: pressed[dk] = true
	if P.state == "dash" and absf(dx) < 90: pressed["a"] = true
	# every so often walk straight into a grunt to grab and throw him
	if G % 900 < 300 and not is_boss(tgt):
		if absf(dy) > 4:
			keys["d" if dy > 0 else "u"] = true
		keys["r" if dx > 0 else "l"] = true
		if P.state == "grab" and P.t % 18 == 17: pressed["a"] = true
		if meter >= 100: pressed["s"] = true
		return
	if absf(dy) > 8:
		keys["d" if dy > 0 else "u"] = true
	if absf(dx) > 54:
		keys["r" if dx > 0 else "l"] = true
	elif sign(dx) != P.face and absf(dx) > 4:
		keys["r" if dx > 0 else "l"] = true
	if (hotT <= 0 and sp >= 60) or (hotT > 0 and G % 400 == 0): pressed["f"] = true
	if G % 700 < [60, 95, 130][G / 700 % 3]: keys["a"] = true  # and a charged punch of each level
	if absf(dx) < 80 and absf(dy) < 14:
		if G % 7 == 0: pressed["a"] = true
		if G % 61 == 0: pressed["k"] = true
		if P.state in ["atk", "kick"] and P.t == 10 and randf() < .35: pressed["k"] = true
		if G % 53 == 0: pressed["g"] = true
	if G % 233 == 0: pressed["j"] = true
	if G % 236 == 0: pressed["a"] = true
	if meter >= 100: pressed["s"] = true

func _finish(ok: bool) -> void:
	autotest = false
	foes.clear()
	props.clear()
	P = null
	lastFoe = null
	intro = null
	for l in test_log:
		print("[autotest] ", l)
	print("[autotest] RESULT ", "OK" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

# ---------------------------------------------------------------- draw helpers
func cc(col) -> Color:
	var c: Color = col if col is Color else Color(col)
	c.a *= ga
	return c

func xf(m: Transform2D) -> void:
	draw_set_transform_matrix(T * m)

func xr() -> void:
	draw_set_transform_matrix(T)

func rect(x, y, w, h, col) -> void:
	draw_rect(Rect2(x, y, w, h), cc(col))

func rr(x, y, w, h, r, col) -> void:
	sb.bg_color = cc(col)
	sb.set_corner_radius_all(int(r))
	draw_style_box(sb, Rect2(x, y, w, h))

func rrs(x, y, w, h, r, col, bw) -> void:
	sbs.border_color = cc(col)
	sbs.set_border_width_all(int(bw))
	sbs.set_corner_radius_all(int(r))
	draw_style_box(sbs, Rect2(x, y, w, h))

func _ellpts(x: float, y: float, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return pts

func ell(x, y, rx, ry, col) -> void:
	if rx < .5 or ry < .5:
		return
	draw_colored_polygon(_ellpts(x, y, rx, ry), cc(col))

func ells(x, y, rx, ry, col, w) -> void:
	if rx < .5 or ry < .5:
		return
	var pts := _ellpts(x, y, rx, ry, 32)
	pts.append(pts[0])
	draw_polyline(pts, cc(col), w, true)

func line(x1, y1, x2, y2, w, col) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), cc(col), w, true)

func circ(x, y, r, col) -> void:
	draw_circle(Vector2(x, y), r, cc(col))

func hgrad(x0: float, x1: float, y0: float, y1: float, ca: Color, cb: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]),
		PackedColorArray([cc(ca), cc(cb), cc(cb), cc(ca)]))

func _txt(fnt: Font, s: String, x: float, y: float, size: int, col, align: String, ol: int) -> void:
	var w := fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var px := x if align == "left" else (x - w if align == "right" else x - w / 2.0)
	var by := y + (fnt.get_ascent(size) - fnt.get_descent(size)) / 2.0
	if ol > 0:
		draw_string_outline(fnt, Vector2(px, by), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ol, cc("#111111"))
	draw_string(fnt, Vector2(px, by), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, cc(col))

func text(s, x, y, size, col, align := "center", weight := 700) -> void:
	var fnt := FM if weight < 700 else (FX if weight >= 800 else FB)
	_txt(fnt, str(s), x, y, int(size), col, align, 0)

func stext(s, x, y, size, col, align := "center") -> void:
	_txt(FX, str(s), x, y, int(size), col, align, int(maxf(4, size / 7.0)))

func bar(x, y, w, h, v, col, bg := Color(0, 0, 0, .67)) -> void:
	rr(x, y, w, h, h / 2.0, bg)
	if v > 0:
		rr(x, y, maxf(h, w * v), h, h / 2.0, col)

# ---------------------------------------------------------------- backgrounds
func drawImgBG(tex: Texture2D, cx: float, split: float, a := 0.0, b := float(W), fade_x0 := -1e9) -> void:
	# Two-layer parallax with mirrored repeats. With fade_x0 set, alpha ramps 0→1 over [fade_x0, fade_x0+2*ZB]
	# using per-vertex colours, so the zone crossfade is a smooth gradient.
	var w := float(tex.get_width())
	var th := float(tex.get_height())
	for L in [[0.0, split, .6], [split, float(H), 1.0]]:
		var y0: float = L[0]
		var y1: float = L[1]
		if y1 <= y0:
			continue
		var off: float = cx * L[2]
		var k0 := fl(off / w)
		for k in range(k0, k0 + int(ceil(W / w)) + 2):
			var x := roundf(k * w - off)
			var ia := maxf(a, x)
			var ib := minf(b, x + w)
			if ia >= ib:
				continue
			var cuts := [ia]
			for c in [fade_x0, fade_x0 + 2 * ZB]:
				if c > ia and c < ib:
					cuts.append(c)
			cuts.append(ib)
			for q in cuts.size() - 1:
				var xa: float = cuts[q]
				var xb: float = cuts[q + 1]
				var ua := (xa - x) / w
				var ub := (xb - x) / w
				if k % 2 != 0:
					ua = 1.0 - ua
					ub = 1.0 - ub
				var ca := Color(1, 1, 1, ga * clampf((xa - fade_x0) / (2.0 * ZB), 0, 1))
				var cb := Color(1, 1, 1, ga * clampf((xb - fade_x0) / (2.0 * ZB), 0, 1))
				draw_polygon(PackedVector2Array([Vector2(xa, y0), Vector2(xb, y0), Vector2(xb, y1), Vector2(xa, y1)]),
					PackedColorArray([ca, cb, cb, ca]),
					PackedVector2Array([Vector2(ua, y0 / th), Vector2(ub, y0 / th), Vector2(ub, y1 / th), Vector2(ua, y1 / th)]), tex)

func drawStageBG(i: int, cx: float, room := -1) -> void:
	# Only the current room's picture; rooms never share the screen.
	if room < 0:  # menus: first room, no room offset
		drawImgBG(ZT[i][0], cx, 0)
	else:
		drawImgBG(ZT[i][room], cx - room_start(room), 0)

# sparks rising through the devils' ground
func drawEmber() -> void:
	for i in 46:
		var q := fmod(G * (.0022 + .003 * hashf(i)) + hashf(i + 99), 1.0)
		var x := fposmod(hashf(i) * W + sin(G * .02 + i) * 22 + q * 50, W)
		var sz := 1.5 + 2.5 * hashf(i * 3)
		rect(x, H - q * (H + 20), sz, sz, Color(1, .45 + .35 * hashf(i * 5), .15, sin(q * PI) * .9))

# ---------------------------------------------------------------- sprites
# One step: heel down, push off, foot up behind, feet passing, knee up in front. The frame follows the
# distance walked (72 px a step), so the foot on the ground stays where it is instead of sliding.
const STEP_PX := 72.0
const STEP_AT := [8, 27, 40, 50, 64]  # px at which each drawing ends; after the last comes the next heel
const STEP_FR := [0, 1, 4, 5, 2]  # the same five in the order of the walk sheet
var walkD := 0.0  # px walked since he last stood still

func stepFrame() -> int:
	var d := fmod(walkD, STEP_PX)
	for i in 5:
		if d < STEP_AT[i]: return i
	return 0

func tumFrame(e: Ent) -> String:
	var t := e.t
	if bird.hatching() != "": return bird.hatching()
	match e.state:
		"morph": return quickFrame(t)
		"caught": return gfr("caught")
		"dash": return gfr("run_%d" % (fl(t / 5.0) % 2))
		"dashatk":
			if t < 20 and formHas("slide"): return "slide"
			return "c_cross" if t < 16 else "c_guard"
		"grab": return gfr("g_knee") if e.kt > 6 else gfr("g_hold")
		"gthrow": return gfr("g_throw") if t < 14 else "c_guard"
		"parry": return "c_guard" if e.pp else "block"
		"throw": return "lift" if t < 6 else "othrow"
		"patk":
			if not piped(e): return ("c_guard" if e.wpn == null or e.wpn.ty == "trident" else "c_upper") if t < 7 else ("c_cross" if t < 18 else "c_guard")
			if t < 7: return "p_wind"
			if e.combo == 2: return "p_smash" if t < 22 else "p_ready"
			return "p_swing" if t < 18 else "p_ready"
		"stomp": return gfr("stomp") if t < 9 else "c_guard"
		"charge":
			if walkD > 0: return gfr("walk6_%d" % STEP_FR[stepFrame()])
			return "super" if int(SAVE.kit) > 0 else gfr("sup_0")
		"cpunch":
			if t >= 20 + 3 * e.cl: return "c_guard"
			return "c_cross" if int(SAVE.kit) > 0 else gfr("sup_2")
		"walk":
			if e.carry != null:
				return "cwalk_%d" % stepFrame()
			if piped(e):
				return "pwalk_%d" % stepFrame()
			return gfr("walk6_%d" % STEP_FR[stepFrame()])
		"atk":
			if t < 4: return "c_guard"
			return ["c_jab", "c_cross", "c_upper"][e.combo]
		"kick":
			match e.mv:
				"knee": return "knee" if t < 5 else gfr("g_knee")
				"volley": return "jump" if t < 6 else ("flykick" if formHas("flykick") else "jumpkick")
			return "knee" if t < 7 else "kick_ext"
		"jump":
			if e.jk and e.dj and formHas("flykick"): return "flykick"
			if not e.jk and e.vz < 0 and formHas("hover"): return "hover"
			return "jumpkick" if e.jk else "jump"
		"sp":
			var kind: String = superOf().kind
			var R: int = {storm = 54, fire = 44}.get(kind, 16)
			t -= SP_LEAD
			var k0 := ""
			if superOf().has("pose"):
				for q in superOf().pose:
					if t >= q[0] or k0 == "": k0 = q[1]
				return k0
			if kind == "claw": return cat.pose(t)
			if kind == "bird": return bird.pose(t)
			if kind == "trio": return cat.trio_pose(t)
			if kind == "wings": return bird.wings_pose(t)
			if kind == "guns": return iron.guns_pose(t)
			if kind == "salute": return iron.pose(t)
			if kind == "beam": return "super" if t < BM_FIRE else ("release" if t < BM_END + 6 else "pose")
			if kind == "blade":
				if t < BL_DRAW: return "x_ready"
				if t < BL_DASH: return "x_draw"
				if t < BL_CUT: return "x_dash"
				if t < BL_OPEN: return "x_slash"
				return "x_kneel" if t < BL_SHEATH else "x_sheath"
			if kind == "rider":
				if t < RK_UP: return "super"
				if t < RK_HANG: return "jump"
				if t < RK_LAND: return "flykick"
				return "slide" if t < RK_LAND + 8 else "pose"
			if kind == "gold":  # wind up and slam on every beat
				for b in GOLD_BEATS:
					if t >= b - 5 and t < b: return gfr("sup_1")
					if t >= b and t < b + (10 if b < 40 else 99): return gfr("sup_2")
				return gfr("sup_0")
			return gfr("sup_0") if t < R * .55 else (gfr("sup_1") if t < R else gfr("sup_2"))
		"hurt": return gfr(e.hk) if e.hk != "hurt" else "hurt"
		"down":
			if e.z <= 0 and t >= 58 and formHas("rise"): return "rise"
			if e.z <= 0 and t >= 14: return "getup" if t > (46 if formHas("rise") else 50) else "lie"
			return "fall_low" if e.vz < -1.5 and formHas("fall_low") else "fall"
		"win": return gfr("win_%d" % e.wv)
	if e.carry != null:
		return "lift"
	if piped(e):
		return "p_ready"
	if e.stun > 0: return "rise" if formHas("rise") else gfr("hurt_back")  # dazed
	if poseT > 0 and formHas("pose"): return "pose"
	if e.lt > 0:
		return gfr("land")
	if stillN % 260 > 130 and stillN % 260 < 200 and formHas("beckon"): return "beckon"  # come and get some
	return "c_guard"

# Title screen character: the full-resolution drawing of the current kit (cut from its sheet),
# breathing slowly. The old yellow kit has no drawing, so it falls back to the sprite.
var title_art := {}
var title_spr: Sprite2D
var cut_spr: Sprite2D
var boss_spr: Sprite2D
var faces := {}  # the big portraits of the boss in play

# the boss's half-body portrait inside `q`: head at the top, waist cut by the lower edge. false: no such picture
func bossFace(beaten: bool, q: Rect2, z: float, tint: Color) -> bool:
	var path := "res://assets/portraits/b%d_%s.png" % [si + 1, "b" if beaten else "a"]
	if not faces.has(path):
		if not faces.keys().all(func(k): return k.begins_with(path.left(-5))): faces.clear()  # only one boss is kept in memory
		faces[path] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = faces[path]
	if tex == null: return false
	var size := Vector2(minf(tex.get_width(), q.size.x / z), minf(tex.get_height(), (q.size.y - 6) / z))
	boss_spr.texture = tex
	boss_spr.region_rect = Rect2(Vector2((tex.get_width() - size.x) / 2, 0), size)
	boss_spr.scale = Vector2(z, z)
	boss_spr.position = Vector2(q.get_center().x - size.x * z / 2, q.end.y - size.y * z)
	boss_spr.modulate = tint
	boss_spr.visible = true
	return true
var title_glow: Sprite2D
var title_fx: Node2D
var tbolts := []  # live lightning bolts on the title: {pts, br, life}
var tembers := []  # small title particles (embers, rain, frost, motes)
var tflash := 0.0  # set when a big bolt strikes: the art trembles and glows
var title_tex := {}  # kit -> [art, glow] textures

# Title effects for each kit's key art (positions are screen points on the art).
const TFX := {
	4: {bolt = Color(.3, .6, 1), brate = .06, area = Rect2(715, 300, 150, 215), part = "ember", pc = Color(1, .85, .4), prate = .8, glow = [.16, .10, .23, 2.2]},
	1: {part = "ember", pc = Color(1, .4, .15), prate = 1.0, area = Rect2(747, 470, 150, 60), glow = [.30, .18, .31, 1.6]},
	2: {part = "rain", pc = Color(.85, .95, 1), prate = 3.0, area = Rect2(744, 270, 216, 270), glow = [.18, .10, .05, 1.6]},
	3: {part = "frost", pc = Color(.7, .9, 1), prate = .5, area = Rect2(760, 300, 190, 240), glow = [.22, .14, .04, 1.4]},
	5: {bolt = Color(1, .75, .2), brate = .05, area = Rect2(698, 172, 60, 70), part = "", glow = [.22, .10, .10, 1.6]},
	6: {part = "ember", pc = Color(1, .35, .3), prate = .3, area = Rect2(720, 200, 170, 200), glow = [.30, .16, .06, 1.6]},
	7: {part = "ember", pc = Color(1, .6, .2), prate = 1.6, area = Rect2(700, 150, 210, 330), glow = [.24, .14, .11, 1.6]},
	8: {part = "ember", pc = Color(1, .7, .3), prate = .5, area = Rect2(720, 40, 170, 200), glow = [.5, .3, .05, 1.4]},
	0: {part = "mote", pc = Color(1, .9, .5), prate = .6, area = Rect2(690, 243, 40, 40), glow = [.22, .12, .035, 1.6]},
}

func titleCfg() -> Dictionary:
	return TFX.get(int(SAVE.kit), {})

func titleTex(k: int) -> Array:
	if not title_tex.has(k):
		if k == TITLE_ART_KIT:
			title_tex[k] = [load("res://assets/title_art.png"), load("res://assets/title_glow.png")]
		elif ResourceLoader.exists("res://assets/title_art_k%d.png" % k):
			title_tex[k] = [load("res://assets/title_art_k%d.png" % k), load("res://assets/title_glow_k%d.png" % k)]
		else:
			title_tex[k] = []
	return title_tex[k]

func boltPts(x: float, y: float, ang: float, n: int, seg: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(x, y)])
	for i in n:
		ang += rnd(-.7, .7)
		x += cos(ang) * seg * rnd(.6, 1.2)
		y += sin(ang) * seg * rnd(.6, 1.2)
		pts.append(Vector2(x, y))
	return pts

func titleFxStep() -> void:
	var C := titleCfg()
	if C.is_empty():
		return
	var A: Rect2 = C.area
	# lightning every so often; sometimes a big branching one
	if C.has("bolt") and randf() < C.brate:
		var a := rnd(0, TAU)
		var x := A.position.x + cos(a) * A.size.x * rnd(.55, 1.0)
		var y := A.position.y + sin(a) * A.size.y * rnd(.55, 1.0)
		var big := randf() < .25
		var out := a + rnd(-.45, .45)
		var pts := boltPts(x, y, out, 8 if big else 5, 34.0 if big else 22.0)
		var br := []
		if big:
			for k in 3:
				var j := randi_range(1, pts.size() - 2)
				br.append(boltPts(pts[j].x, pts[j].y, out + rnd(-1.2, 1.2), 4, 18.0))
			tflash = 0.0 if SAVE.calm else 1.0
		tbolts.append({pts = pts, br = br, life = 20 if big else 14, big = big})
	for b in tbolts:
		b.life -= 1
	tbolts = tbolts.filter(func(b): return b.life > 0)
	# particles
	var n := int(C.prate) + (1 if randf() < fmod(float(C.prate), 1.0) else 0) if C.part != "" else 0
	for i in n:
		var e := {k = C.part, t = 0, r = rnd(1.6, 3.2)}
		match C.part:
			"ember":
				e.x = A.position.x + rnd(-A.size.x, A.size.x) * .8
				e.y = A.position.y + A.size.y * rnd(-.2, .9)
				e.vx = rnd(-.4, .4)
				e.vy = rnd(-2.6, -1.2)
				e.life = randi_range(40, 90)
			"rain":
				e.x = rnd(W - 440, W + 40)
				e.y = rnd(-20, H)
				e.vx = -2.0
				e.vy = rnd(11, 15)
				e.life = randi_range(10, 24)
			"frost":
				e.x = A.position.x + rnd(-A.size.x, A.size.x)
				e.y = A.position.y + rnd(-A.size.y, A.size.y)
				e.vx = rnd(-.2, .2)
				e.vy = rnd(-.6, -.2)
				e.life = randi_range(60, 120)
			"mote":
				var a := rnd(0, TAU)
				var sp := rnd(.6, 1.6)
				e.x = A.position.x + cos(a) * 20
				e.y = A.position.y + sin(a) * 20
				e.vx = cos(a) * sp
				e.vy = sin(a) * sp
				e.life = randi_range(60, 140)
		tembers.append(e)
	for e in tembers:
		e.x += e.vx + (sin((G + e.life) * .1) * .4 if e.k == "ember" else 0.0)
		e.y += e.vy
		e.t += 1
	tembers = tembers.filter(func(e): return e.t < e.life)
	tflash = maxf(0, tflash - .12)

func _draw_title_fx() -> void:
	var C := titleCfg()
	if C.is_empty():
		return
	var pc: Color = C.get("pc", Color.WHITE)
	for e in tembers:
		var f: float = 1 - e.t / float(e.life)
		var p := Vector2(e.x, e.y)
		match e.k:
			"ember":
				title_fx.draw_circle(p, e.r * 2.2, Color(pc.r, pc.g * .5, pc.b * .3, .18 * f))
				title_fx.draw_circle(p, e.r, Color(pc.r, pc.g, pc.b, .9 * f))
			"rain":
				title_fx.draw_line(p, p + Vector2(-2.5, 16), Color(pc.r, pc.g, pc.b, .22), 1.2, true)
			"frost":
				var tw: float = (.5 + .5 * sin(e.t * .25 + e.life)) * minf(1, e.t / 15.0) * f
				var r: float = e.r * 1.4
				title_fx.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.6), p + Vector2(r * .6, 0), p + Vector2(0, r * 1.6), p + Vector2(-r * .6, 0)]), Color(pc.r, pc.g, pc.b, .8 * tw))
				title_fx.draw_circle(p, r * 2.2, Color(.4, .7, 1, .12 * tw))
			"mote":
				title_fx.draw_circle(p, e.r * 2.0, Color(1, .7, .2, .15 * f))
				title_fx.draw_circle(p, e.r * .8, Color(pc.r, pc.g, pc.b, .8 * f))
	# lightning: wide soft glow, then a bright thin core
	if C.has("bolt"):
		var bc: Color = C.bolt
		for b in tbolts:
			var a: float = clampf(b.life / 8.0, 0, 1) * .85
			var lines: Array = [b.pts] + b.br
			for pl in lines:
				title_fx.draw_polyline(pl, Color(bc.r, bc.g, bc.b, .45 * a), 16.0 if b.big else 10.0, true)
				title_fx.draw_polyline(pl, Color(lerpf(bc.r, 1, .5), lerpf(bc.g, 1, .5), lerpf(bc.b, 1, .5), .9 * a), 6.0 if b.big else 4.0, true)
				title_fx.draw_polyline(pl, Color(1, 1, 1, a), 2.0, true)
const TITLE_LOGO := preload("res://assets/title_logo.png")
const TITLE_ART_KIT := 4  # the key art is drawn in this kit
func drawTitleArt() -> void:
	var ki: int = int(SAVE.kit)
	if not titleTex(ki).is_empty():
		return  # title_spr shows the key art
	if ki <= 0:
		var k := "win" if fl(G / 50.0) % 4 == 3 else ("br2" if fl(G / 30.0) % 2 else "c_guard")
		drawSprite(k, W - 245, 500, 1, 2.5)
		return
	if not title_art.has(ki):
		title_art[ki] = load("res://assets/kits/%d/art.png" % ki)
	var tex: Texture2D = title_art[ki]
	var s := 1.12 + .008 * sin(G * .05)
	ell(W - 245, 504, 130, 16, Color(0, 0, 0, .45))
	xf(Transform2D(0, Vector2(s, s), 0, Vector2(W - 245, 508)))
	draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height()))
	xr()

func drawSprite(k: String, x: float, y: float, face: float, s: float, flash := false, sy := 1.0) -> void:
	var tex := kit_tex(k)
	var ab := kit_ab(k)
	var a: float = ab.x
	var b: float = ab.y
	xf(Transform2D(0, Vector2(face * s, s * sy), 0, Vector2(roundf(x), roundf(y))))
	draw_texture(tex, Vector2(-a, -b), cc(Color(1.6, 1.6, 1.6) if flash else Color.WHITE))
	xr()

# the player
func drawHero(k: String, x: float, y: float, face: float, flash: bool, sy: float) -> void:
	var tex := kit_tex(k)
	var ab := kit_ab(k)
	var at := Vector2(-ab.x, -ab.y)
	xf(Transform2D(0, Vector2(face * HERO_DRAW, HERO_DRAW * sy), 0, Vector2(roundf(x), roundf(y))))
	draw_texture(tex, at, cc(Color(1.6, 1.6, 1.6) if flash else Color(1.05, 1.05, 1.05)))
	xr()

# a picture from assets/morph centred at o
func glowPic(k: String, o: Vector2, s: Vector2, col: Color, r := 0.0) -> void:
	var x: Texture2D = morph.tx[k]
	xf(Transform2D(r, s, 0, o))
	draw_texture(x, -x.get_size() / 2, cc(col))
	xr()

func drawRiderKick(e: Ent) -> void:
	var t := e.t - SP_LEAD
	var o := Vector2(e.x, e.y - e.z - 70)
	var c := Color(superOf().c1)
	if t >= RK_UP and t < RK_DIVE + 4:  # wings
		var q := clampf((t - RK_UP - 4) / 14.0, 0, 1)
		var open := 1 + 2.2 * pow(q - 1, 3) + 1.2 * pow(q - 1, 2)
		glowPic("glow", o, Vector2(1.7, 1.7) * q, Color(c.r, c.g, c.b, .55))
		if t >= RK_HANG: glowPic("rays", o, Vector2(.5, .5), Color(.8, 1, .9, .7), t * .02)
		for sd in [-1, 1]:
			xf(Transform2D(0, o + Vector2(sd * 5, -14)) * Transform2D(0, Vector2(sd, 1) * lerpf(.15, .4, open), 0, Vector2.ZERO) * Transform2D(lerpf(1.5, .12, open) + .06 * sin(t * .35), Vector2.ZERO))
			draw_texture(morph.tx.wing, -morph.SHOULDER, cc(Color(1, 1, 1, minf(1, q * 3))))
			xr()
	if t >= RK_DIVE and t < RK_LAND + 5:  # a comet of light, its head at his foot
		var d := Vector2(e.face * 24, 15).normalized() if t < RK_LAND else Vector2(e.face, 0)
		var a := 1.0 if t < RK_LAND else 1 - (t - RK_LAND) / 5.0
		var head := o + Vector2(e.face * 52, 26)
		for i in 7:
			var side := (i - 3) * 13.0
			glowPic("streak", head - d * (225 - absf(side)) + Vector2(-d.y, d.x) * side, Vector2(.95, 1.5), Color(c.r, c.g, c.b, .75 * a) if i % 2 else Color(1, 1, 1, .8 * a), d.angle())
		glowPic("glow", head, Vector2(.75, .75), Color(c.r, c.g, c.b, .9 * a))
		glowPic("flare", head, Vector2(.5, .6), Color(1, 1, 1, a))

# flames and lightning round the hero while he gathers strength, and the burning fist when he lets go
func drawCharge(e: Ent, front: bool) -> void:
	var n := chargeLv(e)
	var c := Color(CHARGE_COL[maxi(0, n - 1)])
	if e.state == "cpunch":
		var a := clampf(1 - (e.t - 6 - 3 * n) / 10.0, 0, 1)
		if a <= 0: return
		var f := Vector2(e.x + e.face * 58, e.y - 80)
		if not front:  # the tail of fire behind him
			for i in 5 + 2 * n:
				var y := e.y - 14 - i * 96.0 / (4 + 2 * n)
				var l := (70 + 40 * n) * (.5 + .5 * hashf(i * 7 + G))
				draw_colored_polygon(PackedVector2Array([Vector2(e.x + e.face * 12, y - 5), Vector2(e.x + e.face * 12, y + 5), Vector2(e.x - e.face * l, y)]), cc(Color(c.r, c.g, c.b, .5 * a)))
			return
		for q in [[1.0, Color(c.r, c.g, c.b, .5 * a)], [.66, Color(1, .8, .3, .75 * a)], [.34, Color(1, 1, .92, .95 * a)]]:  # a wedge of fire round the fist
			var z: float = (20 + 11 * n) * q[0] * (1 + .12 * sin(G * 1.3))
			var pts := PackedVector2Array()
			for i in 7: pts.append(f + Vector2(e.face * cos(-PI / 2 + i * PI / 6) * z * 1.25, sin(-PI / 2 + i * PI / 6) * z * .9))  # round in front
			for i in 7:  # tongues of flame behind
				var tip := i % 2 == 0
				pts.append(f + Vector2(-e.face * z * ((1.5 + .9 * hashf(i + G / 2)) if tip else .7), z * (.72 - i * .24)))
			draw_colored_polygon(pts, cc(q[1]))
		return
	var g := minf(1, e.t / 16.0)
	if front:
		if n >= 2:  # lightning
			for i in n:
				if hashf(i * 13 + fl(G / 3.0)) < .45: continue
				var p := Vector2(e.x + (hashf(i + fl(G / 3.0) * 3) - .5) * 90, e.y - 8)
				for j in 5:
					var q := p + Vector2((hashf(i * 5 + j + fl(G / 3.0) * 7) - .5) * 40, -22)
					line(p.x, p.y, q.x, q.y, 4, Color(c.r, c.g, c.b, .6))
					line(p.x, p.y, q.x, q.y, 1.6, Color(1, 1, .9, .95))
					p = q
		for i in 3:  # how far he has got
			var x := e.x - 27 + i * 19
			rr(x - 1.5, e.y - 141, 19, 9, 3, Color(0, 0, 0, .75))
			var lo: float = 0.0 if i == 0 else float(CHARGE_AT[i - 1])
			var v := clampf((e.t - lo) / (CHARGE_AT[i] - lo), 0, 1)
			if v > 0: rr(x, e.y - 139.5, 16 * v, 6, 2, Color(CHARGE_COL[i]) if n < 3 or G % 6 < 4 else Color.WHITE)
		return
	for i in 2 + n: ell(e.x, e.y - 50, (30 + 12 * i) * g, (52 + 13 * i) * g, Color(c.r, c.g, c.b, .11 + .02 * n))
	ells(e.x, e.y, (44 + 10 * n + 5 * sin(G * .4)) * g, (13 + 3 * n) * g, Color(c.r, c.g, c.b, .8), 2.5)
	for i in 8 + 7 * n:
		var q := fmod(G * (.03 + .006 * n) + hashf(i) , 1.0)
		var x := e.x + (hashf(i * 3 + 1) - .5) * (74 + 16 * n) * (1 - q * .45)
		var h := (26 + 18 * n) * (1 - q * .6) * g
		var y := e.y + 5 - q * (70 + 26 * n)
		var w := (7 + 2 * n) * (1 - q)
		for z in [[1.0, Color(c.r, c.g, c.b, .55 * (1 - q))], [.5, Color(1, .92, .55, .7 * (1 - q))]]:
			draw_colored_polygon(PackedVector2Array([Vector2(x - w * z[0], y), Vector2(x + w * z[0], y), Vector2(x + sin(G * .2 + i) * 5, y - h * z[0] - 2)]), cc(z[1]))

# the aura of the transformed hero, a different one for each form
func drawForm(e: Ent, front: bool) -> void:
	var F := formOf()
	var c := Color(F.c1)
	var c2 := Color(F.c2)
	var a := minf(1, hotT / 40.0)
	if hotT < 90 and G % 10 < 4: a *= .4  # about to run out
	var y0 := e.y - e.z
	if not front:
		for i in 3: ell(e.x, y0 - 60, 34 + i * 10, 62 + i * 8, Color(c.r, c.g, c.b, .1 * a))
		if e.z <= 0: ells(e.x, e.y, 46 + 4 * sin(G * .3), 13, Color(c.r, c.g, c.b, .8 * a), 2.5)
	match F.pw:
		"burn", "speed":  # flames; the golden ones shoot straight up, sharp and fast
			var gold: bool = F.pw == "speed"
			if gold and formHas("aura_a_0"):
				if front: return
				var n := "aura_a_%d" % (G / 4 % 8)
				xf(Transform2D(0, Vector2(e.face, 1.0) * .8, 0, Vector2(e.x, y0 + 4)))
				draw_texture(kit_tex(n), -kit_ab(n), cc(Color(1, 1, 1, .62 * a)))
				xr()
				return
			for i in (9 if front else 26):
				var q := fmod(G * (.055 if gold else .035) + hashf(i + (50 if front else 0)), 1.0)
				var side := (hashf(i * 3 + 1) - .5) * 2
				if front and absf(side) < .55: side = sg1(side) * .8  # never over his face
				var x := e.x + side * 46 * (1 - q * (.25 if gold else .5))
				var y := y0 + 4 - q * (120 if gold else 95)
				var w := (10.0 if gold else 13.0) * (1 - q)
				var h := (78 if gold else 46) * (1 - q * .6)
				for z in [[1.0, Color(c.r, c.g, c.b, .62 * a * (1 - q))], [.5, Color(c2.r, c2.g, c2.b, .8 * a * (1 - q))]]:
					draw_colored_polygon(PackedVector2Array([Vector2(x - w * z[0], y), Vector2(x + w * z[0], y), Vector2(x + (0.0 if gold else sin(G * .2 + i) * 7), y - h * z[0] - 2)]), cc(z[1]))
		"iron":  # his boots burn while he is in the air
			if not front and e.z > 3 and e.state != "down":
				for x in [-12, 11]:
					glowPic("glow", Vector2(e.x + x * e.face, y0 + 10), Vector2(.14, .34 + .05 * sin(G * 1.3 + x)), Color(.3, .75, 1, .95 * a))
					glowPic("glow", Vector2(e.x + x * e.face, y0 + 2), Vector2(.08, .16), Color(1, 1, 1, a))
		"heal":  # bubbles of sea light, and veins of energy crawling over the armour
			for i in 14:
				if (i % 3 == 0) != front: continue
				var q := fmod(G * .018 + hashf(i), 1.0)
				var x := e.x + sin(G * .06 + i * 2.1) * (34 + 14 * hashf(i + 9))
				var r := 2.5 + 4 * hashf(i + 4)
				ells(x, y0 - q * 130, r, r, Color(c2.r, c2.g, c2.b, .9 * a * (1 - q)), 1.6)
			if front:
				for i in 3:
					if hashf(i * 7 + fl(G / 4.0)) < .5: continue
					var p := Vector2(e.x + (hashf(i + fl(G / 4.0)) - .5) * 40, y0 - 100 * hashf(i * 3 + fl(G / 4.0)))
					for j in 4:
						var n := p + Vector2((hashf(j + i * 5 + fl(G / 4.0) * 3) - .5) * 34, (hashf(j * 2 + i + fl(G / 4.0) * 5) - .3) * 22)
						line(p.x, p.y, n.x, n.y, 1.6, Color(c2.r, c2.g, c2.b, .9 * a))
						p = n
		"kick":  # a whirlwind turning round him, half of it behind
			for i in 5:
				var pts := PackedVector2Array()
				var ph := G * .22 + i * 1.3
				for j in 9:
					var an := ph + j * .2
					if (sin(an) > 0) != front: continue
					pts.append(Vector2(e.x + cos(an) * (30 + i * 6), y0 - 12 - i * 24 + sin(an) * 8))
				if pts.size() > 1: draw_polyline(pts, cc(Color(c.r, c.g, c.b, .85 * a) if i % 2 == 0 else Color(1, 1, 1, .7 * a)), 3.0)

func drawTum(e: Ent) -> void:
	if e.state == "sp" and superOf().kind == "wings" and bird.away(e.t - SP_LEAD):
		bird.draw_wings(e, e.t - SP_LEAD)
		return
	if e.state == "sp" and superOf().kind == "guns" and iron.away(e.t - SP_LEAD):
		iron.draw_guns(e, e.t - SP_LEAD)
		return
	var k := tumFrame(e)
	if e == P and not trail.is_empty():
		if not (e.state in ["dash", "dashatk", "cpunch"]) or G % 2 == 0 and e.state == "dashatk" and e.t > 8:
			trail.pop_back()
		var oga := ga
		for i in trail.size():
			var a: Dictionary = trail[i]
			ga = .32 - i * .07
			drawSprite(a.k, a.x, a.y - a.z, a.f, HERO_DRAW, false)
		ga = oga
	ell(e.x, e.y, 30 * maxf(.5, 1 - e.z / 220), 8, Color(0, 0, 0, .5))
	if e.z <= 0: ells(e.x, e.y, 32, 9, Color(1, .82, .25, .75), 2)  # foot ring: finds the hero in a crowd
	if hotT > 0: drawForm(e, false)
	if e.state == "sp":
		var sc := Color(superOf().c1)
		ell(e.x, e.y - e.z - 58, 46, 58, Color(sc.r, sc.g, sc.b, .2 + .08 * sin(G * .3)))
	var lie := -22.0 if k == "lie" else 0.0
	# standing still: a slow breathing bob (stretches up from the feet by a couple of pixels)
	var breath := 1.0 + .018 * sin(G * .09) if e.state == "idle" and e.z <= 0 else 1.0
	var air: float = SUP_AIR.get("%d:%s" % [maxi(0, int(SAVE.kit)), k], 0) if e.state == "sp" else 0.0
	if e.state == "stomp":  # hops up, then drops his weight on the foe
		air = 14.0 * sin(minf(e.t, 9) / 9.0 * PI)
		breath = 1.0 if e.t < 9 else minf(1.0, .88 + (e.t - 9) * .015)
	var jit := 0.0
	if e.state in ["charge", "cpunch"]:
		drawCharge(e, false)
		if e.state == "charge" and chargeLv(e) > 0 and walkD <= 0: jit = [-1.0, 1.0][G / 2 % 2] * chargeLv(e) * .7
	if e.state == "sp" and superOf().kind == "rider": drawRiderKick(e)
	if e.state == "sp" and superOf().kind == "blade": drawBlade(e)
	if e.state == "morph": drawQuick(e, false)
	drawHero(k, e.x + e.face * lie + jit, e.y - e.z - air, e.face, e.hf > 0 or (e.state == "charge" and e.t > 18 and chargeLv(e) == 3 and G % 8 < 2), breath)
	if e.wpn != null and not piped(e): odd.drawArm(e, k)
	if e.state == "sp" and superOf().kind == "beam": drawBeam(e)
	if e.state == "sp" and superOf().kind == "claw": cat.draw_paw(e, e.t - SP_LEAD)
	if e.state == "sp" and superOf().kind == "trio": cat.draw_trio(e, e.t - SP_LEAD)
	if e.state == "sp" and superOf().kind == "salute": iron.draw_super(e, e.t - SP_LEAD)
	iron.draw_rockets()
	if e.state == "sp" and superOf().kind == "wings": bird.draw_wings(e, e.t - SP_LEAD)
	if e.state == "sp" and superOf().kind == "guns": iron.draw_guns(e, e.t - SP_LEAD)
	if e.state == "sp" and superOf().kind == "bird": bird.draw_super(e, e.t - SP_LEAD)
	if e.state in ["charge", "cpunch"]: drawCharge(e, true)
	if e.state == "morph": drawQuick(e, true)
	if hotT > 0: drawForm(e, true)
	if e.carry != null:
		var hy := 136.0
		if has_xfr() and (k == "lift" or k.begins_with("cwalk")):
			hy = kit_ab(k).y - 6
		drawObj(e.carry, e.x + e.face * 4, e.y - e.z - hy * HERO_DRAW, true)

func boss1Frame(e: Ent) -> String:
	var t := e.t
	match e.state:
		"walk": return "walk6_%d" % (fl(e.wd / 19.0) % 6)
		"atk": return "stance" if (t < atkAt(e) - 2 or (t > atkAt(e) + 6 and t < atkAt(e) + 10)) else "atk"
		"dash": return "run" if t < 8 else "slide"
		"flop":  # he goes down holding his shin, and is up at once if there is a penalty in it
			if t < 14: return "dive"
			if t < 64: return "ache"
			return "stance" if not e.pk else ("run" if t < 73 else "shot")
		"taunt": return "dizzy" if t < 0 else "taunt"  # out of breath after the big move
		"enrage": return "rage"
		"ult":
			var u := (t - 12) % 24  # 0: the ball leaves his foot
			return "stance" if t < 28 or t > 96 else ("shot" if u < 10 else ("run" if u > 15 else "stance"))
		"hurt": return "block" if t > 12 and e.ph == 2 else "hurt"
		"frozen", "held": return "hurt"
		"groggy", "dizzy": return "dizzy"
		"swirl": return "dive"
		"down": return "dive" if (e.z > 0 or t < 10) else ("getup" if e.hp > 0 and t > 62 else "lie")
		"dead": return "lie"
	return "stance"

# โล่น้องรัก's shield, held out in front of him
func drawShield(e: Ent) -> void:
	var g := minf(1, e.t / 7.0)
	var c := Vector2(e.x + e.face * (12 + 20 * g), e.y - 66)
	var pts := [Vector2(-21, -33), Vector2(0, -40), Vector2(21, -33), Vector2(21, 6), Vector2(12, 26), Vector2(0, 38), Vector2(-12, 26), Vector2(-21, 6)]
	for q in [[1.0, "#15110e"], [.88, "#e8edf2"], [.74, "#c81e26"]]:
		var a := PackedVector2Array()
		for p in pts:
			a.append(c + Vector2(p.x * .72, p.y) * q[0] * g)
		draw_colored_polygon(a, cc("#ffffff" if e.hf > 0 else q[1]))
	if g >= 1:
		stext("♥", c.x, c.y - 2, 22, "#ffffff")

# stage 3 coach: a tactics board held up as a shield
func drawBoard(e: Ent) -> void:
	var g := minf(1, e.t / 7.0)
	var c := Vector2(e.x + e.face * (12 + 20 * g), e.y - 72)
	xf(Transform2D(.06 * e.face, Vector2(g, g), 0, c))
	rr(-25, -38, 50, 76, 5, "#15110e")
	rr(-22, -35, 44, 70, 3, "#ffffff" if e.hf > 0 else "#2f8f4e")
	rect(-22, -1, 44, 2, Color(1, 1, 1, .8))
	for q in [[-12, -22], [9, -26], [0, -12], [-9, 14]]:
		circ(q[0], q[1], 4, "#ffd23f")
	for q in [[11, 12], [2, 25]]:
		line(q[0] - 4, q[1] - 4, q[0] + 4, q[1] + 4, 2.5, "#ffffff")
		line(q[0] - 4, q[1] + 4, q[0] + 4, q[1] - 4, 2.5, "#ffffff")
	line(-9, 10, 2, -6, 2, "#ff5468")
	xr()

# stage 2 cheer leader: a megaphone at the mouth, with the chant coming out of it
func drawMegaphone(e: Ent, s: float) -> void:
	var m := Vector2(e.x + e.face * 13 * s, e.y - 101 * s)
	var f := e.face
	for q in [[2.5, "#15110e"], [0.0, "#ffd23f"]]:
		var o: float = q[0]
		draw_colored_polygon(PackedVector2Array([m + Vector2(-o * f, -4 - o), m + Vector2((30 + o) * f, -15 - o * 1.4),
			m + Vector2((30 + o) * f, 13 + o * 1.4), m + Vector2(-o * f, 4 + o)]), cc(q[1]))
	ell(m.x + 30 * f, m.y - 1, 4, 13, "#c81e26")
	for i in 3:
		var r := fmod(e.t * 1.6 + i * 16, 48.0)
		ell(m.x + (40 + r) * f, m.y - 1, 2.5, 8 + r * .45, Color(1, .95, .6, .7 * (1 - r / 48.0)))

# while the blow freezes the world the one who took it shakes from it
func shiver(e: Ent) -> float:
	return 0.0 if hitstop <= 0 or e.hf < 5 or SAVE.calm else (3.0 if hitstop % 4 < 2 else -3.0)

func foeTint(e: Ent) -> Color:
	if e.hf > 0: return Color(1.6, 1.6, 1.6)
	if e.state == "frozen": return Color(.62, .85, 1.25)
	if e.ph == 2 and e.hp > 0:  # powered up: pulses toward the aura colour
		return Color.WHITE.lerp(Color(PH2[si].c) * 1.25, .16 + .12 * sin(G * .16))
	return Color.WHITE

# phase 2 (and the roar into it): a glow behind the boss, and in stage 1 the lane of the next free kick
func drawAura(e: Ent) -> void:
	if e.k != "B" or e.hp <= 0 or not (e.ph == 2 or e.state == "enrage"):
		return
	var c := Color(PH2[si].c)
	var g: float = minf(1, e.t / 40.0) if e.state == "enrage" and e.ph == 1 else 1.0
	var big: bool = e.state in ["ult", "enrage"] or (e.state == "slam" and e.chain > 0)
	if e.state != "down":
		# a turning ring of light on the ground, and a soft glow behind him
		for i in 10:
			var q := i * TAU / 10 + G * .035
			var u := q + .38
			line(e.x + cos(q) * 78 * g, e.y + sin(q) * 23 * g, e.x + cos(u) * 78 * g, e.y + sin(u) * 23 * g, 4, Color(c.r, c.g, c.b, .85))
		ells(e.x, e.y, 60 * g, 17 * g, Color(1, 1, 1, .35), 2)
		for i in 3:
			ell(e.x, e.y - e.z - 84, (44 + i * 14) * g, (88 + i * 12) * g, Color(c.r, c.g, c.b, .07 + (.05 if big else .02)))
		if e.z <= 0 and e.state != "flop": _aura_kind(e, g * (1.25 if big else 1.0))
	for i in 12 if big else 7:  # sparks rising off him
		var q := fmod(G * .022 + hashf(i * 5), 1.0)
		var sz := 4.5 * (1 - q) + 1
		rect(e.x + (hashf(i * 3 + 1) - .5) * 130, e.y - e.z - q * 190, sz, sz, Color(c.r, c.g, c.b, (1 - q) * g))
	if e.state == "ult" and si == 0:
		for i in 3:
			if e.t > 14 + i * 24 and e.t <= 36 + i * 24:
				var x1: float = cam + W if e.face > 0 else cam
				var len := absf(x1 - e.x)
				rect(minf(e.x, x1), e.uy - 11, len, 22, Color(1, .2, .1, .2 + .14 * absf(sin(G * .5))))
				for sd in [-11, 9]: rect(minf(e.x, x1), e.uy + sd, len, 2, Color(1, .75, .3, .9))
				for j in int(len / 54):  # arrows run down the lane
					var x: float = e.x + e.face * (fmod(j * 54 + G * 5.0, len))
					line(x - e.face * 8, e.uy - 7, x, e.uy, 4, Color(1, .85, .4, .9))
					line(x - e.face * 8, e.uy + 7, x, e.uy, 4, Color(1, .85, .4, .9))
	if e.state == "ult" and si == 8 and (e.t - 1) % 54 < 30:
		var x1: float = cam + W if e.face > 0 else cam
		rect(minf(e.x, x1), e.uy - 13, absf(x1 - e.x), 26, Color(1, .85, .2, .16 + .14 * absf(sin(G * .5))))
		for sd in [-13, 11]: rect(minf(e.x, x1), e.uy + sd, absf(x1 - e.x), 2, Color(1, .9, .4, .9))

# each boss's own element around him
func _aura_kind(e: Ent, g: float) -> void:
	match si:
		0:  # flames
			for i in 5:
				var tex: Texture2D = fx_tex("fire")[1 + (fl(G / 6.0) + i) % 3]
				var s := (.55 + .25 * hashf(i)) * g
				xf(Transform2D(0, Vector2(s, s), 0, Vector2(e.x + (i - 2) * 27, e.y + 2)))
				draw_texture(tex, Vector2(-FXM.fire[0], -FXM.fire[1]), cc(Color(1, .75, .7, .8)))
			xr()
		1, 7:  # broken paving circles him
			for i in 7:
				var q := i * TAU / 7 + G * .03
				var x := e.x + cos(q) * 72 * g
				var y := e.y - 60 - 44 * hashf(i) + sin(q) * 18 + sin(G * .07 + i) * 6
				var s := 7 + 6 * hashf(i * 3)
				var pts := PackedVector2Array([Vector2(x - s, y), Vector2(x - s * .3, y - s), Vector2(x + s, y - s * .4), Vector2(x + s * .6, y + s * .7)])
				draw_colored_polygon(pts, cc("#8a7a66"))
				pts.append(pts[0])
				draw_polyline(pts, cc("#1c1712"), 2)
		4:  # hot sparks off the steel
			for i in 16:
				var q := fmod(G * .03 + hashf(i * 7), 1.0)
				var d := (hashf(i * 3) - .5) * 2
				var x := e.x + d * (30 + 70 * q) * g
				var y := e.y - 30 - 130 * hashf(i) * g - sin(q * PI) * 40 + q * 30
				line(x, y, x - d * 9, y + 7 - 14 * (1 - q), 3, Color(1, .55 + .4 * (1 - q), .2, 1 - q))
		5:  # shock rings spread from his backside, and gold dust
			for i in 3:
				var q := fmod(G * .02 + i / 3.0, 1.0)
				ells(e.x, e.y - 52, (24 + 70 * q) * g, (18 + 46 * q) * g, Color(1, .5, .7, .8 * (1 - q)), 3)
			for i in 12:
				var q := i * TAU / 12 + G * .04
				var x := e.x + cos(q) * (60 + 8 * sin(G * .1 + i)) * g
				var y := e.y - 60 + sin(q) * 56 * g
				rect(x - 2.5, y - 2.5, 5, 5, Color(1, .85, .35, .9))
		10:  # red and yellow cards circle him
			for i in 8:
				var q := i * TAU / 8 + G * .045
				var sd := cos(q)
				xf(Transform2D(sd * .3, Vector2(.35 + .65 * absf(sin(q)), 1), 0, Vector2(e.x + sd * 74 * g, e.y - 78 + sin(q) * 20 + 14 * sin(G * .05 + i))))
				draw_rect(Rect2(-9, -13, 18, 26), cc(Color("#1c0a0a")))
				draw_rect(Rect2(-7, -11, 14, 22), cc(Color("#ffd23f" if i % 2 else "#e8352e")))
				xr()
		8:  # golden feathers whirl round him
			for i in 9:
				var q := i * TAU / 9 + G * .06
				var x := e.x + cos(q) * (58 + 14 * hashf(i)) * g
				var y := e.y - 30 - 120 * hashf(i * 3) + sin(q) * 14
				xf(Transform2D(q * 1.3 + i, Vector2(x, y)))
				ell(0, 0, 11, 3.8, "#6a4210")
				ell(0, 0, 9.5, 2.6, "#ffd23f" if i % 3 else "#ffffff")
				xr()
		9:  # sky-blue lightning, and wind round his shoulders
			for i in 4:
				if hashf(i + fl(G / 4.0) * 3.1) < .35: continue
				var q := hashf(i * 7 + fl(G / 4.0)) * TAU
				var at := Vector2(e.x + cos(q) * 44, e.y - 95 + sin(q) * 74)
				for j in 4:
					var to := at + Vector2(cos(q) * 16 + rnd(-10, 10), sin(q) * 14 + rnd(-10, 10)) * g
					line(at.x, at.y, to.x, to.y, 4, Color(.35, .75, 1, .8))
					line(at.x, at.y, to.x, to.y, 1.5, Color(1, 1, 1))
					at = to
			for i in 3:
				var q := fmod(G * .018 + i / 3.0, 1.0)
				ells(e.x, e.y - 20 - 130 * q, (70 - 20 * q) * g, (18 - 5 * q) * g, Color(.85, .97, 1, .7 * sin(q * PI)), 3)
		6:  # drops of toffee run round him
			for i in 9:
				var q := i * TAU / 9 + G * .035
				var x := e.x + cos(q) * 66 * g
				var y := e.y - 50 - 70 * hashf(i) + sin(q) * 16
				var w := 6 + 4 * hashf(i * 3)
				circ(x, y, w + 2, "#5a3210")
				circ(x, y, w, "#e09a2a")
				circ(x - w * .3, y - w * .3, w * .3, "#ffe08a")
		2:  # red lightning
			for i in 4:
				if hashf(i + fl(G / 4.0) * 3.1) < .35: continue
				var q := hashf(i * 7 + fl(G / 4.0)) * TAU
				var at := Vector2(e.x + cos(q) * 34, e.y - 90 + sin(q) * 66)
				for j in 4:
					var to := at + Vector2(cos(q) * 15 + rnd(-10, 10), sin(q) * 13 + rnd(-10, 10)) * g
					line(at.x, at.y, to.x, to.y, 4, Color(1, .25, .35, .8))
					line(at.x, at.y, to.x, to.y, 1.5, Color(1, .92, .92))
					at = to
		3:  # snow blowing round him, ice at his feet
			for i in 3:
				var s := (.5 + .16 * hashf(i)) * g
				xf(Transform2D(0, Vector2(s, s), 0, Vector2(e.x + [-46, 44, 4][i], e.y + [0, 1, -5][i])))
				draw_texture(fx_tex("ice")[2], Vector2(-FXM.ice[0], -FXM.ice[1]), cc(Color(1, 1, 1, .85)))
			xr()
			for i in 22:
				var q := i * 1.31 + G * (.03 + .02 * hashf(i))
				var d := 50 + 46 * hashf(i * 3)
				circ(e.x + cos(q) * d * g, e.y - 175 * fmod(hashf(i * 5) + G * .003, 1.0) + sin(q) * 14, 2 + 1.5 * hashf(i * 9), Color(1, 1, 1, .85))

# his big move is announced: a dark band, the move's name and his picture, big
func drawBossCut() -> void:
	var e: Ent = bcutE
	if e == null: return
	var t := BCUT_T - bcut
	var c := Color(PH2[si].c)
	var slide := maxf(0, 1 - t / 8.0)
	var oga := ga
	ga = clampf(minf(t / 4.0, bcut / 7.0), 0, 1)
	var y0 := 158.0
	var bh := 196.0
	rect(0, 0, W, H, Color(0, 0, 0, .4))
	rect(0, y0, W, bh, Color(c.r * .16, c.g * .13, c.b * .18, .95))
	for i in 16:  # speed lines run the other way from the hero's
		var lx := fmod(i * 83.0 + t * 24.0, W + 200) - 100
		line(lx, y0 + bh, lx - 110, y0, 3, Color(c.r, c.g, c.b, .5 if i % 3 else .9))
	rect(0, y0, W, 6, c)
	rect(0, y0 + bh - 6, W, 6, c)
	if paused: boss_spr.visible = false  # the portrait would sit on top of the menu
	elif not bossFace(false, Rect2(30 - slide * 420, y0 + 6, 340, bh - 12), .6, Color(1, 1, 1, ga)):
		var tex: Texture2D
		if si == 0: tex = B1["taunt"]
		else: tex = FS[foeKey(e)]["rage" if FS[foeKey(e)].has("rage") else "taunt"]
		var s := 400.0 / tex.get_height()  # head and chest fill the band
		var src := Rect2(0, 0, tex.get_width(), bh / s - 4)
		draw_texture_rect_region(tex, Rect2(40 - slide * 420, y0 + 6, tex.get_width() * s, bh - 12), src, cc(Color(1.05, 1.05, 1.05)))
	stext(e.nm, W - 50 + slide * 420, y0 + 56, 26, "#ffffff", "right")
	stext(ULT_NM[si], W - 50 + slide * 420, y0 + 116, 50, c, "right")
	ga = oga

func drawBoss1(e: Ent) -> void:
	var k := boss1Frame(e)
	ell(e.x, e.y, 30 * BOSS_DRAW * maxf(.5, 1 - e.z / 220), 9, Color(0, 0, 0, .5))
	drawAura(e)
	var sq := splatK(e)
	xf(Transform2D(dazeLean(e), Vector2(-e.face * BOSS_DRAW * sq, BOSS_DRAW * (2 - sq)), 0, Vector2(roundf(e.x) + shiver(e), roundf(e.y - e.z))))
	draw_texture(B1[k], Vector2(-META.boss1.anchor[k], -META.boss1.base[k]), cc(foeTint(e)))
	xr()
	if e.state == "flop":
		if e.t > 10 and e.t < 40:
			stext("โอ๊ยย! จุดโทษ!!", e.x, e.y - 165, 22, "#ffffff")
		elif e.t >= 40 and e.t < 72:
			stext("ปี๊ดด! ฟรีคิก!", e.x, e.y - 165, 24, "#ffd23f")
	if e.state == "taunt" and e.t < 50 and (e.ph == 1 or e.t > 10):
		stext(["ฟาวล์!!", "กรรมการ!!", "จุดโทษสิ!!"][fl(e.x) % 3], e.x, e.y - 205, 22, "#ffffff")

# stage 4: when all three fan looks are on screen and free, they surround the player and punch together.
# Hitting any of them before the punch (or a super) breaks the formation.
# stage 4 fans each have their own move; returns true if one started
func _fan_special(e: Ent, adx: float, ady: float) -> bool:
	if e.x < cam + 12 or e.x > cam + W - 12 or P.hp <= 0 or P.state == "down":
		return false
	if Reds.NAMES.has(e.look): return reds.special(e, adx, ady)
	match e.look:
		"gst", "gtv":
			if e.ucd <= 0 and e.gcd <= 0 and adx > 90 and adx < 430 and e.x > cam + 80 and e.x < cam + W - 80 and randf() < .12:
				setst(e, "stats")
				talk(e, "ทีวีจ๋า! เปิดให้มันดูซิ!!" if e.look == "gtv" else "จงออกมา! สแตท แพลตตินั่ม!!", 44)
				if e.look == "gtv":
					e.tvx = clampf(e.x - e.face * 85, cam + 70, cam + W - 70)
					e.tvz = 460
					e.tvv = 0
				return true
		"g4b":
			if adx > 70 and adx < 230 and ady < 14 and P.hb == null and randf() < .025:
				setst(e, "hugrun")
				quip(e, ["7.1"], [], 60, 2)
				return true
		"g4c", "g2b":
			if adx > 110 and adx < (300 if si == 3 else 200) and ady < 14 and randf() < .03:
				setst(e, "slide")
				if si == 1: e.t = -12  # stage 2: a longer warning
				quip(e, ["5.2"] if si == 1 else ["7.3"], ["สไลด์เสียบ!!"], 60, 2)
				return true
		"g3b":
			if adx > 150 and adx < 460 and ady < 16 and randf() < .035 and not foes.any(func(o): return o.state == "shoot"):
				setst(e, "shoot")
				quip(e, ["6.2"], ["รับไป!!"], 60, 2)
				return true
		"g5", "g7":  # shovel or giant lollipop
			if adx > 40 and adx < 104 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				return true
		"g5b":  # shows off his muscles, then runs in belly first
			if adx > 90 and adx < 320 and ady < 18 and randf() < .03 and not foes.any(func(o): return o.state == "header"):
				setst(e, "header")
				talk(e, pick(["หนาวเหรอ? ไม่รู้จัก!!", "เสื้อโค้ตมีไว้ทำไม!!", "พุงกระแทก!!"]), 60)
				return true
		"g6":  # the bodyguard: grabs from close by, runs with his shoulder down from further off
			if adx > 60 and adx < 200 and ady < 14 and P.hb == null and randf() < .02:
				setst(e, "hugrun")
				talk(e, pick(["ขออนุญาตล็อกตัว!!", "เชิญออกครับ!!"]), 60)
				return true
			if adx > 120 and adx < 330 and ady < 18 and randf() < .025 and not foes.any(func(o): return o.state == "header"):
				setst(e, "header")
				talk(e, pick(["เปิดทางให้นาย!!", "ห้ามถ่ายรูป!!"]), 60)
				return true
		"g6b":
			if adx > 160 and adx < 430 and ady < 26 and randf() < .03 and not foes.any(func(o): return o.state == "tray"):
				setst(e, "tray")
				talk(e, pick(["ของว่างครับท่าน", "ชาหรือกาแฟครับ", "เสิร์ฟถึงหน้าเลยครับ"]), 60)
				return true
			if adx > 30 and adx < 74 and ady < 14 and busy() < 2 and randf() < .05:
				setst(e, "bow")
				talk(e, pick(["ยินดีต้อนรับครับ", "ด้วยความเคารพครับ"]), 60)
				return true
		"g8b":
			if adx > 150 and adx < 400 and ady < 40 and randf() < .03 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				talk(e, pick(["ไปเลยลูก! ข่วนมัน!!", "ถุงทอง! กัด!!", "ใครว่าทีมป้า!!"]), 60)
				return true
			if adx > 40 and adx < 100 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				talk(e, pick(["กระทะป้าหนักนะ!!", "มานี่ มากินข้าว!!"]), 60)
				return true
		"g8":
			if adx > 100 and adx < 330 and ady < 20 and busy() < 2 and randf() < .035 and not foes.any(func(o): return o.state == "spur"):
				setst(e, "spur")
				talk(e, pick(["เมี้ยววว!!", "ฟ่อออ!!", "แมวดำข้ามหน้า ซวยแน่!!"]), 60)
				return true
		"g9":
			if adx > 100 and adx < 330 and ady < 20 and busy() < 2 and randf() < .035 and not foes.any(func(o): return o.state == "spur"):
				setst(e, "spur")
				talk(e, pick(["เอ้กอี๊เอ้กเอ้ก!!", "เดือยทองงง!!", "ไก่บินได้นะเว้ย!!"]), 60)
				return true
		"g9b":
			if adx > 150 and adx < 430 and ady < 16 and randf() < .035 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				talk(e, pick(["ไข่สดจากฟาร์ม!!", "ฟักให้ทีดิ!!", "โปรตีนไหมพี่!!"]), 60)
				return true
		"g10":
			if adx > 150 and adx < 420 and ady < 30 and randf() < .03 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				talk(e, pick(["เอาไป! ไม่ต้องทอน!!", "ซื้อทั้งทีมยังได้!!", "เศษเงินครับ เศษเงิน~"]), 60)
				return true
		"g10b":
			if adx > 40 and adx < 104 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				return true
		"g11":  # flag down on his head, or up in the air: the others come running
			if adx > 40 and adx < 104 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				return true
			if randf() < .012 and foes.any(func(o): return o != e and o.hp > 0 and not is_boss(o)) and not foes.any(func(o): return o.state == "order"):
				setst(e, "order")
				talk(e, pick(["ล้ำหน้า! จับมัน!!", "ธงขึ้นแล้ว!!", "ฟาวล์ครับ ฟาวล์!!"]), 70)
				return true
		"g11b":  # cracks his cable from a long way off
			if adx > 60 and adx < 138 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				talk(e, pick(["สายหลุดครับพี่!!", "ขอรีเซ็ตเครื่องแป๊บ!!", "ภาพค้างอยู่!!"]), 60)
				return true
		"g7b":
			if adx > 150 and adx < 420 and ady < 30 and randf() < .03 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				return true
			if adx > 110 and adx < 240 and ady < 14 and randf() < .02:
				setst(e, "slide")
				quip(e, ["5.2"], ["ส่งด่วนครับ!!"], 60, 2)
				return true
		"gkc":
			if adx > 40 and adx < 100 and ady < 16 and busy() < 2 and randf() < .04:
				setst(e, "smash")
				talk(e, pick(COACH_SMASH), 60)
				return true
			if foes.filter(func(o): return o != e and o.hp > 0 and not is_boss(o)).size() >= 1 and randf() < .02:
				setst(e, "order")
				talk(e, pick(COACH_ORDER), 80)
				return true
		"gcel":
			if e.gcd <= 0 and e.hp < e.mx_hp * .5 and adx < 150:
				setst(e, "cry")
				e.gcd = 900
				talk(e, pick(STAR_CRY), 70)
				return true
			if adx > 60 and adx < 180 and ady < 40 and randf() < .025 and not foes.any(func(o): return o.state == "flash"):
				setst(e, "flash")
				talk(e, pick(STAR_FLASH), 50)
				return true
			if adx > 170 and adx < 430 and ady < 40 and randf() < .03 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				talk(e, pick(STAR_KISS), 60)
				return true
			if adx > 30 and adx < 72 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				talk(e, pick(STAR_SLAP), 60)
				return true
		"gnews":
			if adx > 70 and adx < 134 and ady < 14 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				talk(e, pick(NEWS_WHIP), 60)
				return true
			if adx > 150 and adx < 420 and ady < 30 and randf() < .03 and not foes.any(func(o): return o.state == "toss"):
				setst(e, "toss")
				talk(e, pick(NEWS_TOSS), 60)
				return true
		"gex":
			if adx > 80 and adx < 185 and ady < 14 and randf() < .04:
				setst(e, "slide")
				e.t = -8
				talk(e, pick(EX_SLIDE), 60)
				return true
			if adx > 36 and adx < 88 and ady < 16 and busy() < 2 and randf() < .05:
				setst(e, "smash")
				talk(e, pick(EX_KICK), 60)
				return true
		"gkt":
			if adx < 95 and ady < 30 and e.gcd <= 0 and randf() < .06:
				setst(e, "cower")
				e.gcd = 420
				talk(e, pick(TROLL_COWER), 70)
				return true
			if adx > 50 and adx < 92 and ady < 16 and busy() < 2 and randf() < .04:
				setst(e, "bat")
				return true
			if adx > 170 and adx < 440 and ady < 40 and randf() < .04 and not foes.any(func(o): return o.state == "type"):
				setst(e, "type")
				talk(e, pick(TROLL_TYPE), 70)
				return true
		"g4d", "g2c":
			if foes.filter(func(o): return o != e and o.hp > 0 and not is_boss(o)).size() >= 1 and randf() < .012:
				setst(e, "order")
				quip(e, ["5.4", "5.5"] if e.look == "g2c" else ["7.5"], [], 60, 2)
				return true
	return false

func trioTarget(e: Ent) -> Vector2:
	var tx: float = P.x + e.slot.x
	var ty: float = clampf(P.y + e.slot.y, TOP, BOT)
	if tx < cam + 30 or tx > cam + W - 30:  # no room on that side: stand in front, on the other side
		tx = P.x - e.slot.x * .7
		ty = clampf(P.y + 30, TOP, BOT)
	return Vector2(tx, ty)

func trioStep() -> void:
	if si != 3:
		return
	var tr := foes.filter(func(o): return o.state == "trio")
	if tr.size() > 0:
		trio_g += 1
		if not trio_ready and tr.size() == 3 and tr.all(func(o): return o.t >= 49 and trioTarget(o).distance_to(Vector2(o.x, o.y)) < 24):
			trio_ready = true
			if autotest: print("[autotest] trio ready after ", trio_g)
		if not trio_ready and trio_g >= 260:
			if autotest: print("[autotest] trio gave up")  # couldn't get round the player: give up quietly
			for o in tr:
				setst(o, "idle")
				o.cd = 40
			trio_cd = 300
			return
		if tr.size() < 3 and tr[0].t < 80:
			for o in tr:
				setst(o, "idle")
				o.cd = 50
			fx.append({k = "txt", s = "วงแตก!", x = P.x, y = P.y, z = 170.0, t = 0})
			if autotest: print("[autotest] trio broken at ", trio_g)
			trio_cd = 420
		return
	if trio_cd > 0:
		trio_cd -= 1
		return
	if P.hp <= 0 or P.state == "down" or P.z > 0:
		return
	var pick := {}
	for o in foes:
		if o.look in ["g4b", "g4c", "g4d"] and not pick.has(o.look) and o.hp > 0 and o.state in ["idle", "walk"] and o.x > cam + 20 and o.x < cam + W - 20:
			pick[o.look] = o
	if pick.size() < 3:
		return
	trio_g = 0
	trio_ready = false
	var slots := {g4b = Vector2(-78, 0), g4c = Vector2(78, 0), g4d = Vector2(0, -34)}
	for lk in pick:
		var o: Ent = pick[lk]
		setst(o, "trio")
		o.slot = slots[lk]
	fx.append({k = "txt", s = "สามประสาน!!", x = P.x, y = P.y, z = 190.0, t = 0})
	sayLine(pick.g4d, "7.7", 2, false)
	snd(700, .15, "square", .05)
	trio_cd = 600
	if autotest:
		move_count["trio"] = int(move_count.get("trio", 0)) + 1

func foeKey(e: Ent) -> String:
	var n := si + 1
	if e.k == "B":
		return "b%d" % n if si > 0 else ""
	if e.k == "M":
		if FS.has("m%d" % n): return "m%d" % n
		return "g%d" % n if FS.has("g%d" % n) else ""
	if e.k == "d": return "gdl"
	if "tckanx".contains(e.k): return e.look
	if e.k == "h": return "gha"
	if e.k == "j":
		return "gj" if FS.has("gj") else ("g1" if FS.has("g1") else "")
	if "gsb".contains(e.k):
		# stage 1 mixes in a second grunt look (white-haired uncle), about half the grunts
		if si == 0 and FS.has("g1b") and fl(absf(e.oy) * 13.0) % 2 == 0:
			return "g1b"
		# stages 2 to 4 mix in fans with their own look and move
		if e.look != "" and FS.has(e.look):
			return e.look
		return "g%d" % n if FS.has("g%d" % n) else ""
	return ""

func foeFrame(e: Ent, key: String) -> String:
	var t := e.t
	var gr := key[0] == "g"
	var mi := key[0] == "m"
	if Reds.NAMES.has(key) and (e.state in Reds.STATES or e.state in ["smash", "dizzy"]): return reds.frame(e)
	match e.state:
		"walk":
			if gr and FS[key].has("walk6_0"): return "walk6_%d" % (fl((e.wd + absf(e.oy) * 5) / 14.0) % 6)
			if FS[key].has("walk6_0"): return "walk6_%d" % (fl(e.wd / 19.0) % 6)
			if gr: return "walk1" if fl(G / 10.0) % 2 else "walk2"
			if mi: return "run" if fl(G / 8.0) % 2 else "stance"
			return "walk" if fl(G / 12.0) % 2 else "stance"
		"atk":
			if key == "gtv" and t < hitAt() - 2: return "raise"
			if key == "gst" or key == "gtv": return "slam" if (t >= hitAt() - 2 and t <= hitAt() + 9) else "stance"
			if gr: return "atk" if (t >= hitAt() - 2 and t <= hitAt() + 9) else "stance"
			if t < atkAt(e) - 2 or (t > atkAt(e) + 6 and t < atkAt(e) + 10):
				return "wind" if FS[key].has("wind") else ("side" if key == "m2" else "stance")
			return "atk"
		"dash":
			if gr: return "atk"
			if mi:
				if key == "m3": return "run" if t < 8 else "side"
				return "side" if t < 8 else "run"
			return ("wind" if FS[key].has("wind") else "stance") if t < 8 else String({b5 = "leap", b2 = "header", b4 = "slide"}.get(key, "atk"))
		"smash":
			if key == "gkc": return "point" if t < 29 else ("smash" if t < 48 else "stance")
			if key == "gex": return "point" if t < 24 else ("smash" if t < 48 else "stance")
			if key == "gcel": return "stance" if t < 28 else ("slap" if t < 46 else "stance")
			if key == "gnews": return "shout" if t < 28 else ("whip" if t < 46 else "stance")
			return ("prep" if key != "g8b" else "stance") if t < 29 else ("smash" if t < 48 else "stance")
		"stats": return "call"
		"toss" when key == "gcel": return "stance" if t < 10 else ("kiss" if t < 46 else "stance")
		"flash": return "selfie" if t < 62 else "stance"
		"cry": return "cry"
		"toss": return "prep" if t < 27 else (("throw" if FS[key].has("throw") else "atk") if t < 42 else "stance")
		"quake" when key == "b8": return "raise" if t < 27 else ("shield" if t < 52 else "stance")
		"quake": return "stance" if t < 6 else ("lift" if t < 27 else ("stomp" if t < 56 else "stance"))
		"leap": return "stomp" if t < 18 else ("leap" if e.z > 0 else ("stomp" if t < 66 else "stance"))
		"fling": return "prep" if t < 23 else ("atk" if t < 40 else "stance")
		"swing": return "wind" if t < 20 else ("swing" if t < 44 else "stance")
		"slam":
			if key == "b6": return "sit" if e.z > 0 else "prep"
			if key == "b2": return "leap" if e.z > 0 else ("land" if t > 5 else "stance")
			return "atk" if e.z > 0 else "stance"
		"sprint": return "prep" if t < 32 else ("run" if t < 62 else ("skid" if t < 82 else "stance"))
		"shout": return "prep" if t < 36 else ("shout" if t < 66 else "stance")
		"spur": return "prep" if t < 24 else ("kick" if e.z > 0 else "stance")
		"hip": return "prep" if t < 26 else ("hip" if t < 54 else "stance")
		"tray": return "stance" if t < 24 else ("throw" if t < 56 else "stance")
		"bow": return "stance" if t < 18 else ("bow" if t < 48 else "stance")
		"shield": return "shield" if FS[key].has("shield") else "stance"
		"preen": return "preen" if FS[key].has("preen") else "stance"
		"scorpion":
			if t < 16: return "prep" if FS[key].has("prep") else "stance"
			if t < 41: return "scorpion" if FS[key].has("scorpion") else "dive"
			return "getup"
		"header": return ("stance" if t < 14 else ("prep" if FS[key].has("prep") else "shield" if key == "b8" else ("stance" if key == "g6" else "hurt"))) if t < 34 else "charge"  # head back, then forward
		"butt": return "prep" if t < 32 else "butt"
		"hugrun": return "stance" if t < 12 else "charge"
		"hug": return "hug"
		"slide":
			if t >= 10 and t < 40: return "slide" if FS[key].has("slide") else "dive"
			if key == "g2b": return "getup"
			if key == "gex": return "stance" if t < 10 else ("getup" if t < 50 else "ache")
			return "rise" if FS[key].has("rise") else ("stance" if t < 10 else "getup")
		"order":
			if key == "g11": return "prep"
			if not FS[key].has("point"): return "stance"
			if key == "gkc": return "preen" if t < 22 else "point"
			return "glint" if t < 22 else "point"
		"despair", "cower", "flee": return e.state
		"type": return "type" if t < 72 else "stance"
		"bat": return "stance" if t < 20 else ("swing" if t < 40 else "stance")
		"shoot": return "atk" if (t >= 32 and t < 46) else "stance"
		"trio": return ("walk6_%d" % (fl(G / 4.0) % 6) if t < 50 else ("atk" if t >= 78 and t < 98 else "stance"))
		"dizzy", "groggy": return "dizzy" if FS[key].has("dizzy") else "hurt"
		"call": return "raise" if t < 16 else ("point" if t < 48 else "stance")  # hand up, and down it comes: fire!
		"curl": return "stance" if t < 6 else ("wind" if t < 16 else ("atk" if t < 34 else "stance"))
		"chill" when key == "b4": return "prep" if t < 24 else "blow"
		"chill", "enrage": return "rage" if FS[key].has("rage") else "taunt"
		"blow", "deal", "offside", "rewind": return preed.frame(e)
		"ult":
			if key == "b11": return preed.frame(e)
			if key == "b5": return "lift" if t < 24 or (t < 120 and (t - 24) % 32 > 13) else "stomp"
			if key == "b6": return "prep" if t < 26 else "hip"
			if key == "b8": return "raise" if t < 28 or (t < 130 and (t - 28) % 34 > 15) else "shield"
			if key == "b9": return "prep" if (t - 1) % 54 < 26 else ("run" if (t - 1) % 54 < 48 and e.x > cam + 62 and e.x < cam + W - 62 else "skid")
			if key == "b10": return "shout" if t >= 30 and (t - 30) % 46 < 24 and t < 150 else ("prep" if t < 122 else "stance")
			if key == "b7": return "prep" if (t + 12) % 13 < 7 else "atk"
			if key == "b3": return "raise" if t < 16 else ("point" if t < 40 else "hop")
			if key == "b4": return "prep" if t < 18 else "blow"
			return "taunt"
		"taunt":
			if gr: return "stance"
			if t < 0 and FS[key].has("dizzy"): return "dizzy"
			return "point" if (key == "b2" and t >= 35) else "taunt"
		"hurt" when t > 12 and e.ph == 2 and FS[key].has("block"): return "cower" if key == "b3" else "block"
		"hurt", "held", "frozen": return "hurt"
		"swirl": return "dive"
		"down":
			if e.z > 0 or t < 10: return "dive"
			return "getup" if e.hp > 0 and ((gr and t > 92) or (FS[key].has("dizzy") and not gr and t > 62)) else "lie"
		"dead": return "lie"
	return "stance"

# the friend who does the arguing: a hologram thrown up from a disc on the ground at (x, y); up = how far he is out (0..1)
func standPose(k: String, x: float, y: float, face: int, up: float, alpha: float, lift := 0.0, broke := 0.0) -> void:
	var M: Dictionary = META.foes.std
	var s := STAND_S * (.35 + .65 * up)
	k += "_cut"
	x = roundf(x)
	ell(x, y, 26, 8, Color(.05, .1, .14, .9 * alpha))
	ell(x, y - 2, 20, 6, Color(.3, .95, 1, .8 * alpha))
	var hem := y - STAND_UP * up - sin(G * .09) * 3
	var top := hem - 88 * up
	var beam := alpha * (1 - broke)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 14, y - 2), Vector2(x + 14, y - 2), Vector2(x + 52, top), Vector2(x - 52, top)]), cc(Color(.3, .9, 1, .16 * beam)))
	if G % 97 < 5: x += 5  # a flicker now and then
	var tex: Texture2D = FS.std[k]
	var at := Vector2(-M.anchor[k], -M.base[k])
	xf(Transform2D(0, Vector2(-face * s, s), 0, Vector2(x, roundf(hem - lift))))
	if broke <= 0:
		draw_texture(tex, at, cc(Color(.55, 1.25, 1.5, .86 * alpha)))
	else:  # to pieces, from the shirt upwards: every tile slides off its own way and shrinks
		var z := 9
		for ty in range(0, tex.get_height(), z):
			for tx in range(0, tex.get_width(), z):
				var h := fmod(absf(sin(tx * 12.9 + ty * 78.2)) * 437.5, 1.0)
				var q := clampf(broke * 2.1 - (1 - ty / float(tex.get_height())) * .8 - h * .3, 0, 1)
				if q >= 1: continue
				var c := at + Vector2(tx, ty) + Vector2((h - .5) * 90 * q * q, -70 * q * q * (.4 + h))
				var d := z * (1 - q)
				draw_texture_rect_region(tex, Rect2(c.x + (z - d) / 2, c.y + (z - d) / 2, d, d), Rect2(tx, ty, z, z), cc(Color(.55 + q, 1.25 + q * .6, 1.5 + q * .5, .9 * (1 - q * .5))))
	xr()
	for i in 15: rect(x - 44, top + fmod(i * 6 + G * .25, 90.0) * up, 88, 1.5, Color(.02, .12, .2, .3 * beam))

func drawStand(e: Ent) -> void:
	var up := 1.0
	if e.state == "stats": up = clampf((e.t - 22) / float(STAND_OUT - 22), 0, 1)
	elif not stand_on(e): return
	var n := STAND_BEAT * STAND_N - e.ucd
	var beat := n % STAND_BEAT
	var k := "cross"
	var lift := 0.0
	var x := e.x + (e.uy if stand_on(e) else -e.face * 50.0) * up * 1.4
	if e.mood < 0:
		k = "shock"
		x += [-2, 2][G / 2 % 2]
	elif e.state == "down": k = "facepalm"
	elif e.mood > 0:
		k = "thumbs" if e.mood % 30 > 14 else "laugh"
		lift = absf(sin(e.mood * .2)) * 13
	elif stand_on(e):
		if beat >= 8 and beat < 34: k = "board" if fl(n / float(STAND_BEAT)) % 2 == 0 else "smug"
		elif beat >= 34 and beat < 70: k = "point"
		elif beat >= 70 and beat < 100: k = "laugh"
	standPose(k, x, e.y - 4, e.face, up, up, lift)

func tvPose(k: String, x: float, y: float, z: float, a := 1.0, s := 1.0) -> void:
	var M: Dictionary = META.foes.tv
	xf(Transform2D(0, Vector2(s, s), 0, Vector2(roundf(x), roundf(y - z))))
	draw_texture(FS.tv[k], Vector2(-M.anchor[k], -M.base[k]), cc(Color(1, 1, 1, a)))
	xr()

func drawTv(e: Ent) -> void:
	var out := e.state == "stats"
	if out and e.t <= 12 or not out and not stand_on(e): return
	var n := STAND_BEAT * STAND_N - e.ucd
	var beat := n % STAND_BEAT
	var y := e.y - 5
	var x := e.tvx
	var k := "calm"
	if out: k = "static" if e.tvz <= 0 else "off"
	elif e.mood < 0:
		k = "static" if e.mood < -34 else "shock"
		x += [-3, 3][G / 2 % 2]
	elif e.state in ["down", "dizzy"]: k = "beg"
	elif e.mood > 0: k = "cheer" if e.mood % 30 > 12 else "laugh"
	elif n < 8: k = "static"
	elif beat >= 8 and beat < 34: k = "talk"
	elif beat >= 34 and beat < 70: k = "point"
	elif beat >= 70 and beat < 100: k = "laugh"
	if k != "static" and k != "off" and e.hp < e.mx_hp * .55:
		k += "_crack"
		if e.hp < e.mx_hp * .3 and hashf(fl(G / 5.0)) < .3: k = "static"
	ell(x, y, 34 * maxf(.4, 1 - e.tvz / 500), 8, Color(0, 0, 0, .42))
	if k != "off": ell(x, y, 42, 10, Color(.4, .75, 1, .16 + .03 * sin(G * .5)))  # the light of the screen
	tvPose(k, x, y, maxf(e.tvh, TV_UP) + e.tvz + sin(G * .07) * 4)

func drawFS(e: Ent, key: String) -> void:
	var M: Dictionary = META.foes[key]
	var k := foeFrame(e, key)
	# bosses are drawn bigger than everyone else so they read as bosses
	var s := footScale(e, key)
	ell(e.x, e.y, (24.0 if key[0] == "g" else 28.0) * s * maxf(.5, 1 - e.z / 220), 8, Color(0, 0, 0, .5))
	drawAura(e)
	if key == "b11": preed.under(e)
	if key == "gst": drawStand(e)
	elif key == "gtv": drawTv(e)
	if FS[key].has(k):
		var lean := 0.0
		if e.state == "atk" and key[0] == "g":  # rocks back before the punch, then into it
			lean = -.16 * minf(1, e.t / 8.0) if e.t < hitAt() - 2 else (.06 if e.t < hitAt() + 6 else 0.0)
		elif e.state == "shoot" and e.t < 32:
			lean = -.12 * minf(1, e.t / 10.0)
		elif dazed(e): lean = dazeLean(e) * e.face
		var low := 10.0 if k == "dive" and e.state == "slide" else 0.0
		var sq := splatK(e)
		xf(Transform2D(lean * e.face, Vector2(-(reds.turned(e)) * s * sq, s * (2 - sq)), 0, Vector2(roundf(e.x) + shiver(e), roundf(e.y - e.z + low))))
		draw_texture(FS[key][k], Vector2(-M.anchor[k], -M.base[k]), cc(foeTint(e)))
		xr()
	if key == "b11": preed.over(e)
	if Reds.NAMES.has(key): reds.over(e)
	if e.state == "shield" and not FS[key].has("shield"):
		if key == "g3c": drawBoard(e)
		else: drawShield(e)
	if e.state == "atk" and is_boss(e) and e.t < atkAt(e):
		stext("!", e.x + e.face * 34, e.y - e.z - 186, roundf(30 + 8 * minf(1, e.t / 6.0)), "#ff4a3a")
	if e.state == "atk" and key[0] == "g" and e.t < hitAt():
		stext("!", e.x, e.y - 128 * s - 16, roundf(28 + 6 * minf(1, e.t / 6.0)), "#ff4a3a")
	if e.state == "shoot" and e.t < 34:  # the ball goes up and comes down onto his fist
		var q: float = e.t / 34.0
		drawBall({x = e.x + e.face * 30, y = e.y, z = 58 + 150 * q * (1 - q), vx = 1.0, r = e.t * .1})
	if e.state == "order" and key == "g2c": drawMegaphone(e, s)
	if e.state == "preen" and e.t > 12:  # a glint that travels across his hair
		for i in 3:
			var q := fmod(e.t * .03 + i * .33, 1.0)
			stext("✦", e.x + (q - .5) * 54, e.y - 166 - sin(q * PI) * 12, roundf(12 + 10 * sin(q * PI)), "#fff2a8")
	if e.state == "scorpion" and e.t < 40: stext("สกอร์เปี้ยนคิก!!", clampf(e.x, cam + 90, cam + W - 90), e.y - 186, 22, "#ffd23f")
	if (e.state == "smash" and e.t < 29) or (e.state == "toss" and e.t < 27): stext("!", e.x, e.y - 176, 26, "#ff4a3a")
	if e.state == "flash" and e.t < 38: stext("%d..." % (3 - e.t / 13), e.x + e.face * 34, e.y - 168, 26, "#ffffff")
	if e.state == "quake" and e.t < 28: stext("ทุบ!!" if si == 7 else "เหยียบ!!", e.x, e.y - 225, 22, "#ffffff")
	if e.state == "leap" and e.t < 18: stext("รับไหวเหรอ!!", e.x, e.y - 225, 22, "#ffffff")
	if e.state == "fling" and e.t < 24: stext("ทอฟฟี่ร้อนๆ!!", e.x, e.y - 210, 22, "#ffd23f")
	if e.state == "sprint" and e.t > 6 and e.t < 32: stext("เข้าที่... ระวัง...!!", clampf(e.x, cam + 90, cam + W - 90), e.y - 165, 22, "#ffd23f")
	if e.state == "shout" and e.t < 34: stext("สูดดดด...", e.x, e.y - 225, 22, "#9fe3ff")
	if e.state == "spur" and e.t < 20: stext("!", e.x, e.y - 150, 26, "#ff4a3a")
	if e.state == "hip" and e.t < 26: stext("ก้นมาแล้ว!!", e.x, e.y - 210, 22, "#ffd23f")
	if (e.state == "tray" and e.t < 24) or (e.state == "bow" and e.t < 18): stext("!", e.x, e.y - 150, 26, "#ff4a3a")
	if e.state == "swing" and e.t < 22: stext("!", e.x, e.y - 215, 30, "#ff4a3a")
	if e.state == "header" and e.t < 34: stext("!", e.x, e.y - (178 if key == "gha" else 150), 26, "#ff4a3a")
	if e.state == "trio" and e.t >= 50 and e.t < 80:
		stext("!", e.x, e.y - 150, 28, "#ff4a3a")
		if e.slot.y < 0:
			ell(P.x, P.y, 70, 20, Color(1, .15, .1, .22 + .1 * (e.t - 50) / 30.0))
	if e.state == "order" and key == "g4d" and e.t < 22: stext("วิ้ง~", e.x, e.y - 150, 18, "#ffffff")
	if e.state == "order" and e.t >= 22 and e.t < 56 and e.say == "": stext("ลุยมัน!!", e.x, e.y - 150, 22, "#ffd23f")
	if e.state == "dizzy" and e.t < 46: stext("???" if odd.hushT > 0 else "มึนนน~", e.x, e.y - 178, 22, "#ffd23f")
	if e.state == "call" and e.t < 50: stext("ยิงปืนใหญ่!!", e.x, e.y - 205, 22, "#ffd23f")
	if e.state == "chill" and e.t < 56: stext("บรื๋ออ~ ใจเย็นๆ", e.x, e.y - 205, 22, "#bfe9ff")
	if e.state == "slam" and e.t < 30: stext("ฮึบ!!", e.x, e.y - e.z - 205, 22, "#ffffff")
	if e.rage > 0 and fl(G / 6.0) % 2:
		stext("!!", e.x, e.y - e.z - (140 if key[0] == "g" else 165), 20, "#ff5468")
	if e.state == "taunt" and e.t < 50 and (e.ph == 1 or e.t > 10) and TAUNTS.has(key):
		var L: Array = TAUNTS[key]
		stext(L[fl(e.x) % L.size()], e.x, e.y - 205, 22, "#ffffff")

func drawEnt(e: Ent) -> void:
	if e.inv > 0 and not e.state in ["sp", "enrage", "morph"] and not (e == P and poseT > 0) and not (e == P and bird.hatching() != "") and fl(G / 3.0) % 2:
		return
	if e.state == "dead" and fl(e.t / 3.0) % 2:
		return
	if e == P:
		drawTum(e)
		return
	if e.k == "B" and si == 0:
		drawBoss1(e)
		return
	var fk := foeKey(e)
	if fk != "":
		drawFS(e, fk)
		return
	ell(e.x, e.y, 28, 8, Color(0, 0, 0, .5))
	rr(e.x - 14, e.y - e.z - 90, 28, 90, 8, "#d0182b")

func drawObj(o: Ent, x: float, y: float, held: bool) -> void:
	if o.st == "odd":
		odd.draw(o)
		return
	var flash := o.hf > 0 and o.hf % 2 == 1
	if not held:
		xf(Transform2D(0, Vector2(roundf(x), roundf(y))))
		ell(0, o.z, o.o.w * .9, 5, Color(0, 0, 0, .3))
		if o.o.has("odd") and o.st == "ground":
			xr()
			odd.twinkle(o, x, y)
	xf(Transform2D(0, Vector2(roundf(x), roundf(y))))
	if o.o.get("drawn", 0):
		drawScreen(o, flash)
		xr()
		return
	var tex: Texture2D = OIMG[o.ty]
	var half := tex.get_size() / 2
	if o.st == "fly" and o.thrown:  # tumbles about its middle
		xf(Transform2D(absf(o.x) * .07 * sg1(o.vx), Vector2(roundf(x), roundf(y - half.y))))
	else:
		xf(Transform2D(0, Vector2(roundf(x), roundf(y - half.y))))
	draw_texture(tex, -half.round(), cc(Color(1.6, 1.6, 1.6) if flash else Color.WHITE))
	xr()

# the VAR screen on its post, and the TV that just showed the result
func drawScreen(o: Ent, flash: bool) -> void:
	var tv: bool = o.ty == "tv"
	var w := 104.0 if tv else 84.0
	var h := 66.0 if tv else 54.0
	var y0 := -112.0 if tv else -118.0
	if tv:
		rect(-46, -42, 92, 8, "#15110e")
		rect(-44, -40, 88, 5, "#7a5230")
		for sx in [-40, 34]: rect(sx, -36, 6, 36, "#4a301c")
	else:
		rect(-5, y0 + h, 10, -y0 - h, "#111418")
		rect(-3, y0 + h, 5, -y0 - h, "#79828c")
		rect(-20, -6, 40, 6, "#111418")
	rect(-w / 2, y0, w, h + 4, "#0c0e12")
	rect(-w / 2 + 3, y0 + 3, w - 6, h - 2, "#3a414c")
	var on := fl(G / 26.0) % 2 == 0
	rect(-w / 2 + 7, y0 + 7, w - 14, h - 10, "#ffffff" if flash else ("#0f3d2a" if tv else ("#103a66" if on else "#0c2c50")))
	if tv:
		text("จบเกม", 0, y0 + 19, 12, "#bfe9c8", "center", 500)
		text("แพ้ 0-%d" % lossN, 0, y0 + 40, 20, "#ffffff")
	else:
		text("VAR", 0, y0 + 20, 18, "#ffffff")
		text("กำลังตรวจ" + ".".repeat(fl(G / 20.0) % 4), 0, y0 + 39, 11, "#9fdcff", "center", 500)
	if o.hp < o.o.hp:  # first crack
		for q in [[-10, 14, 12, 34], [12, 34, 2, 44], [12, 34, 26, 26]]:
			line(q[0], y0 + q[1], q[2], y0 + q[3], 2, "#ffffff")

func drawBall(b: Dictionary) -> void:
	var s: float = b.get("fire", 1.0)
	ell(b.x, b.y, 9 * s, 3 * s, Color(0, 0, 0, .3))
	var c := Vector2(b.x, b.y - b.z - 8)
	if reds.draw_ball(b, c): return
	if b.has("egg"):
		xf(Transform2D(b.r * 1.4, c))
		ell(0, 0, 12.5, 9.5, "#4a3a2a")
		ell(0, 0, 10.5, 7.5, "#fff6e4")
		ell(-3, -2, 4, 2.4, "#ffffff")
		xr()
		return
	if b.has("card"):  # spins on its way
		xf(Transform2D(b.r * 2.2 + b.card, Vector2(1, .5 + .5 * absf(cos(b.r * 1.5 + b.card))), 0, c))
		draw_rect(Rect2(-11, -15, 22, 30), cc(Color("#2a0a0a")))
		draw_rect(Rect2(-9, -13, 18, 26), cc(Color("#e8352e")))
		draw_rect(Rect2(-7, -11, 4, 22), cc(Color("#ff8a80")))
		xr()
		return
	if b.has("heart"):  # beats as it flies
		var hs := 1.0 + .14 * sin(b.r * 6)
		for o in [[12.0, "#7a1030"], [9.5, "#ff4f86"]]:
			var hr: float = o[0] * hs
			circ(c.x - hr * .5, c.y - hr * .3, hr * .62, o[1])
			circ(c.x + hr * .5, c.y - hr * .3, hr * .62, o[1])
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - hr * 1.06, c.y), Vector2(c.x + hr * 1.06, c.y), Vector2(c.x, c.y + hr * 1.25)]), cc(Color(o[1])))
		circ(c.x - 5 * hs, c.y - 5 * hs, 2.2, "#ffd0e0")
		return
	if b.has("page"):  # a sheet of the script, tumbling
		xf(Transform2D(b.r * .9 + b.page, Vector2(1, .55 + .45 * absf(cos(b.r * 2 + b.page))), 0, c))
		draw_rect(Rect2(-11, -14, 22, 28), cc(Color("#3a3a44")))
		draw_rect(Rect2(-9.5, -12.5, 19, 25), cc(Color("#fffdf2")))
		for i in 5: draw_rect(Rect2(-7, -9 + i * 4.5, 14 - (i % 3) * 3, 1.5), cc(Color("#9a9aa6")))
		xr()
		return
	if b.has("cat"):  # paws first
		var ct: Texture2D = FS.g8b.cat
		xf(Transform2D(-.35 * signf(b.vx) + .15 * sin(b.r * 5), Vector2(-signf(b.vx) * 1.15, 1.15), 0, c))
		draw_texture(ct, -ct.get_size() / 2, cc(Color.WHITE))
		xr()
		return
	if b.has("coin"):  # a handful of gold, each piece turning
		for o in [Vector2(-9, 3), Vector2(8, 5), Vector2(1, -7)]:
			var w := 2.5 + 6.5 * absf(cos(b.r * 3 + o.x))
			ell(c.x + o.x, c.y + o.y, w + 2, 10.5, "#5a3a10")
			ell(c.x + o.x, c.y + o.y, w, 8.5, "#ffcf3a")
			ell(c.x + o.x - w * .25, c.y + o.y - 2, w * .4, 4, "#fff2a8")
		return
	if b.has("candy"):  # a wrapped sweet, spinning
		xf(Transform2D(b.r * 1.6, c))
		for o in [2.5, 0.0]:
			var col := Color("#20141c") if o > 0 else Color(b.candy)
			for d in [-1, 1]:
				draw_colored_polygon(PackedVector2Array([Vector2(d * (6 - o), 0), Vector2(d * (15 + o), -6 - o), Vector2(d * (15 + o), 6 + o)]), cc(col))
			circ(0, 0, 8 + o, col)
		circ(-2.5, -2.5, 2.5, "#ffffff")
		xr()
		return
	if b.has("tray"):  # a silver tray, spinning flat
		var g2 := .5 + .5 * sin(b.r * 5)
		ell(c.x, c.y + 2, 23, 7, "#2a2f38")
		ell(c.x, c.y, 22, 6, "#c4ccd6")
		ell(c.x, c.y - .5, 16, 3.6, "#8f9aa8")
		ell(c.x - 9 + 18 * g2, c.y - 1.5, 6, 1.8, "#ffffff")
		return
	if b.has("say"):  # the troll's comment
		var hw: float = 10.0 + str(b.say).length() * 5.0
		draw_rect(Rect2(c.x - hw - 2, c.y - 13, hw * 2 + 4, 26), cc(Color("#20141c")))
		draw_rect(Rect2(c.x - hw, c.y - 11, hw * 2, 22), cc(Color("#ffffff")))
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - signf(b.vx) * (hw - 9), c.y + 10), Vector2(c.x - signf(b.vx) * (hw - 1), c.y + 10), Vector2(c.x - signf(b.vx) * (hw + 5), c.y + 19)]), cc(Color("#ffffff")))
		text(b.say, c.x, c.y - 1, 15, "#d8232f")
		return
	var back := -signf(b.vx)
	if b.has("fire"):  # the flame strip laid on its side is the tail
		var tex: Texture2D = fx_tex("fire")[2 + fl(G / 4.0) % 2]
		ell(c.x, c.y, 26 * s, 24 * s, Color(1, .45, .1, .3))
		xf(Transform2D(back * PI / 2, Vector2(.62 * s, .72 * s), 0, c - Vector2(back * 12 * s, 0)))
		draw_texture(tex, Vector2(-38, -190), cc(Color.WHITE))
	elif b.has("ice"):
		for i in 7:
			var q := i * 11.0
			circ(c.x + back * q, c.y + sin(G * .4 + i) * 4, 11 - i * 1.4, Color(.7, .92, 1, .55 - i * .07))
	xf(Transform2D(b.r, Vector2(s, s), 0, c))
	circ(0, 0, 9, "#fff0c0" if b.has("fire") else ("#d8f2ff" if b.has("ice") else "#ffffff"))
	circ(0, 0, 3.5, "#222222")
	for i in 5:
		var a := i * 1.2566
		circ(cos(a) * 7.5, sin(a) * 7.5, 2.2, "#222222")
	xr()

func drawItem(it: Dictionary) -> void:
	var y: float = it.y - 6 - absf(sin(it.t * .08)) * 5
	ell(it.x, it.y, 18, 5, Color(0, 0, 0, .4))
	var tex: Texture2D = ITEMT[it.get("k", "pie")]
	draw_texture(tex, Vector2(roundf(it.x - tex.get_width() / 2.0), roundf(y - tex.get_height())))

const FX_LIFE := {cf = 90, ring = 26, txt = 40, dust = 14}

func drawFx(f: Dictionary) -> void:
	var oga := ga
	match f.k:
		"anim":  # one of the drawn effect strips, six frames over its life
			if f.t < 0: return
			var frs := fx_tex(f.a)
			var i := clampi(int(f.t * 6 / f.n), 0, 5)
			var tex: Texture2D = frs[i]
			var m: Array = FXM[f.a]
			xf(Transform2D(0, Vector2(f.s * f.mir, f.s), 0, Vector2(roundf(f.x), roundf(f.y))))
			draw_texture(tex, Vector2(-m[0], -m[1]), cc(f.c))
			xr()
		"hit":
			var r: float = (6 + f.t * 3) * f.get("b", 1.0)
			if f.t < 3 and f.get("b", 1.0) > 1.1: circ(f.x, f.y - f.z, (9 - f.t * 2) * f.b, Color(1, 1, 1, .9))
			var col := "#ffffff" if f.t < 4 else "#ffd23f"
			var lw: float = maxf(.5, 4 - f.t * .3) * f.get("b", 1.0)
			for i in 8:
				var a: float = i * .785 + f.x
				line(f.x + cos(a) * r * .4, f.y - f.z + sin(a) * r * .4, f.x + cos(a) * r, f.y - f.z + sin(a) * r, lw, col)
		"glass":  # the edge of the screen cracks where he hit it
			var a := minf(1, 2.0 - 2.0 * f.t / float(f.n))
			var o := Vector2(f.x, f.y - f.z)
			for i in 11:
				var q := -PI / 2 + (i + .5 + (hashf(f.seed + i) - .5) * .7) * PI / 11  # a half circle, away from the edge
				var p := o
				for j in 3:
					var u: float = q + (hashf(f.seed + i * 5 + j) - .5) * .7
					var b: Vector2 = p + Vector2(cos(u) * f.d, sin(u)) * f.s * (.28 + .16 * hashf(f.seed + i + j * 9))
					line(p.x, p.y, b.x, b.y, 4.5 - j, Color(.05, .1, .16, .45 * a))
					line(p.x, p.y, b.x, b.y, 2.4 - j * .6, Color(.93, .98, 1, .95 * a))
					if j < 2 and i % 2 == 0:
						var c: Vector2 = b + Vector2(cos(u + 1.7) * f.d, sin(u + 1.7)) * f.s * .22
						line(b.x, b.y, c.x, c.y, 1.4, Color(.93, .98, 1, .7 * a))
					p = b
		"roar":  # sound made visible: curved bands that grow as they go
			for i in 4:
				var q: float = (f.t - i * 4) / 18.0
				if q <= 0 or q >= 1: continue
				var R := 26 + 150 * q
				var x: float = f.x + f.f * 170 * q - f.f * R * .55
				var at := Vector2.ZERO
				for j in 11:
					var u := (j - 5) / 5.0 * .95
					var to := Vector2(x + f.f * cos(u) * R * .8, f.y - f.z + sin(u) * R * .72)
					if j > 0:
						line(at.x, at.y, to.x, to.y, 11 * (1 - q) + 3, Color(.35, .75, 1, .55 * (1 - q)))
						line(at.x, at.y, to.x, to.y, 5 * (1 - q) + 1.5, Color(1, 1, 1, .95 * (1 - q)))
					at = to
		"claw": cat.draw_claw(f)
		"bird": bird.draw_fx(f)
		"wave":  # the golden form's fist throws a crescent of light
			var q: float = f.t / float(f.n)
			for z in [[1.0, Color(f.col)], [.55, Color(1, 1, .85)]]:
				var pts := PackedVector2Array()
				for i in 9: pts.append(Vector2(f.x + f.f * (q * 70 + cos(-1.3 + i * .325) * 24), f.y - 82 + sin(-1.3 + i * .325) * 34 * z[0]))
				for i in 9: pts.append(Vector2(f.x + f.f * (q * 70 + cos(1.3 - i * .325) * 24 - 13 * z[0] * cos((1.3 - i * .325) * 1.2)), f.y - 82 + sin(1.3 - i * .325) * 34 * z[0]))
				draw_colored_polygon(pts, cc(Color(z[1].r, z[1].g, z[1].b, .85 * (1 - q))))
		"tv":  # the television: switched off and gone, or shaken to bits
			if not f.br: tvPose("off", f.x, f.y - 5, f.z, 1 - maxf(0, f.t - 20) / 20.0)
			elif not f.bang:
				tvPose("static" if f.t < 10 else "broken", f.x + [-3, 3][G / 2 % 2], f.y - 5, f.z)
				for i in 4:
					var q := fmod(f.t * .04 + i * .25, 1.0)
					circ(f.x + sin(i * 3 + f.t * .1) * 18, f.y - f.z - 66 - q * 50, 5 + 10 * q, Color(.2, .2, .22, .5 * (1 - q)))
			else:
				var q: float = (f.t - 34) / float(f.n - 34)
				if q < .35: tvPose("boom", f.x, f.y - 5, f.z + 40 * q, 1 - q / .35, 1 + q * 1.6)
				for i in 6:
					var h := hashf(i + f.x)
					circ(f.x + (h - .5) * 110 * (.4 + q), f.y - f.z - 20 - 80 * q * (.5 + h), 11 + 18 * q, Color(.16, .15, .16, .55 * (1 - q)))
		"stand":  # the hologram goes
			var q: float = f.t / float(f.n)
			if f.br: standPose("shock", f.x, f.y - 4, f.f, 1.0, 1 - q * q, 0, q)
			else: standPose("cross", f.x, f.y - 4, f.f, 1 - q, 1 - q)
		"ring":
			ga = 1 - f.t / 26.0
			ells(f.x, f.y, f.t * 9 * f.s, f.t * 3 * f.s, f.col, 6)
			ga = oga
		"cf":
			var q: float = f.get("r", 6.0)
			rect(f.x - q / 2, f.y - f.z - q / 2, q, q, f.col)
		"txt":
			stext(f.s, f.x, f.y - f.z, 22, "#7fffa0")
		"dust":
			var k: float = f.t / 14.0
			ell(f.x, f.y - 4 - k * 6, 8 + k * 10, 4 + k * 4, Color(.78, .74, .66, .55 * (1 - k)))

func drawHaz(h: Dictionary) -> void:
	if h.t < 0:
		return
	var kind: String = h.get("kind", "")
	if kind == "wave":  # a ring of rock thrust up out of the road; the ring itself is what hits
		var a: float = 1 - h.t / 62.0
		var R := waveR(h.t)
		if si == 9:  # a roar, not a stamp: rings of air
			for i in 3: ells(h.x, h.y - i * 9, R - i * 7, (R - i * 7) / 3, Color(.55 + .2 * i, .85, 1, a * (1 - i * .25)), 7 - i * 2)
			return
		ells(h.x, h.y, R, R / 3, Color(1, .72, .25, a), 7)
		var n := 30
		for i in n:
			var g := i * TAU / n + hashf(i) * .1
			var x: float = h.x + cos(g) * R
			var y: float = h.y + sin(g) * R / 3
			if y < TOP - 26 or y > BOT + 40: continue
			var hh := (26 + 30 * hashf(i * 7 + fl(h.t / 5.0))) * minf(1, a * 1.5)
			var w := 9 + 5 * hashf(i * 3)
			var col := Color("#6e6252").lerp(Color("#a8957a"), hashf(i * 11))
			draw_colored_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x - w * .2, y - hh), Vector2(x + w, y)]), cc(Color("#1c1712")))
			draw_colored_polygon(PackedVector2Array([Vector2(x - w + 3, y - 1), Vector2(x - w * .2, y - hh + 5), Vector2(x + w - 3, y - 1)]), cc(col))
			draw_colored_polygon(PackedVector2Array([Vector2(x - w + 3, y - 1), Vector2(x - w * .2, y - hh + 5), Vector2(x, y - 1)]), cc(col.lightened(.25)))
		return
	if kind == "line":
		preed.draw_line(h)
		return
	if kind == "goo":
		if h.t < GOO_FLY:  # the lump on its way, and the ring where it will land
			var q: float = h.t / float(GOO_FLY)
			ells(h.x, h.y, 54, 19, Color(1, .75, .25, .9), 3)
			ell(h.x, h.y, 54 * q, 19 * q, Color(1, .7, .2, .35))
			var x := lerpf(h.sx, h.x, q)
			var y: float = h.y - 90 * (1 - q) - 260 * q * (1 - q)
			circ(x, y, 17, "#5a3210")
			circ(x, y, 14.5, "#e09a2a")
			circ(x - 5, y - 5, 5, "#ffe08a")
			return
		var g := minf(1, (h.t - GOO_FLY + 3) / 9.0)
		var a := clampf((GOO_FLY + 260 - h.t) / 40.0, 0, 1)
		for pass_i in 2:
			for i in 7:
				var q: float = i * TAU / 7 + h.seed
				var o := 3.0 if pass_i == 0 else 0.0
				var w := 20 + 9 * hashf(h.seed + i)
				ell(h.x + cos(q) * 34 * g, h.y + sin(q) * 11 * g, (w + o) * g, (w * .36 + o) * g, Color(Color("#5a3210" if pass_i == 0 else "#d98f24"), a))
		ell(h.x, h.y, 40 * g, 13 * g, Color(Color("#e8a838"), a))
		for i in 4:  # shine, and slow bubbles
			var q := fmod(G * .012 + hashf(h.seed + i * 3), 1.0)
			circ(h.x + (hashf(h.seed + i) - .5) * 70, h.y + (hashf(h.seed + i * 7) - .5) * 16, 1.5 + 4 * q, Color(1, .92, .62, a * (1 - q)))
		return
	if kind == "ice":
		var q: float = h.t / 42.0
		ell(h.x, h.y, 50, 18, Color(.5, .85, 1, .25 + .15 * absf(sin(h.t * .3))))
		ell(h.x, h.y, 50 * q, 18 * q, Color(.8, .95, 1, .45))
		ells(h.x, h.y, 50, 18, Color(.85, .97, 1, .95), 3)
		for i in 7:  # cold lines run out to the edge as it is about to burst
			var g: float = i * TAU / 7 + h.x
			line(h.x, h.y, h.x + cos(g) * 50 * q, h.y + sin(g) * 18 * q, 2, Color(1, 1, 1, .8))
		if h.t > 14:
			var tex: Texture2D = fx_tex("ice")[0 if h.t < 30 else 1]
			xf(Transform2D(0, Vector2(.9, .9), 0, Vector2(h.x + rnd(-1, 1), h.y + 4)))
			draw_texture(tex, Vector2(-FXM.ice[0], -FXM.ice[1]), cc(Color.WHITE))
			xr()
		return
	if kind == "bolt":  # the spot crackles before it comes down
		var q: float = h.t / 44.0
		ell(h.x, h.y, 54, 19, Color(.4, .75, 1, .18 + .22 * q))
		ell(h.x, h.y, 54 * q, 19 * q, Color(.85, .96, 1, .5))
		ells(h.x, h.y, 54, 19, Color(.8, .95, 1, .95), 3)
		for i in 3:
			var a := hashf(i + fl(h.t / 3.0) * 1.7) * TAU
			var at := Vector2(h.x + cos(a) * 50, h.y + sin(a) * 17)
			for j in 3:
				var to := at + Vector2(rnd(-9, 9), -rnd(8, 20) * (.4 + q))
				line(at.x, at.y, to.x, to.y, 2.5, Color(.9, .98, 1, .9))
				at = to
		return
	if kind == "rock":
		var q: float = h.t / 52.0
		ell(h.x, h.y, 24 + 32 * q, 8 + 12 * q, Color(0, 0, 0, .15 + .35 * q))
		ells(h.x, h.y, 56, 20, Color(1, .4, .3, .9), 3)
		var pts := PackedVector2Array()
		for i in 9:
			var a: float = i * TAU / 9 + h.t * .05
			pts.append(Vector2(h.x + cos(a) * (23 + 8 * hashf(h.seed + i)), h.y - 24 - (52 - h.t) * 10 + sin(a) * (21 + 7 * hashf(h.seed + i * 3))))
		draw_colored_polygon(pts, cc("#8b9098"))
		ell(h.x - 7, h.y - 34 - (52 - h.t) * 10, 10, 7, "#b4b9c0")
		pts.append(pts[0])
		draw_polyline(pts, cc("#1c1a1e"), 4)
		return
	var k: float = h.t / 56.0
	ell(h.x, h.y, 58, 20, Color(1, .15, .1, .16 + .2 * k))
	ell(h.x, h.y, 58 * k, 20 * k, Color(1, .3, .1, .35 + .25 * absf(sin(h.t * .3))))
	ells(h.x, h.y, 58, 20, Color(1, .35, .25, .95), 3)
	for i in 4:
		var g: float = i * PI / 2 + h.t * .05
		line(h.x + cos(g) * 40, h.y + sin(g) * 14, h.x + cos(g) * 66, h.y + sin(g) * 23, 3, Color(1, .85, .4, .95))
	var yy: float = h.y - (56 - h.t) * 9 - 14
	var tex: Texture2D = fx_tex("fire")[2 + fl(G / 4.0) % 2]  # the shell falls with its flame streaming up behind it
	xf(Transform2D(0, Vector2(.55, .75), 0, Vector2(h.x, yy + 14)))
	draw_texture(tex, Vector2(-FXM.fire[0], -FXM.fire[1]), cc(Color.WHITE))
	xr()
	circ(h.x, yy, 14, "#1a1512")
	circ(h.x, yy, 11, "#4a2a1c")
	circ(h.x - 4, yy - 4, 4, "#ffb060")

# cracks, scorch marks and frost stay on the road for a while
func drawMark(f: Dictionary) -> void:
	var a := clampf((f.n - f.t) / 40.0, 0, 1)
	var g := minf(1, f.t / 6.0)
	match f.m:
		"scorch":
			for i in 3:
				ell(f.x, f.y, f.s * (1 - i * .25) * g, f.s * .3 * (1 - i * .25) * g, Color(.05, .03, .02, .3 * a))
			for i in 6:
				if hashf(f.seed + i + fl(f.t / 6.0)) > .4:
					circ(f.x + (hashf(f.seed + i) - .5) * f.s * 1.4, f.y + (hashf(f.seed + i * 3) - .5) * f.s * .35, 2, Color(1, .5, .15, a))
		"frost":
			ell(f.x, f.y, f.s * g, f.s * .3 * g, Color(.72, .92, 1, .22 * a))
			ell(f.x, f.y, f.s * .7 * g, f.s * .2 * g, Color(.88, .97, 1, .22 * a))
			ells(f.x, f.y, f.s * g, f.s * .3 * g, Color(1, 1, 1, .5 * a), 2)
			for i in 14:
				var q := hashf(f.seed + i) * TAU
				var d: float = sqrt(hashf(f.seed + i * 5)) * f.s * g
				var tw := .5 + .5 * sin(f.t * .2 + i)
				circ(f.x + cos(q) * d, f.y + sin(q) * d * .3, 2, Color(1, 1, 1, a * tw))
		"goo":
			ell(f.x, f.y, f.s * g, f.s * .3 * g, Color(.45, .25, .06, .5 * a))
			ell(f.x, f.y, f.s * .92 * g, f.s * .26 * g, Color(.86, .56, .14, .6 * a))
		"crack":
			for i in 9:
				var q: float = i * TAU / 9 + hashf(f.seed + i) * .5
				var at := Vector2(f.x, f.y)
				for j in 4:
					var turn := q + (hashf(f.seed + i * 9 + j) - .5) * 1.1
					var to: Vector2 = at + Vector2(cos(turn), sin(turn) * .34) * f.s * .27 * g
					line(at.x, at.y, to.x, to.y, 5.5 - j, Color(.06, .05, .04, .8 * a))
					if f.t < 26: line(at.x, at.y, to.x, to.y, 2, Color(1, .75, .3, 1 - f.t / 26.0))
					at = to

# where the crown of the head is in the hurt picture, from the feet (x: towards the back of a foe who faces left)
var headAt := {}
func splatK(e: Ent) -> float:  # squashed flat against the edge
	return .5 + .1 * sin(e.stk * 1.1) if e.stk > 0 else 1.0

func headOf(e: Ent) -> Vector2:
	var b1 := e.k == "B" and si == 0
	var key := "boss1" if b1 else foeKey(e)
	if key == "": return Vector2(0, -126)
	if not headAt.has(key):
		var M: Dictionary = META.boss1 if b1 else META.foes[key]
		var im: Image = (B1.hurt if b1 else FS[key].hurt).get_image()
		if im.is_compressed(): im.decompress()
		var n := 0
		var sx := 0.0
		for y in im.get_height() / 8:
			for x in im.get_width():
				if im.get_pixel(x, y).a > .5:
					n += 1
					sx += x
		headAt[key] = Vector2(sx / maxi(1, n) - M.anchor.hurt, -float(M.base.hurt))
	return headAt[key] * footScale(e, key)

func footScale(e: Ent, key: String) -> float:
	if key == "boss1": return BOSS_DRAW
	return (1.15 if e.k == "b" else (1.32 if e.k == "M" and key[0] == "g" else (BOSS_DRAW if e.k == "B" else (MINI_DRAW if e.k == "M" else 1.0)))) * float(KEY_DRAW.get(key, 1.0))

# stars circling a dazed head, small and dark behind it, big and bright in front
func drawStars(e: Ent) -> void:
	var big := is_boss(e)
	var c := Vector2(0, -126.0) if e == P else headOf(e)
	c = Vector2(e.x, e.y - e.z) + Vector2(c.x * -e.face, c.y).rotated(dazeLean(e)) + Vector2(0, -2)
	var rx := 40.0 if big else 31.0
	var n := 5
	ells(c.x, c.y, rx, rx * .3, Color(1, .92, .5, .35), 1.5)
	for i in n:
		var a := G * .11 + i * TAU / n
		var q := .5 + .5 * sin(a)  # 1 = in front
		var at := c + Vector2(cos(a) * rx, sin(a) * rx * .3)
		var z := (6.0 + 5.0 * q) * (1.25 if big else 1.0) * (1 + .18 * sin(G * .4 + i * 2))
		for lay in [[z + 2.6, Color(.12, .08, .02, .85)], [z, Color(1, .72 + .2 * q, .18 + .25 * q)]]:
			var pts := PackedVector2Array()
			for j in 10:
				var w: float = lay[0] * (1.0 if j % 2 == 0 else .46)
				pts.append(at + Vector2(sin(j * PI / 5 + G * .05), -cos(j * PI / 5 + G * .05)) * w)
			draw_colored_polygon(pts, cc(lay[1]))
	for i in 3:  # a glint now and then
		var q := fmod(G * .03 + i * .33, 1.0)
		var at := c + Vector2(cos(i * 2.3 + fl(G * .03 + i * .33)) * rx * 1.2, -12 - 14 * sin(i * 1.9 + fl(G * .03 + i * .33)))
		var z := 8 * sin(q * PI)
		line(at.x - z, at.y, at.x + z, at.y, 2, Color(1, 1, 1, .9))
		line(at.x, at.y - z, at.x, at.y + z, 2, Color(1, 1, 1, .9))

# what a super leaves on a foe: a block of ice, or flames
func drawStatus(e: Ent) -> void:
	if e.state == "frozen":
		var s := 1.55 if is_boss(e) else 1.1
		var tex: Texture2D = fx_tex("ice")[2]
		var j := rnd(-1.5, 1.5) if e.t > e.frz - 30 else 0.0  # shakes before it thaws
		var oga := ga
		ga *= .72
		xf(Transform2D(0, Vector2(s, s), 0, Vector2(roundf(e.x + j), roundf(e.y + 6))))
		draw_texture(tex, Vector2(-FXM.ice[0], -FXM.ice[1]), cc(Color.WHITE))
		xr()
		ga = oga
	if e.burn > 0 and e.hp > 0:
		var low: bool = e.state in ["down", "dead"] and e.z <= 0
		for i in 3:
			var tex: Texture2D = fx_tex("fire")[1 + (fl(G / 5.0) + i) % 3]
			var s := (.42 if i == 1 else .32) * (1.35 if is_boss(e) else 1.0) * minf(1, e.burn / 30.0)
			xf(Transform2D(0, Vector2(s, s), 0, Vector2(e.x + (i - 1) * (26 if low else 15), e.y - e.z - (0 if low else 26 + 22 * (i % 2)))))
			draw_texture(tex, Vector2(-FXM.fire[0], -FXM.fire[1]), cc(Color.WHITE))
			xr()

# ---------------------------------------------------------------- HUD & screens
func drawHUD() -> void:
	var h := P.h
	var S: Dictionary = STAGES[si]
	rr(12, 12, 330, 92, 14, Color(0, 0, 0, .6))
	circ(48, 49, 27.5, Color(1, 1, 1, .7))
	circ(48, 49, 26, h.shirt)
	text(h.no, 48, 50, 26, h.num)
	text(h.name, 86, 28, 17, "#ffffff", "left")
	text(h.pos, 330, 28, 14, "#bcd6c8", "right", 500)
	var hv := P.hp / P.mx_hp
	bar(86, 42, 244, 14, hv, "#5be37a" if hv > .5 else ("#ffd23f" if hv > .25 else "#ff5468"))
	var full := meter >= 100
	bar(86, 64, 176, 9, meter / 100.0, "#ffffff" if (full and blink(8)) else "#ffd23f")
	text("เกจเชียร์", 330, 68, 14, "#bcd6c8", "right", 500)
	var F := formOf()  # SP: the notch marks how much it takes to transform
	var can := hotT <= 0 and sp >= SP_MIN
	bar(86, 86, 176, 9, sp / 100.0, ("#ffffff" if hotT > 0 and hotT < 120 and blink(6) else F.c1) if hotT > 0 or can else "#6f8a94")
	rect(86 + 1.76 * SP_MIN - 1, 85, 2, 11, Color(1, 1, 1, .85))
	text("SP", 74, 90, 13, F.c1 if hotT > 0 or can else "#bcd6c8")
	if not touch: text("คืนร่าง %s" % kb_name("f") if hotT > 0 else ("แปลง %s" % kb_name("f") if can else ""), 330, 90, 14, F.c1, "right")
	if full:
		rr(12, 108, 200, 30, 10, Color(1, 210 / 255.0, 63 / 255.0, .95))
		text("ไม้ตายพร้อมแล้ว!" if touch else "กด %s ปล่อยไม้ตาย!" % kb_name("s"), 112, 123, 18, "#1b1b1b")
	var fy := 54 if full else 18
	rr(W - 232, 12, 220, 42, 12, Color(0, 0, 0, .6))
	text("แต้ม " + fmt(score), W - 122, 33, 20, "#ffd23f")
	stext("ด่าน %d · %s" % [stage_no(si), S.name], W / 2.0, 24, 15, "#ffffff")
	if lastFoe != null and lastT > 0 and not is_boss(lastFoe):
		text(lastFoe.nm, 22, 99 + fy, 15, "#ffffff", "left", 500)
		bar(22, 108 + fy, 160, 8, lastFoe.hp / lastFoe.mx_hp, "#ff5468")
	var k := 0
	for b in foes:
		if not is_boss(b):
			continue
		var mid := W / 2.0 - (62 if touch else 0)  # the buttons are on the right there
		var y := H - 34 - k * 30
		rr(mid - 230, y - 8, 460, 26, 10, Color(0, 0, 0, .6))
		text(b.nm, mid - 220, y + 5, 14, "#ffffff", "left")
		bar(mid - 60, y, 280, 10, b.hp / b.mx_hp, "#ff5468" if b.ph == 1 else PH2[si].c)
		if b.k == "B":
			if b.ph == 2:
				stext("เฟส 2", mid + 190, y + 5, 14, "#ffffff")
			else:
				rect(mid + 79, y, 2, 10, "#ffffff")  # phase 2 starts here
		k += 1

func menuItem(label: String, x: float, y: float, w: float, on: bool, sub := "", h := 46.0, sz := 14) -> void:
	rr(x, y, w, h, 12, Color(1, 210 / 255.0, 63 / 255.0, .95) if on else Color(0, 0, 0, .55))
	text(label, x + 22, y + h / 2 + 1, 22, "#1b1b1b" if on else "#ffffff", "left")
	if sub != "":
		text(sub, x + w - 18, y + h / 2 + 1, sz, "#3a2c00" if on else "#bcd6c8", "right", 500)

func _swatch_rect(i: int) -> Rect2:
	return Rect2(66 + i * 62, 352, 58, 60) if touch else Rect2(72 + i * 52, 364, 44, 44)

func drawMenu() -> void:
	var bx := fmod(G * .7, 1600.0)
	if mode == "stages":
		drawMap()
		return
	drawStageBG(0, bx)
	drawEmber()
	var c0 := Color(4 / 255.0, 16 / 255.0, 11 / 255.0, .92)
	hgrad(0, W * .6, 0, H, c0, Color(c0, .55))
	hgrad(W * .6, W, 0, H, Color(c0, .55), Color(c0, .15))
	if mode == "title":
		draw_texture_rect(TITLE_LOGO, Rect2(166, 4, 218, 138) if touch else Rect2(76, 6, 354, 224), false)
		var subs := ["วันนี้แพ้ใครมา?", storySub(), "ตั้งชื่อ เลือกเสื้อ แล้วเริ่มเรื่องจากต้น", SAVE.name + " · " + KITS[int(SAVE.kit)].n, "แผนที่อังกฤษ เล่นได้แล้ว %d ด่าน" % ready_list().size(), "ปุ่มและท่าต่างๆ", "ปิดเสียงอยู่" if muted else "เสียง จอ และจอย", ""]
		for i in TITLE_M.size():
			var q := _title_rect(i)
			menuItem(TITLE_M[i], q.position.x, q.position.y, q.size.x, i == menuI, subs[i] if i < 2 else "", q.size.y)
		if menuI >= 2 and not touch: text(subs[menuI], 74, 480, 15, "#ffd23f", "left", 600)  # no room for it on the half width ones
		if int(SAVE.best) > 0:
			var nc := 0
			for v in SAVE.cleared:
				if v: nc += 1
			text("แต้มสูงสุด %s · ผ่านแล้ว %d/%d ด่าน" % [fmt(SAVE.best), nc, ready_list().size()], 74, 499, 14, "#bcd6c8", "left", 500)
		text(("แตะเลือกได้เลย" if touch else "↑ ↓ ← → เลือก · %s ตกลง · คลิกที่เมนูก็ได้" % okN()), 74, 515, 14, "#bcd6c8", "left", 500)
		drawTitleArt()
		text("เกมล้อเลียน ตัวละครแต่งขึ้นทั้งหมด ไม่เกี่ยวข้องกับสโมสร ลีก หรือบุคคลจริง", 74, 530, 11, "#a9bdb3", "left", 500)
	elif mode == "loss":
		drawLoss()
	elif mode == "cust":
		stext("เริ่มเรื่องใหม่" if custNew else "แต่งตัวเอก", 70, 74, 46, "#ffd23f", "left")
		var K: Dictionary = KITS[int(SAVE.kit)]
		stext(SAVE.name if SAVE.name != "" else "ออยนิว", 70, 150, 40, "#ffffff", "left")
		text("เสื้อ: " + K.n, 72, 190, 22, "#e7f1ea", "left", 600)
		var foe: Array = Story.RIVALS.get(int(SAVE.kit), []).map(func(i): return TEAMS[i].t)
		if not foe.is_empty(): text("บ้านเรา %s · คู่ปรับ %s" % [TEAMS[Story.HOME_OF[int(SAVE.kit)]].t, " กับ ".join(foe)], 72, 218, 16, "#ffd23f", "left", 600)
		text(("แตะช่องด้านล่างเพื่อพิมพ์ชื่อ (ไม่เกิน 12 ตัว)" if touch else "คลิกช่องด้านล่างเพื่อพิมพ์ชื่อ (ไม่เกิน 12 ตัว)"), 72, 250, 16, "#bcd6c8", "left", 500)
		text(("แตะสีเสื้อเพื่อเปลี่ยน" if touch else "← → เปลี่ยนเสื้อ · คลิกสีเสื้อ · %s %s" % [okN(), "ออกเดินทาง" if custNew else "เสร็จแล้ว"]), 72, 280, 16, "#bcd6c8", "left", 500)
		for j in KIT_ON.size():
			var i: int = KIT_ON[j]
			var r := _swatch_rect(j)
			var kk: Dictionary = KITS[i]
			var c1: String = kk.sh if kk.sh != "" else "#ffd23f"
			rr(r.position.x, r.position.y, r.size.x, r.size.y, 6, c1)
			if kk.get("st", "") != "":
				for q in 3:
					rect(r.position.x + 5 + q * 9, r.position.y + 2, 4, r.size.y - 12, kk.st)
			if kk.has("sl"):
				for q in [0, 1]: rr(r.position.x + q * (r.size.x - 8), r.position.y, 8, r.size.y - 11, 4, kk.sl)
			rect(r.position.x + 4, r.position.y + r.size.y - 9, r.size.x - 8, 6, kk.get("so", "#12305e"))
			rrs(r.position.x, r.position.y, r.size.x, r.size.y, 6, Color(1, 1, 1, .6), 1.5)
			if i == int(SAVE.kit):
				rrs(r.position.x - 3, r.position.y - 3, r.size.x + 6, r.size.y + 6, 8, "#ffd23f", 3)
		rr(70, 462, 180, 46, 12, Color(1, 210 / 255.0, 63 / 255.0, .95))
		text(("ออกเดินทาง!" if touch else "ออกเดินทาง! (%s)" % okN()) if custNew else "เสร็จแล้ว", 160, 486, 22 if touch or not custNew else 17, "#1b1b1b")
		if custNew:
			drawBtn(Rect2(264, 462, 110, 46), "กลับ" if touch else "กลับ (%s)" % backN())
			if int(SAVE.story) > 0: text("เรื่องที่เล่นไว้ถึงด่าน %d จะเริ่มใหม่ (ด่านที่ผ่านแล้วยังอยู่)" % mini(int(SAVE.story) + 1, run_order().size()), 72, 440, 15, "#ff9a8a", "left", 600)
		var fr := ["c_guard", "c_cross", "win"]
		for i in 3:
			drawSprite(fr[i], [575, 705, 885][i], 470, 1, 1.5 if i == 1 else 1.35)
		text("◀", 500, 250, 40, "#ffd23f")
		text("▶", W - 40, 250, 40, "#ffd23f")
	else:
		drawHelp()

# stage select: a map of England with a pin on each ground, and a card about the one picked
func drawMap() -> void:
	mapZ = 1.0
	mapC = Vector2.ZERO
	for i in 5:  # clouds drifting east, well clear of the pins' names
		var ct: Texture2D = mapClouds[i % 2]
		var cw := 60.0 + 12 * (i % 3)
		var cx := fmod(G * (.10 + .03 * (i % 3)) + i * 217.0, W + 200) - 100
		draw_texture_rect(ct, Rect2(cx, [22, 318, 440, 372, 500][i], cw, cw * ct.get_height() / ct.get_width()), false, cc(Color(1, 1, 1, .55)))
	hgrad(560, W, 0, H, Color(.02, .05, .08, 0), Color(.02, .05, .08, .75))
	stext("เลือกด่าน", 24, 40, 38, "#ffd23f", "left")
	var ch: Array = CHAPTERS[chapter_of(ss)]
	text("บทที่ %d %s" % [chapter_of(ss) + 1, Story.CH[chapter_of(ss)]] + (" · %d ทีม" % ch.size() if ch.size() > 1 else ""), 26, 72, 16, "#e7f1ea", "left", 600)
	stext("ลอนดอน", 526, 284, 16, "#ffd23f")
	# this chapter's tour, dotted from ground to ground in playing order
	for i in ch.size() - 1:
		var a: Vector2 = TEAMS[ch[i]].at
		var b: Vector2 = TEAMS[ch[i + 1]].at
		var n := maxi(2, int(a.distance_to(b) / 13.0))
		for j in range(1, n):
			var q := a.lerp(b, (j + fmod(G * .02, 1.0)) / n) + Vector2(0, -sin(PI * j / n) * minf(26, a.distance_to(b) * .12))
			ell(q.x, q.y, 2.4, 2.4, Color(1, .95, .7, .9 if ready_at(ch[i]) and SAVE.cleared[ch[i]] == 1 else .4))
	for pass_i in 2:  # the other chapters' pins underneath
		for i in TEAMS.size():
			if i != ss and ch.has(i) == (pass_i == 1): drawPin(i, pass_i == 1)
	drawPin(ss, true)  # the picked one on top
	if not ready_at(ss):
		drawSoon()
		return
	drawMapCard()
	drawMapFoot()

# the card of the picked ground: its street, its boss and the way in
func drawMapCard() -> void:
	var S: Dictionary = STAGES[ss]
	var c := MAP_CARD
	var x := c.position.x
	var y := c.position.y
	var mx := c.get_center().x
	rr(x, y, c.size.x, c.size.y, 16, Color(.03, .05, .07, .94))
	# the ground itself, with its boss in front
	var room: Texture2D = ZT[ss][0]
	draw_texture_rect_region(room, Rect2(x + 10, y + 10, c.size.x - 20, 164), Rect2(300, 130, 540, 540.0 * 164 / (c.size.x - 20)))
	rect(x + 10, y + 10, c.size.x - 20, 164, Color(0, 0, 0, .28))
	var pose := "taunt" if mapT < 40 else "stance"
	var key := "b%d" % (ss + 1)
	var tex: Texture2D = B1[pose] if ss == 0 else FS[key][pose]
	var M: Dictionary = META.boss1 if ss == 0 else META.foes[key]
	ell(mx, y + 168, 34, 6, Color(0, 0, 0, .5))
	draw_texture(tex, Vector2(roundf(mx - M.anchor[pose]), roundf(y + 169 - M.base[pose])))
	rrs(x, y, c.size.x, c.size.y, 16, Color(TEAMS[ss].col).lightened(.15), 3)
	text("ด่าน %d · %s" % [stage_no(ss), S.hint], mx, y + 198, 15, "#bcd6c8", "center", 600)
	text(S.name, mx, y + 226, 23, "#ffffff")
	text("บอส " + S.boss.trim_prefix("บอส"), mx, y + 258, 17, "#ffd23f")
	text(("มินิบอส " + S.mini) if S.has("mini") else "เมือง" + S.city if ss == 0 else S.city, mx, y + 284, 14, "#bcd6c8", "center", 500)
	if SAVE.cleared[ss] == 1: text("✓ ผ่านแล้ว", mx, y + 311, 16, "#7fffa0")
	var g := _go_rect_map()
	rr(g.position.x, g.position.y, g.size.x, g.size.y, 12, Color(1, 210 / 255.0, 63 / 255.0, .92 + .08 * sin(G * .1)))
	text(("บุกเลย!" if touch else "บุกเลย! (%s)" % okN()), g.get_center().x, g.get_center().y, 20, "#1b1b1b")

func drawMapFoot() -> void:
	drawBtn(_back_rect_map(), "กลับ")
	text(("แตะหมุดเพื่อเลือกทีม" if touch else "ลูกศรเลือก · %s เริ่ม · %s กลับ · คลิกหมุดก็ได้" % [okN(), backN()]), MAP_CARD.get_center().x, 524, 13, "#e7f1ea", "center", 500)

# the card of a ground that is not in the game yet
func drawSoon() -> void:
	var c := MAP_CARD
	var x := c.position.x
	var y := c.position.y
	var mx := c.get_center().x
	var tm: Dictionary = TEAMS[ss]
	rr(x, y, c.size.x, c.size.y, 16, Color(.03, .05, .07, .94))
	# its three rooms in turn: the place is painted, the people are not here yet
	var room: Texture2D = ZT[ss][int(mapT / 150) % 3]
	draw_texture_rect_region(room, Rect2(x + 10, y + 10, c.size.x - 20, 164), Rect2(566, 0, 540, 540.0 * 164 / (c.size.x - 20)))
	rect(x + 10, y + 10, c.size.x - 20, 164, Color(0, 0, 0, .3))
	stext("?", mx, y + 100, 84, Color(1, 1, 1, .85))
	rrs(x, y, c.size.x, c.size.y, 16, Color(tm.col).lightened(.25), 3)
	text("ด่าน %d · สนาม%s" % [stage_no(ss), tm.t], mx, y + 198, 15, "#bcd6c8", "center", 600)
	text(tm.name, mx, y + 226, 23, "#ffffff")
	text("บอส ???", mx, y + 258, 17, "#ffd23f")
	var g := _go_rect_map()
	rr(g.position.x, g.position.y, g.size.x, g.size.y, 12, Color(.2, .24, .27, .95))
	text("เร็วๆ นี้", g.get_center().x, g.get_center().y, 20, "#9fb0aa")
	drawMapFoot()

func mapXY(p: Vector2) -> Vector2:
	return p * mapZ + mapC

func drawPin(i: int, near := true) -> void:
	var on := i == ss
	var tm: Dictionary = TEAMS[i]
	var ready := ready_at(i)
	var p := mapXY(tm.at)
	var col := Color(tm.col) if ready or on else Color(tm.col).lerp(Color("#59636a"), .55)
	var z := 1.25 if on else (1.0 if near else .82)
	var up := (absf(sin(mapT * .09)) * 6.0 if on else 0.0)
	if on:
		var q := fmod(mapT * .02, 1.0)
		draw_arc(p, 6 + 20 * q, 0, TAU, 32, cc(Color(1, .82, .25, 1 - q)), 2.5)
	ell(p.x, p.y, 6 * z, 2.6 * z, Color(0, 0, 0, .5))
	var h: Vector2 = p + tm.head * maxf(mapZ, 1.15 if on else 1.0) + Vector2(0, -up)
	var tip := p + Vector2(0, -up)
	var sd := (tip - h).normalized().orthogonal()
	for e in [[2.5, Color("#ffd23f") if on else Color("#101418")], [0.0, col]]:
		var o: float = e[0]
		draw_colored_polygon(PackedVector2Array([h - sd * (9 * z + o), h + sd * (9 * z + o), tip]), cc(e[1]))
		draw_circle(h, 13 * z + o, cc(e[1]))
	draw_circle(h, 9.5 * z, cc(Color(1, 1, 1, .95) if ready else Color(.78, .81, .83, .95)))
	text(str(stage_no(i)), h.x, h.y, roundf(14 * z), "#1b1b1b" if ready else "#4a5358")
	if ready and SAVE.cleared[i] == 1:
		draw_circle(h + Vector2(11, -10) * z, 7, cc(Color("#1f9a4a")))
		text("✓", h.x + 11 * z, h.y - 10 * z, 11, "#ffffff")
	var o := 18.0 * z
	var at: Vector2 = h + {left = Vector2(-o, 0), right = Vector2(o, 0), top = Vector2(0, -o - 5)}[tm.nm]
	stext(tm.t, at.x, at.y, 17 if on else 14, "#ffd23f" if on else ("#ffffff" if ready else "#c3ccd0"), {left = "right", right = "left", top = "center"}[tm.nm])

# the controls, named after whatever is being played with
func helpRows() -> Array:
	var pad := padDev >= 0
	var n := func(k: String) -> String:
		if touch: return "ปุ่ม" + kb_name(k)
		if pad: return kb_name(k) + (" หรือ L1" if k == "g" and SAVE.jm.is_empty() else "")
		if SAVE.km.has(k): return kb_name(k)
		return {a = "J หรือ Z", k = "K หรือ X", j = "Space หรือ C", g = "I หรือ V", s = "L หรือ B", f = "O หรือ N"}[k]
	var a := kb_name("a")
	var k := kb_name("k")
	var j := kb_name("j")
	return [["ลากนิ้วฝั่งซ้าย" if touch else "ก้านซ้ายหรือปุ่มทิศ" if pad else "ลูกศร หรือ WASD", "เดิน (เดินเฉียงได้)"],
		[n.call("a"), "คอมโบ (กดตรงจังหวะโดน = แรงขึ้น) · กดค้าง = หมัดล้างแค้น / หยิบและขว้างของ"],
		["คอมโบเตะ", "%s %s เข่าจุก · %s %s %s เตะส่งใส่พวกมัน · %s %s %s แล้ว %s วอลเลย์กลางอากาศ!" % [a, k, a, a, k, a, a, a, k]],
		[n.call("k"), "เตะแรงล้มศัตรู เตะโล่และกระดานให้แตก / ขว้างของ"],
		[n.call("j"), "กระโดด (กด %s หรือ %s กลางอากาศ = เตะ · วิ่งก่อนกระโดด = เตะล้ม)" % [a, k]],
		[n.call("g"), "ปัด กดตอนศัตรูจะโดนพอดี = ไม่เจ็บ ศัตรูเสียหลัก"],
		[n.call("s"), "ไม้ตาย เมื่อเกจเชียร์เต็ม"],
		[n.call("f"), "แปลงร่างตามชุดที่ใส่ เมื่อมี SP · กดอีกครั้งคืนร่าง เก็บ SP ที่เหลือไว้ใช้ต่อ"],
		["ดันก้าน 2 ครั้งเร็วๆ" if touch else "แตะ ← ← หรือ → →", "วิ่งพุ่ง (กด %s ระหว่างวิ่ง = พุ่งตี)" % a],
		["เดินดันศัตรู", "จับตัว: %s ตีเข่า 3 ที แล้วทุ่ม · %s หรือ %s ทุ่มเลย" % [a, k, j]],
		["%s หรือ %s ใส่คนล้ม" % [a, k], "กระทืบซ้ำ! ได้ 3 ทีต่อการล้มหนึ่งครั้ง (บอสได้ทีเดียว)"],
		["ของในฉาก", "ถังขยะ กรวย เก้าอี้ หยิบขว้างได้ ตู้น้ำ ลัง ป้าย ตีพังได้ มีของกินเพิ่มพลัง"],
		["บอสโวยวาย", "ตอนบอสกางแขนบ่น เข้าไปซัดได้เต็มๆ"],
		["ปุ่ม II ด้านบน" if touch else "Start" if pad else "P หรือ Esc", "หยุดเกม" + ("" if pad or touch else " · F11 เต็มจอ")]] + ([] if touch else [["คีย์บอร์ด" if pad else "จอยเกม", " · ".join(ACTS.map(func(q): return "%s %s" % [OS.get_keycode_string(key_code(q)) if pad else PAD_N[pad_code(q)], ACT_N[q]]))]])

func drawHelp() -> void:
	stext("วิธีเล่น", 70, 54, 44, "#ffd23f", "left")
	var L := helpRows()
	for i in L.size():
		rr(70, 80 + i * 28, 820, 26, 10, Color(0, 0, 0, .55))
		text(L[i][0], 90, 93 + i * 28, 16, "#ffd23f", "left")
		var fs := 18
		while fs > 14 and FB.get_string_size(L[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 596: fs -= 1  # as big as the row holds
		text(L[i][1], 280, 93 + i * 28, fs, "#ffffff", "left", 500)
	text(tapTo("กลับ", backN()), W / 2.0, 522, 15, "#bcd6c8", "center", 500)

func _vent_btn(i: int) -> Rect2:
	return Rect2(W / 2.0 - 290 + i * 300, 456, 280, 48)

func saveReceipt() -> void:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "" or autotest: return
	var img := get_viewport().get_texture().get_image()
	if img.save_png("%s/DerbyBrawl-%d.png" % [dir, int(Time.get_unix_time_from_system())]) == OK:
		savedT = 120
		snd(990, .1, "triangle", .05)

# what you let out this stage; the anger bar drains while you read
func drawReceipt(px: float, py: float) -> void:
	rr(px - 150, py, 300, 236, 14, Color(1, .98, .92, .96))
	text("ใบระบายอารมณ์", px, py + 26, 21, "#1b1b1b", "center", 800)
	line(px - 130, py + 44, px + 130, py + 44, 2, "#b8ad98")
	var rows := [["ต่อย เตะ ฟาด", "%d ที" % nHit], ["กระทืบ", "%d ที" % nStomp], ["จับทุ่ม", "%d คน" % nThrow], ["พังของ", "%d ชิ้น" % nBroke], ["รัวบอสทดเวลา", "%d หมัด" % injN]]
	for i in rows.size():
		text(rows[i][0], px - 128, py + 62 + i * 23, 15, "#4a4438", "left", 500)
		text(rows[i][1], px + 128, py + 62 + i * 23, 15, "#1b1b1b", "right")
	var k := clampf((mt - 20) / 90.0, 0, 1)
	var v := lerpf(100, heatLeft(), k * k * (3 - 2 * k))
	text("ความหัวร้อน", px - 128, py + 186, 15, "#1b1b1b", "left")
	text("%d%%" % int(v), px + 128, py + 186, 17, "#d0202a" if v > 40 else "#1f8a4c", "right")
	bar(px - 128, py + 200, 256, 14, v / 100.0, "#ff4a2a" if v > 40 else "#3fbf74", Color(0, 0, 0, .18))

func drawVentClear() -> void:
	rect(0, 0, W, H, Color(0, 0, 0, .66))
	stext("จบเกม! พลิกชนะ %d-%d" % [lossN + 1, lossN], W / 2.0, 62, 50, "#ffd23f")
	text(ventFoe() + " หน้าจ๋อยคาบ้าน", W / 2.0, 108, 20, "#ffffff")
	drawSprite(gfr("win_%d" % P.wv), W / 2.0 - 190, 392, 1, 1.55)
	drawReceipt(W / 2.0 + 130, 142)
	text("แพ้แค่นัดเดียว นัดหน้าเอาใหม่ พรุ่งนี้ก็ยังเชียร์อยู่ดี", W / 2.0, 426, 19, "#e7f1ea", "center", 600)
	for i in 2:
		var q := _vent_btn(i)
		var on := i == ventI
		rr(q.position.x, q.position.y, q.size.x, q.size.y, 12, Color(1, 210 / 255.0, 63 / 255.0, .95) if on else Color(0, 0, 0, .7))
		text(["พอแล้ว สบายใจ", "ยังไม่หาย! ขออีกด่าน"][i], q.get_center().x, q.get_center().y, 21, "#1b1b1b" if on else "#ffffff")
	text("บันทึกรูปไว้ในโฟลเดอร์รูปภาพแล้ว" if savedT > 0 else ("แตะตรงนี้เพื่อบันทึกเป็นรูปส่งเพื่อน" if touch else "← → เลือก · %s ตกลง · %s บันทึกเป็นรูปส่งเพื่อน" % [okN(), "Y" if padDev >= 0 else kb_name("k")]), W / 2.0, 522, 14, "#7fffa0" if savedT > 0 else "#bcd6c8", "center", 500)

func ventFoe() -> String:
	return TEAMS[si].t

var bubbles: Array = []  # this frame's speech bubbles: middle x, y, width

const TALK_MAX := 2  # speech bubbles at once: the boss, then the voice that is heard, then the latest
func talkRank(e: Ent) -> int:
	return (1000 if is_boss(e) else 0) + (500 if voE == e else 0) + e.sayT

func drawBubble(e: Ent) -> void:
	if e.say == "" or e.sayT <= 0: return
	var w := FB.get_string_size(e.say, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24
	var bx := e.x + e.uy if stand_on(e) else e.x  # the spirit does the talking
	var x := clampf(bx, cam + w / 2 + 8, cam + W - w / 2 - 8)
	var y := e.y - e.z - (222.0 if is_boss(e) else (100.0 if e.state in ["down", "dead"] and not stand_on(e) else (204.0 if e.k == "h" else ((maxf(e.tvh, TV_UP) + 122.0 if e.look == "gtv" else 198.0) if stand_on(e) else 172.0))))
	if e.look == "gtv": y = maxf(y, 128)
	for q in bubbles:  # two talking at once: the later one goes above
		if absf(q.x - x) < (q.z + w) / 2 + 4 and absf(q.y - y) < 37 and q.y - 38 > 100: y = q.y - 38
	bubbles.append(Vector3(x, y, w))
	var bg := Color(1, 1, 1, .95)
	rr(x - w / 2, y - 17, w, 34, 12, bg)
	draw_colored_polygon(PackedVector2Array([Vector2(bx - 7, y + 16), Vector2(bx + 7, y + 16), Vector2(bx, y + 28)]), cc(bg))
	text(e.say, x, y, 17, "#1b1b1b")

# the biggest size up to z at which a line in bold stays within w
func fit_size(t: String, z: int, w: float) -> int:
	while z > 9 and FB.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	return z

func drawScoreboard() -> void:
	var cx := W / 2.0 + (30 if touch else 48)  # clear of the pause button too; between the player panel and the score
	var a := String(SAVE.name)
	var b: String = TEAMS[si].t
	rr(cx - 164, 42, 328, 38, 10, Color(.04, .07, .12, .88))
	var pop := 1.0 + maxf(0, goalT - 112) * .03
	text(a, cx - 48, 59, fit_size(a, 16, 108), "#ffffff", "right")
	text(b, cx + 48, 59, fit_size(b, 16, 92), "#ffffff", "left")  # the minute stands after it
	rr(cx - 38, 44, 76, 30, 6, "#ffd23f")
	text("%d - %d" % [goalF, lossN], cx, 59, roundf(22 * pop), "#1b1b1b", "center", 800)
	text("%d'" % (90 if wi >= waves.size() - 1 else int(wi * 90.0 / (waves.size() - 1))), cx + 160, 59, 13, "#7fffa0", "right", 500)

func drawInjury() -> void:
	var on := false
	for e in foes:
		if e.state == "groggy": on = true
	if not on: return
	rect(0, 92, W, 96, Color(0, 0, 0, .55))
	if injT > 0:
		stext("ทดเวลาบาดเจ็บ! กดรัวๆ!!", W / 2.0 - 60, 122, 34, "#ffd23f")
		stext("%.1f" % (injT / 60.0), W / 2.0 + 250, 122, 40, "#ffffff" if injT > 90 else "#ff5468")
		bar(W / 2.0 - 230, 164, 460, 10, injT / float(INJ_T), "#ffd23f")
	else:
		stext("หมัดสุดท้าย!! กด " + kb_name("a"), W / 2.0, 136, roundf(44 + 5 * sin(G * .4)), "#ff5468")
	stext("%d หมัด!" % injN, W - 120, 232, roundf(38 + maxf(0, 6 - (G - comboG)) * 2), "#ffd23f")

func drawGrade() -> void:
	if grade == "":
		return
	var gc: String = {"S": "#ffd23f", "A": "#7dff9a", "B": "#bfe9ff", "C": "#cccccc"}[grade]
	var pop := 1.0 + maxf(0, 1 - mt / 12.0) * .3
	var px := W - 120.0
	var py := 300.0
	rr(px - 100, py, 200, 214, 14, Color(0, 0, 0, .6))
	text("เกรดด่าน", px, py + 26, 16, "#bcd6c8")
	stext(grade, px, py + 80, roundf(72 * pop), gc)
	var secs := int(stage_frames / 60.0)
	text("เวลา %d:%02d · โดนตี %d" % [secs / 60, secs % 60, int(st_taken)], px, py + 140, 14, "#ffffff")
	text("คอมโบสูงสุด %d" % st_combo, px, py + 162, 14, "#ffffff")
	if grade_bonus > 0:
		text("โบนัส +%s" % fmt(grade_bonus), px, py + 190, 16, gc)

# Super move cut-in: a dark band slides over the screen with the hero's art and the move name.
func drawCutin() -> void:
	if cutForm and hasScene():
		({1: oni, 2: biom, 3: goldm, 6: catm, 7: birdm, 8: ironm}.get(int(SAVE.kit), morph)).show_at(morphT, clampf(minf(morphT / 6.0, cutin / 10.0), 0, 1), formOf())
		return
	var t := CUTIN_T - cutin
	var a := clampf(minf(t / 5.0, cutin / 8.0), 0, 1)
	var slide := maxf(0, 1 - t / 9.0)
	var SP := formOf() if cutForm else superOf()
	var y0 := 150.0
	var bh := 240.0
	var oga := ga
	ga = a
	rect(0, 0, W, H, Color(0, 0, 0, .35))
	rect(0, y0, W, bh, Color(.06, .05, .1, .92))
	for i in 14:
		var lx := fmod(i * 90.0 - t * 22.0, W + 200) - 100
		line(lx, y0 + bh, lx + 120, y0, 3, SP.c1 if i % 3 == 0 else SP.c2)
	rect(0, y0, W, 6, SP.c1)
	rect(0, y0 + bh - 6, W, 6, SP.c1)
	stext(SP.nm, 70 - slide * 400 + 150, y0 + 90, 60, SP.c1, "left")
	stext(("แปลงร่าง! " if cutForm else "") + String(SAVE.name), 70 - slide * 400 + 150, y0 + 160, 34, "#ffffff", "left")
	if cutForm: text(SP.pt, 70 - slide * 400 + 150, y0 + 204, 20, SP.c2, "left")
	ga = oga
	var ki: int = maxi(0, int(SAVE.kit))
	if not cutForm and superOf().has("face"):
		var crop: Rect2 = superOf().crop
		cut_spr.texture = kit_tex(superOf().face)
		cut_spr.region_rect = crop
		cut_spr.scale = Vector2.ONE * 228 / crop.size.y
	elif CUTIN_ART.has(ki):
		cut_spr.texture = CUTIN_ART[ki]
		cut_spr.region_rect = Rect2(0, 0, 600, 493)
		cut_spr.scale = Vector2(228 / 493.0, 228 / 493.0)
	else:
		# the kit's own key art from the title screen, cropped to the upper body
		cut_spr.texture = titleTex(ki)[0]
		cut_spr.region_rect = Rect2(30, 40, 480, 360)
		cut_spr.scale = Vector2(.64, .64)
	cut_spr.position = Vector2(W - 400 + slide * 500, y0 + 6)
	cut_spr.modulate = Color(1, 1, 1, a)
	cut_spr.visible = true

func ov(t1: String, t2: String, t3: String, col: String) -> void:
	rect(0, 0, W, H, Color(0, 0, 0, .6))
	stext(t1, W / 2.0, H / 2.0 - 50, 60, col)
	text(t2, W / 2.0, H / 2.0 + 14, 22, "#ffffff")
	if t3 != "" and mt > resGate() and blink(30):
		text(t3, W / 2.0, H / 2.0 + 60, 18, "#ffd23f")

# a prop standing in front of the hero or a boss is drawn see-through
func hidesFighter(o: Ent) -> bool:
	if o.y > P.y and absf(o.x - P.x) < 50: return true
	for e in foes:
		if is_boss(e) and o.y > e.y and absf(o.x - e.x) < 50: return true
	return false

func _draw() -> void:
	map_spr.visible = mode in ["stages", "trip"] and not tale.on()
	if mode == "trip": trip.look()
	else:
		mapZ = 1.0
		mapC = Vector2.ZERO
	map_spr.scale = Vector2(.5, .5) * mapZ
	map_spr.position = mapC
	var tt: Array = titleTex(int(SAVE.kit)) if title_spr else []
	if title_spr:
		title_spr.visible = mode == "title" and not setOpen and not tt.is_empty()
	if cut_spr:
		cut_spr.visible = false
		boss_spr.visible = false
		morph.visible = false
		oni.visible = false
		goldm.visible = false
		biom.visible = false
		catm.visible = false
		birdm.visible = false
		ironm.visible = false
	if title_fx:
		var on := mode == "title" and not setOpen
		title_fx.visible = on
		if on:
			title_fx.queue_redraw()
		title_glow.visible = title_spr.visible
		if title_glow.visible:
			title_spr.texture = tt[0]
			title_glow.texture = tt[1]
			# breathe, tremble when lightning hits, and let the effect parts glow softly
			var s := .75 + .005 * sin(G * .06)
			var sh := tflash * 2.0
			var pos := Vector2(W - 432 + rnd(-sh, sh), rnd(-sh, sh) + (1 - s / .75) * 540)
			title_spr.scale = Vector2(s, s)
			title_spr.position = pos
			title_glow.scale = title_spr.scale
			title_glow.position = pos
			var gl: Array = titleCfg().get("glow", [.16, .1, .1, 1.6])
			var fl: float = gl[0] + gl[1] * sin(G * gl[2]) * (sin(G * .071) if int(SAVE.kit) == TITLE_ART_KIT else 1.0) + .08 * tflash
			title_glow.modulate = Color(1, 1, 1, clampf(fl * gl[3], 0, 1))
	T = Transform2D.IDENTITY
	ga = 1.0
	xr()
	if mode in ["title", "stages", "help", "cust", "loss"]:
		drawMenu()
		if setOpen: drawSettings()
		return
	if mode == "trip":
		if tale.on(): tale.draw()
		else: trip.draw()
		return
	if P == null:
		return
	var S: Dictionary = STAGES[si]
	var shk := 0 if SAVE.calm else int(shake)
	var sx := float(randi_range(-shk, shk))
	var sy := float(randi_range(-shk, shk))
	var base := Transform2D(0, Vector2(sx, sy))
	T = base
	xr()
	drawStageBG(si, cam, rm)
	if calmBG > 0: rect(-30, -30, W + 60, H + 60, Color(.02, .025, .05, .22 * calmBG))  # the street steps back while they fight
	if dimT > 0 and mode == "play": rect(-30, -30, W + 60, H + 60, Color(.02, .01, .06, .5 * minf(1, dimT / 14.0)))
	T = base * Transform2D(0, Vector2(-roundf(cam), 0))
	xr()
	for f in fx:
		if f.k == "mark": drawMark(f)
	for it in items:
		drawItem(it)
	for h in haz:
		drawHaz(h)
	for z in odd.zones:
		odd.drawZone(z)
	var dl: Array = foes.duplicate()
	if mode != "chapter" and (mode != "clear" or vent):  # the result screens draw him in front instead
		dl.append(P)
	for o in props:
		if not o.held:
			dl.append(o)
	dl.sort_custom(func(a, b): return a.y < b.y)
	for e in dl:
		if e.obj:
			var oga := ga
			if hidesFighter(e): ga *= .45
			drawObj(e, e.x, e.y - e.z, false)
			ga = oga
		else:
			drawEnt(e)
			if e != P: drawStatus(e)
	for b in balls:
		drawBall(b)
	for f in fx:
		drawFx(f)
	ev.draw_world()
	if ev.dk > 0:
		draw_set_transform_matrix(base)
		ev.draw_dark()
		xr()
	bubbles.clear()
	if P.state != "sp":  # his moment
		var talks := foes.filter(func(o): return o.say != "" and o.sayT > 0)
		talks.sort_custom(func(a, b): return talkRank(a) > talkRank(b))
		for e in talks.slice(0, 1 if P.say != "" and P.sayT > 0 else TALK_MAX): drawBubble(e)
	drawBubble(P)
	for e in foes:
		if e.state == "enrage" and PH2.size() > si:  # over every head and bubble
			stext(PH2[si].s, clampf(e.x, cam + 190, cam + W - 190), maxf(206, e.y - (290 if si == 4 else 254)), 28, "#ffffff")
	for e in foes:
		if dazed(e): drawStars(e)
	if P.stun > 0: drawStars(P)
	reds.draw_player()
	if P.combo == 2 and P.la < CHAIN_T and chainHit and P.state in ["atk", "idle", "walk"]:
		var up = airTgt(P)
		if up != null: stext(kb_name("k") + " วอลเลย์!", up.x, up.y - up.z - 118, 22, "#ffd23f")
	if P.carry == null and P.hp > 0 and (P.state == "idle" or P.state == "walk"):
		var dn = stompTgt(P)
		var o = pickTgt(P) if dn == null else null
		if dn != null:
			stext(kb_name("a") + " กระทืบ!", dn.x, dn.y - 62, 18, "#ffd23f")
		elif o != null:
			stext(kb_name("a") + " หยิบ" + (o.o.name if o.o.has("odd") else ""), o.x, o.y - (75 if o.o.has("odd") else o.o.w * 2 + 30), 18, "#ffd23f")
	if P.carry != null and P.carry.o.has("odd") and P.state in ["idle", "walk"]:
		stext(kb_name("a") + " " + P.carry.o.get("verb", "ขว้าง"), P.x, P.y - P.z - 196, 18, "#ffd23f")
	# lost behind someone: an arrow over his head
	if mode == "play" and P.hp > 0 and foes.any(func(e): return e.y > P.y and e.y - P.y < 50 and absf(e.x - P.x) < 28 and not e.state in ["down", "dead"]):
		var top := Vector2(P.x, P.y - P.z - 142 + 3 * sin(G * .15))
		for q in [[3.0, "#15110e"], [0.0, "#ffd23f"]]:
			var w: float = q[0]
			draw_colored_polygon(PackedVector2Array([top + Vector2(-11 - w * 1.6, -w), top + Vector2(11 + w * 1.6, -w), top + Vector2(0, 14 + w * 1.6)]), cc(q[1]))
	T = base
	xr()
	if S.get("ember", 0) and calmBG < .5:
		drawEmber()
	T = Transform2D.IDENTITY
	xr()
	if flashT > 0: rect(0, 0, W, H, Color(flashC.r, flashC.g, flashC.b, minf(.45, flashT * .055) * (.25 if SAVE.calm else 1.0)))
	if tale.on():
		tale.draw()
		return
	drawHUD()
	if banner > 0:
		ga = minf(1, minf(banner / 20.0, (170 - banner) / 12.0))
		rect(0, H / 2.0 - 78, W, 150, Color(0, 0, 0, .55))
		stext(("บทที่ %d %s · " % [chapter_of(si) + 1, Story.CH[chapter_of(si)]] if story else "") + "ด่าน %d" % stage_no(si), W / 2.0, H / 2.0 - 40, 26 if story else 34, "#ffd23f")
		stext(S.name, W / 2.0, H / 2.0 + 6, 46, "#ffffff")
		text("อัดอั้นมา 90 นาที กด %s ระเบิดเลย!!" % kb_name("s") if vent else S.hint + " · บอส " + S.boss.trim_prefix("บอส"), W / 2.0, H / 2.0 + 50, 18, "#e7f1ea", "center", 500)
		ga = 1
	if vent and mode == "play": drawScoreboard()
	if mode == "play": drawInjury()
	if mode == "play" and not paused: ev.draw_hud()
	if mode == "play" and cut <= 0 and not paused: drawTip()
	if hotT > 0 and mode == "play":
		var hg: float = minf(1, hotT / 40.0)
		var F := formOf()
		for i in 4:  # the edges glow in the colour of the form
			ga = .16 * hg * (1 - i / 4.0)
			rect(0, 0, 16 * (i + 1), H, F.c1)
			rect(W - 16 * (i + 1), 0, 16 * (i + 1), H, F.c1)
		ga = 1
	if goalT > 0 and mode == "play":
		ga = clampf(minf((130 - goalT) / 8.0, goalT / 25.0), 0, 1)
		stext("โกลลลลล! %d-%d" % [goalF, lossN], W / 2.0, 150, roundf(58 + maxf(0, goalT - 116) * 3), "#ffd23f")
		stext(goalMsg, W / 2.0, 204, 24, "#ffffff")
		ga = 1
	if mode == "play" and comboN >= 2 and G - comboG < 75 and injT <= 0:
		ga = minf(1, (75 - (G - comboG)) / 15.0)
		var zz := 1 + maxf(0, 6 - (G - comboG)) * .05
		stext("%d HIT!" % comboN, W - 130, 128, roundf((36 if comboN >= 10 else 30) * zz), "#ff5468" if comboN >= 10 else "#ffd23f")
		if comboN >= 5:
			text("ตำนานข้างสนาม!!!" if comboN >= 30 else ("คลั่งไปแล้ว!!" if comboN >= 20 else ("ระเบิดอารมณ์!!" if comboN >= 10 else "สะใจ!")), W - 130, 158, 16 + mini(6, comboN / 5), "#ffffff", "center", 600)
		ga = 1
	if chant > 0 and mode == "play" and (SAVE.calm or fl(chant / 10.0) % 2):
		stext("♪ เพลงเชียร์ดังกระหึ่ม! ศัตรูฮึด! ♪", W / 2.0, 150, 26, "#ff5468")
	if intro != null and mode == "play":
		var t: int = intro.t
		ga = clampf(minf(t / 10.0, (110 - t) / 20.0), 0, 1)
		var slide := maxf(0, 1 - t / 14.0) * W
		rect(0, H / 2.0 - 70, W, 118, Color(0, 0, 0, .6))
		var bc := "#ff3048" if intro.boss else "#ffb020"
		rect(0, H / 2.0 - 70, W, 5, bc)
		rect(0, H / 2.0 + 43, W, 5, bc)
		stext("บอสมาแล้ว!!" if intro.boss else "มินิบอส!", W / 2.0 + slide, H / 2.0 - 34, 26, "#ff5468" if intro.boss else "#ffd23f")
		stext(intro.e.nm, W / 2.0 + slide, H / 2.0 + 10, 44, "#ffffff")
		ga = 1
	if phase_t > 0 and mode == "play":
		ga = clampf(minf((110 - phase_t) / 8.0, phase_t / 20.0), 0, 1)
		var pc: String = PH2[si].c
		rect(0, 96, W, 92, Color(0, 0, 0, .62))
		rect(0, 96, W, 4, pc)
		rect(0, 184, W, 4, pc)
		stext("เฟส 2!!", W / 2.0, 126, roundf(40 + maxf(0, phase_t - 98) * 3), pc)
		stext(phase_nm + " เอาจริงแล้ว", W / 2.0, 164, 22, "#ffffff")
		ga = 1
	if mode == "play": drawCutScreen()
	if cutin > 0 and mode == "play" and not paused:  # its portrait would sit on top of the menu
		drawCutin()
	if bcut > 0 and mode == "play": drawBossCut()
	if cut > 0:
		rect(0, 0, W, H, Color(0, 0, 0, clampf(1 - absf(cut - CUT_T / 2.0) / (CUT_T / 2.0 - 6), 0, 1)))
	if go > 0 and mode == "play" and (SAVE.calm or fl(go / 12.0) % 2):
		stext("ไปต่อ ▶", W - 110, H / 2.0, 40, "#ffd23f")
	if mode == "clear" and vent:
		drawVentClear()
	elif mode == "clear":
		ov("ชนะที่" + S.city + "!", "แต้ม " + fmt(score) + " · ฟื้นพลัง +40", tapTo("ไปด่านต่อไป", okN()), "#ffd23f")
		drawSprite(gfr("win_%d" % P.wv), W / 2.0, 524, 1, 1.2)
		drawGrade()
		drawReceipt(170, 296)
	if mode == "over":
		if revLeft() > 0:
			ov("ยังไม่จบ!", "พักหายใจ แล้วลุกมาเอาคืน" + ("" if vent else " · ฟื้นได้อีก %d ครั้ง" % revLeft()), tapTo("ลุกสู้ต่อตรงนี้", okN()), "#ff5468")
		else:
			ov("หมดแรงแล้ว!", "ฟื้นครบ %d ครั้งแล้ว ตั้งหลักใหม่ แล้วกลับไปเอาคืน" % REVIVES, tapTo("เริ่มด่านนี้ใหม่", okN()), "#ff5468")
	if mode == "chapter":
		var fin := si == Preed.TEAM
		draw_texture_rect(tale.pic("end" if fin else "ch%d" % (chapter_of(si) + 1)), Rect2(0, 0, W, H), false)
		rect(0, 0, W, H, Color(0, 0, 0, .3 * clampf((mt - 40) / 12.0, 0, 1)))  # the picture first, then the words stand out
		if mt > 50:
			rr(W / 2.0 - 240, 118, 480, 130, 14, Color(0, 0, 0, .55))
			rr(W / 2.0 - 155, H / 2.0 + 138, 310, 74, 14, Color(0, 0, 0, .55))
			stext("จบบริบูรณ์!" if fin else "จบบทที่ %d!" % (chapter_of(si) + 1), W / 2.0, H / 2.0 - 110, 64, "#ffd23f")
			text("ทวงความยุติธรรมสำเร็จ! แต้ม " + fmt(score) if fin else "ล้มบอสครบ %d สนาม · แต้ม " % CHAPTERS[chapter_of(si)].filter(ready_at).size() + fmt(score), W / 2.0, H / 2.0 - 44, 22, "#ffffff")
			drawSprite(gfr("win_%d" % P.wv), W / 2.0, H / 2.0 + 124, 1, 1.0)  # small enough to clear the score line
			drawGrade()
			drawReceipt(170, 288)
			var nx := next_chapter(si)
			text("บทต่อไป: " + STAGES[nx].name + " (%s)" % TEAMS[nx].t if nx >= 0 else "ขอบคุณที่ระบายไปด้วยกัน!", W / 2.0, H / 2.0 + 156, 18, "#bcd6c8", "center", 500)
			if mt > resGate() and blink(30):
				text(tapTo("ไปบทต่อไป" if nx >= 0 else "กลับเมนู", okN()), W / 2.0, H / 2.0 + 192, 18, "#ffd23f")
	if paused:
		rect(0, 0, W, H, Color(0, 0, 0, .6))
		stext("หยุดเกม", W / 2.0, pause_y() - (56 if touch else 46), 50, "#ffffff")
		for i in PAUSE_L.size():
			menuItem(PAUSE_L[i], W / 2.0 - 160, pause_y() + i * pause_row(), 320, i == pauseI, "กดอีกครั้งเพื่อยืนยัน" if i == pauseArm else "", pause_row() - 8)
		text(("แตะเลือกได้เลย" if touch else "↑ ↓ เลือก · %s ตกลง · %s เล่นต่อ" % [okN(), backN()]), W / 2.0, 512 if touch else H / 2.0 + 220, 14, "#bcd6c8", "center", 500)
	if helpOpen:
		rect(0, 0, W, H, Color(.01, .05, .04, .93))
		drawHelp()
	if (mode == "clear" and not vent) or mode == "over" or (mode == "chapter" and next_chapter(si) >= 0): drawBtn(_quit_rect(), "กดอีกครั้ง = ออก" if resArm else ("เมนูหลัก" if touch else "เมนูหลัก (%s)" % backN()))
	if setOpen: drawSettings()
