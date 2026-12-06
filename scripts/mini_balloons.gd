extends Node2D
## The birthday party, first game: pop the balloons.
##
## Balloons float up through the barn, swaying as they go, for three quarters of a minute.
## Tap one to pop it. A gold star balloon counts for three. A pop gives the balloons near
## it a shove, so a quick finger can send a whole bunch drifting. They come faster as the
## time runs down, and whatever is left at the end goes off in a string of pops.

const Ui := preload("res://scripts/ui.gd")

const TIME := 45.0
const GOALS := [12, 24, 36]  # points for one, two and three stars
const COLOURS := [Color("ff5a6e"), Color("ff9a3c"), Color("ffe14d"), Color("5fd068"), Color("4db8ff"), Color("b36bff"), Color("ff7ad9")]
const LIFT := [95.0, 150.0]  # how fast they rise, slowest to fastest
const SHOVE := 150.0

var host = null
var game = null
var art := {}
var balloons: Array = []
var bursts: Array = []
var girl := {}
var sis := {}
var left := TIME
var next := 0.3
var score := 0
var clock := 0.0
var over := 0.0
var chain := 0.0


func begin() -> void:
	for name in ["balloon", "star_balloon", "pop"]:
		art[name] = load("res://art/bday/%s.png" % name)
	girl = host.girl("res://art/adeline", Vector2(150.0, 706.0), 2.6)
	sis = host.girl("res://art/sister", Vector2(1196.0, 708.0), 2.5)
	sis["facing"] = -1


func how() -> String:
	return "Tap the balloons to pop them!\nA gold star balloon counts for three."


func go() -> void:
	game.sound.shout("sister", "sister_whee", 1.0, true)


func _add() -> void:
	var gold := randf() < 0.15
	var node := Sprite2D.new()
	node.texture = art["star_balloon" if gold else "balloon"]
	var size := randf_range(0.36, 0.5)
	node.scale = Vector2(size, size)
	if not gold:
		node.modulate = COLOURS[randi() % COLOURS.size()]
	node.z_index = 900
	var line := Line2D.new()
	line.width = 2.5
	line.default_color = Color(1.0, 1.0, 1.0, 0.75)
	line.z_index = 899
	host.stage.add_child(line)
	host.stage.add_child(node)
	var quick := 1.0 + 0.4 * (1.0 - left / TIME)
	var at := Vector2(randf_range(host.SAFE.position.x + 50.0, host.SAFE.end.x - 50.0), 830.0)
	balloons.append({ "node": node, "line": line, "at": at, "vel": Vector2(0.0, -randf_range(LIFT[0], LIFT[1]) * quick), "size": size, "gold": gold, "phase": randf() * TAU })


## The middle of a balloon, and how far from it a touch still counts.
func _reach(b: Dictionary) -> float:
	return float(b["node"].texture.get_width()) * float(b["size"]) * 0.5 + 22.0


func press(at: Vector2) -> void:
	if host.state != "play" or over > 0.0:
		return
	var best := -1
	var near := 9999.0
	for i in balloons.size():
		var d: float = at.distance_to(balloons[i]["at"])
		if d < _reach(balloons[i]) and d < near:
			near = d
			best = i
	if best >= 0:
		_pop(best, true)


func drag(_at: Vector2) -> void:
	pass


func release(_at: Vector2) -> void:
	pass


func _pop(i: int, counted: bool) -> void:
	var b: Dictionary = balloons[i]
	var at: Vector2 = b["at"]
	var colour: Color = Color(1.0, 0.85, 0.3) if b["gold"] else b["node"].modulate
	if counted:
		score += 3 if b["gold"] else 1
		if b["gold"]:
			host.word(at + Vector2(0.0, -40.0), "+3", Color(1.0, 0.9, 0.4))
		var cheer: Dictionary = girl if randf() < 0.5 else sis
		cheer["hop"] = 0.3
	var puff := Sprite2D.new()
	puff.texture = art["pop"]
	puff.position = at
	puff.scale = Vector2(0.12, 0.12)
	puff.modulate = colour.lerp(Color.WHITE, 0.6)
	puff.z_index = 950
	host.stage.add_child(puff)
	bursts.append({ "node": puff, "age": 0.0, "to": float(b["size"]) * 0.75 })
	host.burst(at, "confetti", 8, colour)
	game.sound.play("pop", -5.0, 0.0, randf_range(0.85, 1.35))
	# The ones nearby are shoved away by it.
	for other in balloons:
		if other == b:
			continue
		var gap: Vector2 = other["at"] - at
		if gap.length() < 210.0:
			other["vel"] += gap.normalized() * SHOVE * (1.0 - gap.length() / 210.0)
	b["node"].queue_free()
	b["line"].queue_free()
	balloons.remove_at(i)


func frame(delta: float) -> void:
	clock += delta
	var playing: bool = host.state == "play"
	if playing and over <= 0.0:
		left -= delta
		next -= delta
		if next <= 0.0:
			next = lerpf(0.36, 0.62, clampf(left / TIME, 0.0, 1.0))
			_add()
		if left <= 0.0:
			over = 0.001
	if over > 0.0:
		# Time is up: the rest go off one after another.
		over += delta
		chain -= delta
		if chain <= 0.0 and not balloons.is_empty():
			chain = 0.07
			_pop(0, false)
		if over > 1.6 and balloons.is_empty():
			host.finish(3 if score >= GOALS[2] else (2 if score >= GOALS[1] else 1), "")
	for b in balloons:
		# Lift, a slow sway from side to side, and any shove dying away.
		b["vel"].x = move_toward(b["vel"].x, 0.0, 140.0 * delta)
		b["at"] += Vector2(b["vel"].x + sin(clock * 1.3 + float(b["phase"])) * 26.0, b["vel"].y) * delta
		b["at"].x = clampf(b["at"].x, host.SAFE.position.x + 10.0, host.SAFE.end.x - 10.0)
		var node: Sprite2D = b["node"]
		node.position = b["at"]
		node.rotation = sin(clock * 1.6 + float(b["phase"])) * 0.09 + clampf(b["vel"].x * 0.002, -0.3, 0.3)
		var knot: Vector2 = b["at"] + Vector2(0.0, node.texture.get_height() * float(b["size"]) * 0.5).rotated(node.rotation)
		var tail := sin(clock * 2.2 + float(b["phase"])) * 9.0
		b["line"].points = PackedVector2Array([knot, knot + Vector2(tail * 0.5, 26.0), knot + Vector2(-tail, 54.0), knot + Vector2(tail * 0.6, 80.0)])
	for i in range(balloons.size() - 1, -1, -1):
		if balloons[i]["at"].y < -140.0:
			balloons[i]["node"].queue_free()
			balloons[i]["line"].queue_free()
			balloons.remove_at(i)
	for burst in bursts:
		burst["age"] = float(burst["age"]) + delta
		var k := clampf(float(burst["age"]) / 0.22, 0.0, 1.0)
		burst["node"].scale = Vector2.ONE * lerpf(0.12, float(burst["to"]), Ui.ease(k))
		burst["node"].modulate.a = 1.0 - k * k
		if k >= 1.0:
			burst["node"].queue_free()
	bursts = bursts.filter(func(p): return float(p["age"]) < 0.22)
	host.step(girl, delta)
	host.step(sis, delta)


func draw_ui(on: Control, s: Vector2) -> void:
	if host.state != "play":
		return
	host.banner(on, "Pop the balloons! Gold stars count for three." if over <= 0.0 else "Time's up!")
	var plate := Rect2(40.0, 30.0, 190.0, 56.0)
	Ui.plate(on, plate, Color(0.09, 0.11, 0.24, 0.7))
	host._text(on, Vector2(plate.position.x, plate.position.y + 38.0), "Popped %d" % score, 26, Color(1.0, 0.92, 0.5), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x)
	# The time left, as a ribbon that runs down.
	var bar := Rect2(s.x / 2.0 - 180.0, 92.0, 360.0, 12.0)
	on.draw_rect(bar.grow(3.0), Color(0.0, 0.0, 0.0, 0.4))
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(left / TIME, 0.0, 1.0), bar.size.y)), Color(1.0, 0.5, 0.75) if left > 8.0 else Color(1.0, 0.75, 0.3))
