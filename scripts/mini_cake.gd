extends Node2D
## The birthday party, last of all: the cake, a wish, and the presents.
##
## The candles on the cake are trick candles. Tap a flame to puff it out, and a few
## seconds later it pops alight again. Each candle only has two such tricks in it, so
## quick fingers get them all out together in the end. Then there is a wish, with her
## sister shouting for it, and the three presents beside the cake, which have been sitting
## there the whole time, may be opened one by one.

const Ui := preload("res://scripts/ui.gd")

const CAKE_AT := Vector2(468.0, 590.0)  # where the cake stands on its table
const CAKE_WIDE := 300.0
# Where each candle stands, measured from the bottom middle of the cake.
const CANDLES := [Vector2(-46.0, -318.0), Vector2(0.0, -322.0), Vector2(46.0, -318.0), Vector2(-92.0, -226.0), Vector2(92.0, -226.0)]
const CANDLE_TALL := 78.0
const TRICKS := 2  # how many times a candle relights itself
const RELIGHT := [[0.9, 2.2], [1.6, 3.2]]  # seconds before it does, the first time and the second
const GIFTS_AT := [Vector2(772.0, 716.0), Vector2(922.0, 728.0), Vector2(1070.0, 716.0)]
const GIFT_WIDE := 128.0
const TAP := 46.0

var host = null
var game = null
var art := {}
var girl := {}
var sis := {}
var candles: Array = []
var gifts: Array = []
var clock := 0.0
var out_at := -1.0  # when the last flame went out
var wished := 0.0
var opened := 0
var done := 0.0
var puffs := 0


func begin() -> void:
	for name in ["flame", "gift_open"]:
		art[name] = load("res://art/bday/%s.png" % name)
	# The table runs off the bottom of the picture: this is a close look at the cake.
	host.picture("res://art/bday/table.png", Vector2(CAKE_AT.x, CAKE_AT.y + 318.0), 440.0, 600)
	host.picture("res://art/bday/cake.png", CAKE_AT, CAKE_WIDE, 601)
	for spot in CANDLES:
		var foot: Vector2 = CAKE_AT + spot
		host.picture("res://art/bday/candle.png", foot, 15.5, 602)
		var flame := Sprite2D.new()
		flame.texture = art["flame"]
		flame.z_index = 603
		flame.position = foot + Vector2(0.0, -CANDLE_TALL - 12.0)
		host.stage.add_child(flame)
		candles.append({ "flame": flame, "at": flame.position, "lit": true, "tricks": TRICKS, "wait": 0.0, "phase": randf() * TAU, "grow": 1.0 })
	for i in GIFTS_AT.size():
		var node: Sprite2D = host.picture("res://art/bday/gift_%d.png" % (i + 1), GIFTS_AT[i], GIFT_WIDE, int(GIFTS_AT[i].y))
		gifts.append({ "node": node, "at": GIFTS_AT[i], "open": false, "shake": 0.0, "pop": 0.0 })
	girl = host.girl("res://art/adeline", Vector2(196.0, 716.0), 2.7)
	sis = host.girl("res://art/sister", Vector2(1226.0, 708.0), 2.5)
	sis["facing"] = -1


func how() -> String:
	return "Trick candles! Tap each flame to puff it out.\nGet them all out at once, then open the presents."


func go() -> void:
	pass


func press(at: Vector2) -> void:
	if host.state != "play" or done > 0.0:
		return
	if wished >= 1.6:
		for i in gifts.size():
			var g: Dictionary = gifts[i]
			if not g["open"] and at.distance_to(g["at"] + Vector2(0.0, -70.0)) < 96.0:
				_open(i)
				return
		return
	if out_at >= 0.0:
		return
	var best := -1
	var near := TAP
	for i in candles.size():
		if candles[i]["lit"]:
			var d: float = at.distance_to(candles[i]["at"] + Vector2(0.0, 8.0))
			if d < near:
				near = d
				best = i
	if best >= 0:
		_puff(best)
		return
	# A present tapped too soon gives a wobble: not yet.
	for g in gifts:
		if at.distance_to(g["at"] + Vector2(0.0, -70.0)) < 96.0:
			g["shake"] = 0.4
			game.sound.play("thump", -12.0, 0.0, 1.6)


func drag(_at: Vector2) -> void:
	pass


func release(_at: Vector2) -> void:
	pass


func _puff(i: int) -> void:
	var c: Dictionary = candles[i]
	c["lit"] = false
	c["grow"] = 0.0
	puffs += 1
	if int(c["tricks"]) > 0:
		var spell: Array = RELIGHT[TRICKS - int(c["tricks"])]
		c["wait"] = randf_range(float(spell[0]), float(spell[1]))
	for n in 3:
		host.spark(c["at"], "smoke", Color(0.9, 0.9, 0.95))
	game.sound.play("whoosh", -12.0, 0.0, 1.9)
	if candles.all(func(k): return not k["lit"]):
		out_at = clock
		wished = 0.001
		game.sound.play("chime", -4.0)
		game.sound.shout("sister", "sister_wish", 1.0, true)
		sis["hop"] = 0.45


func _open(i: int) -> void:
	var g: Dictionary = gifts[i]
	g["open"] = true
	g["pop"] = 0.0
	opened += 1
	var node: Sprite2D = g["node"]
	var tex: Texture2D = art["gift_open"]
	node.texture = tex
	var k := GIFT_WIDE * 1.2 / tex.get_width()
	node.scale = Vector2(k, k)
	node.offset = Vector2(0.0, -tex.get_height() / 2.0)
	var top: Vector2 = g["at"] + Vector2(0.0, -120.0)
	host.burst(top, "star", 12, Color(1.0, 0.9, 0.4))
	for n in 14:
		host.spark(top, "confetti")
	var inside: int = game.party.PRESENTS[i]
	host.word(top + Vector2(0.0, -50.0), ("+%d stars" % inside) if game.party.gift_due() else "Hooray!", Color(1.0, 0.92, 0.5))
	game.sound.play("fanfare" if opened == gifts.size() else "chime", -6.0)
	girl["hop"] = 0.35
	if opened == gifts.size():
		done = 0.001


func frame(delta: float) -> void:
	clock += delta
	var playing: bool = host.state == "play"
	for c in candles:
		c["grow"] = move_toward(float(c["grow"]), 1.0 if c["lit"] else 0.0, delta * 6.0)
		if playing and not c["lit"] and out_at < 0.0 and int(c["tricks"]) > 0:
			c["wait"] = float(c["wait"]) - delta
			if float(c["wait"]) <= 0.0:
				# Pop! It is alight again.
				c["lit"] = true
				c["tricks"] = int(c["tricks"]) - 1
				host.burst(c["at"], "star", 4, Color(1.0, 0.85, 0.4))
				game.sound.play("pop", -10.0, 0.0, 1.6)
		var flame: Sprite2D = c["flame"]
		var flick := 1.0 + 0.1 * sin(clock * 17.0 + float(c["phase"])) + 0.06 * sin(clock * 29.0 + float(c["phase"]) * 2.0)
		var k := 0.42 * float(c["grow"])
		flame.scale = Vector2(k * (2.0 - flick), k * flick)
		flame.offset = Vector2(0.0, -flame.texture.get_height() * 0.5 + 54.0)
		flame.position = c["at"] + Vector2(0.0, 20.0)
		flame.rotation = sin(clock * 6.0 + float(c["phase"])) * 0.07
		flame.visible = float(c["grow"]) > 0.02
	if wished > 0.0:
		wished += delta
		if wished < 1.6 and randf() < delta * 22.0:
			host.spark(CAKE_AT + Vector2(randf_range(-150.0, 150.0), randf_range(-420.0, -200.0)), "star", Color(1.0, 0.95, 0.6))
	for g in gifts:
		var node: Sprite2D = g["node"]
		g["shake"] = maxf(float(g["shake"]) - delta, 0.0)
		g["pop"] = minf(float(g["pop"]) + delta, 1.0)
		node.rotation = sin(float(g["shake"]) * 40.0) * 0.1 * float(g["shake"]) * 2.5
		var lift := 0.0
		if wished >= 1.6 and not g["open"]:
			lift = absf(sin(clock * 5.0 + float(g["at"].x) * 0.01)) * 10.0  # ready: they bounce to be opened
		node.position = g["at"] - Vector2(0.0, lift)
	if done > 0.0:
		done += delta
		if done > 1.8:
			# How quick the candles were is what the stars are for.
			host.finish(3 if out_at < 14.0 else (2 if out_at < 24.0 else 1), "")
	host.step(girl, delta)
	host.step(sis, delta)


func draw_ui(on: Control, s: Vector2) -> void:
	if host.state != "play":
		return
	if done > 0.0:
		host.banner(on, "Happy birthday, Adeline!")
	elif wished >= 1.6:
		host.banner(on, "Now the presents! Tap each one to open it.")
	elif wished > 0.0:
		host.banner(on, "Make a wish!")
	elif puffs == 0:
		host.banner(on, "Tap a flame to puff it out.")
	else:
		host.banner(on, "Trick candles! Get them all out at once.")
