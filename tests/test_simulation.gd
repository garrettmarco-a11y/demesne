extends RefCounted
## The parts of the 500-game test, and the tests of those parts: P1 to P20, F1,
## F3 and F4 of hub/specs/simulation.md, section 11. No game is played here yet.
## Each test returns "" to pass, or a message to fail.

const Strategies := preload("res://tests/sim_strategies.gd")
const STRATEGIES_FILE := "res://tests/sim_strategies.gd"
const ENDINGS := ["ending_demesne", "ending_time", "ending_destroyed", "ending_sleep"]

## Least and most, both included; -1 for no upper limit. Typed here and not taken
## from SimBalance, or a wrong constant there would pass (section 7).
const FACT_LIMITS := {
	"body": [0, 10],
	"mind": [0, 10],
	"soul": [0, 10],
	"blood": [0, 5],
	"tether": [0, 10],
	"iron": [0, -1],
	"food": [0, -1],
	"fortification": [0, 3],
	"actions_left": [0, 3],
}
const PROVINCE_LIMITS := {"suspicion": [0, 10], "people": [1, 1000000000]}
const WAKING_MOONS_LIMITS := [0, 36]

## The answers of section 4, typed again here to check those of the strategies.
const EVENT_ANSWERS := {
	"gates_of_trajan": {"gentle": [0, 2], "cruel": [1]},
	"first_death": {"gentle": [0], "cruel": [2]},
	"second_province": {"gentle": [0], "cruel": [0]},
	"the_priest": {"gentle": [1, 0], "cruel": [2]},
	"the_steward": {"gentle": [0, 1], "cruel": [1]},
	"mirror_night": {"gentle": [2, 0], "cruel": [1]},
	"the_starving": {"gentle": [0, 1], "cruel": [1]},
	"pecheneg_riders": {"gentle": [0, 2], "cruel": [1]},
	"waking_strange": {"gentle": [0], "cruel": [1]},
	"the_rival": {"gentle": [0], "cruel": [2]},
}


## Notices every error while it is added with OS.add_logger. Errors can come from
## any thread, so the lists are behind a lock.
class ErrorListener extends Logger:
	var _lock := Mutex.new()
	var _errors: Array[String] = []
	var _warnings := 0

	func _log_error(_function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		if error_type == ERROR_TYPE_WARNING:
			_warnings += 1
		else:
			_errors.append("%s (%s:%d)" % [code if rationale == "" else rationale, file, line])
		_lock.unlock()

	## A copy of the errors so far.
	func errors() -> Array[String]:
		_lock.lock()
		var found := _errors.duplicate()
		_lock.unlock()
		return found

	## Warnings fail nothing. They are counted to show that the listener hears them.
	func warnings() -> int:
		_lock.lock()
		var found := _warnings
		_lock.unlock()
		return found


# --- The parts that the loop will use ---


## What a strategy may know: only what a player can see (section 2).
static func facts_of(engine: SimEngine) -> Dictionary:
	var lord := engine.lord
	var map := engine.map
	var provinces := []
	for id in map.ids:
		var province: Dictionary = map.provinces[id]
		provinces.append({
			"id": id,
			"home": province["home"],
			"people": province["people"],
			"grip": province["grip"],
			"suspicion": province["suspicion"],
			"held": map.is_held(id),
			"grip_needed": map.grip_needed(id),
			"grip_max": map.grip_max(id),
		})
	return {
		"body": lord.body,
		"mind": lord.mind,
		"soul": lord.soul,
		"blood": lord.blood,
		"tether": lord.tether,
		"wounded": lord.wounded,
		"starving_moons": lord.starving_moons,
		"iron": engine.iron,
		"food": engine.food,
		"fortification": engine.fortification,
		"actions_left": engine.actions_left,
		"provinces": provinces,
	}


## The options that can be taken now, in the order the engine gives them.
static func available_options(engine: SimEngine) -> Array:
	return SimActions.options(engine).filter(
			func(option: Dictionary) -> bool: return option["available"])


## What the check needs besides the facts, and a strategy is not told.
## `available` is what available_options gives now.
static func check_data_of(engine: SimEngine, available: Array) -> Dictionary:
	var defences := {}
	for id in engine.map.ids:
		defences[id] = engine.map.provinces[id]["defence"]
	return {
		"defences": defences,
		"waking_moons_ended": engine.waking_moons_ended,
		"ending": engine.ending,
		"pending": engine.pending,
		"options_available": available.size(),
		"choices_available": engine.pending_info.get("choices", []).filter(
				func(choice: Dictionary) -> bool: return choice["available"]).size(),
	}


## The state after a step (section 7): "" or the first fault, with the value and
## its limit.
static func state_fault(facts: Dictionary, data: Dictionary) -> String:
	for what: String in FACT_LIMITS:
		var fault := _number_fault(what, facts.get(what), FACT_LIMITS[what])
		if fault != "":
			return fault
	var fault_of_moons := _number_fault(
			"waking_moons_ended", data["waking_moons_ended"], WAKING_MOONS_LIMITS)
	if fault_of_moons != "":
		return fault_of_moons

	var homes := 0
	for province: Dictionary in facts["provinces"]:
		var id: String = province["id"]
		var needed: int = 3 + 2 * data["defences"][id]
		var limits := PROVINCE_LIMITS.duplicate()
		limits["grip"] = [needed if province["home"] else 0, needed + 3]
		for what: String in limits:
			var fault := _number_fault("%s in %s" % [what, id], province.get(what), limits[what])
			if fault != "":
				return fault
		if province["home"]:
			homes += 1
			if not province["held"]:
				return "the home province %s is not held" % id
	if homes != 1:
		return "%d home provinces, limit 1" % homes

	var pending: String = data["pending"]
	var ending: String = data["ending"]
	if not pending in ["", "event", "hunters"]:
		return "pending is \"%s\", limit \"\", \"event\" or \"hunters\"" % pending
	if ending != "":
		return "" if ending in ENDINGS else "ending is \"%s\", limit \"\" or %s" % [
			ending, ", ".join(ENDINGS)]
	if pending == "" and data["options_available"] < 1:
		return "options available is %d, limit 1 or more" % data["options_available"]
	if pending != "" and data["choices_available"] < 1:
		return "choices available is %d, limit 1 or more" % data["choices_available"]
	return ""


## The step itself (section 7): "" or what is wrong with the move. `action` is ""
## for a choice, `available` the options the strategy had, `result` what the
## engine returned.
static func move_fault(strategy: String, action: String, available: Array,
		result: Dictionary) -> String:
	if not result["ok"]:
		return "refused: %s" % result["reason"]
	if strategy == "cruel" and action == "hunt_gentle":
		return "cruel used hunt_gentle"
	if strategy == "gentle" and action == "hunt_kill":
		for option: Dictionary in available:
			if option["action"] == "hunt_gentle":
				return "gentle used hunt_kill while hunt_gentle was available"
	return ""


## The line of section 8. `counts` has the number of games for each ending id.
static func result_line(strategy: String, counts: Dictionary) -> String:
	var games := 0
	var parts := PackedStringArray()
	for ending: String in ENDINGS:
		games += counts[ending]
		parts.append("%s %d" % [ending, counts[ending]])
	return "SIMULATION %s: %d games, %s, all six %.1f%%" % [
		strategy, games, ", ".join(parts), 100.0 * counts["ending_demesne"] / games]


static func _number_fault(what: String, value: Variant, limits: Array) -> String:
	if not value is int:
		return "%s is %s, not a whole number" % [what, value]
	if limits[1] == -1:
		return "" if value >= limits[0] else "%s is %d, limit %d or more" % [
			what, value, limits[0]]
	if value < limits[0] or value > limits[1]:
		return "%s is %d, limit %d to %d" % [what, value, limits[0], limits[1]]
	return ""


# --- The strategies choose as written: gentle ---


func test_p1_gentle_hunts_first() -> String:
	return _acts("P1", "gentle", {}, "hunt_gentle", {"province": "gorj"})


func test_p2_gentle_kills_only_at_0_blood() -> String:
	return _acts("P2", "gentle", {"blood": 0}, "hunt_kill", {"province": "gorj"})


func test_p3_gentle_hunts_in_the_quietest() -> String:
	return _acts("P3", "gentle", {"gorj.suspicion": 1}, "hunt_gentle", {"province": "mehedinti"})


func test_p4_gentle_gives_bounty() -> String:
	return _acts("P4", "gentle", {"severin.suspicion": 7, "food": 3},
			"bounty", {"province": "severin"})


func test_p5_gentle_bargains_without_food_for_bounty() -> String:
	return _acts("P5", "gentle", {"severin.suspicion": 7, "food": 2, "blood": 3, "mind": 8},
			"bind_bargain", {"province": "mehedinti", "pay": "food"})


func test_p6_gentle_sleeps_with_the_last_action() -> String:
	var problem := _acts("P6", "gentle", {"wounded": true, "blood": 3, "actions_left": 1},
			"stillness")
	if problem != "":
		return problem
	return _acts("P6", "gentle", {"wounded": true, "blood": 3, "actions_left": 2},
			"study", {"attribute": "mind"})


func test_p7_gentle_meditates() -> String:
	return _acts("P7", "gentle", {"blood": 3, "tether": 5}, "meditate")


func test_p8_gentle_pays_with_what_it_has_more_of() -> String:
	var problem := _acts("P8", "gentle", {"blood": 3, "mind": 8, "iron": 2, "food": 2},
			"bind_bargain", {"province": "mehedinti", "pay": "iron"})
	if problem != "":
		return problem
	return _acts("P8", "gentle", {"blood": 3, "mind": 8, "iron": 2, "food": 3},
			"bind_bargain", {"province": "mehedinti", "pay": "food"})


func test_p9_gentle_studies_then_waits() -> String:
	var problem := _acts("P9", "gentle", {"blood": 3, "mind": 8}, "study", {"attribute": "mind"})
	if problem != "":
		return problem
	return _acts("P9", "gentle", {"blood": 3, "mind": 10}, "wait")


func test_gentle_gives_bounty_in_the_loudest() -> String:
	var problem := _acts("loudest first", "gentle",
			{"gorj.suspicion": 8, "severin.suspicion": 7, "food": 3},
			"bounty", {"province": "gorj"})
	if problem == "":
		problem = _acts("loudest last", "gentle",
				{"gorj.suspicion": 7, "severin.suspicion": 8, "food": 3},
				"bounty", {"province": "severin"})
	if problem == "":
		problem = _acts("loudest equal", "gentle",
				{"gorj.suspicion": 7, "severin.suspicion": 7, "food": 3},
				"bounty", {"province": "gorj"})
	if problem == "":
		# Dolj is the loudest, but out of reach.
		problem = _acts("loudest out of reach", "gentle",
				{"dolj.suspicion": 9, "severin.suspicion": 6, "food": 3},
				"hunt_gentle", {"province": "gorj"})
	return problem


# --- The strategies choose as written: cruel ---


func test_p10_cruel_binds_by_fear() -> String:
	return _acts("P10", "cruel", {}, "bind_fear", {"province": "mehedinti"})


func test_p11_cruel_kills_when_low_on_blood() -> String:
	var problem := _acts("P11", "cruel", {"blood": 1}, "hunt_kill", {"province": "gorj"})
	if problem != "":
		return problem
	return _acts("P11", "cruel", {"blood": 0}, "hunt_kill", {"province": "gorj"})


func test_p12_cruel_meditates() -> String:
	return _acts("P12", "cruel", {"tether": 2}, "meditate")


func test_p13_cruel_sleeps_when_hot() -> String:
	var problem := _acts("P13", "cruel", {"severin.suspicion": 7, "tether": 4, "blood": 4},
			"stillness")
	if problem != "":
		return problem
	return _acts("P13", "cruel", {"severin.suspicion": 7, "tether": 4, "blood": 3},
			"hunt_kill", {"province": "gorj"})


func test_p14_cruel_binds_when_the_sleep_is_short() -> String:
	return _acts("P14", "cruel", {"severin.suspicion": 7, "tether": 5, "blood": 4},
			"bind_fear", {"province": "mehedinti"})


func test_p15_cruel_sleeps_when_wounded() -> String:
	return _acts("P15", "cruel", {"wounded": true, "blood": 4}, "stillness")


func test_p16_cruel_binds_where_least_is_missing() -> String:
	return _acts("P16", "cruel", {"mehedinti.grip": 7},
			"bind_fear", {"province": "oltenia_plains"})


func test_next_province_by_chance_if_equal() -> String:
	# Gorj then needs 7 more, as Mehedinti does, and is first, but is harder.
	return _acts("equal need", "cruel", {"gorj.grip": 2}, "bind_fear", {"province": "mehedinti"})


# --- Hunters and events ---


func test_p17_hunters() -> String:
	for strategy: String in ["gentle", "cruel"]:
		for row: Array in [[{}, 0], [{"mind": 7}, 1]]:
			var engine := _game(row[0])
			engine.pending = "hunters"
			engine.pending_info = {"province": "severin", "choices": SimHunters.choices(engine)}
			var problem := _chooses("P17", strategy, engine, engine.pending, engine.pending_info,
					row[1])
			if problem != "":
				return problem
	return ""


func test_p18_events() -> String:
	var engine := _game({})
	for event: String in EVENT_ANSWERS:
		for strategy: String in EVENT_ANSWERS[event]:
			var listed: Array = EVENT_ANSWERS[event][strategy]
			var problem := _chooses("P18", strategy, engine, "event",
					_event_info(event, [0, 1, 2]), listed[0])
			if problem != "":
				return problem
			var others := [0, 1, 2]
			others.erase(listed[0])
			# The second one listed, otherwise the lowest that is left.
			var expected: int = listed[1] if listed.size() > 1 else others[0]
			problem = _chooses("P18, first unavailable", strategy, engine, "event",
					_event_info(event, others), expected)
			if problem != "":
				return problem
	for strategy: String in ["gentle", "cruel"]:
		var problem := _chooses("P18, unknown event", strategy, engine, "event",
				_event_info("not_an_event", [1, 2]), 1)
		if problem != "":
			return problem
	return ""


# --- Random ---


func test_p19_random_picks_every_option() -> String:
	var engine := _game({})
	var rng := _generator(hash(1))
	var available := available_options(engine)
	var times := {}
	for i in 1000:
		# _ask also checks that the engine, and so its generator, has not moved.
		var asked := _ask("random", engine, rng)
		if asked["problem"] != "":
			return "P19, pick %d: %s" % [i, asked["problem"]]
		if not available.has(asked["answer"]):
			return "P19: picked %s, which is not available" % asked["answer"]
		times[asked["answer"]] = true
	if times.size() != available.size():
		return "P19: %d of %d options were picked" % [times.size(), available.size()]
	return ""


func test_p20_random_picks_every_choice() -> String:
	var engine := _game({})
	var rng := _generator(hash(1))
	var info := _event_info("the_priest", [0, 2])
	var times := {}
	for i in 100:
		var asked := _ask("random", engine, rng, "event", info)
		if asked["problem"] != "":
			return "P20, pick %d: %s" % [i, asked["problem"]]
		times[asked["answer"]] = true
	var picked := times.keys()
	picked.sort()
	return "" if picked == [0, 2] else "P20: picked %s, not 0 and 2" % [picked]


func test_random_draws_for_a_single_option() -> String:
	var rng := _generator(hash(1))
	var facts := facts_of(_game({}))
	var option := {"action": "wait", "args": {}, "available": true, "reason": "",
			"chance": -1, "parts": []}
	var before := rng.state
	if Strategies.pick_action("random", facts, [option], rng) != option:
		return "the only option was not picked"
	if rng.state != _state_after_draw(before, 1):
		return "not one draw for a single option"
	before = rng.state
	if Strategies.pick_choice("random", facts, "event", _event_info("the_priest", [1]), rng) != 1:
		return "the only choice was not picked"
	return "" if rng.state == _state_after_draw(before, 1) else "not one draw for a single choice"


# --- What the strategies know ---


func test_facts() -> String:
	var engine := _game({
		"body": 1, "mind": 2, "soul": 3, "blood": 4, "tether": 6, "wounded": true,
		"starving_moons": 2, "iron": 8, "food": 9, "fortification": 1, "actions_left": 2,
		"gorj.people": 140, "gorj.grip": 5, "gorj.suspicion": 3, "oltenia_plains.grip": 3,
	})
	var expected := {
		"body": 1, "mind": 2, "soul": 3, "blood": 4, "tether": 6, "wounded": true,
		"starving_moons": 2, "iron": 8, "food": 9, "fortification": 1, "actions_left": 2,
		"provinces": [
			_province_facts("dolj", 0, 5),
			_province_facts("gorj", 5, 9).merged({"people": 140, "suspicion": 3}, true),
			_province_facts("mehedinti", 0, 7),
			_province_facts("olt", 0, 5),
			_province_facts("oltenia_plains", 3, 3).merged({"held": true}, true),
			_province_facts("severin", 9, 9).merged({"home": true, "held": true}, true),
		],
	}
	var facts := facts_of(engine)
	return "" if facts == expected else "facts are %s, not %s" % [facts, expected]


func test_strategies_know_no_province_and_no_engine() -> String:
	var source := FileAccess.get_file_as_string(STRATEGIES_FILE)
	if source == "":
		return "cannot read %s" % STRATEGIES_FILE
	var pattern := RegEx.create_from_string(
			"\\b([Ee]ngine|%s)\\b|\\bSim[A-Z]" % "|".join(_game({}).map.ids))
	var found := pattern.search(source)
	return "" if found == null else "%s names %s" % [STRATEGIES_FILE, found.get_string()]


# --- The checks can fail ---


func test_f1_good_facts_pass() -> String:
	var engine := _game({})
	var fault := _fault_now(engine)
	if fault != "":
		return "F1, new game: %s" % fault
	# Every limit itself is still good.
	var lowest := {
		"body": 0, "mind": 0, "soul": 0, "blood": 0, "tether": 0, "iron": 0, "food": 0,
		"fortification": 0, "actions_left": 0, "waking_moons_ended": 0, "severin.grip": 9,
	}
	var highest := {
		"body": 10, "mind": 10, "soul": 10, "blood": 5, "tether": 10, "iron": 1000000,
		"food": 1000000, "fortification": 3, "actions_left": 3, "waking_moons_ended": 36,
		"dolj.grip": 8, "gorj.grip": 12, "mehedinti.grip": 10, "olt.grip": 8,
		"oltenia_plains.grip": 6, "severin.grip": 12,
	}
	for id in engine.map.ids:
		lowest[id + ".suspicion"] = 0
		lowest[id + ".people"] = 1
		highest[id + ".suspicion"] = 10
		highest[id + ".people"] = 1000000000
	for changes: Dictionary in [lowest, highest]:
		fault = _fault_now(_game(changes))
		if fault != "":
			return "F1, at the limits: %s" % fault
	for pending: String in ["event", "hunters"]:
		var waiting := _game({"pending": pending})
		waiting.pending_info = _event_info("the_priest", [1])
		fault = _fault_now(waiting)
		if fault != "":
			return "F1, pending %s: %s" % [pending, fault]
	for ending: String in ENDINGS:
		# Nothing can be chosen any more, which is right once the game is over.
		fault = _fault_now(_game({"ending": ending, "phase": "over"}))
		if fault != "":
			return "F1, %s: %s" % [ending, fault]
	return ""


func test_f1_numbers_outside_the_limits() -> String:
	var rows := [
		["body", -1, "0 to 10"], ["body", 11, "0 to 10"],
		["mind", -1, "0 to 10"], ["mind", 11, "0 to 10"],
		["soul", -1, "0 to 10"], ["soul", 11, "0 to 10"],
		["blood", -1, "0 to 5"], ["blood", 6, "0 to 5"],
		["tether", -1, "0 to 10"], ["tether", 11, "0 to 10"],
		["iron", -1, "0 or more"], ["food", -1, "0 or more"],
		["fortification", -1, "0 to 3"], ["fortification", 4, "0 to 3"],
		["actions_left", -1, "0 to 3"], ["actions_left", 4, "0 to 3"],
		["waking_moons_ended", -1, "0 to 36"], ["waking_moons_ended", 37, "0 to 36"],
		["grip in dolj", -1, "0 to 8"], ["grip in dolj", 9, "0 to 8"],
		["grip in gorj", -1, "0 to 12"], ["grip in gorj", 13, "0 to 12"],
		["grip in mehedinti", -1, "0 to 10"], ["grip in mehedinti", 11, "0 to 10"],
		["grip in olt", -1, "0 to 8"], ["grip in olt", 9, "0 to 8"],
		["grip in oltenia_plains", -1, "0 to 6"], ["grip in oltenia_plains", 7, "0 to 6"],
		["grip in severin", 8, "9 to 12"], ["grip in severin", 13, "9 to 12"],
	]
	for id in _game({}).map.ids:
		rows.append(["suspicion in " + id, -1, "0 to 10"])
		rows.append(["suspicion in " + id, 11, "0 to 10"])
		rows.append(["people in " + id, 0, "1 to 1000000000"])
		rows.append(["people in " + id, 1000000001, "1 to 1000000000"])
	for row: Array in rows:
		var problem := _fault_with(row[0], row[1], "%s is %d, limit %s" % row)
		if problem != "":
			return problem
	for what: String in ["blood", "waking_moons_ended", "suspicion in gorj"]:
		var problem := _fault_with(what, 2.5, "%s is 2.5, not a whole number" % what)
		if problem != "":
			return problem
	return ""


func test_f1_the_other_checks() -> String:
	var rows := [
		["held in severin", false, "the home province severin is not held"],
		["home in severin", false, "0 home provinces, limit 1"],
		["pending", "sleep", "pending is \"sleep\", limit \"\", \"event\" or \"hunters\""],
		["ending", "ending_none", "ending is \"ending_none\", limit \"\" or ending_demesne, "
				+ "ending_time, ending_destroyed, ending_sleep"],
		["options_available", 0, "options available is 0, limit 1 or more"],
		# No choice is open in a new game.
		["pending", "event", "choices available is 0, limit 1 or more"],
		["pending", "hunters", "choices available is 0, limit 1 or more"],
	]
	for row: Array in rows:
		var problem := _fault_with(row[0], row[1], row[2])
		if problem != "":
			return problem
	return ""


func test_f1_moves() -> String:
	var fed := available_options(_game({}))
	var starving := available_options(_game({"blood": 0}))
	var ok := {"ok": true, "reason": "", "entries": []}
	var refused := {"ok": false, "reason": "starving", "entries": []}
	var rows := [
		["gentle", "hunt_gentle", fed, ok, ""],
		["gentle", "hunt_kill", starving, ok, ""],
		["gentle", "hunt_kill", fed, ok, "gentle used hunt_kill while hunt_gentle was available"],
		["cruel", "hunt_kill", fed, ok, ""],
		["cruel", "hunt_gentle", fed, ok, "cruel used hunt_gentle"],
		["random", "hunt_kill", fed, ok, ""],
		["random", "hunt_gentle", fed, ok, ""],
		["random", "hunt_gentle", starving, refused, "refused: starving"],
		["gentle", "", [], ok, ""],
		["gentle", "", [], refused, "refused: starving"],
	]
	for row: Array in rows:
		var fault := move_fault(row[0], row[1], row[2], row[3])
		if fault != row[4]:
			return "F1, %s %s: \"%s\", not \"%s\"" % [row[0], row[1], fault, row[4]]
	return ""


func test_f3_the_line() -> String:
	var rows := [
		["gentle", [123, 370, 7, 0], "SIMULATION gentle: 500 games, ending_demesne 123, "
				+ "ending_time 370, ending_destroyed 7, ending_sleep 0, all six 24.6%"],
		["cruel", [0, 500, 0, 0], "SIMULATION cruel: 500 games, ending_demesne 0, "
				+ "ending_time 500, ending_destroyed 0, ending_sleep 0, all six 0.0%"],
		["random", [500, 0, 0, 0], "SIMULATION random: 500 games, ending_demesne 500, "
				+ "ending_time 0, ending_destroyed 0, ending_sleep 0, all six 100.0%"],
	]
	for row: Array in rows:
		var counts := {}
		for i in ENDINGS.size():
			counts[ENDINGS[i]] = row[1][i]
		var line := result_line(row[0], counts)
		if line != row[2]:
			return "F3: \"%s\", not \"%s\"" % [line, row[2]]
	return ""


## Prints one error and two warnings, which are expected.
func test_f4_the_listener() -> String:
	var listener := ErrorListener.new()
	OS.add_logger(listener)
	push_error("expected by the test")
	var errors := listener.errors()
	push_warning("expected by the test")
	var errors_after_warning := listener.errors()
	var warnings := listener.warnings()
	OS.remove_logger(listener)
	# A warning shows that nothing arrives any more, without a second error.
	push_warning("expected by the test, after the removal")
	if errors.size() != 1 or not errors[0].contains("expected by the test"):
		return "F4: push_error gave %s" % [errors]
	if errors_after_warning != errors:
		return "F4: the warning was taken for an error: %s" % [errors_after_warning]
	if warnings != 1:
		return "F4: %d warnings reached the listener, not 1" % warnings
	if listener.warnings() != 1 or listener.errors() != errors:
		return "F4: something was noticed after the removal"
	# A script error, told to the listener directly, so that none is printed.
	listener._log_error("f", "a.gd", 3, "", "Division by zero", false,
			Logger.ERROR_TYPE_SCRIPT, [])
	if listener.errors().size() != 2 or listener.errors()[1] != "Division by zero (a.gd:3)":
		return "F4: a script error gave %s" % [listener.errors()]
	return ""


# --- Helpers ---


## A new game with some values set: a field of the lord or the engine by name, a
## province's by "<id>.<field>".
func _game(changes: Dictionary) -> SimEngine:
	var engine := SimEngine.new()
	engine.new_game(_generator(1), "Test")
	for what: String in changes:
		var parts := what.split(".")
		if parts.size() == 2:
			engine.map.provinces[parts[0]][parts[1]] = changes[what]
		elif what in engine.lord:
			engine.lord.set(what, changes[what])
		else:
			engine.set(what, changes[what])
	return engine


func _generator(with_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = with_seed
	return rng


## Asks once, for an action if pending is "". Returns the answer, and as problem
## whether anything moved that should not, or the wrong number of draws was made.
func _ask(strategy: String, engine: SimEngine, rng: RandomNumberGenerator,
		pending: String = "", info: Dictionary = {}) -> Dictionary:
	var facts := facts_of(engine)
	var available := available_options(engine)
	var given := [facts, available, info].duplicate(true)
	var game := engine.snapshot()
	var state := rng.state
	var answer: Variant
	var count := available.size()
	if pending == "":
		answer = Strategies.pick_action(strategy, facts, available, rng)
	else:
		answer = Strategies.pick_choice(strategy, facts, pending, info, rng)
		count = info["choices"].filter(
				func(choice: Dictionary) -> bool: return choice["available"]).size()
	var problem := ""
	if [facts, available, info] != given:
		problem = "%s changed what it was given" % strategy
	elif engine.snapshot() != game:
		problem = "%s changed the game" % strategy
	elif rng.state != (_state_after_draw(state, count) if strategy == "random" else state):
		problem = "%s made the wrong number of draws" % strategy
	return {"answer": answer, "problem": problem}


## The state of a generator after one draw from `count` things.
func _state_after_draw(state: int, count: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.state = state
	if count == 1:
		rng.randi()
	else:
		rng.randi_range(0, count - 1)
	return rng.state


## The strategy's action in a new game with these changes, which the engine must
## accept.
func _acts(label: String, strategy: String, changes: Dictionary, action: String,
		args: Dictionary = {}) -> String:
	var engine := _game(changes)
	var asked := _ask(strategy, engine, _generator(2))
	if asked["problem"] != "":
		return "%s: %s" % [label, asked["problem"]]
	var move: Dictionary = asked["answer"]
	if move.get("action") != action or move.get("args") != args:
		return "%s: %s with %s chose %s %s, not %s %s" % [
			label, strategy, changes, move.get("action"), move.get("args"), action, args]
	var reason := SimActions.refusal(engine, move["action"], move["args"])
	return "" if reason == "" else "%s: refused, %s" % [label, reason]


func _chooses(label: String, strategy: String, engine: SimEngine, pending: String,
		info: Dictionary, expected: int) -> String:
	var asked := _ask(strategy, engine, _generator(2), pending, info)
	if asked["problem"] != "":
		return "%s: %s" % [label, asked["problem"]]
	if asked["answer"] != expected:
		return "%s: %s chose %d in %s, not %d" % [
			label, strategy, asked["answer"], info.get("event", pending), expected]
	return ""


## A made-up pending_info with three choices, of which these are available.
func _event_info(event: String, available: Array) -> Dictionary:
	var choices := []
	for index in 3:
		var is_open := available.has(index)
		choices.append({
			"available": is_open,
			"reason": "" if is_open else "not_enough_food",
			"chance": -1,
			"parts": [],
		})
	return {"event": event, "province": "", "choices": choices}


func _province_facts(id: String, grip: int, needed: int) -> Dictionary:
	return {
		"id": id, "home": false, "people": 100, "grip": grip, "suspicion": 0, "held": false,
		"grip_needed": needed, "grip_max": needed + 3,
	}


func _fault_now(engine: SimEngine) -> String:
	return state_fault(facts_of(engine), check_data_of(engine, available_options(engine)))


## Gives the check the facts of a new game with one value changed. `what` is a
## key of the facts or of the check's other data, or "<key> in <province>".
func _fault_with(what: String, value: Variant, expected: String) -> String:
	var engine := _game({})
	var facts := facts_of(engine)
	var data := check_data_of(engine, available_options(engine))
	var parts := what.split(" in ")
	if parts.size() == 2:
		for province: Dictionary in facts["provinces"]:
			if province["id"] == parts[1]:
				province[parts[0]] = value
	elif facts.has(what):
		facts[what] = value
	else:
		data[what] = value
	var fault := state_fault(facts, data)
	return "" if fault == expected else "F1, %s set to %s: \"%s\", not \"%s\"" % [
		what, value, fault, expected]
