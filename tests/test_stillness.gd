extends RefCounted
## SimStillness: the tests of hub/specs/stillness.md section 10 that need no
## engine (their numbers are in the names). Each starts at the moment the sleep
## begins, so the waking moon before it has already taken its Blood and its month.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const NEEDED := {
	"dolj": 5, "gorj": 9, "mehedinti": 7, "olt": 5, "oltenia_plains": 3, "severin": 9,
}
const SCRIPTS := ["res://scripts/sim/hunters.gd", "res://scripts/sim/stillness.gd"]
## The keys of last_sleep and their types.
const RECORD_TYPES := {
	"cause": TYPE_STRING, "tether": TYPE_INT, "length": TYPE_INT, "moons_slept": TYPE_INT,
	"from_months_passed": TYPE_INT, "to_months_passed": TYPE_INT, "discovered": TYPE_BOOL,
	"hunters_province": TYPE_STRING, "hunters_beaten": TYPE_BOOL, "survived": TYPE_BOOL,
	"before": TYPE_DICTIONARY, "after": TYPE_DICTIONARY, "provinces_lost": TYPE_ARRAY,
	"log_from": TYPE_INT, "log_to": TYPE_INT,
}
## The first draws of this seed are exactly 50, 5 and 51, the rolls of Example B.
const EXAMPLE_B_SEED := 117486
const EXAMPLE_B := {
	"blood": 4, "tether": 4, "months_passed": 4, "fortification": 1,
	"suspicion": {"severin": 6, "gorj": 8},
}
const EXAMPLE_A := {
	"blood": 4, "tether": 2, "wounded": true, "months_passed": 8,
	"grip": {"severin": 10, "mehedinti": 9, "dolj": 6, "olt": 1},
	"suspicion": {"mehedinti": 4},
}


func test_07_length_for_each_tether() -> String:
	var lengths := [1, 1, 1, 1, 1, 3, 6, 12, 60, 600]
	for i in lengths.size():
		var tether := 10 - i
		var engine := _engine({"tether": tether})
		var problem := _sleep(engine, 0)
		if problem == "":
			problem = _same([SimStillness.length(tether), engine.last_sleep["length"],
					engine.last_sleep["moons_slept"], engine.months_passed, engine.lord.tether],
					[lengths[i], lengths[i], lengths[i], 1 + lengths[i], tether], "")
		if problem != "":
			return "Tether %d: %s" % [tether, problem]
	return _same(SimStillness.length(0), 12000, "Tether 0")


func test_10_example_a() -> String:
	var engine := _engine(EXAMPLE_A)
	var problem := _sleep(engine, 0)
	if problem != "":
		return problem
	var after := {"blood": 0, "wounded": false, "starving_moons": 0, "provinces": {
		"dolj": {"people": 126, "grip": 4, "suspicion": 0, "held": false},
		"gorj": {"people": 126, "grip": 0, "suspicion": 0, "held": false},
		"mehedinti": {"people": 126, "grip": 7, "suspicion": 0, "held": true},
		"olt": {"people": 126, "grip": 0, "suspicion": 0, "held": false},
		"oltenia_plains": {"people": 126, "grip": 0, "suspicion": 0, "held": false},
		"severin": {"people": 126, "grip": 9, "suspicion": 0, "held": true},
	}}
	var before := {"blood": 4, "wounded": true, "starving_moons": 0, "provinces": {
		"dolj": {"people": 100, "grip": 6, "suspicion": 0, "held": true},
		"gorj": {"people": 100, "grip": 0, "suspicion": 0, "held": false},
		"mehedinti": {"people": 100, "grip": 9, "suspicion": 4, "held": true},
		"olt": {"people": 100, "grip": 1, "suspicion": 0, "held": false},
		"oltenia_plains": {"people": 100, "grip": 0, "suspicion": 0, "held": false},
		"severin": {"people": 100, "grip": 10, "suspicion": 0, "held": true},
	}}
	return _same(engine.last_sleep, {
		"cause": "chosen", "tether": 2, "length": 60, "moons_slept": 60,
		"from_months_passed": 8, "to_months_passed": 68, "discovered": false,
		"hunters_province": "", "hunters_beaten": false, "survived": true,
		"before": before, "after": after, "provinces_lost": ["dolj"],
		"log_from": 0, "log_to": engine.log.size(),
	}, "last_sleep")


func test_11_log_of_example_a() -> String:
	var engine := _engine(EXAMPLE_A)
	SimStillness.sleep(engine, "chosen")
	# The whole log, built from the table and the lists under it.
	var grip := {
		32: [["dolj", 5], ["mehedinti", 8], ["olt", 0], ["severin", 9]],
		56: [["dolj", 4], ["mehedinti", 7]],
	}
	var people := {12: 105, 24: 110, 36: 115, 48: 120, 60: 126}
	var people_before := 100
	var mehedinti := {9: 3, 12: 2, 15: 1, 18: 0}
	var blood := {15: 3, 22: 2, 29: 1, 36: 0}
	var wanted := [_note(8, "sleep_began", "", "stillness")]
	for month in range(9, 69):
		wanted.append(_change(month, "months_passed", "", 1, month, "calendar"))
		if mehedinti.has(month):
			wanted.append(_change(month, "suspicion", "mehedinti", -1, mehedinti[month], "fading"))
		if people.has(month):
			for id: String in IDS:
				wanted.append(_change(month, "people", id, people[month] - people_before,
						people[month], "growth"))
			people_before = people[month]
		for fall: Array in grip.get(month, []):
			wanted.append(_change(month, "grip", fall[0], -1, fall[1], "sleep"))
			if fall == ["dolj", 4]:
				wanted.append(_note(month, "province_lost", "dolj", "sleep"))
		if blood.has(month):
			wanted.append(_change(month, "blood", "", -1, blood[month], "sleep"))
	wanted.append(_note(68, "woke", "", "waking"))
	wanted.append(_change(68, "wounded", "", -1, 0, "waking"))
	return _same_log(engine.log, wanted)


func test_twelve_moons_cost_two_blood() -> String:
	var engine := _engine({"tether": 3})
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(engine.lord.blood, 2, "Blood")


func test_13_the_count_starts_again_in_each_sleep() -> String:
	var engine := _engine({"tether": 4})
	for blood: int in [3, 2]:
		var problem := _sleep(engine, 0)
		if problem == "":
			problem = _same(engine.lord.blood, blood, "Blood")
		if problem != "":
			return problem
	engine.lord.tether = 7
	var last := _sleep(engine, 0)
	return last if last != "" else _same(
			[engine.reign["sleeps"], engine.reign["longest_sleep"], engine.reign["moons_asleep"]],
			[3, 6, 13], "reign")


func test_15_six_hundred_moons() -> String:
	var engine := _engine({"tether": 1, "grip": {"severin": 12, "gorj": 12}})
	var started := Time.get_ticks_usec()
	SimStillness.sleep(engine, "chosen")
	print("a sleep of 600 moons takes %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	var problem := _record_problem(engine)
	if problem == "":
		problem = _draws(engine, 0)
	if problem != "":
		return problem
	for id: String in IDS:
		problem = _same(engine.map.provinces[id]["people"], 1054, "people of %s" % id)
		if problem != "":
			return problem
	var notes := []
	for i in engine.log.size():
		if engine.log[i].get("what") == "province_lost":
			notes.append([engine.log[i - 1], engine.log[i]])
	# The sleep began at 1, so moon 96 is month 97.
	problem = _same(notes, [[
		_change(97, "grip", "gorj", -1, 8, "sleep"), _note(97, "province_lost", "gorj", "sleep"),
	]], "notes")
	if problem != "":
		return problem
	return _same([engine.map.provinces["severin"]["grip"], engine.map.is_held("severin"),
			engine.map.provinces["gorj"]["grip"], engine.last_sleep["provinces_lost"],
			engine.lord.blood], [9, true, 0, ["gorj"], 0], "after")


func test_16_17_the_edge_of_discovery() -> String:
	# Suspicion at home, first draw, found.
	for case in [[9, 9, true], [9, 10, false], [1, 1, true], [1, 2, false]]:
		var wanted := [[case[1], case[1]]]
		if case[2]:
			wanted.append([1, 40])
		var engine := _engine({"suspicion": {"severin": case[0]}}, wanted)
		var problem := _sleep(engine, wanted.size())
		if problem == "":
			problem = _same([engine.last_sleep["discovered"], _rolls(engine)[0]["chance"]],
					[case[2], case[0]], "found and chance")
		if problem != "":
			return "%s: %s" % [case, problem]
	return ""


func test_18_only_home_decides_discovery() -> String:
	var engine := _engine({"suspicion": {"gorj": 9}})
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(engine.last_sleep["discovered"], false, "found")


func test_19_fading_comes_before_the_roll() -> String:
	var engine := _engine({"months_passed": 2, "suspicion": {"severin": 1}})
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(
			[engine.months_passed, engine.map.provinces["severin"]["suspicion"]], [3, 0], "after")


func test_20_example_b() -> String:
	var engine := _engine(EXAMPLE_B)
	engine.rng.seed = EXAMPLE_B_SEED
	var problem := _sleep(engine, 3)
	if problem != "":
		return problem
	var before := {"blood": 4, "wounded": false, "starving_moons": 0, "provinces": {}}
	for id: String in IDS:
		before["provinces"][id] = {"people": 100, "grip": 0, "suspicion": 0, "held": false}
	before["provinces"]["severin"] = {"people": 100, "grip": 9, "suspicion": 6, "held": true}
	before["provinces"]["gorj"]["suspicion"] = 8
	var after := before.duplicate(true)
	after["blood"] = 1
	after["wounded"] = true
	after["provinces"]["severin"]["suspicion"] = 5
	after["provinces"]["gorj"]["suspicion"] = 5
	problem = _same(engine.last_sleep, {
		"cause": "chosen", "tether": 4, "length": 6, "moons_slept": 2,
		"from_months_passed": 4, "to_months_passed": 6, "discovered": true,
		"hunters_province": "gorj", "hunters_beaten": false, "survived": true,
		"before": before, "after": after, "provinces_lost": [],
		"log_from": 0, "log_to": engine.log.size(),
	}, "last_sleep")
	return problem if problem != "" else _same(
			[engine.reign["hunters_faced"], engine.reign["hunters_beaten"]], [1, 0], "reign")


func test_34_log_of_example_b() -> String:
	var engine := _engine(EXAMPLE_B)
	engine.rng.seed = EXAMPLE_B_SEED
	SimStillness.sleep(engine, "chosen")
	return _same_log(engine.log, [
		_note(4, "sleep_began", "", "stillness"),
		_change(5, "months_passed", "", 1, 5, "calendar"),
		_roll(5, "severin", 6, 50, "sleep"),
		_change(6, "months_passed", "", 1, 6, "calendar"),
		_change(6, "suspicion", "gorj", -1, 7, "fading"),
		_change(6, "suspicion", "severin", -1, 5, "fading"),
		_roll(6, "severin", 5, 5, "sleep"),
		_note(6, "hunters_came", "gorj", "sleep"),
		_roll(6, "gorj", 50, 51, "hunters"),
		_change(6, "suspicion", "gorj", -2, 5, "hunters"),
		_change(6, "blood", "", -2, 2, "hunters"),
		_change(6, "wounded", "", 1, 1, "hunters"),
		_note(6, "woke", "", "waking"),
		_change(6, "blood", "", -1, 1, "waking"),
	])


func test_21_the_defence_asleep() -> String:
	for fortification in 4:
		var chance := 40 + 10 * fortification
		# Roll, won, other fields: neither a wound nor an attribute counts.
		for case in [
			[chance, true, {}], [chance + 1, false, {}],
			[chance, true, {"wounded": true, "body": 10, "mind": 10, "soul": 10}],
		]:
			var fields := {"fortification": fortification, "suspicion": {"severin": 9}}
			fields.merge(case[2])
			var engine := _engine(fields, [[1, 9], [case[0], case[0]]])
			var problem := _sleep(engine, 2)
			if problem == "":
				problem = _same([engine.last_sleep["hunters_beaten"], _rolls(engine)[1]["chance"]],
						[case[1], chance], "won and chance")
			if problem != "":
				return "fortification %d, %s: %s" % [fortification, case, problem]
	return ""


func test_22_the_first_of_the_highest_is_affected() -> String:
	var engine := _engine({"suspicion": {"severin": 1, "dolj": 8, "gorj": 8}}, [[1, 1], [1, 40]])
	var problem := _sleep(engine, 2)
	var provinces := engine.map.provinces
	return problem if problem != "" else _same([provinces["dolj"]["suspicion"],
			provinces["gorj"]["suspicion"], provinces["severin"]["suspicion"],
			engine.last_sleep["hunters_province"]], [5, 8, 1, "dolj"], "after")


func test_23_suspicion_is_not_raised_to_five() -> String:
	var engine := _engine({"suspicion": {"severin": 3}}, [[1, 3], [1, 40]])
	var problem := _sleep(engine, 2)
	return problem if problem != "" else _same([engine.last_sleep["hunters_beaten"],
			engine.map.provinces["severin"]["suspicion"]], [true, 3], "after")


func test_24_wounded_and_loses() -> String:
	var engine := _engine({
		"wounded": true, "tether": 3, "starving_moons": 1, "suspicion": {"severin": 9},
	}, [[1, 9], [41, 100]])
	var problem := _sleep(engine, 2)
	if problem != "":
		return problem
	var rolls := _rolls(engine)
	problem = _same_log(engine.log, [
		_note(1, "sleep_began", "", "stillness"),
		_change(2, "months_passed", "", 1, 2, "calendar"),
		_roll(2, "severin", 9, rolls[0]["roll"], "sleep"),
		_note(2, "hunters_came", "severin", "sleep"),
		_roll(2, "severin", 40, rolls[1]["roll"], "hunters"),
		_change(2, "suspicion", "severin", -4, 5, "hunters"),
		_change(2, "blood", "", -2, 2, "hunters"),
		_change(2, "destroyed", "", 1, 1, "hunters"),
	])
	if problem != "":
		return problem
	# Blood, starving_moons and the wound are as the hunters left them.
	return _same([engine.last_sleep["survived"], engine.last_sleep["moons_slept"],
			engine.reign["longest_sleep"], engine.lord.destroyed, engine.lord.wounded,
			engine.lord.blood, engine.lord.starving_moons],
			[false, 1, 1, true, true, 2, 1], "after")


func test_25_found_on_the_first_moon() -> String:
	var engine := _engine({
		"wounded": true, "tether": 3, "suspicion": {"severin": 9},
	}, [[1, 9], [1, 40]])
	var problem := _sleep(engine, 2)
	return problem if problem != "" else _same([engine.months_passed,
			engine.last_sleep["moons_slept"], engine.last_sleep["length"],
			engine.last_sleep["survived"], engine.lord.wounded, engine.lord.blood,
			engine.map.provinces["severin"]["suspicion"]], [2, 1, 12, true, true, 3, 5], "after")


func test_26_27_found_on_the_last_moon_and_the_one_before() -> String:
	for missed: int in [11, 10]:
		var wanted := []
		for i in missed:
			wanted.append([10, 100])
		wanted.append_array([[1, 5], [1, 40]])
		var engine := _engine({
			"wounded": true, "tether": 3, "suspicion": {"severin": 9},
		}, wanted)
		var problem := _sleep(engine, missed + 2)
		if problem == "":
			problem = _same([engine.last_sleep["length"], engine.last_sleep["moons_slept"],
					engine.last_sleep["discovered"], engine.lord.wounded, engine.lord.blood,
					engine.months_passed, engine.map.provinces["severin"]["suspicion"]],
					[12, missed + 1, true, true, 2, missed + 2, 5], "after")
		if problem != "":
			return "%d moons undisturbed: %s" % [missed, problem]
	return ""


func test_28_one_moon_heals() -> String:
	var engine := _engine({"wounded": true})
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(engine.lord.wounded, false, "wounded")


func test_30_wakes_without_blood() -> String:
	var engine := _engine({"blood": 1})
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(
			[engine.lord.blood, engine.lord.starving_moons], [0, 0], "after")


func test_forced_sleep() -> String:
	var engine := _engine({"blood": 0, "starving_moons": 3})
	var problem := _sleep(engine, 0, "forced")
	return problem if problem != "" else _same_log(engine.log, [
		_note(1, "sleep_began", "", "moon_end"),
		_change(2, "months_passed", "", 1, 2, "calendar"),
		_note(2, "woke", "", "waking"),
		_change(2, "starving_moons", "", -3, 0, "waking"),
	])


func test_31_record_after_an_earlier_log() -> String:
	var engine := _engine(EXAMPLE_A)
	engine.note("event_shown", "", "the_priest")
	var problem := _sleep(engine, 0)
	return problem if problem != "" else _same(engine.last_sleep["log_from"], 1, "log_from")


func test_32_last_sleep_is_a_copy() -> String:
	var engine := _engine(EXAMPLE_A)
	SimStillness.sleep(engine, "chosen")
	var before := _snapshot(engine)
	for key: String in ["before", "after"]:
		var state: Dictionary = engine.last_sleep[key]
		state["blood"] = 77
		state["wounded"] = true
		state["starving_moons"] = 77
		for id: String in IDS:
			for what: String in ["people", "grip", "suspicion"]:
				state["provinces"][id][what] = 77
	engine.last_sleep["provinces_lost"].append("severin")
	var after := _snapshot(engine)
	before.erase("last_sleep")
	after.erase("last_sleep")
	return _same(after, before, "the game")


func test_33_preview() -> String:
	var lengths := [1, 1, 1, 1, 1, 3, 6, 12, 60, 600]
	for i in lengths.size():
		for suspicion: int in [0, 4, 10]:
			var engine := _engine({"tether": 10 - i, "suspicion": {"severin": suspicion, "gorj": 9}})
			var before := _snapshot(engine)
			var problem := _same(SimStillness.preview(engine),
					{"tether": 10 - i, "length": lengths[i], "chance": suspicion}, "preview")
			if problem == "":
				problem = _same(_snapshot(engine), before, "the game")
			if problem != "":
				return problem
	var unstarted := _engine({})
	unstarted.phase = "none"
	return _same(SimStillness.preview(unstarted), {}, "before the first game")


func test_no_display_names_in_the_rules() -> String:
	var texts: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://assets/data/names.json"))
	var names := []
	for key: String in ["tether", "stillness", "stillness_gloss", "ataraxia"]:
		names.append(texts["term." + key])
	var data: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://assets/data/provinces.json"))
	for province: Dictionary in data["provinces"]:
		for key: String in ["name", "suggested_name"]:
			if province[key] != null:
				names.append(province[key])
	var quoted := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	for path: String in SCRIPTS:
		var strings := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for found in quoted.search_all(line):
				strings += 1
				for display_name: String in names:
					if found.get_string().contains(display_name):
						return "%s: %s contains %s" % [path, found.get_string(), display_name]
		if strings == 0:
			return "no quoted string was found in %s" % path
	return ""


## Sleeps, then checks the number of draws and everything that holds of every sleep.
func _sleep(engine: StandIn, draws: int, cause: String = "chosen") -> String:
	var sleeps: int = engine.reign["sleeps"]
	var asleep: int = engine.reign["moons_asleep"]
	var longest: int = engine.reign["longest_sleep"]
	SimStillness.sleep(engine, cause)
	var problem := _record_problem(engine)
	if problem == "":
		var slept: int = engine.last_sleep["moons_slept"]
		problem = _same([engine.reign["sleeps"], engine.reign["moons_asleep"],
				engine.reign["longest_sleep"], engine.last_sleep["cause"]],
				[sleeps + 1, asleep + slept, maxi(longest, slept), cause], "reign and cause")
	return problem if problem != "" else _draws(engine, draws)


## Test 31: last_sleep against its own log and the state of the game.
func _record_problem(engine: StandIn) -> String:
	var record := engine.last_sleep
	if record.size() != RECORD_TYPES.size():
		return "the keys of last_sleep are %s" % [record.keys()]
	for key: String in RECORD_TYPES:
		if typeof(record.get(key)) != RECORD_TYPES[key]:
			return "last_sleep.%s is %s" % [key, record.get(key)]
	var moons: int = record["moons_slept"]
	if record["to_months_passed"] - record["from_months_passed"] != moons:
		return "the months are not moons_slept"
	if record["log_to"] != engine.log.size():
		return "log_to is not the end of the log"

	var entries := engine.log.slice(record["log_from"], record["log_to"])
	if entries[0].get("what") != "sleep_began":
		return "the first entry is %s" % entries[0]
	var state: Dictionary = record["before"].duplicate(true)
	var calendar := 0
	var lost := []
	for entry: Dictionary in entries:
		if entry["kind"] == "note" and entry["what"] == "province_lost":
			lost.append(entry["province"])
		if entry["kind"] != "change":
			continue
		if entry["change"] == 0:
			return "an entry without a change: %s" % entry
		match entry["what"]:
			"months_passed":
				calendar += 1
			"destroyed":
				pass
			"wounded":
				state["wounded"] = int(state["wounded"]) + entry["change"] == 1
			"blood", "starving_moons":
				state[entry["what"]] += entry["change"]
			_:
				state["provinces"][entry["province"]][entry["what"]] += entry["change"]
	for id: String in IDS:
		state["provinces"][id]["held"] = state["provinces"][id]["grip"] >= NEEDED[id]
	var problem := _same(state, record["after"], "before and the entries against after")
	if problem == "":
		problem = _same(calendar, moons, "calendar entries")
	if problem == "":
		lost.sort()  # list order is alphabetical in the data
		problem = _same(lost, record["provinces_lost"], "provinces lost")
	if problem == "":
		problem = _same([engine.lord.blood, engine.lord.wounded, engine.lord.starving_moons],
				[state["blood"], state["wounded"], state["starving_moons"]], "the lord against after")
	for id: String in IDS:
		for what: String in ["people", "grip", "suspicion"]:
			if problem == "":
				problem = _same(engine.map.provinces[id][what], state["provinces"][id][what],
						"%s of %s against after" % [what, id])
	return problem


## The state when a sleep begins one moon after the start: Blood 4, `months_passed`
## 1. `fields` may have `grip` and `suspicion` by province, `months_passed`,
## `fortification`, and fields of the lord.
func _engine(fields: Dictionary, wanted: Array = []) -> StandIn:
	var engine := StandIn.new()
	engine.lord.blood = 4
	engine.months_passed = 1
	for key: String in fields:
		match key:
			"grip", "suspicion":
				for id: String in fields[key]:
					engine.map.provinces[id][key] = fields[key][id]
			"months_passed", "fortification":
				engine.set(key, fields[key])
			_:
				engine.lord.set(key, fields[key])
	engine.rng = Helper.rng_for(wanted)
	return engine


func _snapshot(engine: StandIn) -> Dictionary:
	var lord := {}
	for field in ["body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed"]:
		lord[field] = engine.lord.get(field)
	return {
		"lord": lord, "provinces": engine.map.provinces.duplicate(true),
		"rng": engine.rng.state, "fortification": engine.fortification,
		"months_passed": engine.months_passed, "phase": engine.phase,
		"reign": engine.reign.duplicate(true), "last_sleep": engine.last_sleep.duplicate(true),
		"log": engine.log.duplicate(true),
	}


func _rolls(engine: StandIn) -> Array:
	return engine.log.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "roll")


func _draws(engine: StandIn, count: int) -> String:
	return "" if Helper.made_draws(engine.rng, engine.rng.seed, count) else "not %d draws" % count


func _note(month: int, what: String, province: String, why: String) -> Dictionary:
	return {
		"kind": "note", "months_passed": month, "what": what, "province": province, "why": why,
	}


func _roll(month: int, province: String, chance: int, rolled: int, why: String) -> Dictionary:
	return {
		"kind": "roll", "months_passed": month, "province": province, "chance": chance,
		"roll": rolled, "success": rolled <= chance, "why": why,
	}


func _change(month: int, what: String, province: String, change: int, now: int,
		why: String) -> Dictionary:
	return {
		"kind": "change", "months_passed": month, "what": what, "province": province,
		"change": change, "now": now, "why": why,
	}


func _same_log(found: Array, wanted: Array) -> String:
	for i in mini(found.size(), wanted.size()):
		if found[i] != wanted[i]:
			return "entry %d: %s, not %s" % [i, found[i], wanted[i]]
	return _same(found.size(), wanted.size(), "number of entries")


func _same(found: Variant, wanted: Variant, label: String) -> String:
	return "" if found == wanted else "%s: %s, not %s" % [label, found, wanted]


## Stands in for SimEngine: what SimHunters and SimStillness may use of it, and
## `_add`, which puts the month on each entry.
class StandIn:
	extends RefCounted

	var lord := SimLord.new()
	var map := SimMap.new()
	var rng := RandomNumberGenerator.new()
	var fortification := 0
	var months_passed := 0
	var phase := "acting"
	var reign := {
		"moons_asleep": 0, "sleeps": 0, "longest_sleep": 0,
		"hunters_faced": 0, "hunters_beaten": 0,
	}
	var last_sleep := {}
	var log := []

	func _init() -> void:
		map.load_file()
		map.start_game()
		lord.start_game()
		lord.log_entry = _add
		map.log_entry = _add

	func roll(chance: int, why: String, province: String = "") -> bool:
		var rolled := rng.randi_range(1, 100)
		_add({
			"kind": "roll", "province": province, "chance": chance,
			"roll": rolled, "success": rolled <= chance, "why": why,
		})
		return rolled <= chance

	func note(what: String, province: String, why: String) -> void:
		_add({"kind": "note", "what": what, "province": province, "why": why})

	func move_calendar(asleep: bool) -> void:
		months_passed += 1
		if asleep:
			reign["moons_asleep"] += 1
		_add({
			"kind": "change", "what": "months_passed", "province": "",
			"change": 1, "now": months_passed, "why": "calendar",
		})
		if months_passed % 3 == 0:
			map.fade()
		if months_passed % 12 == 0:
			map.grow()

	func _add(entry: Dictionary) -> void:
		entry["months_passed"] = months_passed
		log.append(entry)
