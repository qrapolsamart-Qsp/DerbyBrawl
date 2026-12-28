extends Node2D
# The full transformation scene, for a form whose folder holds the large pictures (tools/cut_form_rider.py).
# Five layers over the game: backdrop, light behind him, the man, light in front, and the lettering.
# Game.gd owns the clock and the sounds (morphStep); this only draws the frame it is told to.
# Points are pixels of the large pictures.

const W := 960.0
const H := 540.0
const FULL := .62  # size of the last picture when the whole man is in view
const BODY := .56  # and of the belt poses and the stages, which were drawn a little larger
# the clock, in frames
const POSE := [26, 50, 82, 106]  # reaches behind him, holds the buckle out, stretches the belt, puts it on
const LOCK := 122  # close-up: the buckle snaps shut
const SWEEP := 164  # one arm across his chest
const SHOUT := 186
const STEPS := [226, 250, 274, 300, 326]  # light climbs him: boots, legs, chest, arms and hood; then the close-up
const MASK := 326  # close-up: the helmet shuts over his face
const SNAP := 352
const DARK := 366  # silence
const BANG := 394
const END := 492
const BANDS := [[-10, 235], [150, 345], [285, 560], [270, 760]]  # rows above his feet that change at each step
const EYES := Vector2(-28, 540)  # from the feet up, in the belt poses
const BUCKLE := 329.0  # height of the buckle in them
const VISOR := Vector2(275, 133)
const SHOULDER := Vector2(30, 410)  # of the wing picture

var g: Node2D
var t := 0.0
var a := 1.0
var c := Color.WHITE
var c2 := Color.WHITE
var F := {}
var tx := {}
var layers := []

func setup(game: Node2D) -> void:
	g = game
	for f in ["glow", "flare", "rays", "ring", "streak", "smoke", "vignette", "crest", "feather_0", "feather_1", "wing", "wing_glow"]:
		tx[f] = load("res://assets/morph/%s.png" % f)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 5:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if i == 0 else CanvasItem.TEXTURE_REPEAT_DISABLED
		if i == 1 or i == 3: n.material = add
		n.draw.connect([_back, _behind, _man, _front, _top][i].bind(n))
		add_child(n)
		layers.append(n)
	visible = false

func show_at(time: float, alpha: float, form: Dictionary) -> void:
	t = time
	a = alpha
	F = form
	c = Color(F.c1)
	c2 = Color(F.c2)
	visible = true
	for n in layers: n.queue_redraw()

# ---- small helpers
func sm(x0: float, x1: float, v := t) -> float:
	return smoothstep(x0, x1, v)

func out(x0: float, x1: float, p := 3.0) -> float:  # quick start, soft landing
	return 1.0 - pow(1.0 - clampf((t - x0) / (x1 - x0), 0, 1), p)

func col(k: Color, al: float) -> Color:
	return Color(k.r, k.g, k.b, clampf(al, 0, 1) * a)

func hs(i: float) -> float:
	return fposmod(sin(i * 127.1 + 11.7) * 43758.5453, 1.0)

func shake(n: float, k: float) -> Vector2:  # dies away smoothly, no jumping about
	if n < 0 or n > 26: return Vector2.ZERO
	return Vector2(sin(n * 2.3), cos(n * 2.9)) * k * exp(-n * .16)

func rnd2() -> float:
	return randf_range(-1, 1)

# a light picture centred at o
func pic(L: Node2D, k: String, o: Vector2, s: Vector2, m: Color, r := 0.0) -> void:
	var x: Texture2D = tx[k]
	L.draw_set_transform_matrix(g.T * Transform2D(r, s, 0, o))
	L.draw_texture(x, -x.get_size() / 2, m)
	L.draw_set_transform_matrix(g.T)

# a large picture with its point p at o; rows y0..y1 only when given
func man(L: Node2D, k: String, p: Vector2, o: Vector2, z: float, r := 0.0, m := Color.WHITE, y0 := 0.0, y1 := 9999.0) -> void:
	var x: Texture2D = g.kit_tex(k)
	if k == "morph_h": p += Vector2(60, 60)
	y1 = minf(y1, x.get_height())
	if y1 <= y0: return
	L.draw_set_transform_matrix(g.T * Transform2D(r, Vector2(z, z), 0, o))
	L.draw_texture_rect_region(x, Rect2(-p.x, y0 - p.y, x.get_width(), y1 - y0), Rect2(0, y0, x.get_width(), y1 - y0), Color(m.r, m.g, m.b, m.a * a))
	L.draw_set_transform_matrix(g.T)

func foot0() -> Vector2:
	return Vector2(W / 2, H - 62)

func shot() -> int:  # 0 eyes, 1 belt, 2 buckle, 3 shout, 4 change, 5 helmet, 6 dark, 7 burst
	for i in 7:
		if t < [POSE[0], LOCK, SWEEP, STEPS[0], MASK, DARK, BANG][i]: return i
	return 7

# the belt poses: which one, and how long it has been on
func pose() -> int:
	if t >= SHOUT: return 5
	if t >= SWEEP: return 4
	for i in [3, 2, 1]:
		if t >= POSE[i]: return i
	return 0
func poseQ() -> float:
	var n := pose()
	return t - (SHOUT if n == 5 else (SWEEP if n == 4 else POSE[n]))

# the camera for the belt poses and the change: how large, and where his feet stand
func bodyZ() -> float:
	if t < LOCK: return BODY * (1.02 + .0014 * (t - POSE[0]) + .05 * exp(-poseQ() * .3))
	if t < STEPS[0]: return BODY * (1.02 + .0012 * (t - SWEEP) + .06 * exp(-poseQ() * .25))
	return BODY * lerpf(1.95, 1.75, sm(STEPS[2], STEPS[4])) * lerpf(.56, 1, sm(STEPS[0] - 1, STEPS[0] + 12))
func bodyAt() -> Vector2:
	var k := sm(STEPS[0], STEPS[0] + 12)
	var look := lerpf(90, 600, sm(STEPS[0] + 8, STEPS[4] - 8))  # the camera climbs with the light
	var f := foot0() + Vector2(0, 8 if t < LOCK else 0)
	return f.lerp(Vector2(W / 2 - 14, H / 2 + look * bodyZ()), k) + shake(stepHit(), 5)

# the change: the step that is under way, how far its light has climbed (0..1), frames since the last one landed
func step() -> int:
	for i in [3, 2, 1]:
		if t >= STEPS[i]: return i
	return 0
func climb() -> float:
	return smoothstep(3.0, 17.0, t - STEPS[step()])
func stepHit() -> float:
	if t < STEPS[0]: return -1
	var q: float = t - STEPS[step()] - 17
	return q if q >= 0 else -1.0
func lineY() -> float:  # height of the light above his feet
	var b: Array = BANDS[step()]
	return lerpf(b[0], b[1], climb())

func burstFoot() -> Vector2:
	return foot0() + Vector2(185 * sm(BANG + 10, BANG + 34), 0) + shake(t - BANG, 12)
func burstZ() -> float:
	return FULL * (1.05 + .0006 * (t - BANG) + .22 * (1 - out(BANG, BANG + 16)))

# ---- layers
func _back(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	var base := Color(.012, .03, .035)
	if s == 6: base = Color.BLACK
	if s == 7: base = base.lerp(Color(c.r * .16, c.g * .2, c.b * .2), out(BANG, BANG + 12))
	L.draw_rect(Rect2(0, 0, W, H), col(base, 1))
	if s == 6: return
	for i in 2:  # two sheets of smoke drifting past each other
		var o := Vector2(t * (1.1 if i == 0 else -.7) * (5.0 if s in [0, 2, 5] else 1.0), t * (.25 + .2 * i) + i * 190)
		L.draw_texture_rect_region(tx.smoke, Rect2(0, 0, W, H), Rect2(o, Vector2(W, H) * (.62 - .2 * i)), col(c.lerp(Color(.1, .3, .4), .4), .13 + .06 * i))

func crest(L: Node2D, o: Vector2, k: float, al: float) -> void:
	pic(L, "crest", o, Vector2(k, k), col(c.lerp(c2, .25), al), t * .008)

# a close-up, sliding slowly; its middle is at o
func closeUp(L: Node2D, k: String, o: Vector2, z: float) -> void:
	var x: Texture2D = g.kit_tex(k)
	man(L, k, x.get_size() / 2, o, z)

func closeZ(t0: float) -> float:
	return 1.02 + .0011 * (t - t0) + .22 * exp(-(t - t0) * .35)
func closeO(t0: float) -> Vector2:
	return Vector2(W / 2 + (30 - (t - t0) * 1.2) * (1 if t0 == LOCK else -1), H / 2) + shake(t - t0 - (5 if t0 == LOCK else SNAP - MASK), 12)

func _behind(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			streaks(L, 22, 30, .5)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(4.5, 2), col(c, .28))
		1:
			pic(L, "glow", Vector2(W / 2, H / 2 + 20), Vector2(4.4, 3.4), col(c, .2 + .12 * exp(-poseQ() * .12)))
			crest(L, Vector2(W / 2, H / 2 + 30), .62, .16 * sm(POSE[0], POSE[2]))
		2:
			streaks(L, 30, 46, .5)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(5, 3), col(c, .4))
		3:
			var o := bodyAt() - Vector2(0, BUCKLE * bodyZ())
			var up := sm(SWEEP, SHOUT + 20)
			pic(L, "glow", o, Vector2(4, 4), col(c, .25 + .3 * up))
			pic(L, "rays", o, Vector2(1.2, 1.2), col(c, .6 * sm(SHOUT, SHOUT + 16)), t * .004)
			crest(L, o - Vector2(0, 20), .5 * (1.3 - .3 * out(SWEEP, SWEEP + 26)), .8 * out(SWEEP, SWEEP + 26))
		4:
			var o := bodyAt()
			var z := bodyZ()
			crest(L, o - Vector2(0, BUCKLE * z), .95, .3)
			pic(L, "glow", o - Vector2(0, lineY() * z), Vector2(5, 2.4), col(c, .5))
			streaks(L, 16, 12, .3)
		5:
			streaks(L, 30, 46, .5)
			pic(L, "glow", Vector2(W / 2, H / 2), Vector2(4.6, 3), col(c, .45))
		6:
			man(L, "morph_h", g.kit_ab("morph_2"), foot0(), FULL * 1.05, 0, Color(c.r, c.g, c.b, .30 * sm(DARK + 6, DARK + 20)))
		7:
			var q: float = t - BANG
			var o: Vector2 = burstFoot() - Vector2(0, 220)
			var up := out(BANG, BANG + 14)
			pic(L, "glow", o, Vector2(6, 5) * up, col(c, .55))
			pic(L, "rays", o, Vector2(1.9, 1.9) * up, col(c, .75), t * .0035)
			pic(L, "rays", o, Vector2(-1.6, 1.6) * up, col(c2, .3), -t * .0045)
			pic(L, "crest", o, Vector2(.6, .6) * (.5 + .5 * out(BANG + 2, BANG + 30)), col(c.lerp(c2, .3), .5 * sm(2, 16, q)), -t * .006)
			for i in 3:
				var w := clampf((q - i * 7) / 34.0, 0, 1)
				if w > 0 and w < 1: pic(L, "ring", burstFoot() - Vector2(0, 6), Vector2(4.6, 1.25) * (1 - pow(1 - w, 2)), col(c2, .9 * (1 - w)))
			for sd in [-1, 1]: wing(L, "wing_glow", sd, Vector2(40, 40), col(c, .75))
			man(L, "morph_h", g.kit_ab("morph_2"), burstFoot(), burstZ(), 0, Color(c.r, c.g, c.b, .8))

func _man(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			var p: Vector2 = g.kit_ab("belt_0") + Vector2(EYES.x + 100, -EYES.y - 38)
			man(L, "belt_0", p, Vector2(W / 2 + 26 - t * .9, H / 2), 2.0 + t * .003)
		1, 3:
			var k := "belt_%d" % pose()
			if t >= SHOUT + 26: k = "step_0"  # the same shout, fist at the belt
			man(L, k, g.kit_ab(k), bodyAt() + (Vector2(rnd2(), rnd2() * .5) * 1.6 * sm(SHOUT, STEPS[0]) if t > SHOUT else Vector2.ZERO), bodyZ())
		2:
			closeUp(L, "close_0", closeO(LOCK), closeZ(LOCK))
		4:
			var n := step()
			var a0 := "step_%d" % n
			var a1 := "step_%d" % (n + 1)
			var o := bodyAt()
			var z := bodyZ()
			var ab0: Vector2 = g.kit_ab(a0)
			var ab1: Vector2 = g.kit_ab(a1)
			var y := lineY() if climb() < 1 else 9999.0
			var w := exp(-stepHit() * .3) if stepHit() >= 0 else 0.0
			if y < 9999: man(L, a0, ab0, o, z, 0, Color.WHITE, 0, ab0.y - y)
			man(L, a1, ab1, o, z, 0, Color(1 + .25 * w, 1 + .25 * w, 1 + .25 * w), maxf(0, ab1.y - y))
		5:
			if t < SNAP: closeUp(L, "close_1", closeO(MASK), closeZ(MASK))
			else:  # shut: the whole helmet, in the same place
				man(L, "step_5", g.kit_ab("step_5") + Vector2(70, -585), Vector2(W / 2 + 10, H / 2 + 10) + shake(t - SNAP, 12), 2.1 + .1 * exp(-(t - SNAP) * .3))
		6:
			man(L, "morph_2", g.kit_ab("morph_2"), foot0(), FULL * 1.05, 0, Color(.035, .05, .055))
		7:
			for sd in [-1, 1]: wing(L, "wing", sd, Vector2.ZERO, col(Color.WHITE, 1))
			var f := burstFoot()
			pic(L, "glow", f, Vector2(1.5, .2), Color(0, 0, 0, .8 * a))
			man(L, "morph_2", g.kit_ab("morph_2"), f, burstZ())

func gem(L: Node2D, o: Vector2, k: float) -> void:  # the stone lights up
	pic(L, "glow", o, Vector2(1.2, 1.2) * k, col(c, minf(1, k)))
	pic(L, "flare", o, Vector2(1.3, 1) * k, col(c2.lerp(c, .4), minf(1, k)))

var soft := 1.0  # how bright the next blast is

func blast(L: Node2D, o: Vector2, q: float, seed: int) -> void:  # ring and sparks of something snapping shut
	var w := clampf(q / 16.0, 0, 1)
	if q < 0 or w >= 1: return
	pic(L, "ring", o, Vector2(1, 1) * (.5 + 2.8 * (1 - pow(1 - w, 2.5))), col(c2, .8 * soft * (1 - w)))
	pic(L, "glow", o, Vector2(4, 3), col(c.lerp(c2, .5), .6 * soft * pow(1 - w, 2)))
	for i in 20:
		var an := hs(i + seed) * TAU
		var r := 70 + 440 * (1 - pow(1 - w, 2)) * (.5 + .5 * hs(i + 7))
		pic(L, "streak", o + Vector2(cos(an), sin(an)) * r, Vector2(.3, .7) * (1 - w * .6), col(c2, 1 - w), an)

func _front(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	match shot():
		0:
			var k := sin(clampf((t - 9) / 15.0, 0, 1) * PI)
			if k > 0: pic(L, "flare", Vector2(W / 2 + 12 - t * .9, H / 2 + 8), Vector2(1.5, 1.1) * k, col(c.lerp(c2, .5), k))
		1:
			if pose() == 1:  # a glint runs over the stone as he holds it out
				var k := sin(clampf((poseQ() - 6) / 20.0, 0, 1) * PI)
				if k > 0: gem(L, bodyAt() + Vector2(268, -486) * bodyZ(), .8 * k)
			if pose() == 3: gem(L, bodyAt() + Vector2(22, -BUCKLE) * bodyZ(), .5 * sm(4, 16, poseQ()))
		2:
			var o := closeO(LOCK) + Vector2(-13, 14) * closeZ(LOCK)
			blast(L, o, t - LOCK - 5, 3)
			gem(L, o, .5 + .8 * sm(LOCK + 14, LOCK + 34) + .1 * sin(t * .5))
		3:
			var q: float = t - SWEEP
			var z := bodyZ() / BODY
			var o := bodyAt() + Vector2(8, -BUCKLE) * bodyZ()
			var k := sm(0, 50, q)
			for i in 30:  # sparks drawn in, each with its tail
				var w := fposmod(t * .02 + hs(i), 1.0)
				var an := hs(i + 40) * TAU + w * .9
				var d := Vector2(cos(an), sin(an) * .8)
				pic(L, "streak", o + d * 430 * pow(1 - w, 1.5) * z, Vector2(.2 + .25 * w, .5), col(c2.lerp(c, hs(i + 9)), sin(w * PI) * k), an + PI)
			var beat := 1 + .1 * sin(t * .42)
			pic(L, "rays", o, Vector2(.42, .42) * k * beat, col(c2, .9 * k), -t * .02)
			gem(L, o, .35 + .75 * k * beat)
			blast(L, o, t - SHOUT, 60)
		4:
			var o := bodyAt()
			var z := bodyZ()
			var y := lineY()
			if climb() < 1:  # the line of light the armour comes out of
				var at := o - Vector2(0, y * z)
				var al := minf(1, (t - STEPS[step()]) / 4.0)
				pic(L, "flare", at, Vector2(1.7, .6), col(c, .9 * al))
				pic(L, "glow", at, Vector2(2.6, .32), col(c2, .75 * al))
				for i in 14:  # bits of it streaming upwards
					var w := fposmod(t * .06 + hs(i + 5), 1.0)
					pic(L, "streak", at + Vector2((hs(i) - .5) * 330 * z / BODY * .5, -w * 90), Vector2(.12, .5), col(c2, (1 - w) * al), -PI / 2)
			else:
				soft = .3
				blast(L, o - Vector2(0, y * .8 * z), stepHit(), step() * 40)
				soft = 1.0
			gem(L, o + Vector2(8, -BUCKLE) * z, .45)
		5:
			var e := closeO(MASK) + Vector2(150, -14) * closeZ(MASK)
			if t < SNAP: pic(L, "flare", e, Vector2(1.2, .8), col(c, .7 * sm(MASK + 6, MASK + 18)))
			else: blast(L, Vector2(W / 2, H / 2), t - SNAP, 90)
		6:
			var q: float = t - DARK
			var k := sm(7, 15, q)
			var e: Vector2 = foot0() + (VISOR - g.kit_ab("morph_2")) * FULL * 1.05
			man(L, "morph_v", g.kit_ab("morph_2"), foot0(), FULL * 1.05, 0, Color(1, 1, 1, k))
			pic(L, "glow", e, Vector2(.8, .5), col(c, .7 * k))
			var f := sin(clampf((q - 10) / 18.0, 0, 1) * PI)
			if f > 0: pic(L, "flare", e, Vector2(1.6, .9) * f, col(c, f))
		7:
			var q: float = t - BANG
			var k := sin(clampf((q - 34) / 20.0, 0, 1) * PI)
			var e: Vector2 = burstFoot() + (VISOR - g.kit_ab("morph_2")) * burstZ()
			if k > 0: pic(L, "flare", e, Vector2(1.5, 1) * k, col(c, k))
			for i in 26:  # motes rising
				var w := fposmod(t * (.004 + .005 * hs(i)) + hs(i + 60), 1.0)
				pic(L, "glow", Vector2(hs(i + 3) * W + 16 * sin(t * .04 + i), H - w * (H + 40)), Vector2(1, 1) * (.03 + .07 * hs(i + 8)), col(c.lerp(c2, hs(i)), .8 * sin(w * PI)))

func streaks(L: Node2D, n: int, spd: float, al: float) -> void:
	for i in n:
		var x := W + 300 - fposmod(t * spd * (.6 + .8 * hs(i + 11)) + hs(i) * 1900, W + 700)
		pic(L, "streak", Vector2(x, 40 + hs(i + 21) * (H - 80)), Vector2(-.5 - .7 * hs(i + 3), .25 + .5 * hs(i + 31)), col(c.lerp(c2, .5 * hs(i + 2)), al * (.3 + .7 * hs(i + 41))))

# one wing of the last picture, opening with a slight overshoot
func wing(L: Node2D, k: String, sd: int, pad: Vector2, m: Color) -> void:
	var q: float = t - BANG - 3
	if q <= 0: return
	var x := clampf(q / 30.0, 0, 1)
	var open := 1 + 2.2 * pow(x - 1, 3) + 1.2 * pow(x - 1, 2)
	var z := burstZ() / FULL
	var s := lerpf(.35, .86, open) * z
	var r := lerpf(1.5, .1, open) + .035 * sin(q * .07)
	var o: Vector2 = burstFoot() + (Vector2(300, 260) - g.kit_ab("morph_2")) * burstZ() + Vector2(sd * 16, 0)
	L.draw_set_transform_matrix(g.T * Transform2D(0, o) * Transform2D(0, Vector2(sd * s, s), 0, Vector2.ZERO) * Transform2D(r, Vector2.ZERO))
	L.draw_texture(tx[k], -SHOULDER - pad, Color(m.r, m.g, m.b, m.a * minf(1, q / 6.0)))
	L.draw_set_transform_matrix(g.T)

func _top(L: Node2D) -> void:
	L.draw_set_transform_matrix(g.T)
	var s := shot()
	if s == 7:  # feathers falling, the near ones large and out of focus
		var q: float = t - BANG
		for i in 15:
			var near := i >= 12
			var y := fposmod(hs(i + 13) * 640 + q * (2.6 if near else 1.0 + 1.1 * hs(i)), 660.0) - 60
			var x := hs(i + 3) * W + 34 * sin(t * .035 + i * 2)
			pic(L, "feather_%d" % (i % 2), Vector2(x, y), Vector2(1, .55 + .45 * sin(t * .05 + i)) * (2.4 if near else .35 + .4 * hs(i + 8)), col(Color.WHITE, (.28 if near else .95) * sm(4, 16, q)), sin(t * .035 + i * 2) * .7 + i)
	L.draw_texture_rect(tx.vignette, Rect2(0, 0, W, H), false, Color(1, 1, 1, a * (.55 if s == 7 else .9)))
	for m in [[POSE[0], 7.0, .6], [LOCK, 9.0, .95], [SWEEP, 8.0, .7], [SHOUT, 8.0, .7], [MASK, 9.0, .45], [SNAP, 10.0, 1.0], [BANG, 22.0, 1.0]]:  # white at the cuts, fading softly
		var q: float = t - m[0]
		if q >= 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.93, 1, .97, a * m[2] * pow(1 - q / m[1], 1.7)))
	for m in [[SNAP, 5.0], [BANG, 2.0]]:  # and swelling just before
		var q: float = m[0] - t
		if q > 0 and q < m[1]: L.draw_rect(Rect2(0, 0, W, H), Color(.93, 1, .97, a * (1 - q / m[1])))
	if s == 3:
		word(L, "แปลง", 66, 196, 78, Color.WHITE, SHOUT + 2)
		word(L, "ร่าง!!", 66, 298, 98, c, SHOUT + 14)
	if s == 7:
		word(L, F.nm, 54, 236, 64, c, BANG + 26)
		var k := out(BANG + 42, BANG + 58)
		letters(L, String(g.SAVE.name), 58 - 30 * (1 - k), 306, 32, col(Color.WHITE, k), 5)
		letters(L, F.pt, 58 - 50 * (1 - k), 346, 20, col(c2, k), 4)
	var bar := 46.0
	if s == 0: bar = H / 2 - 118 * out(0, 14)
	L.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, a))
	L.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, a))
	var f: Font = g.FB
	var hint: String = "แตะจอเพื่อข้าม" if g.touch else "กด %s ข้าม" % g.kb_name("f")
	L.draw_string(f, Vector2(W - 24 - f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, H - 15), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col(Color.WHITE, .92))

func letters(L: Node2D, s: String, x: float, y: float, size: int, m: Color, edge: int) -> void:
	L.draw_string_outline(g.FX, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(.01, .03, .04, m.a))
	L.draw_string(g.FX, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, m)

# a word that slams in, leaning, and settles
func word(L: Node2D, s: String, x: float, y: float, size: int, m: Color, t0: float) -> void:
	if t < t0: return
	var k := out(t0, t0 + 9)
	var z := 1 + 1.1 * (1 - k)
	var o: Vector2 = Vector2(x, y) + shake(t - t0 - 7, 5)
	L.draw_set_transform_matrix(g.T * Transform2D(0, Vector2(z, z), -.16, o))
	L.draw_string_outline(g.FX, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 24, col(c.darkened(.55), .5 * k))
	letters(L, s, 0, 0, size, col(m, k), 12)
	L.draw_set_transform_matrix(g.T)
