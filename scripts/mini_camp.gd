extends Node2D
## Mission 5, the middle part: getting through the goblin camp to the pen.
##
## It is night. The foal is shut in a pen on the far side of the camp, and three goblin
## guards stand along the path with their lanterns held out. These are wide awake: the
## stretch of path in front of each is lit the whole time, and there is no waiting for
## them to nod off.
##
## So the sisters work together. The little one has climbed the big tree with a pocketful
## of pine cones. Beside each guard hangs something that clangs: a rack of pans, a gong, a
## bell. Tap one and she throws a cone at it. It clangs, the guard beside it swings round
## to look, lantern and all, and for a few seconds his stretch of path is dark. That is
## when Adeline creeps across: hold a finger where she should go.
##
## Each guard is fooled for a shorter time than the one before, so the last crossing has
## to be ready and quick. If one sees her she runs back to the last thing she hid behind,
## as her sister did in the burrow, and nothing worse. At the pen she lifts the rope off
## the gate and the foal is out.

const Ui := preload("res://scripts/ui.gd")

const PATH := 640.0  # the line Adeline walks along
const START := 96.0
const GOAL := 1052.0  # in front of the pen gate
const BRANCH := Vector2(262.0, 152.0)  # where her sister stands in the tree
const HIDES := [["bush", 176.0, 132.0], ["hide_barrels", 466.0, 0.0], ["hide_sacks", 762.0, 0.0]]  # picture, where, how wide (0: its usual size)
const HIDE_REACH := 46.0
# Each guard: where he stands, the stretch he lights, how long a clang holds him, and the
# thing that clangs: its picture, where it hangs, the sound and the word.
const GUARDS := [
	{ "x": 318.0, "from": 238.0, "to": 398.0, "fooled": 4.2, "thing": "rack", "at": Vector2(410.0, 500.0), "wide": 132.0, "sound": "clatter", "word": "CLANG!" },
	{ "x": 612.0, "from": 530.0, "to": 695.0, "fooled": 3.0, "thing": "gong", "at": Vector2(706.0, 500.0), "wide": 132.0, "sound": "gong", "word": "BONG!" },
	{ "x": 904.0, "from": 826.0, "to": 990.0, "fooled": 2.2, "thing": "bell", "at": Vector2(996.0, 512.0), "wide": 86.0, "sound": "bell", "word": "DING!" },
]
const GOBLIN := 0.34
const HIDE_SIZE := 0.36
const PEN_LEFT := 1002.0
const PEN_FOOT := 566.0
const PEN_SCALE := 0.44  # the pen pictures are drawn this much smaller than they were made
const CONE_PULL := 1500.0  # how hard a thrown cone is pulled down
const THROW_WAIT := 0.8  # seconds between cones

var host = null
var game = null
var who := {}  # Adeline
var sis := {}  # her sister, up the tree
var foal: Sprite2D = null
var pen: Sprite2D = null
var art := {}
var guards: Array = []
var cones: Array = []  # cones in the air: each a Dictionary
var top: Node2D = null
var held := false
var clock := 0.0
var seen := 0
var caught := 0.0
var back_to := START
var done := 0.0
var wait := 0.0  # until she can throw again
var arm := 9.0  # seconds since her last throw, for the swing of her arm
var thrown := 0  # cones thrown so far
var fooled := 0  # clangs that turned a guard round
var whinny := 5.0


func begin() -> void:
	for name in ["sentry_look", "sentry_shout"]:
		art[name] = load("res://art/mini/%s.png" % name)
	for name in ["stand", "buck", "walk_1", "walk_2"]:
		art[name] = load("res://art/foal/%s.png" % name)
	for name in ["pen_closed", "pen_open", "pinecone"]:
		art[name] = load("res://art/m5/%s.png" % name)
	# The pen, with the foal shut in it. She is drawn first, so the rails are in front of her.
	foal = host.picture("res://art/foal/stand.png", Vector2(PEN_LEFT + 150.0, PEN_FOOT - 6.0), 232.0 * 0.6, int(PEN_FOOT) - 4)
	foal.flip_h = true  # looking back the way help will come
	pen = Sprite2D.new()
	pen.z_index = int(PEN_FOOT)
	host.stage.add_child(pen)
	_show_pen("pen_closed")
	for spec in GUARDS:
		var thing: Sprite2D = host.picture("res://art/m5/%s.png" % spec["thing"], spec["at"], float(spec["wide"]), int(spec["at"].y))
		var node: Sprite2D = host.picture("res://art/mini/sentry_look.png", Vector2(float(spec["x"]), PATH - 40.0), 10.0, int(PATH) - 60)
		guards.append({ "node": node, "thing": thing, "spec": spec, "state": "watch", "time": 0.0, "light": 1.0, "glow": 0.0, "swing": 0.0, "swing_speed": 0.0 })
	for hide in HIDES:
		var tex: Texture2D = load("res://art/mini/%s.png" % hide[0])
		var wide: float = float(hide[2]) if float(hide[2]) > 0.0 else tex.get_width() * HIDE_SIZE
		host.picture("res://art/mini/%s.png" % hide[0], Vector2(float(hide[1]), PATH + 46.0), wide, int(PATH) + 60)
	who = host.girl("res://art/adeline", Vector2(START, PATH), 2.25)
	who["speed"] = 165.0
	sis = host.girl("res://art/sister", BRANCH, 1.75)
	sis["rig"].z_index = 300
	top = Node2D.new()
	top.z_index = int(PATH) - 30
	top.draw.connect(_draw_light)
	host.stage.add_child(top)
	_pose_guards()


func _show_pen(name: String) -> void:
	var tex: Texture2D = art[name]
	pen.texture = tex
	pen.centered = false
	pen.scale = Vector2(PEN_SCALE, PEN_SCALE)
	pen.position = Vector2(PEN_LEFT, PEN_FOOT - tex.get_height() * PEN_SCALE)


func how() -> String:
	return "Tap the pans, the gong or the bell: a pine cone flies!\nWhile he looks round, hold a finger to creep past."


func go() -> void:
	game.sound.shout("sister", "sister_shh", 1.0, true)
	game.sound.play("foal", -10.0)


## Which guard's clanging thing a touch up in the camp is meant for, or -1.
func _aimed_at(at: Vector2) -> int:
	if at.y > PATH - 70.0:
		return -1
	var best := -1
	var near := 150.0
	for i in guards.size():
		var spec: Dictionary = guards[i]["spec"]
		# Tapping the guard himself means the thing beside him.
		var d := minf(absf(at.x - float(spec["at"].x)), absf(at.x - float(spec["x"])))
		if d < near:
			near = d
			best = i
	return best


func press(at: Vector2) -> void:
	if done > 0.0:
		return
	var target := _aimed_at(at)
	if target >= 0:
		_throw(target)
		return
	held = true
	drag(at)


func drag(at: Vector2) -> void:
	if held and caught <= 0.0 and done <= 0.0:
		who["goal"] = Vector2(clampf(at.x, START - 20.0, GOAL), PATH)


func release(_at: Vector2) -> void:
	held = false
	if caught <= 0.0 and done <= 0.0:
		who["goal"] = who["at"]


## Her sister throws a cone at the thing beside guard `i`. It flies as a thrown thing does:
## up, over and down, and it takes a moment to get there.
func _throw(i: int) -> void:
	if wait > 0.0 or host.state != "play":
		return
	wait = THROW_WAIT
	arm = 0.0
	thrown += 1
	var spec: Dictionary = guards[i]["spec"]
	var from: Vector2 = sis["at"] + Vector2(34.0, -96.0)
	var to: Vector2 = spec["at"] + Vector2(0.0, -float(spec["wide"]) * 0.55)
	var t := 0.5 + from.distance_to(to) / 1500.0
	var sprite := Sprite2D.new()
	sprite.texture = art["pinecone"]
	sprite.scale = Vector2(0.27, 0.27)
	sprite.z_index = 2000
	sprite.position = from
	host.stage.add_child(sprite)
	cones.append({ "node": sprite, "at": from, "vel": Vector2((to.x - from.x) / t, (to.y - from.y) / t - 0.5 * CONE_PULL * t), "left": t, "aim": i, "hit": false, "age": 0.0 })
	sis["facing"] = 1 if to.x >= float(sis["at"].x) else -1
	game.sound.play("whoosh", -14.0, 0.1, 1.7)


func _fly(delta: float) -> void:
	for cone in cones:
		cone["age"] = float(cone["age"]) + delta
		cone["vel"] = cone["vel"] + Vector2(0.0, CONE_PULL * delta)
		cone["at"] = cone["at"] + cone["vel"] * delta
		var node: Sprite2D = cone["node"]
		node.position = cone["at"]
		node.rotation += delta * (9.0 if not cone["hit"] else 16.0)
		if not cone["hit"]:
			cone["left"] = float(cone["left"]) - delta
			if float(cone["left"]) <= 0.0:
				cone["hit"] = true
				cone["age"] = 0.0
				# It bounces off, back the way it came and up.
				cone["vel"] = Vector2(-cone["vel"].x * 0.3 + randf_range(-60.0, 60.0), -randf_range(260.0, 340.0))
				_clang(int(cone["aim"]))
		else:
			node.modulate.a = clampf(1.4 - float(cone["age"]) * 1.6, 0.0, 1.0)
	for cone in cones:
		if cone["hit"] and float(cone["age"]) > 0.9:
			cone["node"].queue_free()
	cones = cones.filter(func(c): return not (c["hit"] and float(c["age"]) > 0.9))


## The cone hits. The thing swings and rings, and the guard beside it turns to look.
func _clang(i: int) -> void:
	var g: Dictionary = guards[i]
	var spec: Dictionary = g["spec"]
	g["swing_speed"] = float(g["swing_speed"]) + 5.5
	var spot: Vector2 = spec["at"] + Vector2(0.0, -float(spec["wide"]) * 0.55)
	host.burst(spot, "star", 7, Color(1.0, 0.92, 0.55))
	host.word(spot + Vector2(0.0, -70.0), str(spec["word"]), Color(1.0, 0.9, 0.5))
	game.sound.play(str(spec["sound"]), -4.0, 0.06)
	if str(g["state"]) == "shout" or done > 0.0:
		return
	if str(g["state"]) == "watch" or str(g["state"]) == "back":
		g["state"] = "hark"
		g["time"] = 0.28
		fooled += 1
		game.sound.play("goblin_taunt", -15.0, 0.1, 0.85)
		if fooled == 1 or randf() < 0.35:
			game.sound.shout("adeline", "good_shot", 1.0)
	else:
		g["time"] = float(spec["fooled"])  # already looking: it holds him a little longer


func hiding() -> int:
	for i in HIDES.size():
		if absf(float(who["at"].x) - float(HIDES[i][1])) < HIDE_REACH:
			return i
	return -1


func _retreat() -> float:
	var x := START
	for hide in HIDES:
		if float(hide[1]) < float(who["at"].x) - 20.0:
			x = float(hide[1])
	return x


func frame(delta: float) -> void:
	clock += delta
	wait = maxf(wait - delta, 0.0)
	arm += delta
	var playing: bool = host.state == "play"
	_fly(delta)
	if playing and done <= 0.0:
		_watch(delta)
		whinny -= delta
		if whinny <= 0.0:
			whinny = randf_range(7.0, 11.0)
			game.sound.play("foal", -13.0, 0.1)
	if caught > 0.0:
		caught -= delta
		who["speed"] = 440.0
		who["goal"] = Vector2(back_to, PATH)
		if caught <= 0.0 or absf(float(who["at"].x) - back_to) < 4.0:
			caught = 0.0
			who["speed"] = 165.0
			who["goal"] = who["at"]
	# At the pen.
	if playing and done <= 0.0 and float(who["at"].x) >= GOAL - 6.0:
		done = 0.001
		held = false
		who["goal"] = who["at"]
		who["facing"] = 1
		game.sound.play("creak", -6.0)
	var reach := {}
	if done > 0.0:
		var before := done
		done += delta
		if done < 0.75:
			reach = { "arm_upper": -78.0 + sin(done * 22.0) * 6.0, "arm_lower": -14.0 }  # lifting the rope off the gate
		if before < 0.7 and done >= 0.7:
			_show_pen("pen_open")
			game.sound.play("chime", -5.0)
			game.sound.play("foal", -3.0)
			host.burst(Vector2(PEN_LEFT + 150.0, PEN_FOOT - 110.0), "heart", 9, Color(1.0, 0.6, 0.7))
		if before < 1.5 and done >= 1.5:
			game.sound.shout("sister", "sister_now", 1.0, true)
			sis["hop"] = 0.4
			who["hop"] = 0.4
		if done > 3.1:
			host.finish(3 if seen == 0 else (2 if seen <= 2 else 1), "")
	_show_foal()
	var tucked := hiding() >= 0 and not bool(who["moving"]) and caught <= 0.0 and done <= 0.0
	host.step(who, delta, reach)
	if tucked:
		who["rig"].scale.y *= 0.86
		who["rig"].position.y += 4.0
	# Up in the tree: her throwing arm goes back and over.
	var swing := {}
	if arm < 0.34:
		var k := arm / 0.34
		swing = { "arm_upper": lerpf(-165.0, 20.0, k * k), "arm_lower": lerpf(-50.0, 0.0, k), "torso": lerpf(-7.0, 6.0, k) }
	host.step(sis, delta, swing)
	sis["rig"].z_index = 300
	_pose_guards()
	top.queue_redraw()


## The guards: watching, turning to a clang, looking at it, and turning back.
func _watch(delta: float) -> void:
	for g in guards:
		var spec: Dictionary = g["spec"]
		g["time"] = float(g["time"]) - delta
		match str(g["state"]):
			"watch":
				var x := float(who["at"].x)
				if caught <= 0.0 and x > float(spec["from"]) and x < float(spec["to"]):
					seen += 1
					g["state"] = "shout"
					g["time"] = 1.3
					back_to = _retreat()
					caught = 2.4
					held = false
					game.sound.play("goblin_attack", -7.0, 0.1)
					game.sound.shout("adeline", "whoa", 1.0, true)
					host.word(Vector2(float(spec["x"]), PATH - 250.0), "Oi!", Color(1.0, 0.75, 0.6))
			"hark":
				if float(g["time"]) <= 0.0:
					g["state"] = "away"
					g["time"] = float(spec["fooled"])
			"away":
				if float(g["time"]) <= 0.0:
					g["state"] = "back"
					g["time"] = 0.5
			"back":
				if float(g["time"]) <= 0.0:
					g["state"] = "watch"
			"shout":
				if float(g["time"]) <= 0.0:
					g["state"] = "watch"
		var bright := 1.0
		var glow := 0.0
		match str(g["state"]):
			"hark":
				bright = 0.0
			"away":
				bright = 0.0
				glow = 1.0
			"back":
				bright = 0.28 + 0.14 * sin(clock * 24.0)  # the lantern swinging round again: the warning
		g["light"] = move_toward(float(g["light"]), bright, delta * 7.0)
		g["glow"] = move_toward(float(g["glow"]), glow, delta * 6.0)
	# Whatever was hit swings like a thing on a string: pulled back to rest, and dying away.
	for g in guards:
		var a := float(g["swing"])
		var v := float(g["swing_speed"])
		v += (-48.0 * a - 2.6 * v) * delta
		a += v * delta
		g["swing"] = a
		g["swing_speed"] = v
		g["thing"].rotation = a * 0.11  # it rocks on its feet


func _pose_guards() -> void:
	for i in guards.size():
		var g: Dictionary = guards[i]
		var node: Sprite2D = g["node"]
		var state := str(g["state"])
		var tex: Texture2D = art["sentry_shout" if state == "shout" else "sentry_look"]
		node.texture = tex
		node.flip_h = state == "hark" or state == "away"
		var breath := 1.0 + sin(clock * 2.1 + i * 2.0) * 0.012
		if state == "shout":
			breath = 1.0 + absf(sin(clock * 18.0)) * 0.03
		node.scale = Vector2(GOBLIN, GOBLIN * breath)
		node.offset = Vector2(0.0, -tex.get_height() / 2.0)
		node.rotation = sin(clock * 1.3 + i) * 0.012 if state == "watch" else 0.0


## The foal: fretting in the pen, then out of it with a buck.
func _show_foal() -> void:
	var pose := "stand"
	var at := Vector2(PEN_LEFT + 150.0, PEN_FOOT - 6.0)
	var lift := 0.0
	if done >= 0.7:
		# Out through the gate and down to Adeline.
		var k := clampf((done - 0.7) / 1.5, 0.0, 1.0)
		at = at.lerp(Vector2(GOAL + 104.0, PATH + 6.0), Ui.ease(k))
		pose = "buck" if (k >= 1.0 or fmod(done, 0.5) < 0.25) else "walk_1"
		lift = absf(sin(done * 8.0)) * 18.0
		foal.z_index = int(at.y) + (0 if k < 0.45 else 20)
		foal.flip_h = true
	else:
		lift = absf(sin(clock * 5.0)) * 5.0 if fmod(clock, 4.0) < 0.7 else 0.0  # a stamp now and then
	var tex: Texture2D = art[pose]
	foal.texture = tex
	foal.offset = Vector2(0.0, -tex.get_height() / 2.0)
	foal.position = at - Vector2(0.0, lift)


## The pool of lantern light on the path in front of each guard, and, while he is turned
## away, the light he throws on the thing that clanged instead.
func _draw_light() -> void:
	for g in guards:
		var spec: Dictionary = g["spec"]
		var warm := Color(1.0, 0.93, 0.5)
		var a := float(g["light"])
		if a > 0.01:
			var from := float(spec["from"])
			var to := float(spec["to"])
			var mid := Vector2((from + to) / 2.0, PATH + 8.0)
			var lamp := Vector2(float(spec["x"]) - 58.0, PATH - 190.0)
			top.draw_colored_polygon(PackedVector2Array([lamp, Vector2(from + 14.0, PATH + 6.0), Vector2(to - 14.0, PATH + 6.0)]), Color(warm.r, warm.g, warm.b, 0.3 * a))
			var pulse := 1.0 + sin(clock * 6.0) * 0.03
			for ring in 4:
				top.draw_set_transform(mid, 0.0, Vector2(1.0, 0.3))
				top.draw_circle(Vector2.ZERO, (to - from) / 2.0 * (1.0 - ring * 0.17) * pulse, Color(warm.r, warm.g, warm.b, 0.36 * a))
			top.draw_set_transform(mid, 0.0, Vector2(1.0, 0.3))
			top.draw_arc(Vector2.ZERO, (to - from) / 2.0 * pulse, 0.0, TAU, 48, Color(1.0, 0.98, 0.75, 0.9 * a), 6.0)
			top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var b := float(g["glow"])
		if b > 0.01:
			var spot: Vector2 = spec["at"] + Vector2(0.0, -float(spec["wide"]) * 0.5)
			for ring in 3:
				top.draw_circle(spot, float(spec["wide"]) * (0.95 - ring * 0.2), Color(warm.r, warm.g, warm.b, 0.13 * b))


func draw_ui(on: Control, s: Vector2) -> void:
	if host.state != "play":
		return
	if done > 0.7:
		host.banner(on, "She's out! Now run!")
	elif done > 0.0:
		host.banner(on, "The gate is only tied with rope...")
	elif caught > 0.0:
		host.banner(on, "He saw her! Back behind something, quick.")
	elif thrown == 0:
		host.banner(on, "Tap the pans beside the first goblin. A pine cone will do it!")
	elif guards.any(func(g): return str(g["state"]) == "away"):
		host.banner(on, "He's looking round. Creep past, now!")
	else:
		host.banner(on, "Clang something, then creep past while he looks.")
	for g in guards:
		var spec: Dictionary = g["spec"]
		var head: Vector2 = host.to_screen(Vector2(float(spec["x"]) + 6.0, PATH - 246.0))
		match str(g["state"]):
			"hark":
				host._text(on, head + Vector2(-8.0, 20.0), "?", 46, Color(1.0, 0.9, 0.4))
			"away":
				# How much longer he will look: a bar that runs down over his head.
				var share := clampf(float(g["time"]) / float(spec["fooled"]), 0.0, 1.0)
				var bar := Rect2(head.x - 38.0, head.y + 6.0, 76.0, 12.0)
				on.draw_rect(bar.grow(3.0), Color(0.0, 0.0, 0.0, 0.5))
				on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color(0.5, 0.95, 0.55) if share > 0.35 else Color(1.0, 0.7, 0.3))
			"back":
				host._text(on, head + Vector2(-8.0, 20.0), "!", 44, Color(1.0, 0.75, 0.35))
			"shout":
				host._text(on, head + Vector2(-8.0, 6.0), "!", 50, Color(1.0, 0.55, 0.3))
	# A ring round the thing to tap, until the first cone has been thrown, and after that
	# round whichever is beside the guard she has come to.
	var next := -1
	for i in guards.size():
		if float(who["at"].x) < float(guards[i]["spec"]["from"]) + 4.0 and str(guards[i]["state"]) == "watch":
			next = i
			break
	if next >= 0 and done <= 0.0 and caught <= 0.0 and wait <= 0.0:
		var spec: Dictionary = guards[next]["spec"]
		var at: Vector2 = host.to_screen(spec["at"] + Vector2(0.0, -float(spec["wide"]) * 0.5))
		var k: float = host.stage.scale.x
		var beat := 0.5 + 0.5 * sin(clock * 5.0)
		on.draw_arc(at, (float(spec["wide"]) * 0.62 + beat * 6.0) * k, 0.0, TAU, 48, Color(1.0, 0.95, 0.6, 0.55 + 0.35 * beat), 4.0)
	if hiding() >= 0 and not bool(who["moving"]) and caught <= 0.0 and done <= 0.0:
		var over: Vector2 = host.to_screen(Vector2(float(HIDES[hiding()][1]), PATH - 196.0))
		var bob := sin(clock * 4.0) * 3.0
		Ui.plate(on, Rect2(over.x - 46.0, over.y - 16.0 + bob, 92.0, 32.0), Color(0.2, 0.62, 0.34, 0.9))
		host._text(on, Vector2(over.x - 46.0, over.y + 7.0 + bob), "Hidden", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 92.0)
