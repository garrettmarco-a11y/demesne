class_name SimEngine
extends RefCounted
## The game: its whole state, and when each rule runs. A game is played by
## calling options, act and choose. What a rule does belongs to the other parts.
## The rule numbers (R1 and so on) are those of the spec time-and-moon.md.

const EVENTS_PATH := "res://assets/data/events.json"
## What a snapshot takes from the engine and from the lord, by field name.
const SNAPSHOT_FIELDS := [
	"lord_name", "iron", "food", "fortification", "months_passed", "waking_moons_ended",
	"actions_left", "pending", "pending_info", "phase", "step", "sleep_chosen", "ending",
	"reign", "last_sleep", "log",
]
const SNAPSHOT_LORD_FIELDS := [
	"body", "mind", "soul", "blood", "tether", "wounded", "starving_moons", "destroyed",
]

var lord := SimLord.new()
var map := SimMap.new()
var events := SimEvents.new()
## The one source of chance, as given to new_game.
var rng: RandomNumberGenerator

var lord_name := ""
var iron: int = SimBalance.IRON_START
var food: int = SimBalance.FOOD_START
var fortification: int = SimBalance.FORTIFICATION_START
## Calendar moons since the start, awake or asleep.
var months_passed: int = 0
var waking_moons_ended: int = 0
var actions_left: int = 0

## "", "event" or "hunters".
var pending := ""
## The open choice (R19), {} when nothing is pending.
var pending_info: Dictionary = {}
## "none" before the first game, "acting", "moon_end", "waking" or "over".
var phase := "none"
## 4, 6 or 7 while stopped inside the end of a moon, otherwise 0.
var step: int = 0
## True from the choice to sleep until the sleep begins or the game ends.
var sleep_chosen := false
## "" while the game goes on, then an id of R13.
var ending := ""
## Facts for the closing account (R16).
var reign: Dictionary = _empty_reign()
## The sleep that has just passed, {} until there is one.
var last_sleep: Dictionary = {}
## Every entry of the game so far (R20).
@warning_ignore("shadowed_global_identifier")
var log: Array = []


func _init() -> void:
	events.load_file(EVENTS_PATH)
	map.load_file()
	# A method of this object does not keep it alive; a lambda here would.
	lord.log_entry = add_entry
	map.log_entry = add_entry


## Starts a game and drops the one in progress, unless it is refused.
func new_game(new_rng: RandomNumberGenerator, new_lord_name: String) -> Dictionary:
	if new_rng == null:
		return _refused("no_rng")
	if not events.errors.is_empty():
		return _refused("bad_event_data")

	rng = new_rng
	lord_name = new_lord_name.strip_edges()
	lord.start_game()
	map.start_game()
	events.start_game()
	iron = SimBalance.IRON_START
	food = SimBalance.FOOD_START
	fortification = SimBalance.FORTIFICATION_START
	months_passed = 0
	waking_moons_ended = 0
	actions_left = SimBalance.ACTIONS_PER_MOON
	pending = ""
	pending_info = {}
	phase = "acting"
	step = 0
	sleep_chosen = false
	ending = ""
	# New containers, so that what a caller kept of the last game stays as it was.
	reign = _empty_reign()
	last_sleep = {}
	log = []
	return {"ok": true, "reason": "", "entries": []}


## Every action with every value of its keys (R18). [] before the first game.
func options() -> Array[Dictionary]:
	return SimActions.options(self)


## Spends an action, or refuses it, and plays on to the next stop (R6, R7).
func act(action_id: String, args: Dictionary) -> Dictionary:
	var reason := SimActions.refusal(self, action_id, args)
	if reason != "":
		return _refused(reason)
	var log_from := log.size()
	if action_id == "stillness":
		sleep_chosen = true
		_set_actions_left(0, action_id)
	else:
		_set_actions_left(actions_left - 1, action_id)
	var success := SimActions.resolve(self, action_id, args)
	if success and action_id == "hunt_kill":
		events.last_kill_province = args["province"]
	note_held()
	_settle()
	return _accepted(log_from)


## Answers the open event or the hunters, or refuses, and plays on to the next
## stop (R10).
func choose(index: int) -> Dictionary:
	var reason := _choice_refusal(index)
	if reason != "":
		return _refused(reason)
	var log_from := log.size()
	if pending == "event":
		events.resolve(self, index)
		reign["events"].append({
			"event": pending_info["event"],
			"choice": index,
			"months_passed": months_passed,
		})
	else:
		SimHunters.resolve(
				self, pending_info["province"], pending_info["choices"][index]["chance"])
	note_held()
	_resume()
	return _accepted(log_from)


## How long a sleep would be now, and the chance of being found in a moon of it.
func sleep_preview() -> Dictionary:
	return SimStillness.preview(self)


## A deep copy of the whole state. Equal snapshots mean equal games.
func snapshot() -> Dictionary:
	var state := {
		"lord": {},
		"provinces": map.provinces,
		"events": {
			"happened": events.happened,
			"last_kill_province": events.last_kill_province,
		},
		"rng_state": 0 if rng == null else rng.state,
	}
	for field: String in SNAPSHOT_LORD_FIELDS:
		state["lord"][field] = lord.get(field)
	for field: String in SNAPSHOT_FIELDS:
		state[field] = get(field)
	return state.duplicate(true)


## The moon being played (R3).
func date() -> Dictionary:
	var months := SimBalance.START_MONTH - 1 + months_passed
	@warning_ignore("integer_division")
	var years := months / 12
	return {"year": SimBalance.START_YEAR + years, "month": months % 12 + 1}


## The facts of a finished game (R17), {} until it is over.
func account() -> Dictionary:
	if phase != "over":
		return {}
	var today := date()
	return {
		"ending": ending,
		"lord_name": lord_name,
		"months_passed": months_passed,
		"year": today["year"],
		"month": today["month"],
		"provinces_held": map.held_ids(),
		"waking_moons_ended": waking_moons_ended,
		"reign": reign.duplicate(true),
	}


# --- The log ---


## Takes an entry of R20 without months_passed. Lord and map log through this.
func add_entry(entry: Dictionary) -> void:
	entry["months_passed"] = months_passed
	log.append(entry)


func note(what: String, province: String, why: String) -> void:
	add_entry({"kind": "note", "what": what, "province": province, "why": why})


# --- Chance and stores ---


## One draw, logged. Returns whether it succeeded.
func roll(chance: int, why: String, province: String = "") -> bool:
	var rolled := rng.randi_range(1, SimBalance.ROLL_MAX)
	var success := rolled <= chance
	add_entry({
		"kind": "roll",
		"province": province,
		"chance": chance,
		"roll": rolled,
		"success": success,
		"why": why,
	})
	return success


## The one way "iron", "food" and "fortification" change in a game.
## Returns the real change after limits.
func change_store(what: String, amount: int, why: String, province: String = "") -> int:
	if not what in ["iron", "food", "fortification"]:
		push_error("SimEngine.change_store: unknown store %s" % what)
		return 0
	var before: int = get(what)
	var now := maxi(0, before + amount)
	if what == "fortification":
		now = mini(now, SimBalance.FORTIFICATION_MAX)
	set(what, now)
	_log_change(what, now - before, now, why, province)
	return now - before


# --- The course of the game. Each function runs on to the next stop: a choice,
# the first action of a moon, or the end. Where it stopped is in phase and step. ---


## After an action, and after an event that followed one (R7).
func _settle() -> void:
	if _end_if_due(false) or _stop_for_event("action"):
		return
	if actions_left == 0:
		_end_moon()


## Steps 1 to 4 of the end of a waking moon (R8).
func _end_moon() -> void:
	phase = "moon_end"
	lord.end_moon_hunger(rng)
	pay_income()
	SimHunters.rumour(self)
	_from_step_4()


func _from_step_4() -> void:
	# A destroyed lord meets nobody more, but the calendar still moves.
	if not lord.destroyed and _stop_for_event("step_4", 4):
		return
	# Step 5. The sender is settled first, because Suspicion may fade.
	var sender := SimHunters.sender(self)
	move_calendar(false)
	if sender != "" and not lord.destroyed:
		note("hunters_came", sender, "hunters")
		_stop("hunters", {"province": sender, "choices": SimHunters.choices(self)}, 6)
		return
	_from_step_7()


## Step 7 (R9), step 8, and the sleep or the new moon that follows.
func _from_step_7() -> void:
	if _end_if_due(false) or _stop_for_event("step_7", 7) or _end_if_due(true):
		return
	if sleep_chosen or lord.starving_moons >= SimBalance.STILLNESS_STARVING_LIMIT:
		var cause := "chosen" if sleep_chosen else "forced"
		sleep_chosen = false
		SimStillness.sleep(self, cause)
		phase = "waking"
		_from_waking()
	else:
		_begin_moon()


## After a sleep (R12). A lord destroyed in it ends the game at the first check.
func _from_waking() -> void:
	if _end_if_due(false) or _stop_for_event("waking"):
		return
	_begin_moon()


func _begin_moon() -> void:
	phase = "acting"
	_set_actions_left(SimBalance.ACTIONS_PER_MOON, "new_moon")


func _stop(what: String, info: Dictionary, at_step: int) -> void:
	pending = what
	pending_info = info
	step = at_step


## Stops for the first event due at a place of SimEvents. False if none is.
func _stop_for_event(place: String, at_step: int = 0) -> bool:
	var id := events.next_due(self, place)
	if id == "":
		return false
	_stop("event", events.open(self, id), at_step)
	return true


## Goes on from the stop that has just been answered (the table of R10).
func _resume() -> void:
	var stopped_at := step
	_stop("", {}, 0)
	match phase:
		"acting":
			_settle()
		"waking":
			_from_waking()
		"moon_end":
			if stopped_at == 4:
				_from_step_4()
			else:
				_from_step_7()


func _end_if_due(with_time: bool) -> bool:
	var ending_id := ending_now(with_time)
	if ending_id == "":
		return false
	finish(ending_id)
	return true


## "" if the choice can be made now, otherwise the first reason of R21.
func _choice_refusal(index: int) -> String:
	if phase == "none":
		return "not_started"
	if phase == "over":
		return "game_over"
	if pending == "":
		return "nothing_pending"
	var choices: Array = pending_info["choices"]
	if index < 0 or index >= choices.size():
		return "bad_index"
	if pending == "event":
		# Costs are judged by what the lord has now, as when they are paid.
		choices = events.choices(self, pending_info["event"])
	return choices[index]["reason"]


func _set_actions_left(now: int, why: String) -> void:
	var difference := now - actions_left
	actions_left = now
	_log_change("actions_left", difference, now, why)


# --- Parts of a moon ---


## The calendar moves on one month, then fading and growth if due (R4, R5).
func move_calendar(asleep: bool) -> void:
	months_passed += 1
	_log_change("months_passed", 1, months_passed, "calendar")
	if asleep:
		reign["moons_asleep"] += 1
	else:
		waking_moons_ended += 1
		_log_change("waking_moons_ended", 1, waking_moons_ended, "calendar")
	if months_passed % SimBalance.FADE_EVERY_MOONS == 0:
		map.fade()
	if months_passed % SimBalance.GROWTH_MONTHS == 0:
		map.grow()


func pay_income() -> void:
	for paid in map.income():
		change_store("iron", paid["iron"], "income", paid["province"])
		change_store("food", paid["food"], "income", paid["province"])


## Brings the record of held provinces up to date (R16).
func note_held() -> void:
	var held := map.held_ids()
	reign["most_held"] = maxi(reign["most_held"], held.size())
	var taken: Array = reign["provinces_taken"]
	for id in held:
		var known := taken.any(func(entry: Dictionary) -> bool: return entry["province"] == id)
		if not known and id != map.home_id():
			taken.append({"province": id, "months_passed": months_passed})


# --- The endings ---


## The ending that is true now, the first in the order of R13, or "".
func ending_now(with_time: bool) -> String:
	if lord.destroyed:
		return "ending_destroyed"
	if lord.tether <= SimBalance.TETHER_MIN:
		return "ending_sleep"
	if map.held_ids().size() == map.ids.size():
		return "ending_demesne"
	if with_time and waking_moons_ended >= SimBalance.WAKING_MOONS_LIMIT:
		return "ending_time"
	return ""


## Ends the game (R15). Everything not named here stays as it was.
func finish(ending_id: String) -> void:
	ending = ending_id
	phase = "over"
	step = 0
	pending = ""
	pending_info = {}
	sleep_chosen = false
	note("game_over", "", ending_id)


static func _empty_reign() -> Dictionary:
	return {
		"moons_asleep": 0,
		"sleeps": 0,
		"longest_sleep": 0,
		"fed_gently": 0,
		"killed": 0,
		"hunters_faced": 0,
		"hunters_beaten": 0,
		"most_held": 1,
		"provinces_taken": [],
		"events": [],
	}


## The entries are copies, so that a caller cannot change the log.
func _accepted(log_from: int) -> Dictionary:
	return {"ok": true, "reason": "", "entries": log.slice(log_from).duplicate(true)}


static func _refused(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "entries": []}


func _log_change(what: String, difference: int, now: int, why: String,
		province: String = "") -> void:
	if difference == 0:
		return
	add_entry({
		"kind": "change",
		"what": what,
		"province": province,
		"change": difference,
		"now": now,
		"why": why,
	})
