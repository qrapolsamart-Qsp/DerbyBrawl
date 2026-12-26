extends SceneTree
var g; var f := 0; var A := ""; var last := ""; var ev := {}; var end := 400; var hold := {}
var z := 1.0; var zt := 1.0; var ze := .14; var fx := 480.0; var fy := 330.0; var fxt := 480.0
func cam(zoom, x, ease := .14): zt = zoom; fxt = x; ze = ease
func snapcam(): z = zt; fx = fxt
func apply():
	z = lerpf(z, zt, ze); fx = lerpf(fx, fxt, ze)
	var q: float = 1.0 if g.cutin > 0 else maxf(z, 1.06)
	var m: float = 0.0 if g.cutin > 0 else minf(10.0 * q, 270 * (q - 1))
	var px: float = clampf(480 - fx * q, 960 - 960 * q + m, -m)
	var py: float = clampf(300 - 385 * q, 540 - 540 * q + m, -m)
	g.scale = Vector2(q, q); g.position = Vector2(px, py)
func foes(list, x0 := 130.0, dx := 70.0, y := 440.0, quiet := true):
	for i in list.length():
		var e = g.mkFoe(list[i], g.P.x + x0 + i * dx, y + [0, -6, 6, -14][i % 4])
		e.mouthy = false
		if quiet: e.cd = 9000
		g.foes.append(e)
func st(stage, kit):
	g.SAVE.kit = kit; g.ss = stage; g.startGame(false, false); g.banner = 0
func tap(k): g.keys[k] = true; g.pressed[k] = true; hold[k] = f + 3
func form(): g.formSeen = true; g.sp = 100; g.hotCd = 0; g.formButton(g.P)
func _initialize():
	A = OS.get_cmdline_user_args()[0]
	seed(7)
	g = load("res://Main.tscn").instantiate(); root.add_child(g)
func tale_off(): pass
func _process(_d):
	f += 1
	var p = g.P
	if f == 2:
		g.SAVE.v_music = 0; g.SAVE.v_voice = 0; g.SAVE.v_fight = 9; g.SAVE.calm = false
		for k in ["punch", "dash"]: g.SAVE.tips[k] = 1
	for k in hold.keys():
		if f >= hold[k]: g.keys[k] = false; hold.erase(k)
	if f > 6 and g.mode == "play":
		g.spawnQ.clear(); g.banner = 0; p.hp = p.mx_hp
	if f > 6 and g.mode == "play":
		for e in g.foes:
			e.say = ""
			e.sayT = 0
		g.fx = g.fx.filter(func(o): return not (o.k == "txt" and (String(o.s).begins_with("SP") or o.s in ["เต็มแม็กซ์!!", "สามประสาน!!", g.formOf().pt] or (A == "var" and String(o.s).begins_with("หมัด")))))
	call("s_" + A.split("-")[0])
	apply()
	if p != null:
		var s: String = "%s cut%s hs%s" % [p.state, int(g.cutin > 0), int(g.hitstop > 0)]
		if s != last: last = s; print("EV %d %s pt%d x%d cam%d foes%d" % [f, s, p.t, p.x, g.cam, g.foes.size()])
	return f >= end
func a(i): return int(A.split("-")[i])
func s_hook():
	end = 330
	if f == 4: st(0, 4)
	if f == 6: g.P.x = 300; g.P.y = 440; g.props.clear()
	if f == 20: cam(1.55, 420); snapcam()
	if f == 70: g.keys.a = true; g.pressed.a = true
	if f == 160: foes("gsg", 118, 46)
	if f == 182: g.keys.a = false
	if f == 212: cam(1.12, 640, .09)
func s_combo():
	end = 330
	var seq = [[70,"a"],[86,"a"],[102,"a"],[128,"k"],[156,"k"],[215,"a"],[231,"a"],[250,"k"],[275,"k"]]
	if f == 4: st(a(1), a(2))
	if f == 6: g.P.x = 380; g.props.clear()
	if f == 20: cam(1.5, 450); snapcam()
	if f == 50: foes("bb", 60, 44)
	if f == 200: g.foes.clear(); foes("bg", 60, 44)
	for q in seq: if q[0] == f: tap(q[1])
func s_throw():
	end = 200
	if f == 4: st(a(1), a(2))
	if f == 6: g.P.x = 330; g.props.clear()
	if f == 20: cam(1.45, 450); snapcam()
	if f == 40:
		var o = g.mkProp("bin", g.P.x + 30, g.P.y); g.props.append(o); foes("gsg", 190, 46)
	if f == 70: tap("a")
	if f == 110: tap("a")
func s_stage():  # launcher, then the volley
	end = 190
	if f == 4: st(a(1), a(2))
	if f == 6: g.P.x = 400; g.props.clear()
	if f == 20: cam(1.22, 480); snapcam()
	if f == 48: foes("sgb", 62, 46)
	var mv: String = A.split("-")[3] if A.split("-").size() > 3 else "kick"
	if mv == "volley":
		for q in [[70,"a"],[86,"a"],[102,"a"],[128,"k"]]: if q[0] == f: tap(q[1])
	elif mv == "dash":
		if f == 49:
			for e in g.foes: e.x += 150
		for q in [[70,"r"],[78,"r"],[88,"a"],[118,"a"],[132,"k"]]: if q[0] == f: tap(q[1])
	elif mv == "jump":
		if f == 49:
			for e in g.foes: e.x += 60
		if f == 70: g.keys.r = true
		if f == 72: tap("j")
		if f == 86: tap("k")
		if f == 100: g.keys.r = false
		if f == 116: tap("k")
	else:
		for q in [[70,"a"],[86,"a"],[104,"k"],[128,"k"]]: if q[0] == f: tap(q[1])
func s_morph():
	end = 640
	if f == 4: st(a(1), a(2))
	if f == 6: g.P.x = 420
	if f == 40: foes("gs", 190, 60)
	if f == 60: g.sp = 100; g.formButton(g.P)
	if f > 60: g.sp = maxf(g.sp, 80)
func s_sup():
	end = 420
	if f == 4: st(a(1), a(2))
	if f == 6: g.P.x = 380
	if f == 20: g.props.clear(); cam(1.12, 500); snapcam()
	if f == 40: form()
	if f == 120: g.P.x = 380; g.P.face = 1; foes("gsgbs", 110, 74)
	if f == 125 or (f > 125 and f < 200 and g.P.state in ["idle", "walk"] and not ev.has("go")): ev["go"] = 1; g.meter = 100; g.startSuper(g.P)
	if f > 40: g.sp = maxf(g.sp, 80)
func s_var():
	end = 330
	if f == 4: st(10, 4)
	if f == 6: g.P.x = 330; g.props.clear()
	if f == 20: cam(1.4, 440); snapcam()
	if f == 50: foes("B", 150, 0); g.foes[0].face = -1
	if f == 64: g.keys.a = true; g.pressed.a = true
	if f == 60: g.preed.past = [[g.foes[0].hp, g.foes[0].x, g.foes[0].y]]; g.preed.checking = true; g.setst(g.foes[0], "rewind")
	if f == 180: g.keys.a = false
	if f == 205: cam(1.1, 640, .09)
func s_title():
	end = 330
	if f == 3: g.SAVE.kit = a(1); g.mode = "title"
