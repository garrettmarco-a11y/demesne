extends RefCounted
## A whole game through the public calls of SimEngine: T3 to T29, T31 to T40 and
## T42 of hub/specs/time-and-moon.md section 10, and what the engine has to join
## between the other parts of the rules.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const ENGINE_FILE := "res://scripts/sim/engine.gd"
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const EVENT_IDS := [
	"gates_of_trajan", "first_death", "second_province", "the_priest", "the_steward",
	"mirror_night", "the_starving", "pecheneg_riders", "waking_strange", "the_rival",
]
const ATTRIBUTES := ["body", "mind", "soul"]
const ANY := [1, 100]
## Least and most of each number; -1 for no upper limit.
const LIMITS := {
	"body": [0, 10], "mind": [0, 10], "soul": [0, 10], "blood": [0, 5], "tether": [0, 10],
	"starving_moons": [0, -1], "iron": [0, -1], "food": [0, -1], "fortification": [0, 3],
	"months_passed": [0, -1], "waking_moons_ended": [0, 36], "actions_left": [0, 3],
	"people": [1, 1000000000], "suspicion": [0, 10],
}
## Every number the log tells of, as it is after new_game. Provinces are apart.
const START_NUMBERS := {
	"body": 5, "mind": 5, "soul": 5, "blood": 2, "tether": 7, "wounded": 0, "destroyed": 0,
	"starving_moons": 0, "iron": 0, "food": 0, "fortification": 0, "months_passed": 0,
	"waking_moons_ended": 0, "actions_left": 3,
}
const LORD_NUMBERS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "destroyed", "starving_moons",
]

## The seed of the generator of the latest _game, for _draws.
var _seed := 0


# --- The calendar and the actions ---


func test_t3_fading_at_the_third_month() -> String:
	var engine := _game({"blood": 5, "months_passed": 1, "waking_moons_ended": 1})
	_suspect(engine, {"severin": 3, "dolj": 3})
	_waits(engine, 3)
	var problem := _has(engine, {"months_passed": 2, "severin.suspicion": 3, "dolj.suspicion": 3})
	if problem != "":
		return problem
	_waits(engine, 3)
	return _has(engine, {"months_passed": 3, "severin.suspicion": 2, "dolj.suspicion": 2})


func test_t4_growth_at_the_twelfth_month() -> String:
	var engine := _game({"blood": 5, "months_passed": 10, "waking_moons_ended": 10})
	_suspect(engine, {"dolj": 3})
	_waits(engine, 3)
	for id: String in IDS:
		if engine.map.provinces[id]["people"] != 100:
			return "%s grew at 11" % id
	if engine.months_passed != 11:
		return "the first moon ended at %d" % engine.months_passed
	var entries: Array = _waits(engine, 3)["entries"]
	for id: String in IDS:
		if engine.map.provinces[id]["people"] != 105:
			return "%s has %d people at 12" % [id, engine.map.provinces[id]["people"]]
	var order := entries.map(func(entry: Dictionary) -> String: return entry["why"]).filter(
			func(why: String) -> bool: return why in ["fading", "growth"])
	return _same(order, ["fading"] + _filled("growth", 6), "order")


func test_t5_a_moon_asleep_is_not_a_waking_moon() -> String:
	var engine := _game({"tether": 7})
	engine.act("stillness", {})
	return _has(engine, {
		"months_passed": 2, "waking_moons_ended": 1, "reign.moons_asleep": 1, "reign.sleeps": 1,
	})


func test_t6_three_actions_a_moon() -> String:
	var engine := _game()
	for wanted: Array in [[2, 0], [1, 0], [3, 1]]:
		var result := engine.act("wait", {})
		var problem := _same([result["ok"], engine.actions_left, engine.months_passed],
				[true] + wanted, "after a wait")
		if problem != "":
			return problem
	return _same(
		engine.log.filter(func(entry: Dictionary) -> bool:
			return entry.get("what") == "actions_left"),
		[
			_change("actions_left", -1, 2, "wait"), _change("actions_left", -1, 1, "wait"),
			_change("actions_left", -1, 0, "wait"),
			_change("actions_left", 3, 3, "new_moon", "", 1),
		], "log of actions_left")


func test_t7_a_failed_action_is_spent() -> String:
	var engine := _game({}, [], [[66, 100]])
	var result := engine.act("hunt_gentle", {"province": "severin"})
	var problem := _same([result["ok"], result["reason"]], [true, ""], "result")
	if problem == "":
		problem = _has(engine, {"actions_left": 2, "severin.suspicion": 1, "blood": 2})
	if problem == "":
		problem = _same(_without_rolls(result["entries"]), [
			_change("actions_left", -1, 2, "hunt_gentle"),
			_roll(65, false, "hunt_gentle", "severin"),
			_change("suspicion", 1, 1, "hunt_gentle", "severin"),
		], "entries")
	return problem if problem != "" else _draws(engine, 1)


# --- Stopping and resuming ---


func test_t8_an_event_after_the_first_action() -> String:
	var engine := _game({"iron": 10}, ["the_steward"])
	engine.act("wait", {})
	var at_stop := {
		"pending": "event", "actions_left": 2, "phase": "acting", "step": 0,
		"events.happened": EVENT_IDS.filter(func(id: String) -> bool: return id != "the_steward")
				+ ["the_steward"],
	}
	var problem := _has(engine, at_stop)
	if problem == "":
		problem = _same(engine.pending_info["event"], "the_steward", "event")
	if problem == "":
		problem = _refuses(engine, "act", ["wait", {}], "choice_pending")
	if problem != "":
		return problem
	engine.choose(1)
	problem = _has(engine, {
		"pending": "", "pending_info": {}, "actions_left": 2, "iron": 12, "months_passed": 0,
		"reign.events": [{"event": "the_steward", "choice": 1, "months_passed": 0}],
	})
	if problem != "":
		return problem
	_waits(engine, 2)
	return _has(engine, {"months_passed": 1, "blood": 1, "actions_left": 3, "pending": ""})


func test_t9_an_event_after_the_last_action() -> String:
	var engine := _game({"iron": 10, "actions_left": 1}, ["the_steward"])
	engine.act("wait", {})
	var problem := _has(engine, {"pending": "event", "months_passed": 0, "blood": 2, "iron": 10})
	if problem != "":
		return problem
	var entries: Array = engine.choose(1)["entries"]
	problem = _has(engine, {"iron": 15, "blood": 1, "months_passed": 1, "actions_left": 3})
	return problem if problem != "" else _same(entries.slice(0, 3), [
		_change("iron", 2, 12, "the_steward"), _change("blood", -1, 1, "moon_end"),
		_change("iron", 3, 15, "income", "severin"),
	], "first entries")


func test_t10_the_worked_example() -> String:
	var engine := _worked_example()
	var start := engine.snapshot()

	var first := engine.act("wait", {})
	var problem := _has(engine, {
		"pending": "hunters", "phase": "moon_end", "step": 6, "pending_info.province": "mehedinti",
		"blood": 0, "starving_moons": 1, "tether": 7, "iron": 6, "food": 2,
		"months_passed": 4, "waking_moons_ended": 4, "actions_left": 0,
		"mehedinti.suspicion": 10, "severin.suspicion": 1,
		"reign.hunters_faced": 0, "reign.events": [],
	})
	if problem == "":
		problem = _same(_without_rolls(first["entries"]), [
			_change("actions_left", -1, 0, "wait", "", 3),
			_change("blood", -1, 0, "moon_end", "", 3),
			_change("starving_moons", 1, 1, "moon_end", "", 3),
			_roll(10, false, "moon_end", "", 3),
			_change("iron", 1, 3, "income", "mehedinti", 3),
			_change("food", 1, 2, "income", "mehedinti", 3),
			_change("iron", 3, 6, "income", "severin", 3),
			_roll(15, true, "rumour", "mehedinti", 3),
			_change("suspicion", 1, 10, "rumour", "mehedinti", 3),
			_roll(15, false, "rumour", "severin", 3),
			_change("months_passed", 1, 4, "calendar", "", 4),
			_change("waking_moons_ended", 1, 4, "calendar", "", 4),
			_note("hunters_came", "mehedinti", "hunters", 4),
		], "entries of the wait")
	if problem == "":
		problem = _draws(engine, 3)
	if problem != "":
		return problem

	var second := engine.choose(0)
	problem = _has(engine, {
		"pending": "event", "phase": "moon_end", "step": 7, "pending_info.event": "the_starving",
		"mehedinti.suspicion": 5, "blood": 0, "food": 2, "actions_left": 0, "wounded": false,
		"reign.hunters_faced": 1, "reign.hunters_beaten": 1,
	})
	if problem == "":
		problem = _same(_without_rolls(second["entries"]), [
			_roll(55, true, "hunters", "mehedinti", 4),
			_change("suspicion", -5, 5, "hunters", "mehedinti", 4),
			_note("event_shown", "", "the_starving", 4),
		], "entries of the fight")
	if problem == "":
		problem = _draws(engine, 4)
	if problem != "":
		return problem

	var third := engine.choose(0)
	problem = _same(third["entries"], [
		_change("food", -2, 0, "the_starving", "", 4),
		_change("blood", 1, 1, "the_starving", "", 4),
		_change("actions_left", 3, 3, "new_moon", "", 4),
	], "entries of the livestock")
	if problem == "":
		problem = _draws(engine, 4)
	if problem != "":
		return problem

	# The whole state after: what the table of the example names, and no more.
	var wanted := start.duplicate(true)
	wanted["lord"].merge({"blood": 1, "starving_moons": 1}, true)
	wanted["provinces"]["mehedinti"]["suspicion"] = 5
	wanted["events"]["happened"].append("the_starving")
	wanted.merge({
		"iron": 6, "food": 0, "months_passed": 4, "waking_moons_ended": 4, "actions_left": 3,
		"rng_state": engine.rng.state,
		"log": first["entries"] + second["entries"] + third["entries"],
	}, true)
	wanted["reign"].merge({
		"hunters_faced": 1, "hunters_beaten": 1,
		"events": [{"event": "the_starving", "choice": 0, "months_passed": 4}],
	}, true)
	var found := engine.snapshot()
	for key: String in wanted:
		problem = _same(found[key], wanted[key], "after: %s" % key)
		if problem != "":
			return problem
	problem = _same([found["phase"], found["step"], found["pending"], found["ending"]],
			["acting", 0, "", ""], "after: engine")
	return problem if problem != "" else _same(engine.date(), {"year": 986, "month": 10}, "date")


# --- Events tied to a date ---


func test_t11_the_event_of_august() -> String:
	var engine := _game(
			{"months_passed": 2, "waking_moons_ended": 2, "blood": 5}, ["gates_of_trajan"])
	_suspect(engine, {"severin": 3})
	_waits(engine, 3)
	var problem := _has(engine, {
		"pending": "event", "phase": "moon_end", "step": 4, "months_passed": 2, "iron": 3,
		"severin.suspicion": 3, "pending_info.event": "gates_of_trajan",
	})
	if problem != "":
		return problem
	engine.choose(2)
	return _has(engine, {
		"pending": "", "phase": "acting", "step": 0, "months_passed": 3, "severin.suspicion": 2,
		"actions_left": 3, "iron": 3, "blood": 4,
	})


func test_t12_august_asleep() -> String:
	var engine := _game(
			{"months_passed": 1, "waking_moons_ended": 1, "tether": 7}, ["gates_of_trajan"])
	engine.act("stillness", {})
	var problem := _has(engine, {"months_passed": 3, "pending": "", "actions_left": 3})
	if problem != "":
		return problem
	_waits(engine, 3)
	return "the event was shown" if "gates_of_trajan" in engine.events.happened else ""


func test_t13_to_sleep_in_august() -> String:
	var engine := _game(
			{"months_passed": 2, "waking_moons_ended": 2, "tether": 7}, ["gates_of_trajan"])
	engine.act("stillness", {})
	var problem := _has(engine, {
		"pending": "event", "step": 4, "months_passed": 2, "sleep_chosen": true, "reign.sleeps": 0,
	})
	if problem != "":
		return problem
	engine.choose(2)
	return _has(engine, {
		"pending": "", "months_passed": 4, "sleep_chosen": false, "reign.sleeps": 1,
		"actions_left": 3, "last_sleep.cause": "chosen",
	})


func test_two_events_of_one_date_come_one_by_one() -> String:
	var engine := _game({"months_passed": 2, "waking_moons_ended": 2, "blood": 5})
	var data := _event_data()
	var second: Dictionary = data["events"][0].duplicate(true)
	second["id"] = "made_up"
	data["events"].append(second)
	engine.events.load_text(JSON.stringify(data))
	engine.events.happened.erase("gates_of_trajan")
	_waits(engine, 3)
	for id: String in ["gates_of_trajan", "made_up"]:
		var problem := _has(engine, {
			"pending": "event", "step": 4, "months_passed": 2, "pending_info.event": id, "iron": 3,
		})
		if problem != "":
			return problem
		engine.choose(2)
	return _has(engine, {"pending": "", "step": 0, "months_passed": 3, "actions_left": 3})


func test_destroyed_at_step_4() -> String:
	var engine := _game({
		"months_passed": 2, "waking_moons_ended": 2, "blood": 5, "wounded": true,
	})
	var data := _event_data()
	data["events"][0]["choices"][2]["success"] = [{"type": "wound"}]
	var second: Dictionary = data["events"][0].duplicate(true)
	second["id"] = "made_up"
	data["events"].append(second)
	engine.events.load_text(JSON.stringify(data))
	engine.events.happened.erase("gates_of_trajan")
	_suspect(engine, {"severin": 10})
	_waits(engine, 3)
	engine.choose(2)
	# The calendar has moved and Suspicion has faded, but nobody came.
	return _has(engine, {
		"ending": "ending_destroyed", "phase": "over", "pending": "", "months_passed": 3,
		"waking_moons_ended": 3, "severin.suspicion": 9, "reign.hunters_faced": 0,
	})


# --- Hunters, and a forced sleep ---


func test_t14_hunters_are_judged_before_fading() -> String:
	for months: int in [2, 0]:
		var engine := _game({"blood": 5, "months_passed": months, "waking_moons_ended": months})
		_suspect(engine, {"severin": 10})
		var entries: Array = _waits(engine, 3)["entries"]
		var faded: bool = months == 2
		var problem := _has(engine, {
			"pending": "hunters", "step": 6, "severin.suspicion": 9 if faded else 10,
			"pending_info.province": "severin",
		})
		if problem != "":
			return problem
		var last := [_note("hunters_came", "severin", "hunters", months + 1)]
		if faded:
			last.push_front(_change("suspicion", -1, 9, "fading", "severin", 3))
		else:
			last.push_front(_change("waking_moons_ended", 1, 1, "calendar", "", 1))
		problem = _same(entries.slice(-2), last, "last entries from month %d" % months)
		if problem != "":
			return problem
	return ""


func test_t15_a_forced_sleep() -> String:
	var engine := _game({"blood": 1, "starving_moons": 2, "tether": 7}, [], [[11, 100]])
	_waits(engine, 3)
	var problem := _has(engine, {
		"months_passed": 2, "reign.sleeps": 1, "actions_left": 3, "last_sleep.cause": "forced",
		"starving_moons": 0, "phase": "acting",
	})
	return problem if problem != "" else _draws(engine, 1)


func test_t16_chosen_and_forced_is_one_sleep() -> String:
	var engine := _game({"blood": 1, "starving_moons": 2, "tether": 7}, [], [[11, 100]])
	var entries: Array = engine.act("stillness", {})["entries"]
	var problem := _has(engine, {
		"months_passed": 2, "reign.sleeps": 1, "actions_left": 3, "last_sleep.cause": "chosen",
		"sleep_chosen": false,
	})
	if problem == "":
		problem = _same(entries[0], _change("actions_left", -3, 0, "stillness"), "first entry")
	return problem if problem != "" else _draws(engine, 1)


func test_t17_late_blood_does_not_stop_a_forced_sleep() -> String:
	var engine := _game({"blood": 1, "starving_moons": 2, "tether": 7, "food": 2},
			["the_starving"], [[11, 100]])
	_waits(engine, 3)
	var problem := _has(engine, {"pending": "event", "step": 7, "reign.sleeps": 0})
	if problem != "":
		return problem
	var entries: Array = engine.choose(0)["entries"]
	problem = _has(engine, {"reign.sleeps": 1, "months_passed": 2, "last_sleep.before.blood": 1})
	return problem if problem != "" else _same(entries[1],
			_change("blood", 1, 1, "the_starving", "", 1), "the drink")


# --- Step 7 ---


func test_t18_events_before_time_runs_out() -> String:
	var engine := _game({"waking_moons_ended": 35, "months_passed": 35, "blood": 1},
			["the_starving"], [[11, 100], ANY])
	_waits(engine, 3)
	var problem := _has(engine, {
		"pending": "event", "step": 7, "waking_moons_ended": 36, "ending": "",
	})
	if problem != "":
		return problem
	engine.choose(2)
	problem = _has(engine, {"ending": "ending_time", "phase": "over", "step": 0})
	return problem if problem != "" else _draws(engine, 2)


func test_t19_tether_gone_in_step_1() -> String:
	var engine := _ataraxia()
	var problem := _has(engine, {
		"ending": "ending_sleep", "iron": 3, "months_passed": 1, "pending": "", "tether": 0,
		"reign.sleeps": 0, "last_sleep": {},
	})
	if problem == "" and "the_starving" in engine.events.happened:
		problem = "the event was shown"
	return problem if problem != "" else _draws(engine, 1)


func test_t20_destroyed_by_hunters() -> String:
	var engine := _destroyed()
	var problem := _has(engine, {
		"ending": "ending_destroyed", "phase": "over", "step": 0, "pending": "",
		"pending_info": {}, "reign.hunters_faced": 1, "reign.hunters_beaten": 0,
		"waking_moons_ended": 1,
	})
	if problem == "" and "the_starving" in engine.events.happened:
		problem = "the event was shown"
	return problem if problem != "" else _draws(engine, 2)


func test_t21_hunters_then_an_event() -> String:
	var engine := _game({"blood": 1}, ["the_starving"], [[11, 100], [1, 55]])
	_suspect(engine, {"severin": 10})
	_waits(engine, 3)
	var problem := _has(engine, {"pending": "hunters", "step": 6})
	if problem != "":
		return problem
	engine.choose(0)
	problem = _has(engine, {
		"pending": "event", "step": 7, "iron": 3, "blood": 0, "severin.suspicion": 5,
	})
	if problem != "":
		return problem
	var paid := engine.log.filter(func(entry: Dictionary) -> bool: return entry["why"] == "income")
	problem = _same(paid, [_change("iron", 3, 3, "income", "severin")], "income")
	return problem if problem != "" else _draws(engine, 2)


func test_each_answer_to_hunters_uses_the_chance_shown() -> String:
	for index in 3:
		var engine := _game({"blood": 5, "body": 3, "mind": 4, "soul": 6}, [], [ANY])
		_suspect(engine, {"severin": 10})
		_waits(engine, 3)
		var shown: int = engine.pending_info["choices"][index]["chance"]
		var problem := _same(shown, [45, 50, 60][index], "chance %d" % index)
		if problem != "":
			return problem
		var entry: Dictionary = engine.choose(index)["entries"][0]
		problem = _same([entry["kind"], entry["chance"]], ["roll", shown], "roll %d" % index)
		if problem != "":
			return problem
	return ""


# --- Sleep and waking ---


func test_t22_an_event_on_waking() -> String:
	var engine := _game({"tether": 3, "blood": 5}, ["waking_strange"])
	engine.act("stillness", {})
	var problem := _has(engine, {
		"months_passed": 13, "pending": "event", "phase": "waking", "step": 0, "actions_left": 0,
		"reign.moons_asleep": 12, "pending_info.event": "waking_strange", "sleep_chosen": false,
	})
	for id: String in IDS:
		if problem == "":
			problem = _has(engine, {id + ".people": 105})
	if problem == "":
		problem = _draws(engine, 0)
	if problem != "":
		return problem
	engine.choose(0)
	problem = _has(engine, {"mind": 6, "actions_left": 3, "phase": "acting", "months_passed": 13})
	return problem if problem != "" else _draws(engine, 0)


func test_t23_destroyed_asleep() -> String:
	var engine := _game(
			{"tether": 3, "blood": 5, "wounded": true}, [], [[1, 9], [41, 100]])
	_suspect(engine, {"severin": 9})
	engine.act("stillness", {})
	var problem := _has(engine, {
		"ending": "ending_destroyed", "phase": "over", "months_passed": 2,
		"reign.longest_sleep": 1, "actions_left": 0, "last_sleep.survived": false,
	})
	return problem if problem != "" else _draws(engine, 2)


func test_t24_found_and_awake() -> String:
	var engine := _game({"tether": 3, "blood": 5}, [], [[1, 9], [1, 40]])
	_suspect(engine, {"severin": 9})
	engine.act("stillness", {})
	var problem := _has(engine, {
		"months_passed": 2, "actions_left": 3, "ending": "", "phase": "acting",
		"last_sleep.discovered": true, "reign.hunters_beaten": 1,
	})
	return problem if problem != "" else _draws(engine, 2)


func test_t25_the_log_of_a_sleep() -> String:
	var engine := _game({"tether": 4, "blood": 5})
	_suspect(engine, {"dolj": 5})
	var entries: Array = engine.act("stillness", {})["entries"]
	var problem := _has(engine, {"months_passed": 7, "reign.moons_asleep": 6})
	if problem != "":
		return problem
	var asleep := false
	var month := 1
	for entry: Dictionary in entries:
		if entry.get("what") == "sleep_began":
			asleep = true
		elif asleep:
			if entry["why"] in ["income", "rumour"]:
				return "asleep: %s" % entry
			if entry["months_passed"] != month:
				month += 1
				problem = _same(entry, _change("months_passed", 1, month, "calendar", "", month),
						"first entry of month %d" % month)
				if problem != "":
					return problem
	return _same([asleep, month], [true, 7], "sleep and last month")


# --- The endings ---


func test_t26_the_sixth_province() -> String:
	var engine := _demesne()
	var problem := _has(engine, {
		"ending": "ending_demesne", "phase": "over", "actions_left": 2, "months_passed": 0,
		"waking_moons_ended": 0, "pending": "", "events.happened": [],
	})
	if problem == "":
		problem = _same(engine.log.slice(-3), [
			_change("grip", 2, 4, "bind_fear", "oltenia_plains"),
			_note("province_gained", "oltenia_plains", "bind_fear"),
			_note("game_over", "", "ending_demesne"),
		], "last entries")
	return problem if problem != "" else _draws(engine, 1)


func test_t27_hunters_at_the_end_of_time() -> String:
	for row: Array in [[false, [1, 55], "ending_time"], [true, [46, 100], "ending_destroyed"]]:
		var engine := _game({
			"waking_moons_ended": 35, "months_passed": 36, "blood": 5, "wounded": row[0],
		}, [], [row[1]])
		engine.reign["moons_asleep"] = 1
		_suspect(engine, {"severin": 10})
		_waits(engine, 3)
		var problem := _has(engine, {
			"pending": "hunters", "months_passed": 37, "waking_moons_ended": 36, "ending": "",
		})
		if problem != "":
			return problem
		engine.choose(0)
		problem = _has(engine, {"ending": row[2], "phase": "over"})
		if problem == "":
			problem = _draws(engine, 1)
		if problem != "":
			return problem
	return ""


func test_t28_no_sleep_after_the_last_moon() -> String:
	return _has(_out_of_time(), {
		"ending": "ending_time", "months_passed": 36, "reign.sleeps": 0, "reign.moons_asleep": 0,
		"sleep_chosen": false, "last_sleep": {},
	})


func test_t29_a_sleep_before_the_last_moon() -> String:
	var engine := _game(
			{"waking_moons_ended": 34, "months_passed": 34, "blood": 5, "tether": 7})
	engine.act("stillness", {})
	return _has(engine, {
		"waking_moons_ended": 35, "months_passed": 36, "actions_left": 3, "ending": "",
		"phase": "acting",
	})


func test_t31_after_the_end() -> String:
	var engine := _demesne()
	var problem := _refuses(engine, "act", ["wait", {}], "game_over")
	if problem == "":
		problem = _refuses(engine, "choose", [0], "game_over")
	if problem != "":
		return problem
	engine.new_game(_rng(986), "Vlad")
	var fresh := SimEngine.new()
	fresh.new_game(_rng(986), "Vlad")
	return _same(engine.snapshot(), fresh.snapshot(), "a new game")


func test_t32_the_record_of_provinces() -> String:
	var engine := _game({"blood": 5}, [], [[1, 40]])
	_hold(engine, ["mehedinti"])
	engine.map.provinces["dolj"]["grip"] = 4
	if engine.account() != {}:
		return "there is an account before the end"
	engine.act("bind_fear", {"province": "dolj"})
	var problem := _has(engine, {
		"reign.most_held": 3, "reign.provinces_taken": [
			{"province": "dolj", "months_passed": 0}, {"province": "mehedinti", "months_passed": 0},
		],
	})
	return problem if problem != "" else _draws(engine, 1)


func test_a_province_gained_by_a_choice_is_recorded() -> String:
	var engine := _game({}, ["first_death"], [[1, 65]])
	_hold(engine, ["mehedinti"])
	engine.map.provinces["dolj"]["grip"] = 4
	engine.act("hunt_kill", {"province": "dolj"})
	var problem := _has(engine, {"pending": "event", "reign.most_held": 2})
	if problem != "":
		return problem
	engine.choose(2)
	return _has(engine, {
		"reign.most_held": 3, "reign.provinces_taken": [
			{"province": "mehedinti", "months_passed": 0}, {"province": "dolj", "months_passed": 0},
		],
	})


func test_t33_the_record_of_hunts() -> String:
	var engine := _game({"tether": 7}, [], [[1, 65], [1, 65]])
	engine.act("hunt_gentle", {"province": "severin"})
	if engine.events.last_kill_province != "":
		return "a gentle hunt is kept as a kill"
	engine.act("hunt_kill", {"province": "severin"})
	var problem := _has(engine, {
		"reign.fed_gently": 1, "reign.killed": 1, "events.last_kill_province": "severin",
	})
	return problem if problem != "" else _draws(engine, 2)


func test_the_province_of_the_last_kill() -> String:
	# A failed hunt keeps the one before. The event that follows a kill names it.
	var engine := _game({}, ["first_death"], [[66, 100], [1, 65]])
	engine.events.last_kill_province = "severin"
	engine.act("hunt_kill", {"province": "gorj"})
	var problem := _has(engine, {"events.last_kill_province": "severin", "pending": ""})
	if problem != "":
		return problem
	engine.act("hunt_kill", {"province": "gorj"})
	return _has(engine, {
		"events.last_kill_province": "gorj", "pending": "event", "pending_info.province": "gorj",
	})


func test_t34_the_four_endings() -> String:
	# Ending, game, months passed, year, month, provinces held, waking moons.
	for row: Array in [
		["ending_sleep", _ataraxia(), 1, 986, 7, ["severin"], 1],
		["ending_destroyed", _destroyed(), 1, 986, 7, ["severin"], 1],
		["ending_demesne", _demesne(), 0, 986, 6, IDS, 0],
		["ending_time", _out_of_time(), 36, 989, 6, ["severin"], 36],
	]:
		var engine: SimEngine = row[1]
		var before := engine.snapshot()
		var account := engine.account()
		var problem := _same(account, {
			"ending": row[0], "lord_name": "Vlad", "months_passed": row[2], "year": row[3],
			"month": row[4], "provinces_held": row[5], "waking_moons_ended": row[6],
			"reign": before["reign"],
		}, "account")
		if problem == "":
			problem = _same(engine.log[-1], _note("game_over", "", row[0], row[2]), "last entry")
		if problem != "":
			return problem
		_spoil(account)
		problem = _same(engine.snapshot(), before, "%s after changing the account" % row[0])
		if problem != "":
			return problem
	return ""


# --- What can be done, and what is refused ---


func test_t35_options() -> String:
	var wanted := []
	for action: String in ["hunt_gentle", "hunt_kill"]:
		wanted.append_array(_per_province(action))
	for attribute: String in ATTRIBUTES:
		wanted.append(["study", {"attribute": attribute}])
	wanted.append(["meditate", {}])
	wanted.append_array(_per_province("bind_fear"))
	for id: String in IDS:
		for pay: String in ["iron", "food"]:
			wanted.append(["bind_bargain", {"province": id, "pay": pay}])
	wanted.append_array(_per_province("bind_awe"))
	wanted.append(["fortify", {}])
	wanted.append_array(_per_province("bounty"))
	wanted.append_array([["stillness", {}], ["wait", {}]])

	var engine := _game({}, EVENT_IDS)
	var before := engine.snapshot()
	var options := engine.options()
	var problem := _same(engine.snapshot(), before, "after options()")
	if problem == "":
		problem = _same(options.size(), 49, "number of options")
	if problem == "":
		problem = _same(options.map(func(option: Dictionary) -> Array:
			return [option["action"], option["args"]]), wanted, "options")
	if problem != "":
		return problem
	var accepted := 0
	for option in options:
		engine = _game({}, EVENT_IDS)
		if option["available"]:
			accepted += 1
			if option["reason"] != "" or not engine.act(option["action"], option["args"])["ok"]:
				return "%s was refused" % option
		else:
			problem = _refuses(engine, "act", [option["action"], option["args"]], option["reason"])
			if problem != "":
				return problem
	return "" if accepted > 0 else "nothing could be done"


func test_t36_at_a_stop() -> String:
	var steward := _game({"iron": 10}, ["the_steward"])
	steward.act("wait", {})
	var hunters := _worked_example()
	hunters.act("wait", {})
	for row: Array in [
		[steward, ["event", "province", "choices"]], [hunters, ["province", "choices"]],
	]:
		var engine: SimEngine = row[0]
		var options := engine.options()
		if options.size() != 49:
			return "%d options" % options.size()
		for option in options:
			if option["available"] or option["reason"] != "choice_pending":
				return "at a stop: %s" % option
		var problem := _same(engine.pending_info.keys(), row[1], "keys")
		if problem == "":
			problem = _same(engine.pending_info["choices"].size(), 3, "choices")
		if problem != "":
			return problem
		for choice: Dictionary in engine.pending_info["choices"]:
			problem = _same(choice.keys(), ["available", "reason", "chance", "parts"], "choice")
			if problem != "":
				return problem
	return _same(hunters.pending_info["choices"][0]["chance"], 55, "chance to fight")


func test_t38_act_refused() -> String:
	var problem := _refuses(SimEngine.new(), "act", ["wait", {}], "not_started")
	if problem == "":
		problem = _refuses(_out_of_time(), "act", ["wait", {}], "game_over")
	if problem != "":
		return problem
	# The first reason of the table counts, also when a later one is true too.
	for row: Array in [
		[SimEngine.new(), "not_started"], [_out_of_time(), "game_over"],
		[_at_event(), "choice_pending"], [_at_hunters(), "choice_pending"],
		[_game(), "unknown_action"],
	]:
		problem = _refuses(row[0], "act", ["dance", {}], row[1])
		if problem != "":
			return problem

	for row: Array in [
		["hunt_gentle", {}], ["hunt_kill", {"province": "atlantis"}],
		["hunt_kill", {"province": 3}], ["hunt_kill", {"province": null}],
		["hunt_kill", {"province": "teleorman"}], ["bind_fear", {"attribute": "body"}],
		["bind_awe", {"province": ""}], ["bounty", {}], ["study", {}],
		["study", {"attribute": "blood"}], ["bind_bargain", {"province": "severin"}],
		["bind_bargain", {"province": "severin", "pay": "blood"}],
		["bind_bargain", {"province": "atlantis", "pay": "iron"}],
		["bind_bargain", {"pay": "iron"}],
	]:
		# At 0 Blood, a gentle hunt has a reason of its own as well.
		problem = _refuses(_game({"blood": 0}), "act", row, "bad_args")
		if problem != "":
			return problem

	for row: Array in [
		[{}, "hunt_kill", {"province": "dolj"}, "out_of_reach"],
		[{"blood": 0}, "hunt_gentle", {"province": "severin"}, "starving"],
		[{"mind": 10}, "study", {"attribute": "mind"}, "attribute_full"],
		[{"tether": 7}, "meditate", {}, "tether_full"],
		[{"severin.grip": 12}, "bind_fear", {"province": "severin"}, "grip_full"],
		[{}, "bind_bargain", {"province": "gorj", "pay": "iron"}, "not_enough_either"],
		[{"food": 2}, "bind_bargain", {"province": "gorj", "pay": "iron"}, "not_enough_iron"],
		[{"iron": 2}, "bind_bargain", {"province": "gorj", "pay": "food"}, "not_enough_food"],
		[{"blood": 0}, "bind_awe", {"province": "gorj"}, "not_enough_blood"],
		[{"fortification": 3, "iron": 6}, "fortify", {}, "fortification_full"],
		[{"iron": 5}, "fortify", {}, "not_enough_iron"],
		[{"food": 3}, "bounty", {"province": "severin"}, "no_suspicion"],
		[{"severin.suspicion": 1}, "bounty", {"province": "severin"}, "not_enough_food"],
	]:
		problem = _refuses(_game(row[0]), "act", [row[1], row[2]], row[3])
		if problem != "":
			return problem
	return ""


func test_t38_choose_refused() -> String:
	var rows := []
	# The index is bad as well in the first three.
	for index: int in [-1, 0, 3]:
		rows.append_array([
			[SimEngine.new(), index, "not_started"], [_out_of_time(), index, "game_over"],
			[_game(), index, "nothing_pending"],
		])
	for index: int in [-1, 3, 100]:
		rows.append_array([[_at_event(), index, "bad_index"], [_at_hunters(), index, "bad_index"]])
	var thirsty := _game({"iron": 10, "blood": 0}, ["the_steward"])
	thirsty.act("wait", {})
	rows.append([thirsty, 2, "not_enough_blood"])
	# Judged by what the lord has when choosing.
	var poor := _at_event()
	poor.iron = 2
	rows.append([poor, 0, "not_enough_iron"])
	for row: Array in rows:
		var problem := _refuses(row[0], "choose", [row[1]], row[2])
		if problem != "":
			return problem
	poor.iron = 3
	return "" if poor.choose(0)["ok"] else "a choice that can be paid was refused"


func test_unused_keys_are_ignored() -> String:
	var engine := _game()
	return "" if engine.act("wait", {"province": "atlantis", "x": 1})["ok"] else "refused"


# --- Whole games ---


func test_t37_the_log_adds_up() -> String:
	var long_games := 0
	for number in 8:
		var engine := SimEngine.new()
		engine.new_game(_rng(1000 + number), "Vlad")
		var chooser := _rng(number)
		var numbers := START_NUMBERS.duplicate()
		for id: String in IDS:
			numbers[id + ".people"] = 100
			numbers[id + ".grip"] = 9 if id == "severin" else 0
			numbers[id + ".suspicion"] = 0
		var seen := 0
		while engine.phase != "over" and engine.months_passed < 20:
			var result := _random_move(engine, chooser)
			var problem := _same(result["entries"], engine.log.slice(seen), "entries")
			if problem == "":
				problem = _add_up(numbers, result["entries"])
			if problem == "":
				problem = _compare_numbers(engine, numbers)
			if problem == "":
				problem = _out_of_limits(engine)
			if problem != "":
				return "game %d, month %d: %s" % [number, engine.months_passed, problem]
			seen = engine.log.size()
		if engine.months_passed >= 20:
			long_games += 1
	return "" if long_games > 0 else "no game lasted 20 moons"


func test_t39_the_same_seed_gives_the_same_game() -> String:
	return _play_two(false)


func test_t40_looking_changes_nothing() -> String:
	return _play_two(true)


func test_t42_rumour_in_list_order() -> String:
	var engine := _game({"blood": 5}, [], [[1, 30], [31, 100], [1, 30]])
	_hold(engine, ["gorj", "mehedinti"])
	var entries: Array = _waits(engine, 3)["entries"]
	var rumours := entries.filter(
			func(entry: Dictionary) -> bool: return entry["why"] == "rumour")
	var problem := _same(_without_rolls(rumours), [
		_roll(30, true, "rumour", "gorj"), _change("suspicion", 1, 1, "rumour", "gorj"),
		_roll(30, false, "rumour", "mehedinti"),
		_roll(30, true, "rumour", "severin"), _change("suspicion", 1, 1, "rumour", "severin"),
	], "rumours")
	return problem if problem != "" else _draws(engine, 3)


# --- Looking at the engine ---


func test_snapshot_before_the_first_game() -> String:
	var engine := SimEngine.new()
	var before := engine.snapshot()
	var problem := _same([before["phase"], engine.options(), engine.sleep_preview()],
			["none", [], {}], "before the first game")
	return problem if problem != "" else _same(engine.snapshot(), before, "second snapshot")


func test_snapshot_is_a_copy_of_everything() -> String:
	var engine := _at_hunters()
	var before := engine.snapshot()
	_spoil(engine.snapshot())
	var problem := _same(engine.snapshot(), before, "after changing a snapshot")
	if problem != "":
		return problem
	engine.rng.randi_range(1, 100)
	if engine.snapshot() == before:
		return "a draw does not show"
	engine = _at_hunters()
	before = engine.snapshot()
	engine.events.happened.append("x")
	if engine.snapshot() == before:
		return "an event that happened does not show"
	engine.events.happened.erase("x")
	engine.events.last_kill_province = "gorj"
	return "the last kill does not show" if engine.snapshot() == before else ""


func test_entries_are_copies() -> String:
	var engine := _game()
	var result := engine.act("wait", {})
	var before := engine.snapshot()
	_spoil(result)
	return _same(engine.snapshot(), before, "after changing a result")


func test_sleep_preview() -> String:
	var engine := _game({"tether": 3})
	_suspect(engine, {"severin": 4, "gorj": 9})
	var before := engine.snapshot()
	var problem := _same(engine.sleep_preview(), {"tether": 3, "length": 12, "chance": 4}, "preview")
	return problem if problem != "" else _same(engine.snapshot(), before, "after the preview")


func test_new_game_forgets_the_events() -> String:
	var engine := _game({"iron": 10}, ["the_steward"])
	engine.act("wait", {})
	engine.events.last_kill_province = "gorj"
	engine.new_game(_rng(1), "Vlad")
	return _has(engine, {
		"events.happened": [], "events.last_kill_province": "", "pending": "", "log": [],
	})


func test_a_played_engine_is_freed() -> String:
	# Played in another function, because a hidden value of this one could still
	# refer to the engine.
	var kept := []
	var weak := _played_engine(kept)
	kept.clear()
	return "the engine is still there" if weak.get_ref() != null else ""


func test_no_display_name_in_the_engine() -> String:
	var words := IDS + ["Tether", "Nemișcarea", "Ataraxia", "Stillness"]
	for id: String in IDS:
		words.append(SimEngine.new().map.provinces[id]["name"])
	var source := FileAccess.get_file_as_string(ENGINE_FILE)
	var quoted := RegEx.create_from_string("\"[^\"\\n]*\"").search_all(source)
	if quoted.is_empty():
		return "no quoted string was found"
	for found in quoted:
		for word: String in words:
			if found.get_string().contains(word):
				return "%s holds %s" % [found.get_string(), word]
	return ""


# --- Games that several tests use ---


## The state of section 8, before the last action.
func _worked_example() -> SimEngine:
	var engine := _game({
		"blood": 1, "iron": 2, "food": 1, "months_passed": 3, "waking_moons_ended": 3,
		"actions_left": 1,
	}, [], [[11, 100], [1, 15], [16, 100], [1, 55]])
	engine.events.happened = ["gates_of_trajan", "second_province", "the_priest"]
	_hold(engine, ["mehedinti"])
	_suspect(engine, {"severin": 1, "mehedinti": 9})
	# Held since before this moon, so the record knows it.
	engine.note_held()
	return engine


## T19, played to its end.
func _ataraxia() -> SimEngine:
	var engine := _game({"tether": 1, "blood": 1}, ["the_starving"], [[1, 10]])
	_waits(engine, 3)
	return engine


## T20.
func _destroyed() -> SimEngine:
	var engine := _game(
			{"wounded": true, "blood": 1}, ["the_starving"], [[11, 100], [46, 100]])
	_suspect(engine, {"severin": 10})
	_waits(engine, 3)
	engine.choose(0)
	return engine


## T26.
func _demesne() -> SimEngine:
	var engine := _game({}, EVENT_IDS, [[1, 45]])
	_hold(engine, IDS)
	engine.map.provinces["oltenia_plains"]["grip"] = 2
	engine.act("bind_fear", {"province": "oltenia_plains"})
	return engine


## T28.
func _out_of_time() -> SimEngine:
	var engine := _game(
			{"waking_moons_ended": 35, "months_passed": 35, "blood": 5, "tether": 7})
	engine.act("stillness", {})
	return engine


func _at_event() -> SimEngine:
	var engine := _game({"iron": 10}, ["the_steward"])
	engine.act("wait", {})
	return engine


func _at_hunters() -> SimEngine:
	var engine := _game({"blood": 5})
	_suspect(engine, {"severin": 10})
	_waits(engine, 3)
	return engine


func _played_engine(keep_in: Array) -> WeakRef:
	var engine := _at_hunters()
	engine.choose(0)
	engine.act("stillness", {})
	engine.snapshot()
	keep_in.append(engine)
	return weakref(engine)


# --- Helpers ---


func _rng(used: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = used
	return rng


## A new game with these values, where every event but those named has happened
## and the draws fall in these ranges. Keys are as in _value.
func _game(values: Dictionary = {}, but: Array = [], draws: Array = []) -> SimEngine:
	var engine := SimEngine.new()
	var rng := _rng(986) if draws.is_empty() else Helper.rng_for(draws)
	_seed = rng.seed
	engine.new_game(rng, "Vlad")
	for id: String in EVENT_IDS:
		if not id in but:
			engine.events.happened.append(id)
	for key: String in values:
		var path := key.split(".")
		if path.size() == 2:
			engine.map.provinces[path[0]][path[1]] = values[key]
		elif path[0] in LORD_NUMBERS:
			engine.lord.set(key, values[key])
		else:
			engine.set(key, values[key])
	return engine


func _hold(engine: SimEngine, ids: Array) -> void:
	for id: String in ids:
		engine.map.provinces[id]["grip"] = engine.map.grip_needed(id)


func _suspect(engine: SimEngine, suspicion: Dictionary) -> void:
	for id: String in suspicion:
		engine.map.provinces[id]["suspicion"] = suspicion[id]


## The result of the last one.
func _waits(engine: SimEngine, count: int) -> Dictionary:
	var result := {}
	for i in count:
		result = engine.act("wait", {})
	return result


func _event_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SimEngine.EVENTS_PATH))


func _per_province(action: String) -> Array:
	return IDS.map(func(id: String) -> Array: return [action, {"province": id}])


func _filled(value: Variant, count: int) -> Array:
	var list := []
	list.resize(count)
	list.fill(value)
	return list


## "" if the state has these values. A key is a field of the engine or of the
## lord, or a path: "severin.people", "reign.sleeps", "events.happened".
func _has(engine: SimEngine, wanted: Dictionary) -> String:
	for key: String in wanted:
		var problem := _same(_value(engine, key), wanted[key], key)
		if problem != "":
			return problem
	return ""


func _value(engine: SimEngine, key: String) -> Variant:
	var path := key.split(".")
	var value: Variant
	if path[0] in IDS:
		value = engine.map.provinces[path[0]]
	elif path[0] in LORD_NUMBERS:
		value = engine.lord.get(path[0])
	else:
		value = engine.get(path[0])
	for i in range(1, path.size()):
		value = value.get(path[i])
	return value


## "" if exactly count draws were made in the latest _game.
func _draws(engine: SimEngine, count: int) -> String:
	return "" if Helper.made_draws(engine.rng, _seed, count) else "not exactly %d draws" % count


## "" if the call is refused with the reason and changes nothing.
func _refuses(engine: SimEngine, call_name: String, arguments: Array, reason: String) -> String:
	var before := engine.snapshot()
	var result: Dictionary = engine.callv(call_name, arguments)
	var label := "%s%s" % [call_name, arguments]
	var problem := _same(result, {"ok": false, "reason": reason, "entries": []}, label)
	return problem if problem != "" else _same(engine.snapshot(), before, "state after " + label)


## Takes one of the things that can be done now, chosen by another generator.
func _random_move(engine: SimEngine, chooser: RandomNumberGenerator) -> Dictionary:
	var indexes := []
	if engine.pending == "":
		var options := engine.options()
		for i in options.size():
			if options[i]["available"]:
				indexes.append(i)
		var option := options[indexes[chooser.randi_range(0, indexes.size() - 1)]]
		return engine.act(option["action"], option["args"])
	var choices: Array = engine.pending_info["choices"]
	for i in choices.size():
		if choices[i]["available"]:
			indexes.append(i)
	return engine.choose(indexes[chooser.randi_range(0, indexes.size() - 1)])


func _play_two(look: bool) -> String:
	var engines: Array[SimEngine] = [SimEngine.new(), SimEngine.new()]
	var choosers := [_rng(7), _rng(7)]
	for engine in engines:
		engine.new_game(_rng(986), "Vlad")
	for call_number in 1000:
		if engines[0].phase == "over" and engines[1].phase == "over":
			return "" if call_number > 10 else "the game was over after %d calls" % call_number
		for i in 2:
			if not _random_move(engines[i], choosers[i])["ok"]:
				return "call %d was refused" % call_number
		if look:
			engines[1].options()
			engines[1].account()
			engines[1].date()
			engines[1].sleep_preview()
			engines[1].snapshot()
		if engines[0].snapshot() != engines[1].snapshot():
			return "the games differ after call %d" % call_number
		var problem := _out_of_limits(engines[0])
		if problem != "":
			return "after call %d: %s" % [call_number, problem]
	return "the games did not end"


## Adds the changes among the entries to numbers, checking each on the way.
func _add_up(numbers: Dictionary, entries: Array) -> String:
	for entry: Dictionary in entries:
		if entry["kind"] == "change":
			var key: String = entry["what"]
			if key in ["people", "grip", "suspicion"]:
				key = "%s.%s" % [entry["province"], key]
			if entry["change"] == 0 or not numbers.has(key):
				return "a wrong entry: %s" % entry
			numbers[key] += entry["change"]
			if entry["now"] != numbers[key]:
				return "%s, but the sum is %d" % [entry, numbers[key]]
		if entry["months_passed"] != numbers["months_passed"]:
			return "a wrong month: %s" % entry
	return ""


func _compare_numbers(engine: SimEngine, numbers: Dictionary) -> String:
	for key: String in numbers:
		if int(_value(engine, key)) != numbers[key]:
			return "%s is %s, the log says %d" % [key, _value(engine, key), numbers[key]]
	return ""


func _out_of_limits(engine: SimEngine) -> String:
	for what: String in LIMITS:
		var values := []
		if what in ["people", "suspicion"]:
			for id: String in IDS:
				values.append(engine.map.provinces[id][what])
		else:
			values.append(_value(engine, what))
		for value: int in values:
			if value < LIMITS[what][0] or (LIMITS[what][1] >= 0 and value > LIMITS[what][1]):
				return "%s is %d" % [what, value]
	for id: String in IDS:
		var grip: int = engine.map.provinces[id]["grip"]
		if grip < 0 or grip > engine.map.grip_max(id):
			return "grip of %s is %d" % [id, grip]
	if not engine.map.is_held("severin"):
		return "home is not held"
	if engine.months_passed != engine.waking_moons_ended + engine.reign["moons_asleep"]:
		return "the moons do not add up"
	return ""


## Changes every value in a Dictionary or Array, at every depth.
func _spoil(value: Variant) -> void:
	for key: Variant in value.keys() if value is Dictionary else range(value.size()):
		if value[key] is Dictionary or value[key] is Array:
			_spoil(value[key])
		elif value[key] is String:
			value[key] += "x"
		elif value[key] is bool:
			value[key] = not value[key]
		elif value[key] is int:
			value[key] += 1
	if value is Dictionary:
		value["added"] = 1
	else:
		value.resize(value.size() + 1)


## Copies of the entries without the number drawn, which a test cannot know.
func _without_rolls(entries: Array) -> Array:
	var copies := entries.duplicate(true)
	for entry: Dictionary in copies:
		entry.erase("roll")
	return copies


func _change(what: String, change: int, now: int, why: String, province: String = "",
		months: int = 0) -> Dictionary:
	return {
		"kind": "change", "months_passed": months, "what": what, "province": province,
		"change": change, "now": now, "why": why,
	}


func _roll(chance: int, success: bool, why: String, province: String = "",
		months: int = 0) -> Dictionary:
	return {
		"kind": "roll", "months_passed": months, "province": province, "chance": chance,
		"success": success, "why": why,
	}


func _note(what: String, province: String, why: String, months: int = 0) -> Dictionary:
	return {
		"kind": "note", "months_passed": months, "what": what, "province": province, "why": why,
	}


func _same(found: Variant, wanted: Variant, label: String) -> String:
	return "" if found == wanted else "%s: wanted %s, got %s" % [label, wanted, found]
