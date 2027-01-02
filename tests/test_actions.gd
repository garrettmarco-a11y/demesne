extends RefCounted
## SimActions: the tests of hub/specs/lord-and-actions.md section 11,
## provinces.md section 11 and suspicion-and-hunters.md section 8 that concern
## the actions (their numbers are in the names), with a stand-in for the engine.
## What the engine does around an action (actions_left) is not tested here.
## Each test returns "" to pass, or a message to fail.

const Helper := preload("res://tests/sim_helper.gd")
const ACTIONS_PATH := "res://scripts/sim/actions.gd"
const DATA_PATH := "res://assets/data/provinces.json"
const NAMES_PATH := "res://assets/data/names.json"
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const NEAR_HOME := ["gorj", "mehedinti", "severin"]
const ATTRIBUTES := ["body", "mind", "soul"]
const WAYS := ["bind_fear", "bind_bargain", "bind_awe"]
const LORD_FIELDS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed",
]
const GAME_FIELDS := ["iron", "food", "fortification", "phase", "pending", "ending"]
const M := {"province": "mehedinti"}
const HOME := {"province": "severin"}
const M_IRON := {"province": "mehedinti", "pay": "iron"}
const M_FOOD := {"province": "mehedinti", "pay": "food"}
## Every reason that the specs give for an action.
const ALL_REASONS := [
	"attribute_full", "bad_args", "choice_pending", "fortification_full", "game_over",
	"grip_full", "no_suspicion", "not_enough_blood", "not_enough_either", "not_enough_food",
	"not_enough_iron", "not_started", "out_of_reach", "starving", "tether_full",
	"unknown_action",
]
## Setups for the tests that go through all options. See _engine().
const STATES := [
	{},
	{"blood": 0, "tether": 3, "iron": 1, "food": 1},
	{"blood": 5, "iron": 20, "food": 20, "fortification": 3, "body": 10, "tether": 6},
	{"iron": 2, "food": 1, "severin.suspicion": 5, "mehedinti.grip": 7, "dolj.suspicion": 1},
	{"iron": 1, "food": 3, "severin.suspicion": 10, "mehedinti.grip": 10, "mind": 10},
	{"iron": 6, "food": 2, "gorj.suspicion": 1, "gorj.grip": 12, "soul": 10, "wounded": true},
	{"phase": "over", "ending": "ending_time", "pending": ""},
	{"pending": "event", "iron": 6},
	{"phase": "moon_end", "pending": "hunters", "blood": 0},
]


## The engine as SimActions sees it.
class StandIn:
	extends RefCounted

	var lord := SimLord.new()
	var map := SimMap.new()
	var rng := RandomNumberGenerator.new()
	var iron: int = 0
	var food: int = 0
	var fortification: int = 0
	var phase := "acting"
	var pending := ""
	var ending := ""
	var reign := {"fed_gently": 0, "killed": 0}
	var entries: Array = []

	func roll(chance: int, why: String, province: String = "") -> bool:
		var drawn := rng.randi_range(1, 100)
		entries.append({
			"kind": "roll", "province": province, "chance": chance, "roll": drawn,
			"success": drawn <= chance, "why": why,
		})
		return drawn <= chance

	func change_store(what: String, amount: int, why: String, province: String = "") -> int:
		var before: int = get(what)
		var now := maxi(0, before + amount)
		if what == "fortification":
			now = mini(now, 3)
		set(what, now)
		if now != before:
			entries.append({
				"kind": "change", "what": what, "province": province,
				"change": now - before, "now": now, "why": why,
			})
		return now - before


# --- Options: lord-and-actions.md ---

func test_05_option_form_and_order() -> String:
	var wanted := _wanted_order(IDS)
	if wanted.size() != 49:
		return "the test expects %d options" % wanted.size()
	for state: Dictionary in STATES:
		var found := SimActions.options(_engine(state))
		var order := found.map(
			func(option: Dictionary) -> Array: return [option["action"], option["args"]]
		)
		var error := _same(order, wanted, "order")
		if error != "":
			return error
		for option in found:
			error = _check_form(option)
			if error != "":
				return "%s in %s: %s" % [error, state, option]
	return ""


func test_05_reasons_on_a_new_game() -> String:
	var engine := _engine()
	for option in SimActions.options(engine):
		var wanted := ""
		var far: bool = option["args"].has("province") \
				and not NEAR_HOME.has(option["args"]["province"])
		if far:
			wanted = "out_of_reach"
		else:
			wanted = {
				"meditate": "tether_full", "bind_bargain": "not_enough_either",
				"fortify": "not_enough_iron", "bounty": "no_suspicion",
			}.get(option["action"], "")
		if option["reason"] != wanted:
			return "wanted %s: %s" % [wanted, option]
	return ""


func test_06_parts_add_up() -> String:
	var rolled := 0
	for tether: int in [7, 3]:
		for value: int in [0, 5, 8, 10]:
			var engine := _engine({"body": value, "mind": value, "soul": value, "tether": tether})
			for option in SimActions.options(engine):
				if option["chance"] == -1:
					continue
				rolled += 1
				var sum := 0
				for part: Dictionary in option["parts"]:
					sum += part["value"]
				if sum != option["chance"] or sum < 5 or sum > 95:
					return "attributes %d: %s" % [value, option]
	return _same(rolled, 8 * 40, "options with a roll")


func test_08_options_is_harmless() -> String:
	for state: Dictionary in STATES:
		var engine := _engine(state)
		var before := _snapshot(engine)
		var first := SimActions.options(engine)
		var error := _same(SimActions.options(engine), first, "second call")
		if error == "":
			error = _same(_snapshot(engine), before, "state")
		if error != "":
			return error
		# What is handed out is the caller's own.
		for option in first:
			option["args"]["province"] = "changed"
			option["parts"].append("changed")
		error = _same(_snapshot(engine), before, "state after changing the result")
		if error == "" and SimActions.options(engine) == first:
			error = "the result is shared"
		if error != "":
			return error
	return ""


func test_09_starting_chances() -> String:
	for tether: int in [7, 6]:
		var engine := _engine({"tether": tether})
		for option in SimActions.options(engine):
			var wanted := []
			match option["action"]:
				"hunt_gentle", "hunt_kill":
					wanted = [65, _parts([["Base", 40], ["Body 5", 25]])]
				"study":
					wanted = [60, _parts([["Base", 40], ["Mind 5", 20]])]
				"meditate":
					wanted = [75, _parts([["Base", 50], ["Soul 5", 25]])]
					var error := _same(
						option["reason"], "tether_full" if tether == 7 else "", "meditate"
					)
					if error != "":
						return error
				_:
					continue
			var error := _same([option["chance"], option["parts"]], wanted, option["action"])
			if error != "":
				return error
	return ""


func test_every_option_has_the_reason_of_refusal() -> String:
	var caused := {}
	for state: Dictionary in STATES:
		var engine := _engine(state)
		var before := _snapshot(engine)
		for option in SimActions.options(engine):
			var reason := SimActions.refusal(engine, option["action"], option["args"])
			caused[reason] = true
			if reason != option["reason"]:
				return "refusal gives %s: %s in %s" % [reason, option, state]
			if reason == "":
				# It can really be done, and a roll is against the chance shown.
				var other := _engine(state)
				SimActions.resolve(other, option["action"], option["args"])
				var rolls := other.entries.filter(
					func(entry: Dictionary) -> bool: return entry["kind"] == "roll"
				)
				var chance: int = -1 if rolls.is_empty() else rolls[0]["chance"]
				if chance != option["chance"]:
					return "rolled against %d: %s in %s" % [chance, option, state]
		var error := _same(_snapshot(engine), before, "state after refusal")
		if error != "":
			return error
	caused[SimActions.refusal(_engine({"phase": "none"}), "wait", {})] = true
	caused[SimActions.refusal(_engine(), "rest", {})] = true
	caused[SimActions.refusal(_engine(), "study", {})] = true
	caused.erase("")
	var found := caused.keys()
	found.sort()
	return _same(found, ALL_REASONS, "reasons caused")


# --- Order of the general reasons: time-and-moon.md, R21 ---

func test_r21_order_of_reasons() -> String:
	# Each state adds a reason that comes before the one of the state above it.
	var cases := [
		[{}, "hunt_gentle", {"province": "severin"}, ""],
		[{"blood": 0}, "hunt_gentle", {"province": "severin"}, "starving"],
		[{"blood": 0}, "hunt_gentle", {"province": "atlantis"}, "bad_args"],
		[{"blood": 0}, "rest", {"province": "atlantis"}, "unknown_action"],
		[{"pending": "event"}, "rest", {}, "choice_pending"],
		[{"pending": "hunters"}, "hunt_gentle", {}, "choice_pending"],
		[{"pending": "event", "phase": "over", "ending": "ending_time"}, "rest", {}, "game_over"],
		[{"phase": "none"}, "rest", {}, "not_started"],
		[{"phase": "none"}, "wait", {}, "not_started"],
	]
	for case: Array in cases:
		var error := _check_refusal(case[0], case[1], case[2], case[3])
		if error != "":
			return error
	return _same(SimActions.options(_engine({"phase": "none"})), [], "options before a game")


func test_r21_bad_args() -> String:
	# In this state every one of these actions also has a reason of its own.
	var poor := {"blood": 0, "body": 10, "mind": 10, "soul": 10}
	var bad_ids := [null, "", "atlantis", "Dolj", "teleorman", 3, ["dolj"], true]
	var cases := []
	for action: String in ["hunt_gentle", "hunt_kill", "bind_fear", "bind_awe", "bounty"]:
		cases.append([action, {}])
		for id: Variant in bad_ids:
			cases.append([action, {"province": id}])
	for id: Variant in bad_ids:
		cases.append(["bind_bargain", {"province": id, "pay": "iron"}])
	cases.append(["bind_bargain", {}])
	cases.append(["bind_bargain", {"pay": "food"}])
	for id: String in ["mehedinti", "dolj"]:
		cases.append(["bind_bargain", {"province": id}])
		for pay: Variant in [null, "", "blood", "goods", 2]:
			cases.append(["bind_bargain", {"province": id, "pay": pay}])
	cases.append(["study", {}])
	for attribute: Variant in [null, "", "blood", "tether", "Body", 5]:
		cases.append(["study", {"attribute": attribute}])
	for state: Dictionary in [{}, poor]:
		for case: Array in cases:
			var error := _check_refusal(state, case[0], case[1], "bad_args")
			if error != "":
				return error
	# A key that an action does not use is ignored.
	var error := _check_refusal({}, "wait", {"province": "atlantis", "pay": 1}, "")
	if error == "":
		error = _check_refusal({}, "fortify", {"province": "olt"}, "not_enough_iron")
	return error


func test_31_general_reasons() -> String:
	var cases := {
		"game_over": {"phase": "over", "ending": "ending_demesne"},
		"choice_pending": {"pending": "event"},
	}
	for reason: String in cases:
		var error := _all_refused(cases[reason], reason)
		if error != "":
			return error
	return _all_refused({"phase": "moon_end", "pending": "hunters"}, "choice_pending")


# --- Hunting ---

func test_12_edge_of_a_roll() -> String:
	var error := _run({}, "hunt_gentle", HOME, [[65, 65]], [
		_roll("severin", 65, 65, "hunt_gentle"),
		_change("blood", "", 1, 3, "hunt_gentle"),
	], {"fed_gently": 1})
	if error == "":
		error = _run({}, "hunt_gentle", HOME, [[66, 66]], [
			_roll("severin", 65, 66, "hunt_gentle"),
			_change("suspicion", "severin", 1, 1, "hunt_gentle"),
		])
	return error


func test_13_where_hunting_is_allowed() -> String:
	var cases := [
		[{}, NEAR_HOME],
		[{"mehedinti.grip": 7}, ["dolj", "gorj", "mehedinti", "oltenia_plains", "severin"]],
	]
	for case: Array in cases:
		for option in SimActions.options(_engine(case[0])):
			if not option["action"] in ["hunt_gentle", "hunt_kill"]:
				continue
			var wanted := "" if case[1].has(option["args"]["province"]) else "out_of_reach"
			if option["reason"] != wanted:
				return "wanted %s: %s" % [wanted, option]
	return ""


func test_14_gentle_success_in_a_bordering_province() -> String:
	return _run({}, "hunt_gentle", M, [[40, 40]], [
		_roll("mehedinti", 65, 40, "hunt_gentle"),
		_change("blood", "", 1, 3, "hunt_gentle"),
	], {"fed_gently": 1})


func test_15_either_kind_fails() -> String:
	for action: String in ["hunt_gentle", "hunt_kill"]:
		for state: Dictionary in [{}, {"gorj.suspicion": 9}]:
			var now: int = state.get("gorj.suspicion", 0) + 1
			var error := _run(state, action, {"province": "gorj"}, [[90, 90]], [
				_roll("gorj", 65, 90, action), _change("suspicion", "gorj", 1, now, action),
			])
			if error != "":
				return error
		# At its limit Suspicion has no entry.
		var error := _run({"gorj.suspicion": 10}, action, {"province": "gorj"}, [[90, 90]], [
			_roll("gorj", 65, 90, action),
		])
		if error != "":
			return error
	return ""


func test_16_kill_above_4() -> String:
	for tether: int in [7, 5]:
		var error := _run({"tether": tether}, "hunt_kill", HOME, [[40, 40]], [
			_roll("severin", 65, 40, "hunt_kill"),
			_change("blood", "", 3, 5, "hunt_kill"),
			_change("suspicion", "severin", 2, 2, "hunt_kill"),
			_change("people", "severin", -1, 99, "hunt_kill"),
			_change("tether", "", -1, tether - 1, "hunt_kill"),
		], {"killed": 1})
		if error != "":
			return error
	return ""


func test_17_and_18_kill_from_tether_4_down() -> String:
	for tether: int in [4, 1]:
		for second: int in [25, 26]:
			var entries := [
				_roll("severin", 65, 40, "hunt_kill"),
				_change("blood", "", 3, 5, "hunt_kill"),
				_change("suspicion", "severin", 2, 2, "hunt_kill"),
				_change("people", "severin", -1, 99, "hunt_kill"),
				_roll("", 25, second, "hunt_kill"),
			]
			if second == 25:
				entries.append(_change("tether", "", -1, tether - 1, "hunt_kill"))
			# The roll for Tether is not the result of the action.
			var error := _run({"tether": tether}, "hunt_kill", HOME,
					[[40, 40], [second, second]], entries, {"killed": 1})
			if error != "":
				return error
	return ""


func test_19_failed_kill_at_tether_4() -> String:
	return _run({"tether": 4}, "hunt_kill", HOME, [[70, 70]], [
		_roll("severin", 65, 70, "hunt_kill"),
		_change("suspicion", "severin", 1, 1, "hunt_kill"),
	])


func test_20_and_38_hunting_at_the_limit_of_blood() -> String:
	var error := _run({"blood": 5}, "hunt_gentle", HOME, [[40, 40]], [
		_roll("severin", 65, 40, "hunt_gentle"),
	], {"fed_gently": 1})
	for blood: int in [4, 5]:
		if error != "":
			return error
		var entries := [
			_roll("severin", 65, 40, "hunt_kill"),
			_change("suspicion", "severin", 2, 2, "hunt_kill"),
			_change("people", "severin", -1, 99, "hunt_kill"),
			_change("tether", "", -1, 6, "hunt_kill"),
		]
		if blood == 4:
			entries.insert(1, _change("blood", "", 1, 5, "hunt_kill"))
		error = _run({"blood": blood}, "hunt_kill", HOME, [[40, 40]], entries, {"killed": 1})
	return error


func test_21_and_23_starving_hunter() -> String:
	for option in SimActions.options(_engine({"blood": 0})):
		var near: bool = NEAR_HOME.has(option["args"].get("province"))
		var wanted := "" if near else "out_of_reach"
		match option["action"]:
			"hunt_gentle":
				wanted = "starving" if near else "out_of_reach"
			"hunt_kill":
				pass
			_:
				continue
		if option["reason"] != wanted:
			return "wanted %s: %s" % [wanted, option]
	return _run({"blood": 0}, "hunt_kill", HOME, [[40, 40]], [
		_roll("severin", 65, 40, "hunt_kill"),
		_change("blood", "", 3, 3, "hunt_kill"),
		_change("suspicion", "severin", 2, 2, "hunt_kill"),
		_change("people", "severin", -1, 99, "hunt_kill"),
		_change("tether", "", -1, 6, "hunt_kill"),
	], {"killed": 1})


func test_22_the_last_person() -> String:
	var error := _run({"severin.people": 1}, "hunt_kill", HOME, [[40, 40]], [
		_roll("severin", 65, 40, "hunt_kill"),
		_change("blood", "", 3, 5, "hunt_kill"),
		_change("suspicion", "severin", 2, 2, "hunt_kill"),
		_change("tether", "", -1, 6, "hunt_kill"),
	], {"killed": 1})
	for action: String in ["hunt_gentle", "hunt_kill"]:
		if error == "":
			error = _check_refusal({"severin.people": 1}, action, HOME, "")
	return error


# --- Refusals, study, meditation, wait ---

func test_24_refusal() -> String:
	var cases := [
		[{"blood": 0}, "hunt_gentle", HOME, "starving"],
		[{"tether": 7}, "meditate", {}, "tether_full"],
		[{"soul": 10}, "study", {"attribute": "soul"}, "attribute_full"],
		[{}, "hunt_gentle", {"province": "atlantis"}, "bad_args"],
		[{"blood": 0}, "hunt_gentle", {"province": "atlantis"}, "bad_args"],
		[{}, "study", {"attribute": "charm"}, "bad_args"],
	]
	for case: Array in cases:
		var error := _check_refusal(case[0], case[1], case[2], case[3])
		if error != "":
			return error
	return ""


func test_26_study_at_10() -> String:
	for full: String in ATTRIBUTES:
		for attribute: String in ATTRIBUTES:
			var error := _check_refusal({full: 10}, "study", {"attribute": attribute},
					"attribute_full" if attribute == full else "")
			if error != "":
				return error
	return ""


func test_29_meditate_limit() -> String:
	for tether in range(0, 11):
		var error := _check_refusal(
			{"tether": tether}, "meditate", {}, "" if tether < 7 else "tether_full"
		)
		if error != "":
			return error
	return ""


func test_30_wait_and_stillness() -> String:
	# The engine does the rest of both.
	for action: String in ["wait", "stillness"]:
		for state: Dictionary in [{}, {"blood": 0, "tether": 1, "wounded": true}]:
			var option := _option(_engine(state), action, {})
			var error := _same(option, {
				"action": action, "args": {}, "available": true, "reason": "",
				"chance": -1, "parts": [],
			}, "option")
			if error == "":
				error = _run(state, action, {}, [], [])
			if error != "":
				return error
	return ""


func test_37_study_and_meditate() -> String:
	for attribute: String in ATTRIBUTES:
		var args := {"attribute": attribute}
		var error := _run({}, "study", args, [[60, 60]], [
			_roll("", 60, 60, "study"), _change(attribute, "", 1, 6, "study"),
		])
		if error == "":
			error = _run({}, "study", args, [[61, 61]], [_roll("", 60, 61, "study")])
		if error != "":
			return error
	var error := _run({"tether": 6}, "meditate", {}, [[75, 75]], [
		_roll("", 75, 75, "meditate"), _change("tether", "", 1, 7, "meditate"),
	])
	if error == "":
		error = _run({"tether": 6}, "meditate", {}, [[76, 76]], [_roll("", 75, 76, "meditate")])
	return error


# --- Binding: provinces.md ---

func test_t7_chances_and_parts() -> String:
	# Defence and the chance at Tether 7.
	var table := {
		"dolj": [1, 40], "gorj": [3, 30], "mehedinti": [2, 35],
		"olt": [1, 40], "oltenia_plains": [0, 45], "severin": [3, 30],
	}
	var labels := {"bind_fear": "Body 5", "bind_bargain": "Mind 5", "bind_awe": "Soul 5"}
	for tether: int in [7, 4, 3]:
		var seen := 0
		for option in SimActions.options(_engine({"tether": tether})):
			var way: String = option["action"]
			if not WAYS.has(way):
				continue
			seen += 1
			var row: Array = table[option["args"]["province"]]
			var chance: int = row[1]
			var parts := [["Base", 20], [labels[way], 25], ["Defence %d" % row[0], -5 * row[0]]]
			if tether == 3 and way != "bind_awe":
				var low := 10 if way == "bind_fear" else -10
				parts.append(["low_tether", low])
				chance += low
			var error := _same([option["chance"], option["parts"]], [chance, _parts(parts)],
					"%s at Tether %d" % [option["args"], tether])
			if error != "":
				return error
		if seen != 24:
			return "%d binds" % seen
	return ""


func test_t7_each_way_uses_its_own_attribute() -> String:
	var engine := _engine({"body": 4, "mind": 6, "soul": 9})
	var found := [
		_option(engine, "bind_fear", M)["chance"],
		_option(engine, "bind_bargain", M_IRON)["chance"],
		_option(engine, "bind_awe", M)["chance"],
	]
	return _same(found, [30, 40, 55], "chances")


func test_t8_chance_limits() -> String:
	var error := _same(SimActions.bind_chance("bind_bargain", 5, 7, 3), {
		"chance": 5, "parts": _parts([
			["Base", 20], ["Mind 5", 25], ["Defence 7", -35], ["low_tether", -10],
			["At least 5", 5],
		]),
	}, "low")
	if error == "":
		error = _same(SimActions.bind_chance("bind_awe", 16, 0, 3), {
			"chance": 95, "parts": _parts([
				["Base", 20], ["Soul 16", 80], ["Defence 0", 0], ["At most 95", -5],
			]),
		}, "high")
	return error


## Also T10, T11, T21 and T29: cost, one draw, the entries and their order.
func test_t9_each_way_at_the_limit_of_the_roll() -> String:
	var rich := {"iron": 5, "food": 5}
	var won := _roll("mehedinti", 35, 35, "")
	var lost := _roll("mehedinti", 35, 36, "")
	# State, way, args, entries of a success, entries of a failure.
	var cases := [
		[rich, "bind_fear", M,
			[won, _change("suspicion", "mehedinti", 2, 2), _change("grip", "mehedinti", 2, 2)],
			[lost, _change("suspicion", "mehedinti", 2, 2)]],
		[rich, "bind_bargain", M_IRON,
			[_change("iron", "", -2, 3), won, _change("grip", "mehedinti", 1, 1)],
			[_change("iron", "", -2, 3), lost]],
		[rich, "bind_bargain", M_FOOD,
			[_change("food", "", -2, 3), won, _change("grip", "mehedinti", 1, 1)],
			[_change("food", "", -2, 3), lost]],
		[rich, "bind_awe", M,
			[_change("blood", "", -1, 1), won, _change("grip", "mehedinti", 2, 2)],
			[_change("blood", "", -1, 1), lost, _change("suspicion", "mehedinti", 1, 1)]],
	]
	for case: Array in cases:
		for success: bool in [true, false]:
			var roll := 35 if success else 36
			var error := _run(case[0], case[1], case[2], [[roll, roll]],
					_because(case[1], case[3] if success else case[4]))
			if error != "":
				return error
	return ""


func test_t12_and_t28_near_the_maximum() -> String:
	var near := {"mehedinti.grip": 9, "iron": 2}
	var won := _roll("mehedinti", 35, 1, "")
	var grip := _change("grip", "mehedinti", 1, 10)
	var error := _run(near, "bind_fear", M, [[1, 1]], _because("bind_fear", [
		won, _change("suspicion", "mehedinti", 2, 2), grip,
	]))
	if error == "":
		error = _run(near, "bind_awe", M, [[1, 1]], _because("bind_awe", [
			_change("blood", "", -1, 1), won, grip,
		]))
	if error == "":
		error = _run(near, "bind_bargain", M_IRON, [[1, 1]], _because("bind_bargain", [
			_change("iron", "", -2, 0), won, grip,
		]))
	return error


func test_t13_becoming_held() -> String:
	var error := _run({"mehedinti.grip": 5}, "bind_fear", M, [[1, 1]], _because("bind_fear", [
		_roll("mehedinti", 35, 1, ""),
		_change("suspicion", "mehedinti", 2, 2),
		_change("grip", "mehedinti", 2, 7),
		{"kind": "note", "what": "province_gained", "province": "mehedinti"},
	]))
	if error != "":
		return error
	var engine := _engine({"mehedinti.grip": 5}, [[1, 1]])
	if SimActions.refusal(engine, "bind_fear", {"province": "dolj"}) != "out_of_reach":
		return "Dolj was within reach before"
	SimActions.resolve(engine, "bind_fear", M)
	for id: String in ["dolj", "oltenia_plains"]:
		if SimActions.refusal(engine, "bind_fear", {"province": id}) != "":
			return "%s is not within reach" % id
	return ""


func test_t14_and_t15_when_binding_is_unavailable() -> String:
	var full := {"mehedinti.grip": 10, "iron": 9, "food": 9}
	var full_and_poor := {"mehedinti.grip": 10, "blood": 0}
	var cases := [
		[full, "bind_fear", M, "grip_full"],
		[full, "bind_bargain", M_IRON, "grip_full"],
		[full, "bind_bargain", M_FOOD, "grip_full"],
		[full, "bind_awe", M, "grip_full"],
		[full_and_poor, "bind_bargain", M_IRON, "grip_full"],
		[full_and_poor, "bind_awe", M, "grip_full"],
		[{"blood": 0}, "bind_awe", M, "not_enough_blood"],
		[{"blood": 0}, "bind_fear", M, ""],
		[{"severin.grip": 12}, "bind_fear", HOME, "grip_full"],
	]
	for state: Dictionary in [{"blood": 0}, {"iron": 9, "food": 9}]:
		for args: Dictionary in [
			{"province": "dolj", "pay": "iron"}, {"province": "dolj", "pay": "food"},
		]:
			cases.append([state, "bind_bargain", args, "out_of_reach"])
		for way: String in ["bind_fear", "bind_awe"]:
			cases.append([state, way, {"province": "dolj"}, "out_of_reach"])
	for case: Array in cases:
		var error := _check_refusal(case[0], case[1], case[2], case[3])
		if error == "":
			error = _same(_option(_engine(case[0]), case[1], case[2])["reason"], case[3], "option")
		if error != "":
			return error
	return ""


func test_t16_payment() -> String:
	# Iron, Food, the reason when paying Iron, the reason when paying Food.
	var cases := [
		[2, 1, "", "not_enough_food"],
		[1, 2, "not_enough_iron", ""],
		[1, 1, "not_enough_either", "not_enough_either"],
		[2, 2, "", ""],
	]
	for case: Array in cases:
		var state := {"iron": case[0], "food": case[1]}
		var error := _check_refusal(state, "bind_bargain", M_IRON, case[2])
		if error == "":
			error = _check_refusal(state, "bind_bargain", M_FOOD, case[3])
		if error == "":
			error = _check_refusal(state, "bind_bargain", M, "bad_args")
		if error != "":
			return error
	return ""


func test_t24_wounded_and_starving_do_not_matter() -> String:
	var normal := _engine()
	for state: Dictionary in [{"wounded": true}, {"blood": 0}, {"wounded": true, "blood": 0}]:
		var engine := _engine(state)
		for case: Array in [["bind_fear", M], ["bind_bargain", M_IRON], ["bind_awe", M]]:
			var found := _option(engine, case[0], case[1])
			var wanted := _option(normal, case[0], case[1])
			if found["chance"] != 35 or found["parts"] != wanted["parts"]:
				return "%s: %s" % [state, found]
		var error := _run(state, "bind_fear", M, [[35, 35]], _because("bind_fear", [
			_roll("mehedinti", 35, 35, ""),
			_change("suspicion", "mehedinti", 2, 2),
			_change("grip", "mehedinti", 2, 2),
		]))
		if error == "":
			error = _run(state, "bind_fear", M, [[36, 36]], _because("bind_fear", [
				_roll("mehedinti", 35, 36, ""), _change("suspicion", "mehedinti", 2, 2),
			]))
		if error != "":
			return error
	return ""


func test_t25_fear_at_full_suspicion() -> String:
	var state := {"mehedinti.suspicion": 10}
	var error := _run(state, "bind_fear", M, [[35, 35]], _because("bind_fear", [
		_roll("mehedinti", 35, 35, ""), _change("grip", "mehedinti", 2, 2),
	]))
	if error == "":
		error = _run(state, "bind_fear", M, [[36, 36]], _because("bind_fear", [
			_roll("mehedinti", 35, 36, ""),
		]))
	return error


func test_t26_awe_with_the_last_blood() -> String:
	var error := _run({"blood": 1}, "bind_awe", M, [[35, 35]], _because("bind_awe", [
		_change("blood", "", -1, 0),
		_roll("mehedinti", 35, 35, ""),
		_change("grip", "mehedinti", 2, 2),
	]))
	if error == "":
		error = _run({"blood": 1}, "bind_awe", M, [[36, 36]], _because("bind_awe", [
			_change("blood", "", -1, 0),
			_roll("mehedinti", 35, 36, ""),
			_change("suspicion", "mehedinti", 1, 1),
		]))
	return error


func test_t27_binding_a_held_province() -> String:
	var error := _run({}, "bind_fear", HOME, [[30, 30]], _because("bind_fear", [
		_roll("severin", 30, 30, ""),
		_change("suspicion", "severin", 2, 2),
		_change("grip", "severin", 2, 11),
	]))
	if error == "":
		error = _run({}, "bind_fear", HOME, [[31, 31]], _because("bind_fear", [
			_roll("severin", 30, 31, ""), _change("suspicion", "severin", 2, 2),
		]))
	return error


func test_t30_chance_fixed_before_the_cost() -> String:
	for case: Array in [
		[{"iron": 2}, "bind_bargain", M_IRON], [{"blood": 1}, "bind_awe", M],
	]:
		var engine := _engine(case[0])
		var shown: int = _option(engine, case[1], case[2])["chance"]
		SimActions.resolve(engine, case[1], case[2])
		if engine.entries[1].get("chance") != shown:
			return "shown %d, then %s" % [shown, engine.entries]
	return ""


# --- Fortify and bounty: suspicion-and-hunters.md ---

func test_h31_a_wound_changes_no_option() -> String:
	return _same(
		SimActions.options(_engine({"wounded": true})), SimActions.options(_engine()), "options"
	)


func test_h32_fortify() -> String:
	for before: int in [0, 2]:
		var error := _run({"iron": 6, "fortification": before}, "fortify", {}, [], [
			_change("iron", "", -6, 0, "fortify"),
			_change("fortification", "", 1, before + 1, "fortify"),
		])
		if error != "":
			return error
	return ""


func test_h34_fortify_unavailable() -> String:
	for case: Array in [
		[{"iron": 5}, "not_enough_iron"],
		[{"fortification": 3, "iron": 20}, "fortification_full"],
		[{"fortification": 3, "iron": 0}, "fortification_full"],
	]:
		var option := _option(_engine(case[0]), "fortify", {})
		var error := _same([option["reason"], option["chance"], option["parts"]],
				[case[1], -1, []], "option")
		if error == "":
			error = _check_refusal(case[0], "fortify", {}, case[1])
		if error != "":
			return error
	return ""


func test_h35_h36_and_h38_bounty() -> String:
	# State, province, Suspicion before, Suspicion after.
	var cases := [
		[{"food": 3}, "gorj", 7, 4],
		[{"food": 3}, "severin", 2, 0],
		[{"food": 3, "mehedinti.grip": 7}, "dolj", 5, 2],
	]
	for case: Array in cases:
		var id: String = case[1]
		var state: Dictionary = case[0].merged({id + ".suspicion": case[2]})
		var error := _run(state, "bounty", {"province": id}, [], [
			_change("food", "", -3, 0, "bounty"),
			_change("suspicion", id, case[3] - case[2], case[3], "bounty"),
		])
		if error != "":
			return error
	return ""


func test_h38_h39_and_h40_bounty_unavailable() -> String:
	var dolj := {"province": "dolj"}
	var ready := {"iron": 6, "food": 3, "severin.suspicion": 10}
	var waiting := ready.merged({"phase": "moon_end", "pending": "hunters"})
	var over := ready.merged({"phase": "over", "ending": "ending_destroyed"})
	for case: Array in [
		[{"food": 3, "dolj.suspicion": 5}, "bounty", dolj, "out_of_reach"],
		[{"food": 2, "severin.suspicion": 5}, "bounty", HOME, "not_enough_food"],
		[{"food": 3}, "bounty", HOME, "no_suspicion"],
		[{"food": 0}, "bounty", HOME, "no_suspicion"],
		[{"food": 0}, "bounty", dolj, "out_of_reach"],
		[ready, "fortify", {}, ""],
		[ready, "bounty", HOME, ""],
		[waiting, "fortify", {}, "choice_pending"],
		[waiting, "bounty", HOME, "choice_pending"],
		[over, "fortify", {}, "game_over"],
		[over, "bounty", HOME, "game_over"],
	]:
		var error := _check_refusal(case[0], case[1], case[2], case[3])
		if error == "":
			error = _same(_option(_engine(case[0]), case[1], case[2])["reason"], case[3], "option")
		if error != "":
			return error
	return ""


# --- Data and names ---

func test_a_province_added_with_data_alone() -> String:
	var data := _real_data()
	for region: Dictionary in data["provinces"]:
		if region["id"] == "teleorman":
			region["stage_1"] = true
	var engine := _engine({"olt.grip": 5, "teleorman.suspicion": 4, "iron": 2, "food": 3}, [], data)
	var found := SimActions.options(engine)
	var order := found.map(
		func(option: Dictionary) -> Array: return [option["action"], option["args"]]
	)
	var error := _same(order, _wanted_order(IDS + ["teleorman"]), "order")
	if error != "":
		return error
	var its_own := found.filter(func(option: Dictionary) -> bool:
		return option["args"].get("province") == "teleorman" and option["available"])
	# Two hunts, fear, bargain in Iron and in Food, awe and bounty.
	if its_own.size() != 7:
		return "%d options are available: %s" % [its_own.size(), its_own]
	for option: Dictionary in its_own:
		if WAYS.has(option["action"]) and option["chance"] != 40:
			return "the chance is not that of defence 1: %s" % option
	SimActions.resolve(engine, "bounty", {"province": "teleorman"})
	return _same(engine.map.provinces["teleorman"]["suspicion"], 1, "Suspicion after bounty")


func test_no_display_names_in_the_rules() -> String:
	var names: Array = [JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH))["term.tether"]]
	for region: Dictionary in _real_data()["provinces"]:
		names.append(region["id"])
		if region["name"] != null:
			names.append(region["name"])
	var quoted := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var strings := 0
	for line in FileAccess.get_file_as_string(ACTIONS_PATH).split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		for found in quoted.search_all(line):
			strings += 1
			for display_name: String in names:
				if found.get_string().contains(display_name):
					return "%s contains %s" % [found.get_string(), display_name]
	return "" if strings > 0 else "no quoted string was found"


# --- Helpers ---

## The start of a game with changes. A key is a field of the lord or of the
## engine, or "<province>.<field>". draws are the ranges of the next rolls.
func _engine(setup: Dictionary = {}, draws: Array = [], data: Dictionary = {}) -> StandIn:
	var engine := StandIn.new()
	engine.map.load_text(JSON.stringify(_real_data() if data.is_empty() else data))
	engine.map.start_game()
	engine.lord.start_game()
	for key: String in setup:
		if key.contains("."):
			engine.map.provinces[key.get_slice(".", 0)][key.get_slice(".", 1)] = setup[key]
		elif LORD_FIELDS.has(key):
			engine.lord.set(key, setup[key])
		else:
			engine.set(key, setup[key])
	# The array and not the engine, so that the engine is not kept alive.
	var entries := engine.entries
	var log_entry := func(entry: Dictionary) -> void: entries.append(entry)
	engine.map.log_entry = log_entry
	engine.lord.log_entry = log_entry
	engine.rng = Helper.rng_for(draws)
	return engine


func _snapshot(engine: StandIn) -> Dictionary:
	var state := {
		"provinces": engine.map.provinces.duplicate(true),
		"reign": engine.reign.duplicate(),
		"entries": engine.entries.duplicate(true),
		"rng": engine.rng.state,
	}
	for field: String in LORD_FIELDS:
		state[field] = engine.lord.get(field)
	for field: String in GAME_FIELDS:
		state[field] = engine.get(field)
	return state


## Carries out an available action. Checks the entries whole and in order, the
## number of draws, the result, and that exactly the numbers in the entries have
## changed. reign holds what changes there.
func _run(setup: Dictionary, action: String, args: Dictionary, draws: Array, entries: Array,
		reign: Dictionary = {}) -> String:
	var label := "%s %s in %s, draws %s" % [action, args, setup, draws]
	var engine := _engine(setup, draws)
	if engine.rng == null:
		return "%s: no seed" % label
	var used := engine.rng.seed
	var reason := SimActions.refusal(engine, action, args)
	if reason != "":
		return "%s: refused with %s" % [label, reason]
	var wanted := _snapshot(engine)
	wanted["entries"] = entries
	wanted["reign"].merge(reign, true)
	var success := true
	var rolled := false
	for entry: Dictionary in entries:
		if entry["kind"] == "roll" and not rolled:
			rolled = true
			success = entry["success"]
		elif entry["kind"] == "change" and entry["province"] == "":
			wanted[entry["what"]] = entry["now"]
		elif entry["kind"] == "change":
			wanted["provinces"][entry["province"]][entry["what"]] = entry["now"]

	var returned := SimActions.resolve(engine, action, args)
	if not Helper.made_draws(engine.rng, used, draws.size()):
		return "%s: did not draw %d times" % [label, draws.size()]
	wanted["rng"] = engine.rng.state
	var found := _snapshot(engine)
	var error := _same(returned, success, label + ": result")
	for key: String in wanted:
		if error == "":
			error = _same(found[key], wanted[key], "%s: %s" % [label, key])
	return error


## The reason, and that asking for it changed nothing.
func _check_refusal(
	setup: Dictionary, action: String, args: Dictionary, reason: String
) -> String:
	var engine := _engine(setup)
	var before := _snapshot(engine)
	var label := "%s %s in %s" % [action, args, setup]
	var error := _same(SimActions.refusal(engine, action, args), reason, label)
	if error == "":
		error = _same(_snapshot(engine), before, label)
	return error


func _all_refused(setup: Dictionary, reason: String) -> String:
	var found := SimActions.options(_engine(setup))
	var normal := SimActions.options(_engine())
	for i in found.size():
		if found[i]["available"] or found[i]["reason"] != reason:
			return "wanted %s: %s" % [reason, found[i]]
		if found[i]["chance"] != normal[i]["chance"] or found[i]["parts"] != normal[i]["parts"]:
			return "the chance is gone: %s" % found[i]
	return _same(found.size(), 49, "options")


func _check_form(option: Dictionary) -> String:
	var types := {
		"action": TYPE_STRING, "args": TYPE_DICTIONARY, "available": TYPE_BOOL,
		"reason": TYPE_STRING, "chance": TYPE_INT, "parts": TYPE_ARRAY,
	}
	if option.keys() != types.keys():
		return "wrong keys"
	for key: String in types:
		if typeof(option[key]) != types[key]:
			return "wrong type of %s" % key
	if option["available"] != (option["reason"] == ""):
		return "available does not fit the reason"
	if option["reason"] != "" and not ALL_REASONS.has(option["reason"]):
		return "unknown reason"
	if (option["chance"] == -1) != option["parts"].is_empty():
		return "the parts do not fit the chance"
	return ""


## Action and args of every option, in the order of time-and-moon.md R18.
func _wanted_order(ids: Array) -> Array:
	var provinces := ids.map(func(id: String) -> Dictionary: return {"province": id})
	var payments := []
	for id: String in ids:
		payments.append({"province": id, "pay": "iron"})
		payments.append({"province": id, "pay": "food"})
	var order := []
	for group: Array in [
		["hunt_gentle", provinces],
		["hunt_kill", provinces],
		["study", [{"attribute": "body"}, {"attribute": "mind"}, {"attribute": "soul"}]],
		["meditate", [{}]],
		["bind_fear", provinces],
		["bind_bargain", payments],
		["bind_awe", provinces],
		["fortify", [{}]],
		["bounty", provinces],
		["stillness", [{}]],
		["wait", [{}]],
	]:
		for args: Dictionary in group[1]:
			order.append([group[0], args])
	return order


func _option(engine: StandIn, action: String, args: Dictionary) -> Dictionary:
	for option in SimActions.options(engine):
		if option["action"] == action and option["args"] == args:
			return option
	return {}


func _change(
	what: String, province: String, change: int, now: int, why: String = ""
) -> Dictionary:
	return {
		"kind": "change", "what": what, "province": province, "change": change, "now": now,
		"why": why,
	}


func _roll(province: String, chance: int, roll: int, why: String) -> Dictionary:
	return {
		"kind": "roll", "province": province, "chance": chance, "roll": roll,
		"success": roll <= chance, "why": why,
	}


## The same entries, each with this why.
func _because(why: String, entries: Array) -> Array:
	return entries.map(
		func(entry: Dictionary) -> Dictionary: return entry.merged({"why": why}, true)
	)


func _parts(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return {"label": pair[0], "value": pair[1]})


func _real_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


func _same(found: Variant, wanted: Variant, label: String) -> String:
	return "" if found == wanted else "%s: wanted %s, got %s" % [label, wanted, found]
