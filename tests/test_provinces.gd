extends RefCounted
## The provinces' rules in SimMap, without an engine: tests of
## hub/specs/provinces.md section 11, and H1 to H3, H7 and fading of
## hub/specs/suspicion-and-hunters.md.
## Each test returns "" to pass, or a message to fail.

const DATA_PATH := "res://assets/data/provinces.json"
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const NAMES := ["Dolj", "Gorj", "Mehedin\u021bi", "Olt", "Oltenia Plains", "Severin"]
const NEEDED := [5, 9, 7, 5, 3, 9]

## Every entry the map under test has logged, in order.
var _entries: Array = []


func test_t1_grip_needed_and_maximum() -> String:
	var map := _new_map()
	for i in IDS.size():
		var found := [map.grip_needed(IDS[i]), map.grip_max(IDS[i])]
		if found != [NEEDED[i], NEEDED[i] + 3]:
			return "%s: %s" % [IDS[i], found]
	var data := _real_data()
	_entry(data, "dolj")["defence"] = 0
	_entry(data, "gorj")["defence"] = 7
	map = _new_map(data)
	return _same([map.grip_needed("dolj"), map.grip_max("dolj"),
			map.grip_needed("gorj"), map.grip_max("gorj")], [3, 6, 17, 20], "made up")


func test_t2_grip_limits() -> String:
	var map := _new_map()
	# Id, Grip before, amount, Grip after.
	var cases := [
		["gorj", 11, 2, 12], ["gorj", 12, 1, 12], ["dolj", 1, -2, 0], ["dolj", 0, -1, 0],
		["severin", 9, -5, 9], ["severin", 10, -5, 9], ["severin", 11, 5, 12],
	]
	for case in cases:
		_entries.clear()
		map.provinces[case[0]]["grip"] = case[1]
		var real: int = case[3] - case[1]
		var returned := map.change_grip(case[0], case[2], "test")
		var wanted := [] if real == 0 else [_change("grip", case[0], real, case[3], "test")]
		var problem := _same([returned, map.provinces[case[0]]["grip"], _entries],
				[real, case[3], wanted], str(case))
		if problem != "":
			return problem
	return ""


func test_t3_held_is_worked_out() -> String:
	var map := _new_map()
	for case in [[6, false], [7, true], [6, false]]:
		map.provinces["mehedinti"]["grip"] = case[0]
		if map.is_held("mehedinti") != case[1] or map.held_ids().has("mehedinti") != case[1]:
			return "at %d" % case[0]
	return ""


func test_t4_gaining_and_losing_a_province() -> String:
	var map := _new_map()
	map.provinces["mehedinti"]["grip"] = 5
	map.provinces["mehedinti"]["people"] = 150
	map.provinces["mehedinti"]["suspicion"] = 4
	map.change_grip("mehedinti", 2, "bind_fear")
	var problem := _same(map.held_ids(), ["mehedinti", "severin"], "held after the gain")
	if problem != "":
		return problem
	map.change_grip("mehedinti", -3, "the_rival")
	problem = _same(_entries, [
		_change("grip", "mehedinti", 2, 7, "bind_fear"),
		_note("province_gained", "mehedinti", "bind_fear"),
		_change("grip", "mehedinti", -3, 4, "the_rival"),
		_note("province_lost", "mehedinti", "the_rival"),
	], "entries")
	if problem != "":
		return problem
	var province: Dictionary = map.provinces["mehedinti"]
	return _same([province["grip"], province["people"], province["suspicion"],
			map.held_ids(), map.income()],
			[4, 150, 4, ["severin"], [_pay("severin", 3, 0)]], "after the loss")


func test_t5_lost_link() -> String:
	var map := _new_map()
	_set_all(map, "grip", {"mehedinti": 7, "dolj": 5})
	var home := _pay("severin", 3, 0)
	var dolj := _pay("dolj", 0, 1)
	# Id and amount of the step, then held, within reach and income after it.
	var steps := [
		["", 0, ["dolj", "mehedinti", "severin"], IDS, [dolj, _pay("mehedinti", 1, 1), home]],
		["mehedinti", -1, ["dolj", "severin"], IDS, [dolj, home]],
		["dolj", -1, ["severin"], ["gorj", "mehedinti", "severin"], [home]],
		["mehedinti", 1, ["mehedinti", "severin"],
				["dolj", "gorj", "mehedinti", "oltenia_plains", "severin"],
				[_pay("mehedinti", 1, 1), home]],
		["dolj", 1, ["dolj", "mehedinti", "severin"], IDS,
				[dolj, _pay("mehedinti", 1, 1), home]],
	]
	for step in steps:
		if step[0] != "":
			map.change_grip(step[0], step[1], "test")
		var problem := _same([map.held_ids(), _reach(map), map.income()],
				[step[2], step[3], step[4]], "%s %d" % [step[0], step[1]])
		if problem != "":
			return problem
	return ""


func test_t6_reach() -> String:
	var map := _new_map()
	var near_home := ["gorj", "mehedinti", "severin"]
	var problem := _same(_reach(map), near_home, "start")
	map.provinces["gorj"]["grip"] = 9
	if problem == "":
		problem = _same(_reach(map), near_home, "with Gorj")
	map.provinces["mehedinti"]["grip"] = 7
	if problem == "":
		problem = _same(_reach(map),
				["dolj", "gorj", "mehedinti", "oltenia_plains", "severin"], "with Mehedinti")
	for id in IDS:
		map.provinces[id]["grip"] = map.grip_max(id)
	for region in map.regions:
		if map.in_reach(region["id"]) != IDS.has(region["id"]):
			return "%s with all held" % region["id"]
	return "an unknown id is within reach" if map.in_reach("atlantis") else problem


func test_t17_income() -> String:
	# Id, people, Iron, Food.
	var cases := [
		["mehedinti", 100, 1, 1], ["mehedinti", 149, 1, 1], ["mehedinti", 150, 2, 1],
		["mehedinti", 200, 2, 2], ["severin", 100, 3, 0], ["severin", 1, 3, 0],
		["oltenia_plains", 100, 0, 0], ["oltenia_plains", 150, 0, 1],
	]
	for case in cases:
		var map := _new_map()
		map.provinces[case[0]]["grip"] = map.grip_needed(case[0])
		map.provinces[case[0]]["people"] = case[1]
		var wanted: Array = [] if case[0] == "severin" else [_pay("severin", 3, 0)]
		if case[2] + case[3] > 0:
			wanted.push_front(_pay(case[0], case[2], case[3]))
		var before := map.provinces.duplicate(true)
		var problem := _same(map.income(), wanted, str(case))
		if problem != "":
			return problem
		if map.provinces != before or not _entries.is_empty():
			return "income changed or logged something"
	return ""


func test_t17_t32_income_of_all_six() -> String:
	var map := _new_map()
	_hold_all(map)
	return _same(map.income(), [
		_pay("dolj", 0, 1), _pay("gorj", 2, 0), _pay("mehedinti", 1, 1),
		_pay("olt", 0, 1), _pay("severin", 3, 0),
	], "all six")


func test_t32_goods_paying_one() -> String:
	var data := _real_data()
	_entry(data, "mehedinti")["yield"] = 1
	var map := _new_map(data)
	map.provinces["mehedinti"]["grip"] = 7
	return _same(map.income(), [_pay("mehedinti", 1, 0), _pay("severin", 3, 0)], "goods")


func test_t18_growth() -> String:
	var map := _new_map()
	for step in [[5, 105], [5, 110], [5, 115]]:
		_entries.clear()
		map.grow()
		var wanted := IDS.map(func(id: String) -> Dictionary:
			return _change("people", id, step[0], step[1], "growth"))
		var problem := _same(_entries, wanted, "to %d" % step[1])
		if problem != "":
			return problem
	_entries.clear()
	_set_all(map, "people",
			{"dolj": 1, "gorj": 19, "mehedinti": 20, "olt": 39, "oltenia_plains": 40, "severin": 1})
	map.grow()
	return _same([_all(map, "people"), _entries], [[1, 19, 21, 40, 42, 1], [
		_change("people", "mehedinti", 1, 21, "growth"),
		_change("people", "olt", 1, 40, "growth"),
		_change("people", "oltenia_plains", 2, 42, "growth"),
	]], "small numbers")


func test_t20_limits_of_people() -> String:
	var map := _new_map()
	map.provinces["dolj"]["people"] = 10
	var returned := [map.change_people("dolj", -15, "hunt_kill"),
			map.change_people("dolj", -1, "hunt_kill")]
	var problem := _same([returned, map.provinces["dolj"]["people"], _entries],
			[[-9, 0], 1, [_change("people", "dolj", -9, 1, "hunt_kill")]], "fewest")
	if problem != "":
		return problem
	_entries.clear()
	for id in IDS:
		map.provinces[id]["people"] = 1000000000
	map.provinces["gorj"]["people"] = 999999999
	map.grow()
	return _same([_all(map, "people"), _entries], [
		IDS.map(func(_id: String) -> int: return 1000000000),
		[_change("people", "gorj", 1, 1000000000, "growth")],
	], "most")


func test_t22_no_names_in_the_rules() -> String:
	var files := 0
	for file in DirAccess.get_files_at("res://scripts/sim"):
		if not file.ends_with(".gd"):
			continue
		files += 1
		var text := FileAccess.get_file_as_string("res://scripts/sim/" + file)
		for word in IDS + NAMES:
			if _has_word(text, word):
				return "%s contains %s" % [file, word]
	if files == 0:
		return "no scripts found"
	return "" if _has_word("an Olt.", "Olt") and not _has_word("bolt", "olt") \
			else "the search for words is wrong"


func test_t23_starting_state() -> String:
	var map := _new_map()
	var wanted := [[100, 100, 100, 100, 100, 100], [0, 0, 0, 0, 0, 9], [0, 0, 0, 0, 0, 0],
			["severin"], "severin", []]
	for again in 2:
		var problem := _same([_all(map, "people"), _all(map, "grip"), _all(map, "suspicion"),
				map.held_ids(), map.home_id(), _entries], wanted, "start %d" % again)
		if problem != "":
			return problem
		# A second start must put everything back.
		_hold_all(map)
		map.grow()
		map.change_suspicion("olt", 3, "test")
		_entries.clear()
		map.start_game()
	return ""


func test_t31_several_losses_in_one_step() -> String:
	var map := _new_map()
	_set_all(map, "grip", {"dolj": 5, "gorj": 9, "mehedinti": 7})
	for id in map.ids:
		map.change_grip(id, -1, "sleep")
	return _same([_all(map, "grip"), map.held_ids(), _entries], [
		[4, 8, 6, 0, 0, 9], ["severin"], [
			_change("grip", "dolj", -1, 4, "sleep"), _note("province_lost", "dolj", "sleep"),
			_change("grip", "gorj", -1, 8, "sleep"), _note("province_lost", "gorj", "sleep"),
			_change("grip", "mehedinti", -1, 6, "sleep"),
			_note("province_lost", "mehedinti", "sleep"),
		]], "losses")


func test_h1_h2_h3_suspicion() -> String:
	# Gorj before, amounts, returned, Gorj after, entries.
	var cases := [
		[9, [2, 1], [1, 0], 10, [_change("suspicion", "gorj", 1, 10, "test")]],
		[1, [-3, -1], [-1, 0], 0, [_change("suspicion", "gorj", -1, 0, "test")]],
		[4, [2], [2], 6, [_change("suspicion", "gorj", 2, 6, "test")]],
	]
	for case in cases:
		var map := _new_map()
		map.provinces["gorj"]["suspicion"] = case[0]
		var returned: Array = case[1].map(func(amount: int) -> int:
			return map.change_suspicion("gorj", amount, "test"))
		var problem := _same([returned, _all(map, "suspicion"), _entries],
				[case[2], [0, case[3], 0, 0, 0, 0], case[4]], "Gorj at %d" % case[0])
		if problem != "":
			return problem
	return ""


func test_h7_rumour_chance() -> String:
	var map := _new_map()
	var chances := [map.rumour_chance()]
	for id in ["dolj", "gorj", "mehedinti", "olt"]:
		map.provinces[id]["grip"] = map.grip_needed(id)
		chances.append(map.rumour_chance())
	return _same(chances, [0, 15, 30, 45, 60], "chances")


func test_fading() -> String:
	var map := _new_map()
	_set_all(map, "suspicion", {"dolj": 4, "gorj": 1})
	map.fade()
	return _same([_all(map, "suspicion"), _entries], [[3, 0, 0, 0, 0, 0], [
		_change("suspicion", "dolj", -1, 3, "fading"),
		_change("suspicion", "gorj", -1, 0, "fading"),
	]], "fading")


func test_most_suspected() -> String:
	var order: Array = _real_data()["provinces"] \
			.filter(func(entry: Dictionary) -> bool: return entry["stage_1"]) \
			.map(func(entry: Dictionary) -> String: return entry["id"])
	var pairs := 0
	for i in order.size():
		for j in range(i + 1, order.size()):
			pairs += 1
			var map := _new_map()
			_set_all(map, "suspicion", {order[j]: 10, order[i]: 10})
			if map.most_suspected() != order[i]:
				return "%s and %s give %s" % [order[i], order[j], map.most_suspected()]
	if pairs != 15:
		return "%d pairs" % pairs
	var map := _new_map()
	_set_all(map, "suspicion", {"dolj": 3, "olt": 7, "severin": 6})
	return _same(map.most_suspected(), "olt", "the highest, not the first")


func test_weakest_held() -> String:
	# Grip of Dolj (needs 5), Mehedinti (7) and home (9), then the answer.
	var cases := [
		[7, 0, 11, "dolj"], [6, 8, 11, "dolj"], [7, 8, 9, "mehedinti"],
		[0, 0, 9, ""], [4, 6, 12, ""],
	]
	for case in cases:
		var map := _new_map()
		_set_all(map, "grip", {"dolj": case[0], "mehedinti": case[1], "severin": case[2]})
		var problem := _same(map.weakest_held(), case[3], str(case))
		if problem != "":
			return problem
	return ""


func test_the_log_changes_nothing() -> String:
	var logged := _new_map()
	var silent := _new_map()
	silent.log_entry = Callable()
	var problem := _same(_play(silent), _play(logged), "returned")
	if problem == "":
		problem = _same(silent.provinces, logged.provinces, "state")
	if problem != "":
		return problem
	if _entries.is_empty():
		return "nothing was logged"
	for entry in _entries:
		if entry.get("change") == 0:
			return "a change of 0: %s" % entry
	return ""


func test_a_province_added_with_data_alone() -> String:
	var data := _real_data()
	_entry(data, "teleorman")["stage_1"] = true
	var source := _entry(data, "teleorman")
	var map := _new_map(data)
	if not map.errors.is_empty():
		return "errors: %s" % [map.errors]
	if map.in_reach("teleorman"):
		return "within reach at the start"
	map.provinces["olt"]["grip"] = 5
	if not map.in_reach("teleorman"):
		return "not within reach from Olt"
	map.provinces["olt"]["grip"] = 0
	var needed := 3 + 2 * int(source["defence"])
	map.change_grip("teleorman", needed, "test")
	var problem := _same([map.held_ids(), _reach(map), _entries], [
		["severin", "teleorman"],
		["gorj", "mehedinti", "olt", "oltenia_plains", "severin", "teleorman"],
		[_change("grip", "teleorman", needed, needed, "test"),
				_note("province_gained", "teleorman", "test")],
	], "held")
	if problem != "":
		return problem
	# 150 people add 1 to the yield.
	map.provinces["teleorman"]["people"] = 150
	var total := int(source["yield"]) + 1
	var iron := 0
	if source["resource"] == "iron":
		iron = total
	elif source["resource"] == "goods":
		iron = ceili(total / 2.0)
	problem = _same(map.income(),
			[_pay("severin", 3, 0), _pay("teleorman", iron, total - iron)], "income")
	if problem != "":
		return problem
	map.grow()
	return _same(_entries.back(), _change("people", "teleorman", 7, 157, "growth"), "growth")


## Calls every function that changes something, and returns all they return.
func _play(map: SimMap) -> Array:
	map.start_game()
	var returned := []
	for id in map.ids:
		for amount in [20, -4, 0, -20, 9]:
			returned.append(map.change_grip(id, amount, "test"))
			returned.append(map.change_people(id, amount * 7, "test"))
			returned.append(map.change_suspicion(id, amount, "test"))
	map.grow()
	map.fade()
	returned.append_array([map.home_id(), map.held_ids(), _reach(map), map.income(),
			map.rumour_chance(), map.most_suspected(), map.weakest_held()])
	return returned


## A map at the start of a game that logs into _entries, which is emptied.
func _new_map(data: Dictionary = {}) -> SimMap:
	var map := SimMap.new()
	map.load_text(JSON.stringify(_real_data() if data.is_empty() else data))
	_entries.clear()
	map.log_entry = func(entry: Dictionary) -> void: _entries.append(entry)
	map.start_game()
	return map


func _hold_all(map: SimMap) -> void:
	for id in map.ids:
		map.provinces[id]["grip"] = map.grip_needed(id)


func _set_all(map: SimMap, what: String, values: Dictionary) -> void:
	for id in values:
		map.provinces[id][what] = values[id]


func _all(map: SimMap, what: String) -> Array:
	return Array(map.ids).map(func(id: String) -> int: return map.provinces[id][what])


func _reach(map: SimMap) -> Array:
	return Array(map.ids).filter(map.in_reach)


func _change(what: String, id: String, change: int, now: int, why: String) -> Dictionary:
	return {"kind": "change", "what": what, "province": id, "change": change, "now": now, "why": why}


func _note(what: String, id: String, why: String) -> Dictionary:
	return {"kind": "note", "what": what, "province": id, "why": why}


func _pay(id: String, iron: int, food: int) -> Dictionary:
	return {"province": id, "iron": iron, "food": food}


func _same(found: Variant, wanted: Variant, label: String) -> String:
	return "" if found == wanted else "%s: wanted %s, got %s" % [label, wanted, found]


func _real_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


func _entry(data: Dictionary, id: String) -> Dictionary:
	for entry in data["provinces"]:
		if entry["id"] == id:
			return entry
	return {}


func _has_word(text: String, word: String) -> bool:
	var regex := RegEx.create_from_string("(?<![\\p{L}\\p{N}_])%s(?![\\p{L}\\p{N}_])" % word)
	return regex.search(text) != null
