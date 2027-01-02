extends RefCounted
## SimEngine without actions, events, hunters or sleep: T1, T2, T30 and T41 of
## hub/specs/time-and-moon.md section 10, the income of T17 and T32 of
## hub/specs/provinces.md, and each function of the engine by itself.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const SIM_FOLDER := "res://scripts/sim/"
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const ENDINGS := ["ending_destroyed", "ending_sleep", "ending_demesne", "ending_time"]
const ENGINE_FIELDS := [
	"lord_name", "iron", "food", "fortification", "months_passed", "waking_moons_ended",
	"actions_left", "pending", "pending_info", "phase", "step", "sleep_chosen", "ending",
	"reign", "last_sleep", "log",
]
const LORD_FIELDS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed",
]
const START_LORD := {
	"body": 5, "mind": 5, "soul": 5, "blood": 2, "tether": 7,
	"wounded": false, "starving_moons": 0, "destroyed": false,
}
const START_REIGN := {
	"moons_asleep": 0, "sleeps": 0, "longest_sleep": 0, "fed_gently": 0, "killed": 0,
	"hunters_faced": 0, "hunters_beaten": 0, "most_held": 1, "provinces_taken": [], "events": [],
}
const START_ENGINE := {
	"lord_name": "Vlad", "iron": 0, "food": 0, "fortification": 0, "months_passed": 0,
	"waking_moons_ended": 0, "actions_left": 3, "pending": "", "pending_info": {},
	"phase": "acting", "step": 0, "sleep_chosen": false, "ending": "",
	"reign": START_REIGN, "last_sleep": {}, "log": [],
}


# --- Starting a game ---


func test_t1_starting_state() -> String:
	var engine := SimEngine.new()
	if engine.phase != "none" or engine.account() != {}:
		return "before the first game: phase %s, account %s" % [engine.phase, engine.account()]
	var rng := _rng()
	var before := rng.state
	var result := engine.new_game(rng, "Vlad")
	var problem := _same(result, {"ok": true, "reason": "", "entries": []}, "result")
	if problem == "":
		problem = _start_problem(engine)
	if problem == "" and (rng.state != before or engine.rng != rng):
		problem = "the generator was used, seeded or not kept"
	return problem


func test_new_game_after_an_end_starts_again() -> String:
	var engine := _engine()
	_hold_all(engine)
	engine.note_held()
	engine.lord.wound("test")
	engine.lord.wound("test")
	engine.lord.change("tether", -3, "test")
	for store: String in ["iron", "food", "fortification"]:
		engine.change_store(store, 2, "test")
	for i in 12:
		engine.move_calendar(i % 2 == 0)
	engine.actions_left = 1
	engine.last_sleep = {"length": 1}
	engine.finish("ending_destroyed")
	# Not left by finish, so set afterwards.
	engine.pending = "event"
	engine.pending_info = {"event": "x"}
	engine.step = 7
	engine.sleep_chosen = true
	engine.new_game(_rng(), "Vlad")
	return _start_problem(engine)


func test_name_loses_the_spaces_at_its_ends() -> String:
	var engine := SimEngine.new()
	for pair: Array in [["  Vlad  the Old ", "Vlad  the Old"], ["   ", ""], ["", ""]]:
		if not engine.new_game(_rng(), pair[0])["ok"] or engine.lord_name != pair[1]:
			return "'%s' became '%s'" % [pair[0], engine.lord_name]
	return ""


func test_new_game_refused() -> String:
	var engine := _engine()
	var kept := engine.rng
	engine.change_store("iron", 4, "test")
	engine.move_calendar(false)
	var before := _state(engine)
	var problem := _same(engine.new_game(null, "x"), _refused("no_rng"), "no rng")
	if problem == "":
		engine.events.load_text("{")
		problem = _same(engine.new_game(_rng(), "x"), _refused("bad_event_data"), "bad events")
	if problem == "":
		problem = _same(engine.new_game(null, "x"), _refused("no_rng"), "both")
	if problem == "":
		problem = _same(_state(engine), before, "the game in progress")
	if problem == "" and engine.rng != kept:
		problem = "the generator was replaced"
	return problem


# --- The calendar ---


func test_t2_date() -> String:
	var engine := _engine()
	for row: Array in [
		[0, 6, 986], [1, 7, 986], [2, 8, 986], [3, 9, 986], [6, 12, 986], [7, 1, 987],
		[12, 6, 987], [36, 6, 989], [605, 11, 1036],
	]:
		engine.months_passed = row[0]
		var problem := _same(engine.date(), {"year": row[2], "month": row[1]}, str(row[0]))
		if problem != "":
			return problem
	return ""


func test_fading_at_3() -> String:
	var engine := _engine()
	for id: String in ["severin", "dolj"]:
		engine.map.provinces[id]["suspicion"] = 3
	var wanted := []
	for month: int in [1, 2, 3]:
		engine.move_calendar(false)
		wanted.append(_change("months_passed", "", 1, month, "calendar", month))
		wanted.append(_change("waking_moons_ended", "", 1, month, "calendar", month))
	wanted.append(_change("suspicion", "dolj", -1, 2, "fading", 3))
	wanted.append(_change("suspicion", "severin", -1, 2, "fading", 3))
	return _same(engine.log, wanted, "log")


func test_fading_before_growth_at_12() -> String:
	for asleep: bool in [false, true]:
		var engine := _engine()
		engine.months_passed = 10
		engine.waking_moons_ended = 10
		engine.map.provinces["gorj"]["suspicion"] = 3
		engine.move_calendar(asleep)
		var calendar_only := 1 if asleep else 2
		if engine.log.size() != calendar_only:
			return "at 11 the log is %s" % [engine.log]
		engine.log.clear()
		engine.move_calendar(asleep)
		var wanted := [_change("months_passed", "", 1, 12, "calendar", 12)]
		if not asleep:
			wanted.append(_change("waking_moons_ended", "", 1, 12, "calendar", 12))
		wanted.append(_change("suspicion", "gorj", -1, 2, "fading", 12))
		for id: String in IDS:
			wanted.append(_change("people", id, 5, 105, "growth", 12))
		var problem := _same(engine.log, wanted, "asleep %s" % asleep)
		if problem != "":
			return problem
	return ""


func test_awake_and_asleep_move_their_own_counter() -> String:
	var engine := _engine()
	var awake := 0
	for i in 30:
		var asleep := i % 3 == 1 or i > 24
		awake += 0 if asleep else 1
		engine.move_calendar(asleep)
		var found := [engine.months_passed, engine.waking_moons_ended, engine.reign["moons_asleep"]]
		if found != [i + 1, awake, i + 1 - awake]:
			return "after %d calls: %s" % [i + 1, found]
	for entry: Dictionary in engine.log:
		if entry["what"] == "months_passed" and entry["now"] != entry["months_passed"]:
			return "%s does not have the month after the change" % entry
		if entry["what"] == "moons_asleep":
			return "moons_asleep was logged"
	return ""


# --- Income ---


func test_income_of_one_province() -> String:
	# Id, people, Iron, Food.
	for row: Array in [
		["mehedinti", 100, 1, 1], ["mehedinti", 149, 1, 1], ["mehedinti", 150, 2, 1],
		["mehedinti", 200, 2, 2], ["severin", 100, 3, 0], ["severin", 1, 3, 0],
		["oltenia_plains", 100, 0, 0], ["oltenia_plains", 150, 0, 1],
	]:
		var engine := _engine()
		var before := engine.rng.state
		_hold(engine, row[0])
		engine.map.provinces[row[0]]["people"] = row[1]
		engine.pay_income()
		var iron: int = row[2]
		var wanted := []
		if row[0] != "severin":
			if iron > 0:
				wanted.append(_change("iron", row[0], iron, iron, "income"))
			if row[3] > 0:
				wanted.append(_change("food", row[0], row[3], row[3], "income"))
			iron += 3
		wanted.append(_change("iron", "severin", 3, iron, "income"))
		var problem := _same([engine.log, engine.iron, engine.food], [wanted, iron, row[3]], str(row))
		if problem != "":
			return problem
		if engine.rng.state != before:
			return "income made a draw"
	return ""


func test_income_of_all_six() -> String:
	var engine := _engine()
	var before := engine.rng.state
	_hold_all(engine)
	engine.pay_income()
	var problem := _same([engine.log, engine.iron, engine.food], [[
		_change("food", "dolj", 1, 1, "income"),
		_change("iron", "gorj", 2, 2, "income"),
		_change("iron", "mehedinti", 1, 3, "income"),
		_change("food", "mehedinti", 1, 2, "income"),
		_change("food", "olt", 1, 3, "income"),
		_change("iron", "severin", 3, 6, "income"),
	], 6, 3], "all six")
	return "income made a draw" if problem == "" and engine.rng.state != before else problem


func test_income_of_goods_paying_one_and_of_a_full_store() -> String:
	var engine := _engine()
	_hold(engine, "mehedinti")
	engine.map.provinces["mehedinti"]["yield"] = 1
	engine.pay_income()
	var problem := _same(engine.log, [
		_change("iron", "mehedinti", 1, 1, "income"),
		_change("iron", "severin", 3, 4, "income"),
	], "goods paying 1")
	if problem != "":
		return problem
	engine = _engine()
	engine.iron = 1000000
	engine.pay_income()
	return _same([engine.iron, engine.log],
			[1000003, [_change("iron", "severin", 3, 1000003, "income")]], "much Iron")


# --- Stores, rolls and notes ---


func test_change_store() -> String:
	# Store, before, amount, real change, after.
	for row: Array in [
		["iron", 2, -5, -2, 0], ["food", 1, -1, -1, 0], ["iron", 0, 7, 7, 7],
		["food", 0, -1, 0, 0], ["iron", 3, 0, 0, 3], ["fortification", 2, 4, 1, 3],
		["fortification", 3, 1, 0, 3], ["fortification", 1, -2, -1, 0],
	]:
		var engine := _engine()
		engine.set(row[0], row[1])
		engine.months_passed = 4
		var changed := engine.change_store(row[0], row[2], "test", "olt")
		var wanted := []
		if row[3] != 0:
			wanted.append(_change(row[0], "olt", row[3], row[4], "test", 4))
		var problem := _same([changed, engine.get(row[0]), engine.log],
				[row[3], row[4], wanted], str(row))
		if problem != "":
			return problem
	var without := _engine()
	without.change_store("iron", 1, "test")
	return _same(without.log, [_change("iron", "", 1, 1, "test")], "no province")


func test_roll() -> String:
	for chance: int in [40, 39]:
		var engine := _engine()
		var rng := Helper.rng_for([[40, 40]])
		var used := rng.seed
		engine.rng = rng
		engine.months_passed = 2
		var success := engine.roll(chance, "rumour", "gorj")
		var problem := _same([success, engine.log], [chance == 40, [{
			"kind": "roll", "months_passed": 2, "province": "gorj", "chance": chance,
			"roll": 40, "success": chance == 40, "why": "rumour",
		}]], "chance %d" % chance)
		if problem != "":
			return problem
		if not Helper.made_draws(rng, used, 1):
			return "not exactly one draw"
	return ""


func test_lord_and_map_log_through_the_engine() -> String:
	var engine := _engine()
	engine.months_passed = 5
	engine.lord.change("blood", 1, "test")
	engine.map.change_grip("dolj", 5, "test")
	engine.note("woke", "", "waking")
	return _same(engine.log, [
		_change("blood", "", 1, 3, "test", 5),
		_change("grip", "dolj", 5, 5, "test", 5),
		_note("province_gained", "dolj", "test", 5),
		_note("woke", "", "waking", 5),
	], "log")


# --- The record of held provinces ---


func test_note_held() -> String:
	var engine := _engine()
	engine.note_held()
	var problem := _same(engine.reign, START_REIGN, "only home")
	if problem != "":
		return problem
	engine.months_passed = 4
	_hold(engine, "mehedinti")
	_hold(engine, "dolj")
	engine.note_held()
	var taken := [
		{"province": "dolj", "months_passed": 4}, {"province": "mehedinti", "months_passed": 4},
	]
	problem = _same(_held_record(engine), [3, taken], "two taken")
	if problem != "":
		return problem
	engine.months_passed = 6
	engine.map.provinces["dolj"]["grip"] = 4
	engine.note_held()
	problem = _same(_held_record(engine), [3, taken], "one lost")
	if problem != "":
		return problem
	_hold(engine, "dolj")
	engine.note_held()
	problem = _same(_held_record(engine), [3, taken], "taken again")
	if problem != "":
		return problem
	_hold(engine, "gorj")
	engine.note_held()
	taken.append({"province": "gorj", "months_passed": 6})
	problem = _same(_held_record(engine), [4, taken], "a third")
	return "note_held logged something" if problem == "" and not engine.log.is_empty() else problem


# --- The endings ---


func test_t30_order_of_the_endings() -> String:
	if _engine().ending_now(true) != "":
		return "an ending is true at the start"
	for first in ENDINGS.size():
		# With second equal to first, only one is true.
		for second in range(first, ENDINGS.size()):
			var engine := _engine()
			_make_true(engine, ENDINGS[second])
			_make_true(engine, ENDINGS[first])
			var found := [engine.ending_now(true), engine.ending_now(false)]
			var without_time: String = "" if ENDINGS[first] == "ending_time" else ENDINGS[first]
			var problem := _same(found, [ENDINGS[first], without_time],
					"%s and %s" % [ENDINGS[first], ENDINGS[second]])
			if problem != "":
				return problem
			if engine.phase != "acting" or not engine.log.is_empty():
				return "ending_now changed something"
	var near := _engine()
	near.waking_moons_ended = 35
	near.lord.tether = 1
	_hold_all(near)
	near.map.provinces["olt"]["grip"] = 4
	return _same(near.ending_now(true), "", "one short of every ending")


func test_finish_and_account() -> String:
	for id: String in ENDINGS:
		var engine := _engine()
		_hold(engine, "mehedinti")
		_hold(engine, "dolj")
		_make_true(engine, id)
		engine.note_held()
		engine.months_passed = 38
		engine.waking_moons_ended = 36
		engine.reign["moons_asleep"] = 2
		engine.reign["events"].append({"event": "x", "choice": 1, "months_passed": 3})
		engine.actions_left = 2
		engine.pending = "hunters"
		engine.pending_info = {"province": "dolj"}
		engine.phase = "moon_end"
		engine.step = 6
		engine.sleep_chosen = true
		if engine.account() != {}:
			return "there is an account before the end"

		var wanted_state := _state(engine)
		wanted_state.merge({
			"ending": id, "phase": "over", "step": 0, "pending": "", "pending_info": {},
			"sleep_chosen": false, "log": [_note("game_over", "", id, 38)],
		}, true)
		var draws := engine.rng.state
		engine.finish(id)
		var problem := _same(_state(engine), wanted_state, "state after %s" % id)
		if problem != "":
			return problem

		var held: Array = IDS if id == "ending_demesne" else ["dolj", "mehedinti", "severin"]
		var account := engine.account()
		problem = _same(account, {
			"ending": id, "lord_name": "Vlad", "months_passed": 38, "year": 989, "month": 8,
			"provinces_held": held, "waking_moons_ended": 36,
			"reign": wanted_state["reign"],
		}, "account of %s" % id)
		if problem != "":
			return problem

		account["provinces_held"].clear()
		account["reign"]["killed"] = 9
		account["reign"]["events"][0]["choice"] = 2
		account["reign"]["provinces_taken"].clear()
		problem = _same(_state(engine), wanted_state, "state after changing the account")
		if problem != "":
			return problem
		if engine.rng.state != draws:
			return "ending made a draw"
	return ""


# --- Chance, the clock and memory ---


func test_t41_no_other_chance_and_no_clock() -> String:
	for bad: String in [
		"randi()", "randi() % 6", "randf()", "rng.randf_range(0, 1)", "randomize()",
		"list.shuffle()", "list.pick_random()", "Time.get_ticks_msec()",
		"randi_range(1, 100)", "rng.randi()",
	]:
		if _forbidden(bad) == "":
			return "the search does not find %s" % bad
	if _forbidden("var a := rng.randi_range(1, 100)") != "":
		return "the search refuses a proper roll"
	var files := 0
	for file in DirAccess.get_files_at(SIM_FOLDER):
		if not file.ends_with(".gd"):
			continue
		files += 1
		var found := _forbidden(FileAccess.get_file_as_string(SIM_FOLDER + file))
		if found != "":
			return "%s uses %s" % [file, found]
	return "" if files >= 5 else "only %d scripts found" % files


func test_the_engine_is_freed() -> String:
	# The work is done in other functions, because a hidden value of this one
	# could still refer to the engine.
	var kept := []
	var weak := _used_engine(kept)
	if not _is_alive(weak):
		return "the engine is gone before its last reference"
	kept.clear()
	return "the engine is still there" if _is_alive(weak) else ""


func _is_alive(weak: WeakRef) -> bool:
	return weak.get_ref() != null


## A weak reference to an engine that has been used, which is added to keep_in.
func _used_engine(keep_in: Array) -> WeakRef:
	var engine := _engine()
	engine.lord.change("blood", 1, "test")
	engine.map.change_grip("dolj", 5, "test")
	engine.note_held()
	engine.finish("ending_time")
	keep_in.append(engine)
	return weakref(engine)


# --- Helpers ---


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 986
	return rng


func _engine() -> SimEngine:
	var engine := SimEngine.new()
	engine.new_game(_rng(), "Vlad")
	return engine


func _hold(engine: SimEngine, id: String) -> void:
	engine.map.provinces[id]["grip"] = engine.map.grip_needed(id)


func _hold_all(engine: SimEngine) -> void:
	for id: String in IDS:
		_hold(engine, id)


func _make_true(engine: SimEngine, ending_id: String) -> void:
	match ending_id:
		"ending_destroyed":
			engine.lord.destroyed = true
		"ending_sleep":
			engine.lord.tether = 0
		"ending_demesne":
			_hold_all(engine)
		"ending_time":
			engine.waking_moons_ended = 36


func _held_record(engine: SimEngine) -> Array:
	return [engine.reign["most_held"], engine.reign["provinces_taken"]]


## A deep copy of everything but the generator.
func _state(engine: SimEngine) -> Dictionary:
	var state := {"lord": {}, "provinces": engine.map.provinces}
	for field: String in LORD_FIELDS:
		state["lord"][field] = engine.lord.get(field)
	for field: String in ENGINE_FIELDS:
		state[field] = engine.get(field)
	return state.duplicate(true)


func _start_problem(engine: SimEngine) -> String:
	var wanted := START_ENGINE.duplicate(true)
	wanted["lord"] = START_LORD
	var found := _state(engine)
	var provinces: Dictionary = found["provinces"]
	found.erase("provinces")
	var problem := _same(found, wanted, "start")
	if problem != "":
		return problem
	if provinces.keys() != IDS:
		return "the provinces are %s" % [provinces.keys()]
	for id: String in IDS:
		var province: Dictionary = provinces[id]
		problem = _same([province["people"], province["grip"], province["suspicion"]],
				[100, 9 if id == "severin" else 0, 0], id)
		if problem != "":
			return problem
	return ""


## The first forbidden source of chance or time in the text, or "".
func _forbidden(text: String) -> String:
	var pattern := RegEx.create_from_string(
			"randf|randomize|shuffle|pick_random|\\bTime\\.|(?<!\\brng\\.)randi|randi(?!_range\\()")
	var found := pattern.search(text)
	return "" if found == null else found.get_string()


func _refused(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "entries": []}


func _change(what: String, province: String, change: int, now: int, why: String,
		months: int = 0) -> Dictionary:
	return {
		"kind": "change", "months_passed": months, "what": what, "province": province,
		"change": change, "now": now, "why": why,
	}


func _note(what: String, province: String, why: String, months: int) -> Dictionary:
	return {
		"kind": "note", "months_passed": months, "what": what, "province": province, "why": why,
	}


func _same(found: Variant, wanted: Variant, label: String) -> String:
	return "" if found == wanted else "%s: wanted %s, got %s" % [label, wanted, found]
