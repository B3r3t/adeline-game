extends Node
## Mission 5, the rescue of Spirit's foal.
##
## When the foal is all grown up, Adeline takes her out to the meadow to run. She runs a
## little too far, to the edge of the dark wood, and the goblins throw a net over her and
## cart her off. That much is a short film (scripts/cutscene.gd). Getting her back is the
## mission, and it takes both sisters. It has three parts, each harder than the last:
##
##   1. The chase. Adeline on Spirit and her sister on the pony gallop after the cart,
##      jumping what is in the way and the turnips the goblins throw (scripts/ride.gd).
##   2. The camp. Her sister throws pine cones from a tree to make the guards look round
##      while Adeline creeps past them to the pen (scripts/mini_camp.gd).
##   3. The ride home, with the foal running free and the goblins coming after.
##
## In the save, "m5" is "locked" until the day in the meadow, then "active" until she is
## home and "done" after, and "m5_part" is the part reached, so leaving half way loses
## nothing. While it is "active" the foal's place in the stable is empty. Once it is done
## she is home for good, and the mission can be played again from Merlin's list just for
## the fun of it: a second go keeps nothing and pays nothing.

const Season := preload("res://scripts/season.gd")

const REWARD := 10  # stars for the purse when she is home
const GROWN := 10  # the days of care that make the foal a grown horse (scripts/foal.gd)
const FILMS := ["res://video/capture.ogv", "res://video/capture_x.ogv"]  # summer, and snow at Christmas

var game = null
var replay := false  # being played again, or shown: nothing is kept and nothing is paid
var part := 0
var won := 0  # stars for the part just played
var playing := false  # true from the film until she is home or the mission is put down


func state() -> String:
	return str(game.data.get("m5", "locked"))


func foal_name() -> String:
	var name := str(game.data["foal"]["name"])
	return name if name != "" else "the foal"


## Is the foal with the goblins just now? Then her place in the stable is empty.
func away() -> bool:
	return state() == "active"


## Is she grown, and still waiting for her day in the meadow?
func ready_for_meadow() -> bool:
	var kept: Dictionary = game.data["foal"]
	if game.data["m2"] == "active" or game.data["m3"] == "active":
		return false  # one adventure out on the island at a time
	return state() == "locked" and str(kept["name"]) != "" and int(kept["seen"]) >= GROWN


## The line for Merlin's list of missions.
func row() -> Dictionary:
	var busy: bool = game.data["m2"] == "active" or game.data["m3"] == "active"
	match state():
		"active":
			return { "id": "m5", "label": "Saving %s" % foal_name(), "status": "Active", "enabled": not busy }
		"done":
			return { "id": "m5", "label": "Saving %s" % foal_name(), "status": "Play again", "enabled": not busy }
	return { "id": "m5", "label": "A day in the meadow", "status": "Locked", "enabled": false }


## Picked from Merlin's list: on from where it was left, or the whole of it again.
func picked() -> void:
	if state() == "active":
		replay = false
		playing = true
		part = clampi(int(game.data.get("m5_part", 0)), 0, 2)
		game.dialog.say("Merlin", ["Ride fast, both of you, and stay on their trail!"], func(): _play(part))
	elif state() == "done":
		replay = true
		_film()


## From the stable: out to the meadow with her.
func meadow() -> void:
	replay = false
	game.leave_place()
	_film()


## Shows the whole mission without touching what is saved: for a grown-up to look at.
func preview() -> void:
	replay = true
	_film()


func _film() -> void:
	playing = true
	game.controls.release_all()
	game.cutscene.play(FILMS[1 if Season.festive() else 0], _after_film)


func _after_film() -> void:
	part = 0
	if not replay:
		game.data["m5"] = "active"
		game.data["m5_part"] = 0
		game._save()
	game.mode = "play"
	game.dialog.say("", ["The goblins rattled away into the wood with %s shut in a cage." % foal_name()], func():
		game.dialog.say("Adeline", ["The goblins have taken her! I have to get her back."], func():
			game.dialog.say("Little sister", ["I'm coming too! Two sisters are better than one."], func():
				game.dialog.say("Merlin", [
					"Their cart is heading for the goblin camp in the woods.",
					"Ride fast, both of you, and stay on their trail!",
				], func(): _play(0)))))


func _play(which: int) -> void:
	part = which
	won = 0
	game.controls.release_all()
	game.mini.close()
	match which:
		0:
			game.start_story_ride(0)
		1:
			game._place_player()
			game.mini.start_story(2)
		2:
			game.start_story_ride(1)


## Called by the riding course when the camp gate, or home, is reached.
func ride_finished(_story: int, stars: int) -> void:
	won = stars
	if not replay:
		game.earn(stars)
	else:
		game.earned = 0
	game.sound.play("fanfare" if part == 2 else "chime", -5.0)
	if part == 2:
		game.sound.shout("adeline", "we_did_it", 1.0, true)


## The tap that follows the stars at the end of a ride.
func ride_next() -> void:
	if part == 0:
		_keep(1)
		game.dialog.say("", ["The cart rolled in through the gate of the goblin camp, and the gate shut behind it."], func():
			game.dialog.say("Adeline", ["They have shut her in their camp. We will never get past all those guards."], func():
				game.dialog.say("Little sister", ["I can climb that big tree and throw pine cones. When they look away, you sneak!"], func(): _play(1))))
	else:
		_home()


## Called by the frame the camp is played in, when the foal is out of the pen.
func camp_done(stars: int) -> void:
	won = stars
	if not replay:
		game.earn(stars)
	_keep(2)
	game.dialog.say("Little sister", ["You did it! Quick, before they see!"], func():
		game.dialog.say("", ["CLANG! The gate of the pen banged shut behind them, and every goblin in the camp sat up."], func():
			game.dialog.say("Adeline", ["Ride! Ride for home!"], func(): _play(2))))


func _keep(reached: int) -> void:
	if not replay:
		game.data["m5_part"] = reached
		game._save()


func _home() -> void:
	var first := not replay
	if first:
		game.data["m5"] = "done"
		game.data["m5_part"] = 0
		game.earn(REWARD)
	var words := ["Home safe, every one of you. That is what sisters are for."]
	if first:
		words.append("Ten stars for the pair of you!")
	game.dialog.say("Merlin", words, func():
		game.dialog.say("Adeline", ["She is home. And she is never going out of my sight again."], func():
			game.dialog.say("Little sister", ["We make a good team."], func():
				playing = false
				replay = false
				game._place_player()
				game.mode = "play"
				game.toast(("Mission complete: Saving %s" % foal_name()) if first else ("%s is safe in the stable." % foal_name())))))


## Putting the mission down from the menu: back to the island, the part reached is kept.
func leave() -> void:
	playing = false
	replay = false
	game.mini.close()
	game._place_player()
	game.mode = "play"
