extends Node
## The birthday party in the barn: three party games one after another, and presents.
##
##   1. Pop the balloons (scripts/mini_balloons.gd)
##   2. The pinata (scripts/mini_pinata.gd)
##   3. Trick candles on the cake, a wish, and three presents to open (scripts/mini_cake.gd)
##
## It is started from the title screen while it is the birthday (scripts/birthday.gd) and
## can be played as often as they like. Each game pays its stars every time, as the farm
## games do. The presents hold twelve stars more, once: "bday" in the save is the year
## they were last opened.

const Birthday := preload("res://scripts/birthday.gd")

const GIFT := 12
const PRESENTS := [3, 4, 5]  # what is in each of the three, adding up to the gift

var game = null
var part := 0
var active := false


func gift_due() -> bool:
	return int(game.data.get("bday", 0)) != Birthday.year()


func start() -> void:
	active = true
	game.controls.release_all()
	game.dialog.say("Merlin", [
		"Happy birthday, Adeline! Everyone is waiting in the barn.",
		"There are balloons to pop, a piñata to crack, and a cake with your name on it!",
	], func():
		game.dialog.say("Little sister", ["Happy birthday, big sister! I blew up all the balloons myself!"], func(): _play(0)))


func _play(which: int) -> void:
	part = which
	game.mini.start_story(3 + which)


## Called by the frame the games are played in when one of them is over.
func part_done(which: int, stars: int) -> void:
	game.earn(stars)
	if which < 2:
		_play(which + 1)
		return
	game.dialog.say("Adeline", ["This is the best birthday ever!"], func():
		if gift_due():
			game.data["bday"] = Birthday.year()
			game.earn(GIFT)
			game.dialog.say("Merlin", ["A whole pile of birthday stars, from all of us!"], _end)
		else:
			_end())


func _end() -> void:
	active = false
	game.mini.close()
	game.mode = "title"
	game.sound.play("fanfare", -6.0)


## Leaving half way, from the menu.
func leave() -> void:
	active = false
	game.mini.close()
	game.mode = "title"
