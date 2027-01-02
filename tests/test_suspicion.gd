extends RefCounted
## SimHunters: the tests of hub/specs/suspicion-and-hunters.md section 8 that need
## no engine (their numbers are in the names). Each starts at the step it is
## about, so Blood is what step 1 of the moon's end has left.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]


func test_h7_h8_rumour_chance_and_no_draw_with_home_alone() -> String:
	# Each row holds one province more than the row before.
	var order := ["severin", "dolj", "olt", "mehedinti", "oltenia_plains"]
	for count in range(1, 6):
		var engine := _engine({"held": order.slice(0, count)})
		var chance: int = [0, 15, 30, 45, 60][count - 1]
		SimHunters.rumour(engine)
		if not Helper.made_draws(engine.rng, engine.rng.seed, 0 if count == 1 else count):
			return "%d held: wrong number of draws" % count
		var rolls := _of_kind(engine, "roll")
		if rolls.size() != (0 if count == 1 else count) or (count == 1 and not engine.log.is_empty()):
			return "%d held: %s" % [count, engine.log]
		for entry: Dictionary in rolls:
			if entry["chance"] != chance:
				return "%d held: %s" % [count, entry]
	return ""


func test_h9_rumour_in_every_held_province() -> String:
	var engine := _engine({"held": ["dolj", "mehedinti", "olt", "oltenia_plains"]},
			[[1, 60], [61, 100], [1, 60], [61, 100], [1, 60]])
	var rolled := _next_rolls(engine, 5)
	SimHunters.rumour(engine)
	var problem := _same(engine.log, [
		_roll("dolj", 60, rolled[0], "rumour"),
		_change("suspicion", "dolj", 1, 1, "rumour"),
		_roll("mehedinti", 60, rolled[1], "rumour"),
		_roll("olt", 60, rolled[2], "rumour"),
		_change("suspicion", "olt", 1, 1, "rumour"),
		_roll("oltenia_plains", 60, rolled[3], "rumour"),
		_roll("severin", 60, rolled[4], "rumour"),
		_change("suspicion", "severin", 1, 1, "rumour"),
	], "log")
	if problem == "":
		problem = _same(_suspicions(engine), [1, 0, 0, 1, 0, 1], "Suspicion")
	return problem if problem != "" else _draws(engine, 5)


func test_h9_the_exact_chance_is_a_success() -> String:
	for case in [[15, true], [16, false]]:
		var engine := _engine({"held": ["dolj"]}, [[case[0], case[0]]])
		SimHunters.rumour(engine)
		if (engine.map.provinces["dolj"]["suspicion"] == 1) != case[1]:
			return "a roll of %d" % case[0]
	return ""


func test_h10_rumour_at_ten() -> String:
	var engine := _engine({"held": ["dolj"], "suspicion": {"dolj": 10}}, [[1, 15], [16, 100]])
	var rolled := _next_rolls(engine, 2)
	SimHunters.rumour(engine)
	var problem := _same(engine.log, [
		_roll("dolj", 15, rolled[0], "rumour"), _roll("severin", 15, rolled[1], "rumour"),
	], "log")
	if problem == "":
		problem = _same(SimHunters.sender(engine), "dolj", "sender")
	return problem if problem != "" else _draws(engine, 2)


func test_h13_the_first_of_two_sends_hunters() -> String:
	var data: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://assets/data/provinces.json"))
	var ids := []
	for province: Dictionary in data["provinces"]:
		if province["stage_1"]:
			ids.append(province["id"])
	var pairs := 0
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			pairs += 1
			var engine := _engine({"suspicion": {ids[i]: 10, ids[j]: 10}})
			var problem := _same(SimHunters.sender(engine), ids[i], "%s and %s" % [ids[i], ids[j]])
			if problem == "" and not engine.log.is_empty():
				problem = "sender logged something"
			if problem == "":
				problem = _draws(engine, 0)
			if problem != "":
				return problem
	return _same(pairs, 15, "pairs")


func test_nobody_is_sent_below_ten() -> String:
	var all_nine := {}
	for id: String in IDS:
		all_nine[id] = 9
	for suspicion: Dictionary in [{}, {"severin": 9}, all_nine]:
		var problem := _same(SimHunters.sender(_engine({"suspicion": suspicion})), "", str(suspicion))
		if problem != "":
			return problem
	all_nine["olt"] = 10
	return _same(SimHunters.sender(_engine({"suspicion": all_nine})), "olt", "one at 10")


func test_h18_three_answers_and_their_parts() -> String:
	# State, chance, and the parts after the attribute's.
	var cases := [
		[{}, 55, [["Fortification", 0]]],
		[{"wounded": true}, 45, [["Fortification", 0], ["Wounded", -10]]],
		[{"fortification": 2}, 75, [["Fortification", 20]]],
	]
	for case in cases:
		var engine := _engine(case[0])
		var wanted := []
		for label: String in ["Body 5", "Mind 5", "Soul 5"]:
			wanted.append({
				"available": true, "reason": "", "chance": case[1],
				"parts": _parts([["Base", 30], [label, 25]] + case[2]),
			})
		var problem := _same(SimHunters.choices(engine), wanted, str(case[0]))
		if problem == "":
			problem = _draws(engine, 0)
		if problem == "" and not engine.log.is_empty():
			problem = "choices logged something"
		if problem != "":
			return problem
	return ""


func test_h19_each_answer_has_its_attribute() -> String:
	var engine := _engine({"body": 5, "mind": 7, "soul": 10, "fortification": 1})
	var chances := SimHunters.choices(engine).map(
			func(choice: Dictionary) -> int: return choice["chance"])
	return _same(chances, [65, 75, 90], "chances")


func test_h20_the_table_of_chances() -> String:
	# Attribute, fortification, wounded, chance, the limit's part.
	var cases := [
		[5, 0, false, 55, 0], [5, 0, true, 45, 0], [5, 2, false, 75, 0], [5, 2, true, 65, 0],
		[8, 1, false, 80, 0], [10, 3, false, 95, -15], [10, 3, true, 95, -5],
	]
	for case in cases:
		for label: String in ["Body", "Mind", "Soul"]:
			var parts := [
				["Base", 30], ["%s %d" % [label, case[0]], 5 * case[0]],
				["Fortification", 10 * case[1]],
			]
			if case[2]:
				parts.append(["Wounded", -10])
			if case[4] != 0:
				parts.append(["At most 95", case[4]])
			var problem := _same(SimHunters.chance(label, case[0], case[1], case[2]),
					{"chance": case[3], "parts": _parts(parts)}, str(case))
			if problem != "":
				return problem
	return ""


func test_h21_the_edge_of_the_chance() -> String:
	for case in [[55, true], [56, false]]:
		var engine := _engine({"suspicion": {"severin": 10}}, [[case[0], case[0]]])
		var problem := _same(_answer(engine, 0), case[1], "a roll of %d" % case[0])
		if problem == "":
			problem = _draws(engine, 1)
		if problem != "":
			return problem
	return ""


func test_h22_the_upper_limit_can_lose() -> String:
	var engine := _engine({"soul": 10, "fortification": 3, "suspicion": {"severin": 10}}, [[96, 100]])
	if _answer(engine, 2):
		return "won"
	var problem := _same(engine.log[0]["chance"], 95, "the chance logged")
	return problem if problem != "" else _draws(engine, 1)


func test_h23_h41_winning_and_losing() -> String:
	for index in 3:
		for won: bool in [true, false]:
			var engine := _engine({
				"held": ["mehedinti"], "blood": 4, "fortification": 1, "starving_moons": 1,
				"suspicion": {"severin": 10, "gorj": 10, "dolj": 7},
			}, [[1, 65] if won else [66, 100]])
			var rolled := _next_rolls(engine, 1)
			var wanted := _state(engine)
			wanted["provinces"]["severin"]["suspicion"] = 5
			wanted["reign"]["hunters_faced"] = 1
			var entries := [
				_roll("severin", 65, rolled[0], "hunters"),
				_change("suspicion", "severin", -5, 5, "hunters"),
			]
			if won:
				wanted["reign"]["hunters_beaten"] = 1
			else:
				wanted["lord"]["blood"] = 2
				wanted["lord"]["wounded"] = true
				entries.append(_change("blood", "", -2, 2, "hunters"))
				entries.append(_change("wounded", "", 1, 1, "hunters"))
			var label := "answer %d, %s" % [index, "won" if won else "lost"]
			var problem := _same(
					SimHunters.resolve(engine, "severin", SimHunters.choices(engine)[index]["chance"]),
					won, label)
			if problem == "":
				problem = _same(_state(engine), wanted, label)
			if problem == "":
				problem = _same(engine.log, entries, label)
			if problem == "":
				problem = _draws(engine, 1)
			if problem != "":
				return problem
	return ""


func test_h24_hunters_never_raise_suspicion() -> String:
	for suspicion: int in [3, 5]:
		for won: bool in [true, false]:
			var engine := _engine({"blood": 4, "suspicion": {"gorj": suspicion}},
					[[1, 40] if won else [41, 100]])
			var rolled := _next_rolls(engine, 1)
			SimHunters.resolve(engine, "gorj", 40)
			var entries := [_roll("gorj", 40, rolled[0], "hunters")]
			if not won:
				entries.append(_change("blood", "", -2, 2, "hunters"))
				entries.append(_change("wounded", "", 1, 1, "hunters"))
			var problem := _same(engine.log, entries, "log at %d" % suspicion)
			if problem == "":
				problem = _same([engine.map.provinces["gorj"]["suspicion"], engine.lord.blood,
						engine.lord.wounded], [suspicion, 4 if won else 2, not won], "state")
			if problem == "":
				problem = _draws(engine, 1)
			if problem != "":
				return problem
	return ""


func test_h26_h27_losing_the_last_blood() -> String:
	# Blood when they come, and the starving moons that step 1 left.
	for case in [[1, 0], [0, 1]]:
		var engine := _engine({
			"blood": case[0], "starving_moons": case[1], "suspicion": {"severin": 10},
		}, [[56, 100]])
		var rolled := _next_rolls(engine, 1)
		_answer(engine, 0)
		var entries := [
			_roll("severin", 55, rolled[0], "hunters"),
			_change("suspicion", "severin", -5, 5, "hunters"),
		]
		if case[0] == 1:
			entries.append(_change("blood", "", -1, 0, "hunters"))
		entries.append(_change("wounded", "", 1, 1, "hunters"))
		var lord := engine.lord
		var problem := _same(engine.log, entries, "log from Blood %d" % case[0])
		if problem == "":
			problem = _same(
					[lord.blood, lord.wounded, lord.destroyed, lord.starving_moons, lord.tether],
					[0, true, false, case[1], 7], "lord from Blood %d" % case[0])
		if problem == "":
			problem = _draws(engine, 1)
		if problem != "":
			return problem
	return ""


func test_h28_h41_losing_while_wounded() -> String:
	var engine := _engine({"blood": 4, "wounded": true, "suspicion": {"severin": 10}}, [[46, 100]])
	var rolled := _next_rolls(engine, 1)
	if _answer(engine, 0):
		return "won"
	var problem := _same(engine.log, [
		_roll("severin", 45, rolled[0], "hunters"),
		_change("suspicion", "severin", -5, 5, "hunters"),
		_change("blood", "", -2, 2, "hunters"),
		_change("destroyed", "", 1, 1, "hunters"),
	], "log")
	if problem == "":
		problem = _same([engine.lord.destroyed, engine.lord.wounded], [true, true], "lord")
	return problem if problem != "" else _draws(engine, 1)


func test_h29_winning_while_wounded() -> String:
	var engine := _engine({"blood": 4, "wounded": true, "suspicion": {"severin": 10}}, [[1, 45]])
	if not _answer(engine, 0):
		return "lost"
	var problem := _same([engine.lord.destroyed, engine.lord.wounded, engine.lord.blood],
			[false, true, 4], "lord")
	return problem if problem != "" else _draws(engine, 1)


## What the engine does with choose(index) while hunters wait. Returns whether the lord won.
func _answer(engine: StandIn, index: int) -> bool:
	var chance: int = SimHunters.choices(engine)[index]["chance"]
	return SimHunters.resolve(engine, SimHunters.sender(engine), chance)


## `fields` may have `held` and `suspicion`, `fortification`, and fields of the lord.
func _engine(fields: Dictionary = {}, wanted: Array = []) -> StandIn:
	var engine := StandIn.new()
	for key: String in fields:
		match key:
			"held":
				for id: String in fields[key]:
					engine.map.provinces[id]["grip"] = engine.map.grip_needed(id)
			"suspicion":
				for id: String in fields[key]:
					engine.map.provinces[id]["suspicion"] = fields[key][id]
			"fortification":
				engine.fortification = fields[key]
			_:
				engine.lord.set(key, fields[key])
	engine.rng = Helper.rng_for(wanted)
	return engine


func _state(engine: StandIn) -> Dictionary:
	var lord := {}
	for field in ["body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed"]:
		lord[field] = engine.lord.get(field)
	return {
		"lord": lord, "provinces": engine.map.provinces.duplicate(true),
		"reign": engine.reign.duplicate(true), "fortification": engine.fortification,
		"months_passed": engine.months_passed,
	}


func _suspicions(engine: StandIn) -> Array:
	return IDS.map(func(id: String) -> int: return engine.map.provinces[id]["suspicion"])


func _of_kind(engine: StandIn, kind: String) -> Array:
	return engine.log.filter(func(entry: Dictionary) -> bool: return entry["kind"] == kind)


## The draws to come, without making them.
func _next_rolls(engine: StandIn, count: int) -> Array:
	var second := RandomNumberGenerator.new()
	second.seed = engine.rng.seed
	return range(count).map(func(_i: int) -> int: return second.randi_range(1, 100))


func _draws(engine: StandIn, count: int) -> String:
	return "" if Helper.made_draws(engine.rng, engine.rng.seed, count) else "not %d draws" % count


func _parts(list: Array) -> Array:
	return list.map(func(part: Array) -> Dictionary: return {"label": part[0], "value": part[1]})


func _roll(province: String, chance: int, rolled: int, why: String) -> Dictionary:
	return {
		"kind": "roll", "months_passed": 0, "province": province, "chance": chance,
		"roll": rolled, "success": rolled <= chance, "why": why,
	}


func _change(what: String, province: String, change: int, now: int, why: String) -> Dictionary:
	return {
		"kind": "change", "months_passed": 0, "what": what, "province": province,
		"change": change, "now": now, "why": why,
	}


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
