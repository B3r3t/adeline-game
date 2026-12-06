extends Node2D
## The birthday party, second game: the pinata.
##
## A paper donkey full of sweets hangs from the barn's roof beam on a rope and swings as a
## thing on a rope does. Adeline has the stick. Tap to swing it: if the pinata is in front
## of her just then, that is a whack, sweets rattle out, and it swings off harder than
## before, which makes the next one trickier to time. Swing while it is away at the end of
## its rope and the stick meets nothing. Seven whacks and it bursts, and the sweets that
## come down can be scooped up with a finger.

const Ui := preload("res://scripts/ui.gd")

const HOOK := Vector2(700.0, 58.0)  # where the rope is tied to the beam
const ROPE := 236.0
const PULL := 1500.0  # how hard things are pulled down
const REACH := 0.4  # how far either side of straight down the stick can still find it, in radians
const NEEDED := 7
const WORDS := ["Whack!", "Bonk!", "Thwack!", "Pow!"]
const FLOOR := 706.0
const SCOOP := 8.0  # seconds to gather the sweets in

var host = null
var game = null
var art := {}
var girl := {}
var sis := {}
var pinata: Sprite2D = null
var rope: Line2D = null
var stick: Sprite2D = null
var angle := 0.62
var spin := 0.0
var swing := 9.0  # seconds since the stick was last swung
var struck := true  # has this swing been judged yet (nothing is swung until the first tap)
var squash := 0.0
var hits := 0
var swings := 0
var sweets: Array = []
var broke := 0.0
var got := 0
var clock := 0.0


func begin() -> void:
	for name in ["pinata", "stick", "candy_1", "candy_2", "candy_3", "candy_4", "candy_5"]:
		art[name] = load("res://art/bday/%s.png" % name)
	rope = Line2D.new()
	rope.width = 5.0
	rope.default_color = Color(0.72, 0.56, 0.34)
	rope.z_index = 400
	host.stage.add_child(rope)
	pinata = Sprite2D.new()
	pinata.texture = art["pinata"]
	pinata.z_index = 401
	# Hung by the loop on its back, which is a little left of the middle of its picture.
	pinata.offset = Vector2(pinata.texture.get_width() * 0.07, pinata.texture.get_height() * 0.5 - 30.0)
	host.stage.add_child(pinata)
	girl = host.girl("res://art/adeline", Vector2(520.0, FLOOR - 14.0), 2.7)
	sis = host.girl("res://art/sister", Vector2(1040.0, FLOOR - 4.0), 2.5)
	sis["facing"] = -1
	stick = Sprite2D.new()
	stick.texture = art["stick"]
	stick.scale = Vector2(0.46, 0.46)
	stick.offset = Vector2(stick.texture.get_width() * 0.42, 0.0)  # held near the ribbon end
	stick.z_index = int(FLOOR) + 5
	host.stage.add_child(stick)
	_place()


func how() -> String:
	return "Tap to swing the stick when the piñata comes close.\nSeven good whacks and out come the sweets!"


func go() -> void:
	game.sound.shout("sister", "sister_again", 1.0, true)


func _bob() -> Vector2:
	return HOOK + Vector2(sin(angle), cos(angle)) * ROPE


func press(at: Vector2) -> void:
	if host.state != "play":
		return
	if broke > 0.0:
		_scoop(at)
		return
	if swing < 0.42:
		return
	swing = 0.0
	struck = false
	swings += 1
	game.sound.play("whoosh", -9.0, 0.1, 1.2)


func drag(at: Vector2) -> void:
	if host.state == "play" and broke > 0.0:
		_scoop(at)


func release(_at: Vector2) -> void:
	pass


func _scoop(at: Vector2) -> void:
	for sweet in sweets:
		if not sweet["taken"] and at.distance_to(sweet["at"]) < 62.0:
			sweet["taken"] = true
			got += 1
			host.burst(sweet["at"], "star", 3, Color(1.0, 0.9, 0.5))
			game.sound.play("pop", -9.0, 0.0, randf_range(1.2, 1.7))


func _sweets(amount: int, hard: float) -> void:
	var from := _bob() + Vector2(0.0, 70.0)
	for i in amount:
		var node := Sprite2D.new()
		node.texture = art["candy_%d" % (1 + randi() % 5)]
		node.scale = Vector2(0.4, 0.4)
		node.position = from
		host.stage.add_child(node)
		sweets.append({ "node": node, "at": from, "vel": Vector2(randf_range(-260.0, 260.0), -randf_range(160.0, 420.0)) * hard, "turn": randf_range(-9.0, 9.0), "floor": FLOOR + randf_range(-26.0, 30.0), "rest": false, "taken": false, "fade": 1.0 })


func _whack() -> void:
	hits += 1
	squash = 1.0
	# Off it goes, away from her and harder than it came.
	spin = absf(spin) * 0.35 + 2.3 + 0.12 * hits
	var at := _bob() + Vector2(-30.0, 60.0)
	host.burst(at, "star", 8, Color(1.0, 0.92, 0.5))
	host.word(at + Vector2(0.0, -110.0), WORDS[randi() % WORDS.size()], Color(1.0, 0.9, 0.5))
	game.sound.play("thump", -3.0, 0.1, 1.1)
	sis["hop"] = 0.3
	if hits >= NEEDED:
		broke = 0.001
		pinata.visible = false
		_sweets(24, 1.25)
		for i in 40:
			host.spark(at + Vector2(randf_range(-80.0, 80.0), randf_range(-60.0, 60.0)), "confetti")
		game.sound.play("fanfare", -6.0)
		game.sound.shout("adeline", "we_did_it", 1.0, true)
		girl["hop"] = 0.45
	else:
		_sweets(3, 1.0)
		game.sound.play("clatter", -12.0, 0.1, 1.5)


func _place() -> void:
	var bob := _bob()
	rope.points = PackedVector2Array([HOOK, bob]) if broke <= 0.0 else PackedVector2Array([HOOK, HOOK + Vector2(sin(angle), cos(angle)) * ROPE * 0.55])
	pinata.position = bob
	pinata.rotation = -angle * 0.8
	var k := 0.5 * (1.0 + 0.16 * squash * sin(squash * 14.0))
	pinata.scale = Vector2(k, k * (1.0 - 0.1 * squash))
	# The stick: held up and back, then over and down in a quarter of a second.
	var hand: Vector2 = girl["at"] + Vector2(46.0, -168.0)
	var turn := -1.9
	if swing < 0.42:
		var t := swing / 0.42
		turn = lerpf(-2.3, 0.2, Ui.ease(clampf(t / 0.45, 0.0, 1.0))) if t < 0.45 else lerpf(0.2, -1.9, Ui.ease((t - 0.45) / 0.55))
	stick.position = hand
	stick.rotation = turn


func frame(delta: float) -> void:
	clock += delta
	swing += delta
	squash = maxf(squash - delta * 2.4, 0.0)
	var playing: bool = host.state == "play"
	# The pendulum: pulled back toward straight down, losing a little each swing.
	spin += (-(PULL / ROPE) * sin(angle) - 0.3 * spin) * delta
	angle += spin * delta
	if playing and broke <= 0.0 and absf(angle) < 0.06 and absf(spin) < 1.1:
		spin = 1.25 if spin >= 0.0 else -1.25  # her sister gives it a push to keep it going
	if playing and broke <= 0.0 and swing >= 0.14 and not struck:
		struck = true
		if absf(angle) < REACH:
			_whack()
		else:
			host.word(girl["at"] + Vector2(150.0, -250.0), "Swish!", Color(0.85, 0.9, 1.0))
	for sweet in sweets:
		if sweet["taken"]:
			sweet["fade"] = maxf(float(sweet["fade"]) - delta * 5.0, 0.0)
			sweet["at"] += Vector2(0.0, -220.0) * delta
		elif not sweet["rest"]:
			sweet["vel"].y += PULL * delta
			sweet["at"] += sweet["vel"] * delta
			sweet["node"].rotation += float(sweet["turn"]) * delta
			if sweet["at"].y > float(sweet["floor"]) and sweet["vel"].y > 0.0:
				# It bounces, lower each time, and settles.
				sweet["at"].y = float(sweet["floor"])
				sweet["vel"] = Vector2(sweet["vel"].x * 0.62, -sweet["vel"].y * 0.4)
				sweet["turn"] = float(sweet["turn"]) * 0.5
				if absf(sweet["vel"].y) < 90.0:
					sweet["rest"] = true
			sweet["at"].x = clampf(sweet["at"].x, host.SAFE.position.x + 20.0, host.SAFE.end.x - 20.0)
		var node: Sprite2D = sweet["node"]
		node.position = sweet["at"]
		node.z_index = int(sweet["at"].y) + 20
		node.modulate.a = float(sweet["fade"])
	if broke > 0.0:
		broke += delta
		var all := sweets.all(func(c): return c["taken"])
		if playing and (broke > SCOOP or (all and broke > 1.5)):
			host.finish(3 if swings <= NEEDED + 2 else (2 if swings <= NEEDED + 6 else 1), "")
	var raise := {}
	if swing < 0.42:
		var t := swing / 0.42
		raise = { "arm_upper": lerpf(-150.0, -30.0, clampf(t / 0.45, 0.0, 1.0)), "arm_lower": -20.0, "torso": lerpf(-6.0, 8.0, clampf(t / 0.45, 0.0, 1.0)) }
	else:
		raise = { "arm_upper": -128.0, "arm_lower": -24.0 }
	host.step(girl, delta, raise)
	host.step(sis, delta)
	_place()


func draw_ui(on: Control, s: Vector2) -> void:
	if host.state != "play":
		return
	if broke > 0.0:
		host.banner(on, "Sweets everywhere! Scoop them up with a finger.")
	elif hits == 0:
		host.banner(on, "Tap to swing when the piñata is in front of her.")
	else:
		host.banner(on, "%d more!" % (NEEDED - hits) if NEEDED - hits > 1 else "One more!")
	var plate := Rect2(40.0, 30.0, 210.0, 56.0)
	Ui.plate(on, plate, Color(0.09, 0.11, 0.24, 0.7))
	var line := ("Sweets %d" % got) if broke > 0.0 else ("Whacks %d of %d" % [hits, NEEDED])
	host._text(on, Vector2(plate.position.x, plate.position.y + 37.0), line, 23, Color(1.0, 0.92, 0.5), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x)
