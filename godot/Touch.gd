extends CanvasLayer
# Playing with the thumbs: a stick on the left, the six moves and the pause button on the right.
# It only fills in Game.gd's keys (kdn / kup), exactly as the keyboard does. Menus are tapped directly (Game.pointer).

const STICK := Vector2(112, 424)
const REACH := 58.0  # how far the knob travels
const LEFT := 400.0  # a finger that lands left of this steers
# key: [centre, radius, colour]
const BTN := {a = [Vector2(872, 458), 47.0, "#ffd23f"], k = [Vector2(776, 484), 38.0, "#ffb020"], j = [Vector2(890, 362), 36.0, "#9be27a"],
	g = [Vector2(796, 398), 34.0, "#8fd3ff"], s = [Vector2(694, 492), 34.0, "#ff5468"], f = [Vector2(714, 412), 32.0, "#ff8a2a"],
	p = [Vector2(480, 78), 21.0, "#ffffff"]}

var g: Node2D
var pad: Node2D
var held := {}  # finger -> key ("stick" for the one that steers)
var base := STICK
var knob := Vector2.ZERO
var dirs := {}

func _ready() -> void:
	layer = 20
	pad = Node2D.new()
	pad.draw.connect(_paint)
	add_child(pad)

func on() -> bool:  # the fight is running and it is his to play
	return g.touch and g.mode == "play" and not g.tale.on() and not g.paused and not g.setOpen and not g.helpOpen and g.cutin <= 0

func _process(_d: float) -> void:
	if not on() and not held.is_empty(): let_go()
	pad.visible = on()
	pad.queue_redraw()

func let_go() -> void:
	for i in held:
		if held[i] != "stick": g.kup(held[i])
	held = {}
	steer(Vector2.ZERO)

func at(p: Vector2) -> String:  # the button under a finger; generous, the nearest one wins
	var best := ""
	var bd := 1.0
	for k in BTN:
		var d: float = p.distance_to(BTN[k][0]) / (BTN[k][1] + 12)
		if d < bd:
			bd = d
			best = k
	return best

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var p: Vector2 = pad.get_global_transform_with_canvas().affine_inverse() * ev.position
		if ev.pressed: down(ev.index, p)
		else: up(ev.index)
	elif ev is InputEventScreenDrag:
		drag(ev.index, pad.get_global_transform_with_canvas().affine_inverse() * ev.position)

func down(i: int, p: Vector2) -> void:
	g.touch = true
	g.padDev = -1
	if not on():
		if g.mode == "play" and not g.paused and g.cutin > 0 and g.cutForm: g.pressed["f"] = true  # a tap skips the change
		return
	var k := at(p)
	if k == "" and p.x < LEFT and not held.values().has("stick"):
		held[i] = "stick"
		base = Vector2(clampf(p.x, 40, 330), clampf(p.y, 250, 470))
		steer(Vector2.ZERO)
	elif k != "":
		held[i] = k
		g.kdn(k)

func up(i: int) -> void:
	if not held.has(i): return
	if held[i] == "stick":
		steer(Vector2.ZERO)
		base = STICK
	else: g.kup(held[i])
	held.erase(i)

func drag(i: int, p: Vector2) -> void:
	if held.get(i, "") == "stick":
		var v := p - base
		if v.length() > REACH * 1.5: base = p - v.normalized() * REACH * 1.5  # the stick follows a thumb that wanders off
		steer((p - base).limit_length(REACH))

func steer(v: Vector2) -> void:
	knob = v
	for q in [["l", -v.x], ["r", v.x], ["u", -v.y], ["d", v.y]]:
		var want: bool = q[1] > REACH * (.24 if dirs.get(q[0], false) else .36)
		if want and not dirs.get(q[0], false): g.kdn(q[0])
		elif not want and dirs.get(q[0], false): g.kup(q[0])
		dirs[q[0]] = want

func _paint() -> void:
	if not pad.visible: return
	var live := held.values().has("stick")
	pad.draw_circle(base, REACH + 14, Color(0, 0, 0, .3 if live else .2))
	pad.draw_arc(base, REACH + 14, 0, TAU, 48, Color(1, 1, 1, .4 if live else .25), 2.5, true)
	pad.draw_circle(base + knob, 27, Color(1, 1, 1, .5 if live else .28))
	for k in BTN:
		var o: Vector2 = BTN[k][0]
		var r: float = BTN[k][1]
		var c := Color(BTN[k][2])
		var push := held.values().has(k)
		var can := true
		if k == "s": can = g.meter >= 100
		if k == "f": can = g.hotT > 0 or g.sp >= g.SP_MIN
		if can and k in ["s", "f"]:  # ready: it breathes
			pad.draw_circle(o, r + 5 + 3 * sin(g.G * .12), Color(c.r, c.g, c.b, .35))
		pad.draw_circle(o, r * (.93 if push else 1.0), Color(c.r, c.g, c.b, .85 if push else .5) if can else Color(0, 0, 0, .3))
		pad.draw_arc(o, r, 0, TAU, 40, Color(1, 1, 1, .7 if can else .25), 2, true)
		if k == "p":
			for x in [-6, 3]: pad.draw_rect(Rect2(o + Vector2(x, -7), Vector2(4, 14)), Color(.1, .1, .1, .9))
			continue
		var s: String = "คืนร่าง" if k == "f" and g.hotT > 0 else g.TOUCH_N[k]
		var fs := 19 if k == "a" else (13 if s.length() > 5 else 16)
		var w: float = g.FB.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var b := o + Vector2(-w / 2, fs * .36)
		pad.draw_string_outline(g.FB, b, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, .75 if can else .4))
		pad.draw_string(g.FB, b, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 1 if can else .5))
