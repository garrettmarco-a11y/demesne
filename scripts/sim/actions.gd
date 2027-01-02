class_name SimActions
extends RefCounted
## The eleven actions: what can be chosen, why not, with what chance, and what
## comes of it. See hub specs, lord-and-actions.md (3 to 9), provinces.md (4, 5
## and 8), suspicion-and-hunters.md (S9 to S11) and time-and-moon.md (R18, R21).
##
## Static functions without state. The engine is always the first argument and
## is never kept. It has no type here, so that a test can pass a stand-in.
## Spending actions_left, and all that follows an action, is the engine's work.

## Every action, in the order of the options, with the keys it needs in args.
const KEYS := {
	"hunt_gentle": ["province"],
	"hunt_kill": ["province"],
	"study": ["attribute"],
	"meditate": [],
	"bind_fear": ["province"],
	"bind_bargain": ["province", "pay"],
	"bind_awe": ["province"],
	"fortify": [],
	"bounty": ["province"],
	"stillness": [],
	"wait": [],
}
const ATTRIBUTES := ["body", "mind", "soul"]
const PAYMENTS := ["iron", "food"]
const BIND_ATTRIBUTES := {"bind_fear": "body", "bind_bargain": "mind", "bind_awe": "soul"}


## One option for every action and every value of its keys, available or not.
static func options(engine) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if engine.phase == "none":
		return found
	for action_id: String in KEYS:
		for args in _all_args(engine, action_id):
			var reason := refusal(engine, action_id, args)
			var chance := _chance(engine, action_id, args)
			found.append({
				"action": action_id,
				"args": args,
				"available": reason == "",
				"reason": reason,
				"chance": chance["chance"],
				"parts": chance["parts"],
			})
	return found


## "" if the action can be done now, otherwise the id of the first reason.
static func refusal(engine, action_id: String, args: Dictionary) -> String:
	if engine.phase == "none":
		return "not_started"
	if engine.phase == "over" or engine.ending != "":
		return "game_over"
	if engine.pending != "":
		return "choice_pending"
	if not KEYS.has(action_id):
		return "unknown_action"
	for key: String in KEYS[action_id]:
		if not _values(engine, key).has(args.get(key)):
			return "bad_args"
	return _own_reason(engine, action_id, args)


## Carries out an action that refusal() allows. Returns whether its roll
## succeeded, or true if it has none.
static func resolve(engine, action_id: String, args: Dictionary) -> bool:
	match action_id:
		"hunt_gentle", "hunt_kill":
			return _hunt(engine, action_id, args["province"])
		"study":
			return engine.lord.study(args["attribute"], engine.rng)
		"meditate":
			return engine.lord.meditate(engine.rng)
		"bind_fear", "bind_bargain", "bind_awe":
			return _bind(engine, action_id, args)
		"fortify":
			engine.change_store("iron", -SimBalance.FORTIFY_IRON_COST, action_id)
			engine.change_store("fortification", SimBalance.FORTIFY_GAIN, action_id)
		"bounty":
			engine.change_store("food", -SimBalance.BOUNTY_FOOD_COST, action_id)
			engine.map.change_suspicion(
				args["province"], -SimBalance.BOUNTY_SUSPICION_LOSS, action_id
			)
	return true


## way is a bind action, attribute the value of the one it uses.
static func bind_chance(way: String, attribute: int, defence: int, tether: int) -> Dictionary:
	var attribute_name: String = BIND_ATTRIBUTES[way].capitalize()
	var parts := [
		_part("Base", SimBalance.BIND_CHANCE_BASE),
		_part("%s %d" % [attribute_name, attribute],
				SimBalance.BIND_CHANCE_PER_ATTRIBUTE * attribute),
		_part("Defence %d" % defence, -SimBalance.BIND_CHANCE_PER_DEFENCE * defence),
	]
	if tether <= SimBalance.BIND_LOW_TETHER:
		match way:
			"bind_fear":
				parts.append(_part("low_tether", SimBalance.BIND_LOW_TETHER_FEAR))
			"bind_bargain":
				parts.append(_part("low_tether", SimBalance.BIND_LOW_TETHER_BARGAIN))
	return SimLord.work_out_chance(parts)


## Every args the action can have. An earlier key changes more slowly.
static func _all_args(engine, action_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = [{}]
	for key: String in KEYS[action_id]:
		var longer: Array[Dictionary] = []
		for args in found:
			for value: String in _values(engine, key):
				longer.append(args.merged({key: value}))
		found = longer
	return found


## What a key may hold, in the order of the options. Without an element type,
## because has() on a typed array prints an error for a value of another type.
static func _values(engine, key: String) -> Array:
	match key:
		"province":
			var ids := []
			ids.append_array(engine.map.ids)
			return ids
		"attribute":
			return ATTRIBUTES
	return PAYMENTS


## The reasons that belong to one action, for args that are known to be good.
static func _own_reason(engine, action_id: String, args: Dictionary) -> String:
	var lord: SimLord = engine.lord
	var map: SimMap = engine.map
	if KEYS[action_id].has("province") and not map.in_reach(args["province"]):
		return "out_of_reach"
	match action_id:
		"hunt_gentle":
			if lord.blood_state() == "starving":
				return "starving"
		"study":
			if lord.get(args["attribute"]) >= SimBalance.ATTRIBUTE_MAX:
				return "attribute_full"
		"meditate":
			if lord.tether >= SimBalance.MEDITATE_TETHER_LIMIT:
				return "tether_full"
		"bind_fear", "bind_bargain", "bind_awe":
			if map.provinces[args["province"]]["grip"] >= map.grip_max(args["province"]):
				return "grip_full"
			if action_id == "bind_bargain":
				return _payment_reason(engine, args["pay"])
			if action_id == "bind_awe" and lord.blood < SimBalance.BIND_AWE_BLOOD_COST:
				return "not_enough_blood"
		"fortify":
			if engine.fortification >= SimBalance.FORTIFICATION_MAX:
				return "fortification_full"
			if engine.iron < SimBalance.FORTIFY_IRON_COST:
				return "not_enough_iron"
		"bounty":
			if map.provinces[args["province"]]["suspicion"] <= SimBalance.SUSPICION_MIN:
				return "no_suspicion"
			if engine.food < SimBalance.BOUNTY_FOOD_COST:
				return "not_enough_food"
	return ""


static func _payment_reason(engine, pay: String) -> String:
	var short_of_iron: bool = engine.iron < SimBalance.BIND_BARGAIN_COST
	var short_of_food: bool = engine.food < SimBalance.BIND_BARGAIN_COST
	if short_of_iron and short_of_food:
		return "not_enough_either"
	if pay == "iron" and short_of_iron:
		return "not_enough_iron"
	if pay == "food" and short_of_food:
		return "not_enough_food"
	return ""


## The chance and its parts, or -1 and none for an action that always works.
static func _chance(engine, action_id: String, args: Dictionary) -> Dictionary:
	var lord: SimLord = engine.lord
	match action_id:
		"hunt_gentle", "hunt_kill":
			return lord.hunt_chance()
		"study":
			return lord.study_chance()
		"meditate":
			return lord.meditate_chance()
		"bind_fear", "bind_bargain", "bind_awe":
			return bind_chance(
				action_id,
				lord.get(BIND_ATTRIBUTES[action_id]),
				engine.map.provinces[args["province"]]["defence"],
				lord.tether
			)
	return {"chance": -1, "parts": []}


static func _hunt(engine, action_id: String, province: String) -> bool:
	var lord: SimLord = engine.lord
	var map: SimMap = engine.map
	if not engine.roll(lord.hunt_chance()["chance"], action_id, province):
		map.change_suspicion(province, SimBalance.HUNT_FAIL_SUSPICION, action_id)
		return false
	if action_id == "hunt_gentle":
		lord.change("blood", SimBalance.HUNT_GENTLE_BLOOD, action_id)
		engine.reign["fed_gently"] += 1
		return true
	lord.change("blood", SimBalance.HUNT_KILL_BLOOD, action_id)
	map.change_suspicion(province, SimBalance.HUNT_KILL_SUSPICION, action_id)
	map.change_people(province, -SimBalance.HUNT_KILL_PEOPLE, action_id)
	lord.pay_for_kill(engine.rng)
	engine.reign["killed"] += 1
	return true


static func _bind(engine, way: String, args: Dictionary) -> bool:
	var lord: SimLord = engine.lord
	var map: SimMap = engine.map
	var province: String = args["province"]
	# Before the cost, so that the roll is against the chance that was shown.
	var chance: int = _chance(engine, way, args)["chance"]
	match way:
		"bind_bargain":
			engine.change_store(args["pay"], -SimBalance.BIND_BARGAIN_COST, way)
		"bind_awe":
			lord.change("blood", -SimBalance.BIND_AWE_BLOOD_COST, way)
	var success: bool = engine.roll(chance, way, province)
	match way:
		"bind_fear":
			map.change_suspicion(province, SimBalance.BIND_FEAR_SUSPICION, way)
			if success:
				map.change_grip(province, SimBalance.BIND_FEAR_GRIP, way)
		"bind_bargain":
			if success:
				map.change_grip(province, SimBalance.BIND_BARGAIN_GRIP, way)
		"bind_awe":
			if success:
				map.change_grip(province, SimBalance.BIND_AWE_GRIP, way)
			else:
				map.change_suspicion(province, SimBalance.BIND_AWE_FAIL_SUSPICION, way)
	return success


static func _part(label: String, value: int) -> Dictionary:
	return {"label": label, "value": value}
