extends RefCounted
## The three strategies of the 500-game test: gentle, cruel and random. See
## hub/specs/simulation.md, sections 2 to 4; G1, C1 and so on are its rules.
## Not a test itself. Use: const Strategies := preload("res://tests/sim_strategies.gd")
##
## They know only the facts and options they are given, and change nothing but
## the generator, from which only random draws: once for every question.

const NAMES := ["gentle", "cruel", "random"]
## Suspicion from which a province is worth a bounty, or hot.
const HIGH_SUSPICION := 7
## The choices each takes in an event, the best first.
const EVENT_ANSWERS := {
	"gentle": {
		"gates_of_trajan": [0, 2],
		"first_death": [0],
		"second_province": [0],
		"the_priest": [1, 0],
		"the_steward": [0, 1],
		"mirror_night": [2, 0],
		"the_starving": [0, 1],
		"pecheneg_riders": [0, 2],
		"waking_strange": [0],
		"the_rival": [0],
	},
	"cruel": {
		"gates_of_trajan": [1],
		"first_death": [2],
		"second_province": [0],
		"the_priest": [2],
		"the_steward": [1],
		"mirror_night": [1],
		"the_starving": [1],
		"pecheneg_riders": [1],
		"waking_strange": [1],
		"the_rival": [2],
	},
}


## Which action? `available` holds the options that can be taken, in their usual
## order. Returns one of them.
static func pick_action(strategy: String, facts: Dictionary, available: Array,
		rng: RandomNumberGenerator) -> Dictionary:
	match strategy:
		"gentle":
			return _first_move(_gentle_rules(facts, _by_action(available)))
		"cruel":
			return _first_move(_cruel_rules(facts, _by_action(available)))
		"random":
			return available[_draw(available.size(), rng)]
	push_error("unknown strategy %s" % strategy)
	return {}


## Which choice? Returns its index.
static func pick_choice(strategy: String, _facts: Dictionary, pending: String,
		pending_info: Dictionary, rng: RandomNumberGenerator) -> int:
	var choices: Array = pending_info["choices"]
	var open: Array[int] = []
	for index in choices.size():
		if choices[index]["available"]:
			open.append(index)
	if strategy == "random":
		return open[_draw(open.size(), rng)]
	if pending == "hunters":
		return _likeliest(choices, open)
	for index: int in EVENT_ANSWERS[strategy].get(pending_info["event"], []):
		if open.has(index):
			return index
	return open[0]


# --- The rules. Each is [condition, move]; a move that is {} cannot be made. ---


static func _gentle_rules(facts: Dictionary, options: Dictionary) -> Array:
	return [
		# G1
		[_of(options, "hunt_gentle").is_empty(), _quietest(facts, _of(options, "hunt_kill"))],
		# G2
		[true, _loudest(facts, _of(options, "bounty"), HIGH_SUSPICION)],
		# G3
		[
			facts["wounded"] and facts["blood"] >= 3 and facts["actions_left"] == 1,
			_only(options, "stillness"),
		],
		# G4
		[facts["blood"] <= 2, _quietest(facts, _of(options, "hunt_gentle"))],
		# G5
		[facts["tether"] <= 5, _only(options, "meditate")],
		# G6
		[facts["mind"] < 8, _with(_of(options, "study"), "attribute", "mind")],
		# G7
		[true, _bargain(facts, _of(options, "bind_bargain"))],
		# G8
		[true, _with(_of(options, "study"), "attribute", "mind")],
		# G9
		[true, _only(options, "wait")],
	]


static func _cruel_rules(facts: Dictionary, options: Dictionary) -> Array:
	var hot: bool = facts["provinces"].any(
			func(province: Dictionary) -> bool: return province["suspicion"] >= HIGH_SUSPICION)
	var should_sleep: bool = facts["wounded"] or (hot and facts["tether"] <= 4)
	var kill := _quietest(facts, _of(options, "hunt_kill"))
	return [
		# C1
		[facts["blood"] <= 1, kill],
		# C2
		[facts["tether"] <= 2, _only(options, "meditate")],
		# C3
		[should_sleep and facts["blood"] >= 4, _only(options, "stillness")],
		# C4
		[should_sleep and facts["blood"] <= 3, kill],
		# C5
		[true, _next_province(facts, _of(options, "bind_fear"))],
		# C6
		[true, _only(options, "wait")],
	]


static func _first_move(rules: Array) -> Dictionary:
	for rule: Array in rules:
		if rule[0] and not rule[1].is_empty():
			return rule[1]
	return {}


# --- Finding an option. All return {} if there is none. ---


## Action id to its options, so that the list is gone through only once.
static func _by_action(available: Array) -> Dictionary:
	var found := {}
	for option: Dictionary in available:
		if not found.has(option["action"]):
			found[option["action"]] = []
		found[option["action"]].append(option)
	return found


static func _of(options: Dictionary, action: String) -> Array:
	return options.get(action, [])


## The option of an action that has just one.
static func _only(options: Dictionary, action: String) -> Dictionary:
	var found := _of(options, action)
	return {} if found.is_empty() else found[0]


## The first option with this value in its args.
static func _with(options: Array, key: String, value: String) -> Dictionary:
	for option: Dictionary in options:
		if option["args"][key] == value:
			return option
	return {}


static func _quietest(facts: Dictionary, options: Array) -> Dictionary:
	var best := {}
	var lowest := 0
	for province: Dictionary in facts["provinces"]:
		var option := _with(options, "province", province["id"])
		if option.is_empty():
			continue
		if best.is_empty() or province["suspicion"] < lowest:
			best = option
			lowest = province["suspicion"]
	return best


## Only provinces with a Suspicion of `least` or more count.
static func _loudest(facts: Dictionary, options: Array, least: int) -> Dictionary:
	var best := {}
	var highest := least - 1
	for province: Dictionary in facts["provinces"]:
		if province["suspicion"] <= highest:
			continue
		var option := _with(options, "province", province["id"])
		if not option.is_empty():
			best = option
			highest = province["suspicion"]
	return best


## Among those not held: the fewest more Grip, then the higher chance, then the
## first in list order.
static func _next_province(facts: Dictionary, options: Array) -> Dictionary:
	var best := {}
	var fewest := 0
	for province: Dictionary in facts["provinces"]:
		if province["held"]:
			continue
		var option := _with(options, "province", province["id"])
		if option.is_empty():
			continue
		var missing: int = province["grip_needed"] - province["grip"]
		if (
			best.is_empty()
			or missing < fewest
			or (missing == fewest and option["chance"] > best["chance"])
		):
			best = option
			fewest = missing
	return best


## In the next province, paid with what there is more of; Iron if equal.
static func _bargain(facts: Dictionary, options: Array) -> Dictionary:
	var next := _next_province(facts, options)
	if next.is_empty():
		return {}
	var pay := "food" if facts["food"] > facts["iron"] else "iron"
	for option: Dictionary in options:
		if option["args"] == {"province": next["args"]["province"], "pay": pay}:
			return option
	return next


static func _likeliest(choices: Array, open: Array[int]) -> int:
	var best := open[0]
	for index in open:
		if choices[index]["chance"] > choices[best]["chance"]:
			best = index
	return best


## A position in a list of `count`, by exactly one draw.
static func _draw(count: int, rng: RandomNumberGenerator) -> int:
	if count == 1:
		# randi_range does not draw when both its ends are the same.
		rng.randi()
		return 0
	return rng.randi_range(0, count - 1)
