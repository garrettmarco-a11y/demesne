extends RefCounted
## Playing events: hub/specs/events.md, sections 1 to 3, 6, 7 and 9 (the V
## numbers are in the names), with a stand-in for the engine. Loading the data
## and its checks are in tests/test_events_data.gd.
## What the engine does around an event (waits, endings, refusals) is not here.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const DATA_PATH := "res://assets/data/events.json"
const PLACES := ["action", "step_4", "step_7", "waking"]
const LORD_FIELDS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed",
]

## Grip at which each province is held (provinces.md), home first.
const NEEDED := {
	"severin": 9, "dolj": 5, "gorj": 9, "mehedinti": 7, "olt": 5, "oltenia_plains": 3,
}

## From E3 and E15: the places where each event is due, in the order of the file.
const EVENT_PLACES := {
	"gates_of_trajan": ["step_4"],
	"first_death": ["action", "step_7", "waking"],
	"second_province": ["action", "step_7", "waking"],
	"the_priest": ["action", "step_7", "waking"],
	"the_steward": ["action", "step_7", "waking"],
	"mirror_night": ["action", "step_7", "waking"],
	"the_starving": ["step_7"],
	"pecheneg_riders": ["action", "step_7", "waking"],
	"waking_strange": ["action", "step_7", "waking"],
	"the_rival": ["action", "step_7", "waking"],
}

## Written out from E16, for the state that _set_plain_state() makes. A row is
## [event, index, chance, whether the check succeeds, entries]. Without a check
## the chance is -1. An entry is "what change now", with the province last if it
## has one; "roll"; or "lost" and the province.
const OUTCOMES := [
	["gates_of_trajan", 0, 65, true, ["food -2 18", "roll", "iron 4 24"]],
	["gates_of_trajan", 0, 65, false, ["food -2 18", "roll", "suspicion 2 6 severin"]],
	["gates_of_trajan", 1, -1, true, ["blood 2 4", "tether -1 4"]],
	["gates_of_trajan", 2, -1, true, []],
	["first_death", 0, 65, true, ["roll", "tether 1 6"]],
	["first_death", 0, 65, false, ["roll", "suspicion 1 7 gorj"]],
	["first_death", 1, 75, true, ["roll", "suspicion -1 5 gorj"]],
	["first_death", 1, 75, false, ["roll", "suspicion 1 7 gorj"]],
	["first_death", 2, -1, true, ["grip 1 3 gorj", "suspicion 2 8 gorj"]],
	["second_province", 0, -1, true, ["iron 4 24"]],
	["second_province", 1, -1, true, ["food 4 24"]],
	["second_province", 2, -1, true,
		["suspicion -1 3 dolj", "suspicion -1 3 mehedinti", "suspicion -1 3 severin"]],
	["the_priest", 0, 55, true, ["roll", "suspicion -3 3 gorj", "tether 1 6"]],
	["the_priest", 0, 55, false, ["roll", "suspicion 2 8 gorj"]],
	["the_priest", 1, -1, true, ["food -3 17", "suspicion -2 4 gorj"]],
	["the_priest", 2, -1, true, ["blood 2 4", "tether -1 4", "suspicion 1 7 gorj"]],
	["the_steward", 0, -1, true, ["iron -3 17", "tether 1 6"]],
	["the_steward", 1, -1, true, ["iron 2 22"]],
	["the_steward", 2, -1, true, ["blood -1 1", "mind 1 6"]],
	["mirror_night", 0, 65, true, ["roll", "tether 1 6"]],
	["mirror_night", 0, 65, false, ["roll"]],
	["mirror_night", 1, -1, true, ["body 1 6", "tether -1 4"]],
	["mirror_night", 2, -1, true, ["iron -3 17", "tether 1 6"]],
	["the_starving", 0, -1, true, ["food -2 18", "blood 1 3"]],
	["the_starving", 1, 65, true, ["roll", "blood 2 4"]],
	["the_starving", 1, 65, false, ["roll", "blood 2 4", "tether -1 4"]],
	["the_starving", 2, 65, true, ["roll", "soul 1 6"]],
	["the_starving", 2, 65, false, ["roll", "tether -1 4"]],
	["pecheneg_riders", 0, -1, true, ["iron -5 15"]],
	["pecheneg_riders", 1, 65, true,
		["roll", "blood 3 5", "suspicion -1 3 dolj", "suspicion -1 3 mehedinti",
		"suspicion -1 3 severin"]],
	["pecheneg_riders", 1, 65, false, ["roll", "wounded 1 1"]],
	["pecheneg_riders", 2, -1, true, ["grip -1 7 mehedinti", "people -15 85 mehedinti"]],
	["waking_strange", 0, -1, true, ["mind 1 6"]],
	["waking_strange", 1, 75, true,
		["roll", "grip 1 8 dolj", "grip 1 9 mehedinti", "grip 1 11 severin"]],
	["waking_strange", 1, 75, false,
		["roll", "suspicion 1 5 dolj", "suspicion 1 5 mehedinti", "suspicion 1 5 severin"]],
	["waking_strange", 2, -1, true,
		["suspicion -2 2 dolj", "suspicion -2 2 mehedinti", "suspicion -2 2 severin"]],
	["the_rival", 0, -1, true, []],
	["the_rival", 1, 55, true, ["roll", "iron 5 25", "food 5 25"]],
	["the_rival", 1, 55, false, ["roll", "grip -2 6 mehedinti", "lost mehedinti"]],
	["the_rival", 2, 65, true,
		["roll", "grip 1 8 dolj", "grip 1 9 mehedinti", "grip 1 11 severin"]],
	["the_rival", 2, 65, false,
		["roll", "suspicion 1 5 dolj", "suspicion 1 5 mehedinti", "suspicion 1 5 severin"]],
]

## The seven choices with a cost (E16): event, index, what it costs, how much.
const COSTS := [
	["gates_of_trajan", 0, "food", 2],
	["the_priest", 1, "food", 3],
	["the_steward", 0, "iron", 3],
	["the_steward", 2, "blood", 1],
	["mirror_night", 2, "iron", 3],
	["the_starving", 0, "food", 2],
	["pecheneg_riders", 0, "iron", 5],
]

const TEST_GRANARY := """{
	"id": "test_granary",
	"title": "A Full Granary",
	"text": "There is more grain than the hall can eat.",
	"checked": "any",
	"condition": {"type": "value", "name": "food", "at_least": 6},
	"choices": [
		{
			"text": "Feast the village",
			"costs": [{"what": "food", "amount": 4}],
			"success": [{"type": "change_province", "what": "suspicion", "target": "every_held", "amount": -1}]
		},
		{
			"text": "Sell it",
			"check": {"attribute": "mind", "modifier": 5},
			"success": [{"type": "change", "what": "iron", "amount": 3}],
			"failure": [{"type": "change_province", "what": "suspicion", "target": "highest_suspicion", "amount": 1}]
		},
		{"text": "Keep it", "success": []}
	]
}"""


## The engine as SimEvents sees it, and a log.
class StandIn:
	extends RefCounted

	var lord := SimLord.new()
	var map := SimMap.new()
	var rng := RandomNumberGenerator.new()
	var iron: int = 0
	var food: int = 0
	var reign := {"killed": 0, "longest_sleep": 0}
	var pending_info := {}
	var entries: Array = []
	var today := {"year": 986, "month": 6}

	func _init() -> void:
		map.load_file()
		lord.start_game()
		map.start_game()
		lord.log_entry = _add
		map.log_entry = _add

	func date() -> Dictionary:
		return today.duplicate()

	func roll(chance: int, why: String, province: String = "") -> bool:
		var drawn := rng.randi_range(1, 100)
		_add({
			"kind": "roll", "province": province, "chance": chance, "roll": drawn,
			"success": drawn <= chance, "why": why,
		})
		return drawn <= chance

	func note(what: String, province: String, why: String) -> void:
		_add({"kind": "note", "what": what, "province": province, "why": why})

	func change_store(what: String, amount: int, why: String, province: String = "") -> int:
		var before: int = get(what)
		var now := maxi(0, before + amount)
		set(what, now)
		if now != before:
			_add({
				"kind": "change", "what": what, "province": province,
				"change": now - before, "now": now, "why": why,
			})
		return now - before

	func _add(entry: Dictionary) -> void:
		entries.append(entry)


# --- All outcomes ---


func test_every_choice_of_every_event() -> String:
	if OUTCOMES.size() != 41:
		return "%d outcomes are written out, not 41" % OUTCOMES.size()
	for row: Array in OUTCOMES:
		var message := _check_outcome(row)
		if message != "":
			return "%s, choice %d, success %s: %s" % [row[0], row[1], row[3], message]
	return ""


func _check_outcome(row: Array) -> String:
	var id: String = row[0]
	var chance: int = row[2]
	var engine := StandIn.new()
	var events := _quiet_but([id])
	var place: String = EVENT_PLACES[id][0]
	if events.next_due(engine, place) != "":
		return "due before its condition is true"
	_make_due(engine, events, id)
	if events.next_due(engine, place) != id:
		return "not due"
	_open(engine, events, id)
	if events.next_due(engine, place) != "":
		return "due again after it was shown"

	_set_plain_state(engine)
	engine.entries.clear()
	var seed_used := 1
	if chance == -1:
		engine.rng.seed = seed_used
	else:
		engine.rng = Helper.rng_for([[1, chance] if row[3] else [chance + 1, 100]])
		seed_used = engine.rng.seed
	var expected_state := _numbers(engine)
	events.resolve(engine, row[1])

	var province := "gorj" if id == "first_death" else ""
	var got := engine.entries
	var expected := []
	for words: String in row[4]:
		var entry := {}
		if words == "roll":
			# The number drawn is checked by its range, the rest exactly.
			var drawn: int = got[expected.size()].get("roll", 0) if got.size() > expected.size() else 0
			if (drawn >= 1 and drawn <= chance) != row[3]:
				return "rolled %d against %d" % [drawn, chance]
			entry = {
				"kind": "roll", "province": province, "chance": chance, "roll": drawn,
				"success": row[3], "why": id,
			}
		else:
			entry = _entry(words, id)
			if entry["kind"] == "change":
				var key: String = entry["what"]
				if entry["province"] != "":
					key = "%s.%s" % [entry["province"], key]
				expected_state[key] = entry["now"]
		expected.append(entry)
	if got != expected:
		return "entries are\n%s\nexpected\n%s" % [got, expected]
	if _numbers(engine) != expected_state:
		return "the state is\n%s\nexpected\n%s" % [_numbers(engine), expected_state]
	if not Helper.made_draws(engine.rng, seed_used, 0 if chance == -1 else 1):
		return "wrong number of draws"
	return ""


# --- When an event is due ---


func test_e3_places() -> String:
	for id: String in EVENT_PLACES:
		for place: String in PLACES:
			var engine := StandIn.new()
			var events := _quiet_but([id])
			_make_due(engine, events, id)
			var expected := id if place in EVENT_PLACES[id] else ""
			var got := events.next_due(engine, place)
			if got != expected:
				return "%s at %s: '%s'" % [id, place, got]
	return ""


func test_e8_date_only_in_august_986() -> String:
	for year in [985, 986, 987]:
		for month in range(1, 13):
			var engine := StandIn.new()
			engine.today = {"year": year, "month": month}
			var got := _quiet_but(["gates_of_trajan"]).next_due(engine, "step_4")
			if got != ("gates_of_trajan" if year == 986 and month == 8 else ""):
				return "%d-%d: '%s'" % [year, month, got]
	return ""


func test_e8_killed_and_slept_at_their_limits() -> String:
	for case in [["first_death", "killed", 1], ["waking_strange", "longest_sleep", 12]]:
		var engine := StandIn.new()
		var message := _due_only_from(engine, case[0], func(short: int) -> void:
			engine.reign[case[1]] = case[2] - short)
		if message != "":
			return message
	return ""


func test_e8_held_at_its_limits() -> String:
	for case in [["second_province", 2], ["pecheneg_riders", 3], ["the_rival", 4]]:
		var engine := StandIn.new()
		var message := _due_only_from(engine, case[0], func(short: int) -> void:
			_hold_first(engine, case[1] - short))
		if message != "":
			return message
	return ""


func test_e8_suspicion_at_its_limit_in_every_province() -> String:
	for province: String in NEEDED:
		var engine := StandIn.new()
		var message := _due_only_from(engine, "the_priest", func(short: int) -> void:
			engine.map.provinces[province]["suspicion"] = 5 - short)
		if message != "":
			return "%s: %s" % [province, message]
	return ""


func test_e8_every_value_at_its_limits() -> String:
	for what in ["body", "mind", "soul", "blood", "tether", "starving_moons", "iron", "food"]:
		for key in ["at_least", "at_most"]:
			var made := _made_up([])
			made["condition"] = {"type": "value", "name": what, key: 3}
			var events := _quiet_but(["made_up"], made)
			for value in [2, 3, 4]:
				var engine := StandIn.new()
				_set_number(engine, what, value)
				var due: bool = value >= 3 if key == "at_least" else value <= 3
				if events.next_due(engine, "action") != ("made_up" if due else ""):
					return "%s %s 3 is wrong at %d" % [what, key, value]
	return ""


func test_e8_the_value_events_at_their_limits() -> String:
	for case in [["the_steward", "iron", 10, 9], ["mirror_night", "tether", 4, 5],
			["the_starving", "starving_moons", 1, 0]]:
		var engine := StandIn.new()
		var message := _due_only_from(engine, case[0], func(short: int) -> void:
			_set_number(engine, case[1], case[2 + short]))
		if message != "":
			return message
	return ""


func test_v2_start_game() -> String:
	var engine := StandIn.new()
	var events := _quiet_but([])
	events.last_kill_province = "gorj"
	var kept := events.happened
	var state := engine.rng.state
	events.start_game()
	if events.happened != [] or events.last_kill_province != "":
		return "not emptied"
	if kept.size() != 10:
		return "the array of the last game was changed"
	if events.event("the_priest").is_empty():
		return "the loaded data is gone"
	return "" if engine.rng.state == state else "drew"


func test_v3_two_due_at_once() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.iron = 10
	engine.map.provinces["severin"]["suspicion"] = 5
	var state := engine.rng.state
	if events.next_due(engine, "action") != "the_priest":
		return "the priest is not first"
	var info := _open(engine, events, "the_priest")
	if info["choices"][1]["available"] or info["choices"][1]["reason"] != "not_enough_food":
		return "giving to the church: %s" % [info["choices"][1]]
	events.resolve(engine, 2)
	if [engine.lord.blood, engine.lord.tether, engine.map.provinces["severin"]["suspicion"]] != [4, 6, 6]:
		return "the priest's answer gave %s" % [_numbers(engine)]
	if events.next_due(engine, "action") != "the_steward":
		return "the steward is not next"
	_open(engine, events, "the_steward")
	events.resolve(engine, 1)
	if engine.iron != 12:
		return "iron is %d" % engine.iron
	if events.next_due(engine, "action") != "":
		return "something else is due"
	if events.happened != ["the_priest", "the_steward"]:
		return "happened is %s" % [events.happened]
	return "" if engine.rng.state == state else "drew"


func test_one_kill_two_events() -> String:
	for works in [false, true]:
		var engine := StandIn.new()
		var events := _events()
		# As the kill of the example leaves it.
		engine.lord.blood = 5
		engine.lord.tether = 4
		engine.map.provinces["gorj"]["suspicion"] = 2
		engine.reign["killed"] = 1
		events.last_kill_province = "gorj"
		if events.next_due(engine, "action") != "first_death":
			return "first_death is not first"
		var info := _open(engine, events, "first_death")
		if info["province"] != "gorj" or info["choices"][0]["chance"] != 65:
			return "pending_info is %s" % [info]
		engine.rng = Helper.rng_for([[1, 65] if works else [66, 100]])
		events.resolve(engine, 0)
		var expected := [5, 2, ""] if works else [4, 3, "mirror_night"]
		var got := [
			engine.lord.tether, engine.map.provinces["gorj"]["suspicion"],
			events.next_due(engine, "action"),
		]
		if got != expected:
			return "burial works %s: %s" % [works, got]
		if events.happened != ["first_death"]:
			return "happened is %s" % [events.happened]
		engine.lord.tether = 4
		if events.next_due(engine, "action") != "mirror_night":
			return "mirror_night does not come later"
	return ""


# --- Opening, checks and costs ---


func test_e14_open_returns_pending_info_and_logs() -> String:
	for id: String in EVENT_PLACES:
		var engine := StandIn.new()
		var events := _quiet_but([id])
		_make_due(engine, events, id)
		# Only an event about a kill has a province, whatever was killed before.
		events.last_kill_province = "gorj"
		var before := _numbers(engine)
		var state := engine.rng.state
		var info := events.open(engine, id)
		var province := "gorj" if id == "first_death" else ""
		if info != {"event": id, "province": province, "choices": events.choices(engine, id)}:
			return "%s: %s" % [id, info]
		if engine.pending_info != {}:
			return "%s: open set pending_info" % id
		if events.happened.back() != id or events.happened.count(id) != 1:
			return "%s: happened is %s" % [id, events.happened]
		var shown := {"kind": "note", "what": "event_shown", "province": province, "why": id}
		if engine.entries != [shown]:
			return "%s: entries are %s" % [id, engine.entries]
		if _numbers(engine) != before or engine.rng.state != state:
			return "%s: open changed a number or drew" % id
	return ""


func test_v11_chances_and_parts() -> String:
	var engine := StandIn.new()
	var events := _events()
	var none := {"available": true, "reason": "", "chance": -1, "parts": []}
	var death: Array = events.open(engine, "first_death")["choices"]
	if death != [_checked(65, "Soul 5", 25, 0), _checked(75, "Mind 5", 25, 10), none]:
		return "first_death: %s" % [death]
	var priest: Array = events.open(engine, "the_priest")["choices"]
	var church := {"available": false, "reason": "not_enough_food", "chance": -1, "parts": []}
	if priest != [_checked(55, "Soul 5", 25, -10), church, none]:
		return "the_priest: %s" % [priest]
	# Blood and wounds do not matter; the attribute does.
	engine.lord.wounded = true
	engine.lord.blood = 0
	engine.lord.mind = 8
	if events.choices(engine, "pecheneg_riders")[1] != _checked(65, "Body 5", 25, 0):
		return "pecheneg_riders is not 65 for a wounded lord"
	var rival: Dictionary = events.choices(engine, "the_rival")[1]
	return "" if rival == _checked(70, "Mind 8", 40, -10) else "the_rival: %s" % [rival]


func test_v12_limits_of_a_chance() -> String:
	var engine := StandIn.new()
	engine.lord.mind = 10
	var wolves: Dictionary = _events().open(engine, "first_death")["choices"][1]
	var high := _checked(95, "Mind 10", 50, 10)
	high["parts"].append({"label": "At most 95", "value": -5})
	if wolves != high:
		return "high: %s" % [wolves]

	engine = StandIn.new()
	engine.food = 6
	var granary: Dictionary = JSON.parse_string(TEST_GRANARY)
	granary["choices"][1]["check"]["modifier"] = -80
	var sell: Dictionary = _events(granary).open(engine, "test_granary")["choices"][1]
	var low := _checked(5, "Mind 5", 25, -80)
	low["parts"].append({"label": "At least 5", "value": 20})
	return "" if sell == low else "low: %s" % [sell]


func test_v13_a_roll_equal_to_the_chance_works() -> String:
	for drawn in [55, 56]:
		var engine := StandIn.new()
		var events := _events()
		engine.map.provinces["severin"]["suspicion"] = 5
		_open(engine, events, "the_priest")
		engine.rng = Helper.rng_for([[drawn, drawn]])
		events.resolve(engine, 0)
		var suspicion: int = engine.map.provinces["severin"]["suspicion"]
		if suspicion != (2 if drawn == 55 else 7):
			return "rolled %d: Suspicion is %d" % [drawn, suspicion]
	return ""


func test_v14_costs_and_reasons() -> String:
	for case: Array in COSTS:
		var engine := StandIn.new()
		var events := _quiet_but([case[0]])
		_make_due(engine, events, case[0])
		_open(engine, events, case[0])
		for amount in [case[3] - 1, case[3]]:
			_set_number(engine, case[2], amount)
			var choice: Dictionary = events.choices(engine, case[0])[case[1]]
			var can_pay: bool = amount == case[3]
			var reason: String = "" if can_pay else "not_enough_" + case[2]
			if choice["available"] != can_pay or choice["reason"] != reason:
				return "%s with %d: %s" % [case, amount, choice]
			if (choice["chance"] == -1) != (case[0] != "gates_of_trajan"):
				return "%s: the chance is %d" % [case, choice["chance"]]
	return ""


func test_e6_first_unpaid_cost_gives_the_reason() -> String:
	var made := _made_up([])
	made["choices"][0]["costs"] = [
		{"what": "blood", "amount": 2}, {"what": "food", "amount": 1}, {"what": "iron", "amount": 1},
	]
	var events := _events(made)
	var engine := StandIn.new()
	if events.choices(engine, "made_up")[0]["reason"] != "not_enough_food":
		return "the reason is %s" % events.choices(engine, "made_up")[0]["reason"]
	engine.food = 1
	engine.iron = 1
	_open(engine, events, "made_up")
	engine.entries.clear()
	events.resolve(engine, 0)
	var expected := ["blood -2 0", "food -1 0", "iron -1 0"].map(_entry.bind("made_up"))
	return "" if engine.entries == expected else "entries are %s" % [engine.entries]


func test_e6_a_loss_is_not_a_cost() -> String:
	var engine := StandIn.new()
	engine.lord.tether = 1
	return "" if _events().choices(engine, "mirror_night")[1]["available"] else "unavailable"


func test_v15_costs_are_lost_on_a_failure() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.food = 2
	var info := _open(engine, events, "gates_of_trajan")
	if not info["choices"][0]["available"]:
		return "unavailable with exactly the cost"
	engine.rng = Helper.rng_for([[66, 100]])
	events.resolve(engine, 0)
	var got := [engine.food, engine.iron, engine.map.provinces["severin"]["suspicion"]]
	return "" if got == [0, 0, 2] else "food, iron and Suspicion are %s" % [got]


func test_v16_a_poor_lord_can_always_answer() -> String:
	for id: String in EVENT_PLACES:
		var engine := StandIn.new()
		var events := _quiet_but([id])
		engine.lord.blood = 0
		_make_due(engine, events, id)
		var choices: Array = _open(engine, events, id)["choices"]
		if choices.size() != 3:
			return "%s has %d choices" % [id, choices.size()]
		if not choices.any(func(choice: Dictionary) -> bool: return choice["available"]):
			return "%s cannot be answered" % id
	return ""


func test_asking_changes_and_draws_nothing() -> String:
	var engine := StandIn.new()
	var events := _events()
	_set_plain_state(engine)
	engine.reign["killed"] = 1
	events.last_kill_province = "gorj"
	var before := _everything(engine, events)
	for place: String in PLACES:
		events.next_due(engine, place)
	for id: String in EVENT_PLACES:
		events.choices(engine, id)
	return "" if _everything(engine, events) == before else "something changed"


func test_the_engine_is_not_kept_alive() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.iron = 10
	events.next_due(engine, "action")
	_open(engine, events, "the_steward")
	events.resolve(engine, 1)
	var watched = weakref(engine)
	engine = null
	return "" if watched.get_ref() == null else "SimEvents holds the engine"


# --- Targets and effects ---


func test_e10_targets() -> String:
	var engine := StandIn.new()
	var events := _events()
	_set_plain_state(engine)
	var expected := {
		"that_province": ["olt"],
		"home": ["severin"],
		"highest_suspicion": ["gorj"],
		"every_held": ["dolj", "mehedinti", "severin"],
		"weakest_held": ["mehedinti"],
	}
	for target: String in expected:
		var got := events.target_provinces(engine, target, "olt")
		if got != expected[target]:
			return "%s is %s" % [target, got]
	return "" if events.target_provinces(engine, "that_province") == [] else "no province is not []"


func test_v19_the_weakest_province_is_lost() -> String:
	var engine := StandIn.new()
	var events := _quiet_but(["pecheneg_riders"])
	engine.map.provinces["dolj"]["grip"] = 5
	engine.map.provinces["mehedinti"]["grip"] = 8
	if events.next_due(engine, "action") != "pecheneg_riders":
		return "not due"
	_open(engine, events, "pecheneg_riders")
	engine.entries.clear()
	events.resolve(engine, 2)
	var expected := ["grip -1 4 dolj", "lost dolj", "people -15 85 dolj"].map(
		_entry.bind("pecheneg_riders"))
	if engine.entries != expected:
		return "entries are %s" % [engine.entries]
	return "" if engine.map.held_ids() == ["mehedinti", "severin"] else "held: %s" % [engine.map.held_ids()]


func test_v20_no_weakest_province() -> String:
	var engine := StandIn.new()
	var events := _quiet_but(["pecheneg_riders"])
	_make_due(engine, events, "pecheneg_riders")
	_open(engine, events, "pecheneg_riders")
	for id: String in NEEDED:
		if id != "severin":
			engine.map.provinces[id]["grip"] = 0
	engine.entries.clear()
	var before := _numbers(engine)
	events.resolve(engine, 2)
	if engine.entries != []:
		return "entries are %s" % [engine.entries]
	return "" if _numbers(engine) == before else "something changed"


func test_v21_weakest_held() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.map.provinces["severin"]["grip"] = 11
	engine.map.provinces["dolj"]["grip"] = 7
	if events.target_provinces(engine, "weakest_held") != ["dolj"]:
		return "first: %s" % [events.target_provinces(engine, "weakest_held")]
	engine.map.provinces["severin"]["grip"] = 9
	engine.map.provinces["dolj"]["grip"] = 6
	engine.map.provinces["mehedinti"]["grip"] = 8
	if events.target_provinces(engine, "weakest_held") != ["dolj"]:
		return "second: %s" % [events.target_provinces(engine, "weakest_held")]
	return ""


func test_v22_equal_suspicion() -> String:
	var engine := StandIn.new()
	var events := _quiet_but(["the_priest"])
	engine.food = 3
	engine.map.provinces["gorj"]["suspicion"] = 5
	engine.map.provinces["severin"]["suspicion"] = 5
	if events.next_due(engine, "action") != "the_priest":
		return "not due"
	_open(engine, events, "the_priest")
	events.resolve(engine, 1)
	var got := [
		engine.map.provinces["gorj"]["suspicion"], engine.map.provinces["severin"]["suspicion"],
	]
	return "" if got == [3, 5] else "Gorj and home are %s" % [got]


func test_e7_targets_stay_fixed() -> String:
	var lower := {"type": "change_province", "what": "suspicion", "target": "highest_suspicion", "amount": -3}
	var events := _events(_made_up([lower, lower]))
	var engine := StandIn.new()
	engine.map.provinces["gorj"]["suspicion"] = 7
	engine.map.provinces["olt"]["suspicion"] = 6
	_open(engine, events, "made_up")
	engine.entries.clear()
	events.resolve(engine, 0)
	var expected := ["suspicion -3 4 gorj", "suspicion -3 1 gorj"].map(_entry.bind("made_up"))
	return "" if engine.entries == expected else "entries are %s" % [engine.entries]


func test_e11_a_province_gained_is_noted_and_counts_at_once() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.map.provinces["gorj"]["grip"] = 8
	_make_due(engine, events, "first_death")
	_open(engine, events, "first_death")
	engine.entries.clear()
	events.resolve(engine, 2)
	var gained := {
		"kind": "note", "what": "province_gained", "province": "gorj", "why": "first_death",
	}
	var expected := [
		_entry("grip 1 9 gorj", "first_death"), gained, _entry("suspicion 2 2 gorj", "first_death"),
	]
	if engine.entries != expected:
		return "entries are %s" % [engine.entries]
	return "" if events.next_due(engine, "action") == "second_province" else "second_province is not due"


func test_e11_limits_give_no_entry() -> String:
	var engine := StandIn.new()
	var events := _events()
	engine.lord.blood = 5
	_open(engine, events, "gates_of_trajan")
	engine.entries.clear()
	events.resolve(engine, 1)
	var expected := [_entry("tether -1 6", "gates_of_trajan")]
	return "" if engine.entries == expected else "entries are %s" % [engine.entries]


func test_e11_a_second_wound_destroys_and_the_rest_still_happens() -> String:
	var events := _events(_made_up([
		{"type": "wound"},
		{"type": "change", "what": "iron", "amount": 2},
		{"type": "change_province", "what": "people", "target": "home", "amount": 5},
	]))
	var engine := StandIn.new()
	engine.lord.wounded = true
	_open(engine, events, "made_up")
	engine.entries.clear()
	events.resolve(engine, 0)
	if not engine.lord.destroyed or not engine.lord.wounded:
		return "the lord is not destroyed"
	var expected := ["destroyed 1 1", "iron 2 2", "people 5 105 severin"].map(_entry.bind("made_up"))
	return "" if engine.entries == expected else "entries are %s" % [engine.entries]


# --- An event added with data alone ---


func test_an_event_added_with_data_alone() -> String:
	var events := _events(JSON.parse_string(TEST_GRANARY))
	if not events.errors.is_empty():
		return "errors: %s" % [events.errors]
	var engine := StandIn.new()
	engine.food = 5
	if events.next_due(engine, "action") != "":
		return "due with 5 Food"
	engine.food = 6
	if events.next_due(engine, "action") != "test_granary":
		return "not due with 6 Food"
	if events.event("test_granary")["title"] != "A Full Granary":
		return "wrong title"
	var info := _open(engine, events, "test_granary")
	if info["choices"][1] != _checked(70, "Mind 5", 25, 5):
		return "selling: %s" % [info["choices"][1]]
	engine.rng = Helper.rng_for([[1, 70]])
	events.resolve(engine, 1)
	if engine.iron != 3 or engine.food != 6:
		return "iron %d, food %d" % [engine.iron, engine.food]
	return "" if events.next_due(engine, "action") == "" else "due a second time"


# --- Helpers ---


## The real events, with one more at the end if it is given.
func _events(added: Dictionary = {}) -> SimEvents:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not added.is_empty():
		data["events"].append(added)
	var events := SimEvents.new()
	for line in events.load_text(JSON.stringify(data)):
		printerr("_events: " + line)
	return events


## The same with every event but these already in `happened`.
func _quiet_but(ids: Array, added: Dictionary = {}) -> SimEvents:
	var events := _events(added)
	for id: String in EVENT_PLACES:
		if not id in ids:
			events.happened.append(id)
	return events


## An event whose first choice has these effects and no check.
func _made_up(effects: Array) -> Dictionary:
	return {
		"id": "made_up", "title": "Made up", "text": "Made up.", "checked": "any",
		"condition": {"type": "held", "at_least": 1},
		"choices": [
			{"text": "First", "success": effects},
			{"text": "Second", "success": []},
			{"text": "Third", "success": []},
		],
	}


## Opens the event and keeps what it returns, as the engine will.
func _open(engine: StandIn, events: SimEvents, id: String) -> Dictionary:
	engine.pending_info = events.open(engine, id)
	return engine.pending_info


## Sets what the event's condition reads (E15), and nothing else.
func _make_due(engine: StandIn, events: SimEvents, id: String) -> void:
	match id:
		"gates_of_trajan":
			engine.today = {"year": 986, "month": 8}
		"first_death":
			engine.reign["killed"] = 1
			events.last_kill_province = "gorj"
		"second_province":
			_hold_first(engine, 2)
		"the_priest":
			engine.map.provinces["severin"]["suspicion"] = 5
		"the_steward":
			engine.iron = 10
		"mirror_night":
			engine.lord.tether = 4
		"the_starving":
			engine.lord.starving_moons = 1
		"pecheneg_riders":
			_hold_first(engine, 3)
		"waking_strange":
			engine.reign["longest_sleep"] = 12
		"the_rival":
			_hold_first(engine, 4)


## Holds exactly this many provinces, home first.
func _hold_first(engine: StandIn, count: int) -> void:
	for id: String in NEEDED:
		engine.map.provinces[id]["grip"] = NEEDED[id] if count > 0 else 0
		count -= 1


## The state of part 3 of "Every choice of every event".
func _set_plain_state(engine: StandIn) -> void:
	for what in ["body", "mind", "soul", "tether"]:
		engine.lord.set(what, 5)
	engine.lord.blood = 2
	engine.lord.wounded = false
	engine.iron = 20
	engine.food = 20
	var grips := {"severin": 10, "dolj": 7, "mehedinti": 8, "gorj": 2}
	for id: String in NEEDED:
		var province: Dictionary = engine.map.provinces[id]
		province["grip"] = grips.get(id, 0)
		province["suspicion"] = 6 if id == "gorj" else 4
		province["people"] = 100


func _set_number(engine: StandIn, what: String, value: int) -> void:
	if what in ["iron", "food"]:
		engine.set(what, value)
	else:
		engine.lord.set(what, value)


## `set_short` is called with 1 to be one short of the limit, and 0 to reach it.
func _due_only_from(engine: StandIn, id: String, set_short: Callable) -> String:
	var events := _quiet_but([id])
	set_short.call(1)
	if events.next_due(engine, "step_7") != "":
		return "%s is due one short of its limit" % id
	set_short.call(0)
	return "" if events.next_due(engine, "step_7") == id else "%s is not due at its limit" % id


## A choice with a check that can be paid for, as in pending_info.
func _checked(chance: int, label: String, value: int, modifier: int) -> Dictionary:
	return {
		"available": true, "reason": "", "chance": chance,
		"parts": [
			{"label": "Base", "value": 40},
			{"label": label, "value": value},
			{"label": "This choice", "value": modifier},
		],
	}


## The log entry for the words used in OUTCOMES, except "roll".
func _entry(words: String, why: String) -> Dictionary:
	var parts := words.split(" ")
	if parts[0] == "lost":
		return {"kind": "note", "what": "province_lost", "province": parts[1], "why": why}
	return {
		"kind": "change", "what": parts[0], "province": parts[3] if parts.size() > 3 else "",
		"change": int(parts[1]), "now": int(parts[2]), "why": why,
	}


## Every number an effect could change. A province's are "id.what".
func _numbers(engine: StandIn) -> Dictionary:
	var numbers := {"iron": engine.iron, "food": engine.food}
	for what: String in LORD_FIELDS:
		numbers[what] = int(engine.lord.get(what))
	for id: String in engine.map.ids:
		for what in ["grip", "suspicion", "people"]:
			numbers["%s.%s" % [id, what]] = engine.map.provinces[id][what]
	return numbers


func _everything(engine: StandIn, events: SimEvents) -> Dictionary:
	return {
		"numbers": _numbers(engine),
		"reign": engine.reign.duplicate(true),
		"pending_info": engine.pending_info.duplicate(true),
		"entries": engine.entries.duplicate(true),
		"draws": engine.rng.state,
		"happened": events.happened.duplicate(),
		"last_kill_province": events.last_kill_province,
	}
