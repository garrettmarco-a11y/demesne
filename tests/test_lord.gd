extends RefCounted
## SimLord: the tests of hub/specs/lord-and-actions.md section 11 that need no
## engine (their numbers are in the names), and wounds and waking.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const LORD_PATH := "res://scripts/sim/lord.gd"
const ATTRIBUTES := ["body", "mind", "soul"]
const FIELDS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed",
]
const START := {
	"body": 5, "mind": 5, "soul": 5, "blood": 2, "tether": 7,
	"wounded": false, "starving_moons": 0, "destroyed": false,
}


func test_01_starting_values() -> String:
	var entries := []
	var lord := _lord({
		"body": 1, "mind": 2, "soul": 3, "blood": 4, "tether": 6,
		"wounded": true, "starving_moons": 2, "destroyed": true,
	}, entries)
	lord.start_game()
	if not entries.is_empty():
		return "start_game logged %s" % [entries]
	return _differs(_state(lord), START)


func test_02_names_of_blood() -> String:
	var names := ["starving", "hungry", "hungry", "satiated", "satiated", "satiated"]
	for blood in names.size():
		var found := _lord({"blood": blood}).blood_state()
		if found != names[blood]:
			return "Blood %d is %s" % [blood, found]
	return ""


func test_03_upper_limits() -> String:
	for what: String in ["body", "mind", "soul", "tether", "blood"]:
		var most := 5 if what == "blood" else 10
		var error := _check_limit(what, most - 1, 3, most, 1)
		if error != "":
			return error
	return ""


func test_04_lower_limits() -> String:
	for what: String in ["body", "mind", "soul", "tether", "blood"]:
		var error := _check_limit(what, 1, -2, 0, -1)
		if error != "":
			return error
	return ""


func test_06_parts_add_up() -> String:
	for value: int in [0, 5, 8, 10]:
		var lord := _lord({"body": value, "mind": value, "soul": value})
		for found: Dictionary in [lord.hunt_chance(), lord.study_chance(), lord.meditate_chance()]:
			var sum := 0
			for part: Dictionary in found["parts"]:
				sum += part["value"]
			if sum != found["chance"] or sum < 5 or sum > 95:
				return "attributes %d: %s" % [value, found]
	return ""


func test_07_general_limits() -> String:
	var low := _parts([["Base", 20], ["A", 25], ["B", -75]])
	var high := _parts([["Base", 60], ["A", 50]])
	var low_before := low.duplicate(true)
	var high_before := high.duplicate(true)
	var error := _differs(SimLord.work_out_chance(low), {
		"chance": 5, "parts": low_before + _parts([["At least 5", 35]]),
	})
	if error == "":
		error = _differs(SimLord.work_out_chance(high), {
			"chance": 95, "parts": high_before + _parts([["At most 95", -15]]),
		})
	if error == "" and (low != low_before or high != high_before):
		error = "the array given was changed"
	return error


func test_09_starting_chances() -> String:
	var lord := _lord()
	for tether: int in [7, 6]:
		lord.tether = tether
		var error := _differs(lord.hunt_chance(), _chance(65, [["Base", 40], ["Body 5", 25]]))
		if error == "":
			error = _differs(lord.study_chance(), _chance(60, [["Base", 40], ["Mind 5", 20]]))
		if error == "":
			error = _differs(lord.meditate_chance(), _chance(75, [["Base", 50], ["Soul 5", 25]]))
		if error != "":
			return error
	return ""


func test_10_study_cap() -> String:
	var error := _differs(
		_lord({"mind": 7}).study_chance(), _chance(68, [["Base", 40], ["Mind 7", 28]])
	)
	if error == "":
		error = _differs(
			_lord({"mind": 8}).study_chance(),
			_chance(70, [["Base", 40], ["Mind 8", 32], ["At most 70", -2]])
		)
	if error == "":
		error = _differs(
			_lord({"mind": 10}).study_chance(),
			_chance(70, [["Base", 40], ["Mind 10", 40], ["At most 70", -10]])
		)
	return error


func test_11_meditate_cap() -> String:
	var error := _differs(
		_lord({"soul": 6}).meditate_chance(), _chance(80, [["Base", 50], ["Soul 6", 30]])
	)
	if error == "":
		error = _differs(
			_lord({"soul": 7}).meditate_chance(),
			_chance(80, [["Base", 50], ["Soul 7", 35], ["At most 80", -5]])
		)
	if error == "":
		error = _differs(
			_lord({"soul": 10}).meditate_chance(),
			_chance(80, [["Base", 50], ["Soul 10", 50], ["At most 80", -20]])
		)
	return error


func test_25_study_works() -> String:
	for attribute: String in ATTRIBUTES:
		var call_study := func(lord: SimLord, rng: RandomNumberGenerator) -> bool:
			return lord.study(attribute, rng)
		var error := _run({}, call_study, [[60, 60]], {attribute: 6}, [
			_roll(60, 60, true, "study"), _change(attribute, 1, 6, "study"),
		], true)
		if error == "":
			error = _run({}, call_study, [[61, 61]], {}, [_roll(60, 61, false, "study")], false)
		if error != "":
			return "%s: %s" % [attribute, error]
	return ""


func test_27_study_from_9() -> String:
	var rng := Helper.rng_for([[1, 70]])
	var used := rng.seed
	var lord := _lord({"mind": 9})
	if not lord.study("mind", rng) or not Helper.made_draws(rng, used, 1):
		return "study failed, or did not draw once"
	return _differs(_state(lord), _with({"mind": 10}))


func test_28_meditate_works() -> String:
	var call_meditate := func(lord: SimLord, rng: RandomNumberGenerator) -> bool:
		return lord.meditate(rng)
	var error := _run({"tether": 6}, call_meditate, [[75, 75]], {"tether": 7}, [
		_roll(75, 75, true, "meditate"), _change("tether", 1, 7, "meditate"),
	], true)
	if error == "":
		error = _run({"tether": 6}, call_meditate, [[76, 76]], {}, [
			_roll(75, 76, false, "meditate"),
		], false)
	return error


func test_32_end_of_moon_fed() -> String:
	var error := _run({"blood": 2, "starving_moons": 2}, _hunger, [], {
		"blood": 1, "starving_moons": 0,
	}, [_change("blood", -1, 1, "moon_end"), _change("starving_moons", -2, 0, "moon_end")])
	if error == "":
		# A count that was 0 and stays 0 has no entry.
		error = _run({}, _hunger, [], {"blood": 1}, [_change("blood", -1, 1, "moon_end")])
	return error


func test_33_end_of_moon_starving() -> String:
	# The same lord twice, so that the count goes on from 1 to 2.
	var entries := []
	var lord := _lord({"blood": 1}, entries)
	var rng := Helper.rng_for([[11, 100], [11, 100]])
	var used := rng.seed
	for moon: int in [1, 2]:
		lord.end_moon_hunger(rng)
		var error := _differs(_state(lord), _with({"blood": 0, "starving_moons": moon}))
		if error != "":
			return error
		if not Helper.made_draws(rng, used, moon):
			return "not one draw in moon %d" % moon
	if entries.size() != 5:
		return "entries are %s" % [entries]
	return _differs(entries, [
		_change("blood", -1, 0, "moon_end"),
		_change("starving_moons", 1, 1, "moon_end"),
		_roll(10, entries[2].get("roll"), false, "moon_end"),
		_change("starving_moons", 1, 2, "moon_end"),
		_roll(10, entries[4].get("roll"), false, "moon_end"),
	])


func test_34_hunger_and_tether() -> String:
	var error := _run({"blood": 0}, _hunger, [[10, 10]], {"tether": 6, "starving_moons": 1}, [
		_change("starving_moons", 1, 1, "moon_end"),
		_roll(10, 10, true, "moon_end"),
		_change("tether", -1, 6, "moon_end"),
	])
	if error == "":
		error = _run({"blood": 0}, _hunger, [[11, 11]], {"starving_moons": 1}, [
			_change("starving_moons", 1, 1, "moon_end"),
			_roll(10, 11, false, "moon_end"),
		])
	return error


func test_35_hunger_at_tether_1() -> String:
	var error := _run({"blood": 0, "tether": 1}, _hunger, [[10, 10]], {
		"tether": 0, "starving_moons": 1,
	}, [
		_change("starving_moons", 1, 1, "moon_end"),
		_roll(10, 10, true, "moon_end"),
		_change("tether", -1, 0, "moon_end"),
	])
	if error == "":
		# At Tether 0 there is nothing to lose and nothing is drawn.
		error = _run({"blood": 0, "tether": 0}, _hunger, [], {"starving_moons": 1}, [
			_change("starving_moons", 1, 1, "moon_end"),
		])
	return error


func test_kill_costs_tether_above_4() -> String:
	for tether: int in [7, 5]:
		var error := _run({"tether": tether}, _kill, [], {"tether": tether - 1}, [
			_change("tether", -1, tether - 1, "hunt_kill"),
		])
		if error != "":
			return "Tether %d: %s" % [tether, error]
	return ""


func test_kill_may_cost_tether_from_4_down() -> String:
	for tether: int in [4, 1]:
		var error := _run({"tether": tether}, _kill, [[25, 25]], {"tether": tether - 1}, [
			_roll(25, 25, true, "hunt_kill"),
			_change("tether", -1, tether - 1, "hunt_kill"),
		])
		if error == "":
			error = _run({"tether": tether}, _kill, [[26, 26]], {}, [
				_roll(25, 26, false, "hunt_kill"),
			])
		if error != "":
			return "Tether %d: %s" % [tether, error]
	return ""


func test_kill_at_tether_0() -> String:
	return _run({"tether": 0}, _kill, [], {}, [])


func test_wounds() -> String:
	var entries := []
	var lord := _lord({}, entries)
	lord.wound("hunters")
	var error := _differs(_state(lord), _with({"wounded": true}))
	if error == "":
		error = _differs(entries, [_change("wounded", 1, 1, "hunters")])
	if error != "":
		return "first: %s" % error
	entries.clear()
	lord.wound("pecheneg_riders")
	error = _differs(_state(lord), _with({"wounded": true, "destroyed": true}))
	if error == "":
		error = _differs(entries, [_change("destroyed", 1, 1, "pecheneg_riders")])
	return "" if error == "" else "second: %s" % error


func test_waking() -> String:
	var undisturbed := func(lord: SimLord, _rng: RandomNumberGenerator) -> void: lord.wake(true)
	var found := func(lord: SimLord, _rng: RandomNumberGenerator) -> void: lord.wake(false)
	var before := {"blood": 4, "starving_moons": 3, "wounded": true}
	var error := _run(before, undisturbed, [], {
		"blood": 3, "starving_moons": 0, "wounded": false,
	}, [
		_change("blood", -1, 3, "waking"),
		_change("starving_moons", -3, 0, "waking"),
		_change("wounded", -1, 0, "waking"),
	])
	if error == "":
		error = _run(before, found, [], {"blood": 3, "starving_moons": 0}, [
			_change("blood", -1, 3, "waking"),
			_change("starving_moons", -3, 0, "waking"),
		])
	if error == "":
		error = _run({"blood": 0}, undisturbed, [], {}, [])
	return error


func test_39_no_display_names_in_the_rules() -> String:
	var names := ["Tether"]
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/data/provinces.json")
	)
	for province: Dictionary in data["provinces"]:
		if province["name"] != null:
			names.append(province["name"])
	var quoted := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var strings := 0
	for line in FileAccess.get_file_as_string(LORD_PATH).split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		for found in quoted.search_all(line):
			strings += 1
			for display_name: String in names:
				if found.get_string().contains(display_name):
					return "%s contains %s" % [found.get_string(), display_name]
	return "" if strings > 0 else "no quoted string was found in lord.gd"


func test_rng_for_and_made_draws() -> String:
	var rng := Helper.rng_for([[1, 5], [96, 100]])
	var used := rng.seed
	var rolls := [rng.randi_range(1, 100), rng.randi_range(1, 100)]
	if rolls[0] > 5 or rolls[1] < 96:
		return "rolls are %s" % [rolls]
	for count: int in [1, 2, 3]:
		if Helper.made_draws(rng, used, count) != (count == 2):
			return "made_draws is wrong for %d" % count
	return ""


func _hunger(lord: SimLord, rng: RandomNumberGenerator) -> void:
	lord.end_moon_hunger(rng)


func _kill(lord: SimLord, rng: RandomNumberGenerator) -> void:
	lord.pay_for_kill(rng)


## A new lord with these fields set. Without entries, nothing takes the log.
func _lord(fields: Dictionary = {}, entries: Variant = null) -> SimLord:
	var lord := SimLord.new()
	lord.start_game()
	for field: String in fields:
		lord.set(field, fields[field])
	if entries != null:
		lord.log_entry = func(entry: Dictionary) -> void: entries.append(entry)
	return lord


func _state(lord: SimLord) -> Dictionary:
	var state := {}
	for field: String in FIELDS:
		state[field] = lord.get(field)
	return state


## The starting state with these fields changed.
func _with(fields: Dictionary) -> Dictionary:
	return START.merged(fields, true)


## Makes the call twice with the same draws, with and without a log. Checks the
## whole state, one draw for each range, the result, and every entry.
func _run(
	before: Dictionary, what: Callable, draws: Array, after: Dictionary, log: Array,
	result: Variant = null
) -> String:
	for logged: bool in [true, false]:
		var entries := []
		var lord := _lord(before, entries if logged else null)
		var rng := Helper.rng_for(draws)
		if rng == null:
			return "no seed for %s" % [draws]
		var used := rng.seed
		var returned: Variant = what.call(lord, rng)
		var error := _differs(_state(lord), _with(before).merged(after, true))
		if error == "" and returned != result:
			error = "returned %s" % [returned]
		if error == "" and not Helper.made_draws(rng, used, draws.size()):
			error = "did not make %d draws" % draws.size()
		if error == "" and logged:
			error = _differs(entries, log)
		if error != "":
			return "%s (%s a log)" % [error, "with" if logged else "without"]
	return ""


## Changes what from start by amount to reach the limit, then once more.
func _check_limit(what: String, start: int, amount: int, limit: int, actual: int) -> String:
	for logged: bool in [true, false]:
		var entries := []
		var lord := _lord({what: start}, entries if logged else null)
		var first := lord.change(what, amount, "test")
		var second := lord.change(what, actual, "test")
		if first != actual or second != 0:
			return "%s: the changes were %d and %d" % [what, first, second]
		var error := _differs(_state(lord), _with({what: limit}))
		if error == "" and logged:
			error = _differs(entries, [_change(what, actual, limit, "test")])
		if error != "":
			return "%s: %s" % [what, error]
	return ""


func _change(what: String, change: int, now: int, why: String) -> Dictionary:
	return {
		"kind": "change", "what": what, "province": "", "change": change, "now": now, "why": why,
	}


func _roll(chance: int, roll: int, success: bool, why: String) -> Dictionary:
	return {
		"kind": "roll", "province": "", "chance": chance, "roll": roll, "success": success,
		"why": why,
	}


func _parts(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return {"label": pair[0], "value": pair[1]})


func _chance(chance: int, pairs: Array) -> Dictionary:
	return {"chance": chance, "parts": _parts(pairs)}


func _differs(found: Variant, expected: Variant) -> String:
	return "" if found == expected else "found %s, expected %s" % [found, expected]
