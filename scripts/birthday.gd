extends RefCounted
## Adeline's birthday. For two days in December the game throws a party: a birthday
## picture and birthday wishes on the title screen, a crown for Adeline and a party hat for
## her sister, and a party in the barn with three games and presents (scripts/party.gd).
##
## Whether it is the birthday is decided by the tablet's own date, looked at once when the
## game starts, unless the settings file says otherwise (`mode`: "auto", "on" or "off";
## there is no button for it, it is there so the party can be looked at on any other day).

const DAYS := [[12, 6], [12, 7]]  # month and day: the birthday, and the day after
const WISHES := ["Happy Birthday, Adeline!", "Happy Birthday, Macy!"]  # on the title screen, one under the other
# What the girls wear instead of their Christmas hats: the picture and how wide it sits.
const WEAR := {
	"adeline": ["res://art/bday/crown.png", 40.0],
	"sister": ["res://art/bday/party_hat.png", 38.0],
}

static var mode := "auto"
static var _seen := -1


static func on() -> bool:
	if mode == "on":
		return true
	if mode == "off":
		return false
	if _seen < 0:
		look()
	return _seen == 1


static func look() -> void:
	var today := Time.get_date_dict_from_system()
	_seen = 0
	for day in DAYS:
		if int(today["month"]) == int(day[0]) and int(today["day"]) == int(day[1]):
			_seen = 1


## The year, which is how the game knows this birthday's presents have been opened.
static func year() -> int:
	return int(Time.get_date_dict_from_system()["year"])
