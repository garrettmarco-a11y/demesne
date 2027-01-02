extends RefCounted
## Every balance number written out a second time, so that no value changes
## unnoticed. Whoever tunes a number in balance.gd changes it here too.

## A Script variable, because GDScript lets no class constant call Script methods.
var balance: Script = preload("res://scripts/sim/balance.gd")

const EXPECTED := {
	# hub/specs/lord-and-actions.md, section 10
	"ATTRIBUTE_START": 5,
	"ATTRIBUTE_MIN": 0,
	"ATTRIBUTE_MAX": 10,
	"BLOOD_START": 2,
	"BLOOD_MIN": 0,
	"BLOOD_MAX": 5,
	"BLOOD_HUNGRY_FROM": 1,
	"BLOOD_SATIATED_FROM": 3,
	"TETHER_START": 7,
	"TETHER_MIN": 0,
	"TETHER_MAX": 10,
	"ROLL_MAX": 100,
	"CHANCE_MIN": 5,
	"CHANCE_MAX": 95,
	"HUNT_BASE": 40,
	"HUNT_PER_BODY": 5,
	"HUNT_GENTLE_BLOOD": 1,
	"HUNT_KILL_BLOOD": 3,
	"HUNT_KILL_SUSPICION": 2,
	"HUNT_KILL_PEOPLE": 1,
	"HUNT_FAIL_SUSPICION": 1,
	"KILL_TETHER_LOSS": 1,
	"KILL_TETHER_ALWAYS_ABOVE": 4,
	"KILL_TETHER_LOW_CHANCE": 25,
	"STUDY_BASE": 40,
	"STUDY_PER_MIND": 4,
	"STUDY_CAP": 70,
	"STUDY_GAIN": 1,
	"MEDITATE_BASE": 50,
	"MEDITATE_PER_SOUL": 5,
	"MEDITATE_CAP": 80,
	"MEDITATE_GAIN": 1,
	"MEDITATE_TETHER_LIMIT": 7,
	"MOON_BLOOD_LOSS": 1,
	"STARVING_TETHER_CHANCE": 10,
	"STARVING_TETHER_LOSS": 1,
	# hub/specs/provinces.md, section 9
	"GRIP_NEEDED_BASE": 3,
	"GRIP_NEEDED_PER_DEFENCE": 2,
	"GRIP_ABOVE_NEEDED_MAX": 3,
	"GRIP_MIN": 0,
	"BIND_CHANCE_BASE": 20,
	"BIND_CHANCE_PER_ATTRIBUTE": 5,
	"BIND_CHANCE_PER_DEFENCE": 5,
	"BIND_LOW_TETHER": 3,
	"BIND_LOW_TETHER_FEAR": 10,
	"BIND_LOW_TETHER_BARGAIN": -10,
	"BIND_FEAR_GRIP": 2,
	"BIND_FEAR_SUSPICION": 2,
	"BIND_BARGAIN_GRIP": 1,
	"BIND_BARGAIN_COST": 2,
	"BIND_AWE_GRIP": 2,
	"BIND_AWE_BLOOD_COST": 1,
	"BIND_AWE_FAIL_SUSPICION": 1,
	"INCOME_PEOPLE_FREE": 100,
	"INCOME_PEOPLE_STEP": 50,
	"INCOME_PER_STEP": 1,
	"PEOPLE_START": 100,
	"PEOPLE_MIN": 1,
	"PEOPLE_MAX": 1000000000,
	"GROWTH_PERCENT": 5,
	"GROWTH_MONTHS": 12,
	# hub/specs/suspicion-and-hunters.md, section 5
	"SUSPICION_MIN": 0,
	"SUSPICION_MAX": 10,
	"FADE_EVERY_MOONS": 3,
	"FADE_AMOUNT": 1,
	"RUMOUR_CHANCE_PER_PROVINCE": 15,
	"RUMOUR_FREE_PROVINCES": 1,
	"RUMOUR_GAIN": 1,
	"HUNTERS_COME_AT": 10,
	"HUNTERS_BASE": 30,
	"HUNTERS_PER_ATTRIBUTE": 5,
	"HUNTERS_PER_FORTIFICATION": 10,
	"HUNTERS_WOUNDED_PENALTY": 10,
	"HUNTERS_SUSPICION_AFTER": 5,
	"HUNTERS_BLOOD_LOSS": 2,
	"FORTIFY_IRON_COST": 6,
	"FORTIFY_GAIN": 1,
	"FORTIFICATION_MAX": 3,
	"BOUNTY_FOOD_COST": 3,
	"BOUNTY_SUSPICION_LOSS": 3,
	# hub/specs/stillness.md, section 9
	"STILLNESS_LENGTHS": [12000, 600, 60, 12, 6, 3, 1, 1, 1, 1, 1],
	"STILLNESS_STARVING_LIMIT": 3,
	"STILLNESS_GRIP_EVERY": 24,
	"STILLNESS_GRIP_LOSS": 1,
	"STILLNESS_BLOOD_EVERY": 7,
	"STILLNESS_BLOOD_LOSS": 1,
	"STILLNESS_FOUND_PER_SUSPICION": 1,
	"STILLNESS_DEFENCE_BASE": 40,
	"STILLNESS_DEFENCE_PER_FORTIFICATION": 10,
	"WAKING_BLOOD_LOSS": 1,
	# hub/specs/events.md, E14
	"EVENT_CHECK_BASE": 40,
	"EVENT_CHECK_PER_ATTRIBUTE": 5,
	# For hub/specs/time-and-moon.md
	"START_YEAR": 986,
	"START_MONTH": 6,
	"ACTIONS_PER_MOON": 3,
	"WAKING_MOONS_LIMIT": 36,
	"IRON_START": 0,
	"FOOD_START": 0,
	"FORTIFICATION_START": 0,
}


func test_every_constant() -> String:
	return _problems(balance.get_script_constant_map())


func test_problems_name_the_constant() -> String:
	var good: Dictionary = balance.get_script_constant_map().duplicate(true)
	var missing := good.duplicate(true)
	missing.erase("HUNT_BASE")
	var broken := {"missing": missing}
	for value in [41, 40.0, "40", null]:
		var changed := good.duplicate(true)
		changed["HUNT_BASE"] = value
		broken["value %s" % var_to_str(value)] = changed
	for label in broken:
		if not _problems(broken[label]).contains("HUNT_BASE"):
			return "HUNT_BASE with %s was not reported" % label
	for value in [[12000], [12000.0, 600, 60, 12, 6, 3, 1, 1, 1, 1, 1], 1]:
		var changed := good.duplicate(true)
		changed["STILLNESS_LENGTHS"] = value
		if not _problems(changed).contains("STILLNESS_LENGTHS"):
			return "STILLNESS_LENGTHS with %s was not reported" % str(value)
	return ""


func test_no_chance_certain() -> String:
	if balance.get_script_constant_map().has("CHANCE_CERTAIN"):
		return "CHANCE_CERTAIN exists; an action without a roll has the chance -1"
	return ""


func test_stillness_has_a_length_for_every_tether() -> String:
	var lengths = balance.get_script_constant_map().get("STILLNESS_LENGTHS")
	if not lengths is Array:
		return "STILLNESS_LENGTHS is not an array"
	return "" if lengths.size() == 11 else "STILLNESS_LENGTHS has %d entries, not 11" % lengths.size()


func test_constants_only() -> String:
	if balance.get_instance_base_type() != "RefCounted":
		return "SimBalance is not a RefCounted"
	if balance.get_global_name() != "SimBalance":
		return "the class is not called SimBalance"
	if not balance.get_script_method_list().is_empty():
		return "SimBalance has a function: %s" % balance.get_script_method_list()[0]["name"]
	return ""


## Every difference between the constants given and EXPECTED, or "".
func _problems(constants: Dictionary) -> String:
	var problems: PackedStringArray = []
	for constant: String in EXPECTED:
		var expected = EXPECTED[constant]
		if not constants.has(constant):
			problems.append("%s is missing" % constant)
			continue
		var actual = constants[constant]
		# Types first: 5.0 == 5 is true.
		if typeof(actual) != typeof(expected):
			problems.append("%s is a %s, not a %s" % [
				constant, type_string(typeof(actual)), type_string(typeof(expected))])
		elif actual is Array and not actual.all(func(item): return item is int):
			problems.append("%s has an entry that is not a whole number" % constant)
		elif actual != expected:
			problems.append("%s is %s, not %s" % [constant, str(actual), str(expected)])
	return "; ".join(problems)
