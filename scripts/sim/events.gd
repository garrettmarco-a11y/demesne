class_name SimEvents
extends RefCounted
## The events and ending texts of the game: loads the data file, checks all of
## it, hands out the texts, says which event is due and carries out its choices.
## The rule numbers (E8 and so on) are those of the events spec.
##
## The engine is passed in where it is needed and never stored, so that the two
## objects do not keep each other alive.
##
## The rules here know the types an event is made of, never an event's id.

const DEFAULT_FILE_NAME := "events.json"

const CHECKED := ["any", "step_7", "step_4"]
const ATTRIBUTES := ["body", "mind", "soul"]
const COST_WHATS := ["iron", "food", "blood"]
## The numbers that the engine keeps. The others are the lord's.
const STORES := ["iron", "food"]
const CHOICES_PER_EVENT := 3

## The places where the engine asks for events, and the `checked` values that
## count at each (E3).
const CHECKED_AT := {
	"action": ["any"],
	"step_4": ["step_4"],
	"step_7": ["any", "step_7"],
	"waking": ["any"],
}

## The keys each condition type must have besides `type` (E8).
const CONDITION_KEYS := {
	"date": ["year", "month"],
	"killed": ["at_least"],
	"held": ["at_least"],
	"suspicion": ["at_least"],
	"value": ["name"],
	"slept": ["at_least"],
}
## Only for the condition `value`, which has exactly one of the two.
const LIMIT_KEYS := ["at_least", "at_most"]
const VALUE_NAMES := [
	"body", "mind", "soul", "blood", "tether", "starving_moons", "iron", "food",
]

## The keys each effect type must have besides `type` (E9).
const EFFECT_KEYS := {
	"change": ["what", "amount"],
	"change_province": ["what", "target", "amount"],
	"wound": [],
}
const EFFECT_WHATS := {
	"change": ["body", "mind", "soul", "blood", "tether", "iron", "food"],
	"change_province": ["grip", "suspicion", "people"],
}
const TARGETS := ["that_province", "home", "highest_suspicion", "every_held", "weakest_held"]

const ENDING_IDS := ["ending_demesne", "ending_time", "ending_destroyed", "ending_sleep"]
const YEAR_MARK := "{year}"

## Ids the log already uses as a `why`, so no event may have one of them.
const RESERVED_IDS := [
	"hunt_gentle", "hunt_kill", "study", "meditate", "bind_fear", "bind_bargain",
	"bind_awe", "fortify", "bounty", "stillness", "wait",
	"hunters",
	"moon_end", "income", "rumour", "calendar", "fading", "growth", "sleep",
	"waking", "new_moon",
]

## Above this a float no longer holds every whole number.
const MAX_WHOLE := 9007199254740992.0

## One line for each problem found by the latest load. Empty if all is well.
var errors: Array = []

## Ids of the events shown in this game, in the order shown (E4).
var happened: Array = []
## Province of the latest successful hunt to the death, or "". The engine sets it.
var last_kill_province := ""

var _events: Array = []
var _endings: Dictionary = {}
var _file_name := DEFAULT_FILE_NAME
var _id_pattern := RegEx.create_from_string("\\A[a-z][a-z0-9_]*\\z")


## Reads, checks and keeps the file. Returns `errors`, and prints each of them.
func load_file(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_reset(path.get_file())
		_problem("", "cannot be opened")
	else:
		_load(file.get_as_text(), path.get_file())
	for line in errors:
		push_error(line)
	return errors


## The same from a string. Prints nothing.
func load_text(text: String) -> Array:
	_load(text, DEFAULT_FILE_NAME)
	return errors


## A copy of the event's data, or {} if there is no such event.
func event(id: String) -> Dictionary:
	for entry in _events:
		if entry["id"] == id:
			return entry.duplicate(true)
	return {}


## The text of an ending with the year filled in, or "" if there is no such ending.
func ending_text(ending_id: String, year: int) -> String:
	return str(_endings.get(ending_id, "")).replace(YEAR_MARK, str(year))


## Forgets what happened in the last game. The loaded data stays.
func start_game() -> void:
	happened = []
	last_kill_province = ""


# --- Playing. `engine` is the game's SimEngine, or a test's stand-in for it. ---


## The id of the first event due at a place of CHECKED_AT, or "". Changes nothing.
func next_due(engine, place: String) -> String:
	if not CHECKED_AT.has(place):
		push_error("SimEvents.next_due: unknown place %s" % place)
		return ""
	for entry in _events:
		if (
			not entry["id"] in happened
			and entry["checked"] in CHECKED_AT[place]
			and _is_true_now(engine, entry["condition"])
		):
			return entry["id"]
	return ""


## Marks the event as happened, logs that it is shown, and returns what the
## engine keeps as `pending_info`.
func open(engine, id: String) -> Dictionary:
	var entry := event(id)
	if entry.is_empty():
		push_error("SimEvents.open: unknown event %s" % id)
		return {}
	var province := last_kill_province if entry["condition"]["type"] == "killed" else ""
	happened.append(id)
	engine.note("event_shown", province, id)
	return {"event": id, "province": province, "choices": choices(engine, id)}


## The event's choices as they are in `pending_info`, worked out from the state
## now. Changes nothing.
func choices(engine, id: String) -> Array:
	var result := []
	for choice in event(id).get("choices", []):
		var reason := _reason_against(engine, choice)
		var odds := _choice_chance(engine, choice)
		result.append({
			"available": reason == "",
			"reason": reason,
			"chance": odds["chance"],
			"parts": odds["parts"],
		})
	return result


## Carries out a choice of the open event: parts 1 to 4 of E7. The engine has
## already made sure that the choice exists and is available.
func resolve(engine, index: int) -> void:
	var id: String = engine.pending_info["event"]
	var that_province: String = engine.pending_info["province"]
	var choice: Dictionary = event(id)["choices"][index]

	# Everything that the state decides is settled before anything changes.
	var provinces_of := {}
	for target in TARGETS:
		provinces_of[target] = target_provinces(engine, target, that_province)
	var chance: int = _choice_chance(engine, choice)["chance"]

	for cost in choice.get("costs", []):
		_change_number(engine, cost["what"], -cost["amount"], id)
	var outcome := "success"
	if choice.has("check") and not engine.roll(chance, id, that_province):
		outcome = "failure"
	for effect in choice[outcome]:
		_apply(engine, effect, provinces_of, id)


## Ids of the provinces a target stands for now, in list order (E10).
func target_provinces(engine, target: String, that_province: String = "") -> Array:
	var map: SimMap = engine.map
	var found := ""
	match target:
		"every_held":
			return map.held_ids()
		"that_province":
			found = that_province
		"home":
			found = map.home_id()
		"highest_suspicion":
			found = map.most_suspected()
		"weakest_held":
			found = map.weakest_held()
		_:
			push_error("SimEvents.target_provinces: unknown target %s" % target)
	return [] if found == "" else [found]


## Whether a condition (E8) holds in the state as it is now.
func _is_true_now(engine, condition: Dictionary) -> bool:
	var map: SimMap = engine.map
	var value := 0
	match condition["type"]:
		"date":
			var today: Dictionary = engine.date()
			return today["year"] == condition["year"] and today["month"] == condition["month"]
		"killed":
			value = engine.reign["killed"]
		"held":
			value = map.held_ids().size()
		"suspicion":
			value = map.provinces[map.most_suspected()]["suspicion"]
		"value":
			value = _number(engine, condition["name"])
		"slept":
			value = engine.reign["longest_sleep"]
	if condition.has("at_most"):
		return value <= condition["at_most"]
	return value >= condition["at_least"]


## The id of the reason the choice cannot be paid for, or "" if it can (E6).
func _reason_against(engine, choice: Dictionary) -> String:
	for cost in choice.get("costs", []):
		if _number(engine, cost["what"]) < cost["amount"]:
			return "not_enough_" + cost["what"]
	return ""


## The chance and its parts (E5), or -1 and none for a choice without a check.
func _choice_chance(engine, choice: Dictionary) -> Dictionary:
	if not choice.has("check"):
		return {"chance": -1, "parts": []}
	var attribute: String = choice["check"]["attribute"]
	var value := _number(engine, attribute)
	return SimLord.work_out_chance([
		{"label": "Base", "value": SimBalance.EVENT_CHECK_BASE},
		{
			"label": "%s %d" % [attribute.capitalize(), value],
			"value": SimBalance.EVENT_CHECK_PER_ATTRIBUTE * value,
		},
		{"label": "This choice", "value": choice["check"]["modifier"]},
	])


func _apply(engine, effect: Dictionary, provinces_of: Dictionary, why: String) -> void:
	var map: SimMap = engine.map
	match effect["type"]:
		"change":
			_change_number(engine, effect["what"], effect["amount"], why)
		"change_province":
			for province in provinces_of[effect["target"]]:
				match effect["what"]:
					"grip":
						map.change_grip(province, effect["amount"], why)
					"suspicion":
						map.change_suspicion(province, effect["amount"], why)
					"people":
						map.change_people(province, effect["amount"], why)
		"wound":
			engine.lord.wound(why)


## A number of the stores or of the lord, by its name in the data.
func _number(engine, what: String) -> int:
	return engine.get(what) if what in STORES else engine.lord.get(what)


func _change_number(engine, what: String, amount: int, why: String) -> void:
	if what in STORES:
		engine.change_store(what, amount, why)
	else:
		engine.lord.change(what, amount, why)


func _reset(file_name: String) -> void:
	errors = []
	_events = []
	_endings = {}
	_file_name = file_name


func _load(text: String, file_name: String) -> void:
	_reset(file_name)
	var json := JSON.new()
	if json.parse(text) != OK:
		# Godot counts the lines from 0, an editor from 1.
		_problem("line %d" % (json.get_error_line() + 1), json.get_error_message())
		return
	_check_root(json.data)
	if errors.is_empty():
		var data: Dictionary = _with_ints(json.data)
		_events = data["events"]
		_endings = data["endings"]


## JSON numbers arrive as floats. Every number in a checked file is whole.
func _with_ints(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Array:
		return value.map(_with_ints)
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _with_ints(value[key])
		return result
	return value


# --- Checks. Each adds a line to `errors` for every problem it finds. ---


func _check_root(root: Variant) -> void:
	if not _is_object(root, ""):
		return
	_check_keys(root, "", ["events", "endings"])
	if root.has("events") and _is_list(root["events"], "events"):
		var first_index := {}
		for i in root["events"].size():
			_check_event(root["events"][i], i, first_index)
	if root.has("endings") and _is_object(root["endings"], "endings"):
		_check_keys(root["endings"], "endings", ENDING_IDS)
		for id in ENDING_IDS:
			_check_text(root["endings"], id, "endings", true)


## `first_index` maps each id met so far to its place in the file.
func _check_event(entry: Variant, index: int, first_index: Dictionary) -> void:
	var at := "events[%d]" % index
	if not _is_object(entry, at):
		return
	var id: Variant = entry.get("id")
	if id is String and _id_pattern.search(id) != null:
		at += " (%s)" % id
	_check_keys(entry, at, ["id", "title", "text", "checked", "condition", "choices"])
	if entry.has("id"):
		_check_id(id, index, at + ".id", first_index)
	_check_text(entry, "title", at)
	_check_text(entry, "text", at)
	var checked := _check_word(entry, "checked", at, CHECKED)
	var condition_type := ""
	if entry.has("condition"):
		condition_type = _check_condition(entry["condition"], at + ".condition")
	if checked != "" and condition_type != "":
		if condition_type == "date" and checked != "step_4":
			_problem(at + ".checked", "must be \"step_4\" for the condition date")
		elif condition_type != "date" and checked == "step_4":
			_problem(at + ".checked", "\"step_4\" is only for the condition date")
	if entry.has("choices"):
		_check_choices(entry["choices"], at + ".choices", condition_type)


func _check_id(id: Variant, index: int, at: String, first_index: Dictionary) -> void:
	if not id is String:
		_problem(at, "is not a string")
		return
	if _id_pattern.search(id) == null:
		_problem(at, "%s is not lower-case letters, digits and _, starting with a letter" % _show(id))
	elif id in RESERVED_IDS:
		_problem(at, "%s is already used by the log" % _show(id))
	if first_index.has(id):
		_problem(at, "%s is already the id of events[%d]" % [_show(id), first_index[id]])
	else:
		first_index[id] = index


## Returns the condition's type, or "" if it is not a known one.
func _check_condition(condition: Variant, at: String) -> String:
	if not _is_object(condition, at):
		return ""
	var type := _check_typed_keys(condition, at, CONDITION_KEYS, LIMIT_KEYS, "value")
	if type == "value" and condition.has("at_least") == condition.has("at_most"):
		_problem(at, "must have exactly one of at_least, at_most")
	_check_word(condition, "name", at, VALUE_NAMES)
	_check_number(condition, "year", at)
	if _check_number(condition, "month", at) and (condition["month"] < 1 or condition["month"] > 12):
		_problem(at + ".month", "%s is not from 1 to 12" % _show(condition["month"]))
	_check_at_least(condition, "at_least", at, 1)
	_check_at_least(condition, "at_most", at, 0)
	return type


func _check_choices(choices: Variant, at: String, condition_type: String) -> void:
	if not _is_list(choices, at):
		return
	if choices.size() != CHOICES_PER_EVENT:
		_problem(at, "has %d choices, not exactly %d" % [choices.size(), CHOICES_PER_EVENT])
	var all_cost: bool = not choices.is_empty()
	for i in choices.size():
		var choice: Variant = choices[i]
		var choice_at := "%s[%d]" % [at, i]
		if not _is_object(choice, choice_at):
			all_cost = false
			continue
		_check_choice(choice, choice_at, condition_type)
		var costs: Variant = choice.get("costs", [])
		if not costs is Array or costs.is_empty():
			all_cost = false
	if all_cost:
		_problem(at, "has no choice without a cost")


func _check_choice(choice: Dictionary, at: String, condition_type: String) -> void:
	_check_keys(choice, at, ["text", "success"], ["check", "costs", "failure"])
	_check_text(choice, "text", at)
	if choice.has("check") and _is_object(choice["check"], at + ".check"):
		var check_at := at + ".check"
		_check_keys(choice["check"], check_at, ["attribute", "modifier"])
		_check_word(choice["check"], "attribute", check_at, ATTRIBUTES)
		_check_number(choice["check"], "modifier", check_at)
	if choice.has("check") and not choice.has("failure"):
		_problem(at, "has check without failure")
	if choice.has("failure") and not choice.has("check"):
		_problem(at, "has failure without check")
	if choice.has("costs"):
		_check_costs(choice["costs"], at + ".costs")
	for key in ["success", "failure"]:
		if choice.has(key) and _is_list(choice[key], "%s.%s" % [at, key]):
			for i in choice[key].size():
				_check_effect(choice[key][i], "%s.%s[%d]" % [at, key, i], condition_type)


func _check_costs(costs: Variant, at: String) -> void:
	if not _is_list(costs, at):
		return
	var seen := []
	for i in costs.size():
		var cost_at := "%s[%d]" % [at, i]
		if not _is_object(costs[i], cost_at):
			continue
		_check_keys(costs[i], cost_at, ["what", "amount"])
		var what := _check_word(costs[i], "what", cost_at, COST_WHATS)
		if what != "" and what in seen:
			_problem(cost_at + ".what", "%s is in the costs twice" % _show(what))
		seen.append(what)
		_check_at_least(costs[i], "amount", cost_at, 1)


func _check_effect(effect: Variant, at: String, condition_type: String) -> void:
	if not _is_object(effect, at):
		return
	var type := _check_typed_keys(effect, at, EFFECT_KEYS)
	if EFFECT_WHATS.has(type):
		_check_word(effect, "what", at, EFFECT_WHATS[type])
	var target := _check_word(effect, "target", at, TARGETS)
	if target == "that_province" and condition_type != "" and condition_type != "killed":
		_problem(at + ".target", "\"that_province\" is only for the condition killed")
	if _check_number(effect, "amount", at) and effect["amount"] == 0:
		_problem(at + ".amount", "must not be 0")


## Checks `type` and that the object has the keys of its type. `optional` keys
## belong to the type `optional_type`. If the type is unknown, only keys that
## belong to no type at all are problems. Returns the type, or "".
func _check_typed_keys(
	object: Dictionary, at: String, keys_by_type: Dictionary,
	optional: Array = [], optional_type: String = ""
) -> String:
	var type := _check_word(object, "type", at, keys_by_type.keys())
	if type != "":
		_check_keys(object, at, ["type"] + keys_by_type[type], optional if type == optional_type else [])
		return type
	var any_key: Array = optional.duplicate()
	for keys in keys_by_type.values():
		for key in keys:
			if not key in any_key:
				any_key.append(key)
	_check_keys(object, at, ["type"], any_key)
	return ""


func _check_keys(object: Dictionary, at: String, required: Array, optional: Array = []) -> void:
	for key in required:
		if not object.has(key):
			_problem(at, "%s is missing" % _show(key))
	for key in object:
		if not key in required and not key in optional:
			_problem(at, "the key %s is not one of %s" % [_show(key), ", ".join(required + optional)])


# The checks below say nothing about a missing key: `_check_keys` reports it.


func _check_text(object: Dictionary, key: String, at: String, is_ending: bool = false) -> void:
	if not object.has(key):
		return
	var text: Variant = object[key]
	var text_at := "%s.%s" % [at, key]
	if not text is String:
		_problem(text_at, "is not a string")
		return
	if text.strip_edges() == "":
		_problem(text_at, "is empty")
	var rest: String = text.replace(YEAR_MARK, " ") if is_ending else text
	if rest.contains("{") or rest.contains("}"):
		_problem(text_at, "has a brace other than in {year}" if is_ending else "has { or } in it")


## Returns the word, or "" if it is missing or not allowed.
func _check_word(object: Dictionary, key: String, at: String, allowed: Array) -> String:
	if not object.has(key):
		return ""
	var word: Variant = object[key]
	if not word is String:
		_problem("%s.%s" % [at, key], "is not a string")
		return ""
	if not word in allowed:
		_problem("%s.%s" % [at, key], "%s is not one of %s" % [_show(word), ", ".join(allowed)])
		return ""
	return word


## Returns whether the key is there and is a whole number.
func _check_number(object: Dictionary, key: String, at: String) -> bool:
	if not object.has(key):
		return false
	var number: Variant = object[key]
	if not (number is float or number is int):
		_problem("%s.%s" % [at, key], "is not a number")
		return false
	if not is_finite(number) or absf(number) > MAX_WHOLE or number != floorf(number):
		_problem("%s.%s" % [at, key], "%s is not a whole number" % _show(number))
		return false
	return true


func _check_at_least(object: Dictionary, key: String, at: String, least: int) -> void:
	if _check_number(object, key, at) and object[key] < least:
		_problem("%s.%s" % [at, key], "%s is below %d" % [_show(object[key]), least])


func _is_object(value: Variant, at: String) -> bool:
	if not value is Dictionary:
		_problem(at, "is not an object")
	return value is Dictionary


func _is_list(value: Variant, at: String) -> bool:
	if not value is Array:
		_problem(at, "is not an array")
	return value is Array


## The value as it would stand in the file, always on one line.
func _show(value: Variant) -> String:
	if value is float and value == floorf(value) and absf(value) <= MAX_WHOLE:
		return str(int(value))
	return JSON.stringify(value)


func _problem(at: String, what: String) -> void:
	errors.append(": ".join([_file_name, at, what] if at != "" else [_file_name, what]))
