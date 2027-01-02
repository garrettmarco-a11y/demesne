class_name SimEngine
extends RefCounted
## The game: its whole state, the calendar, the stores, the log, the endings and
## the closing account. The rule numbers (R1 and so on) are those of the spec
## time-and-moon.md.

const EVENTS_PATH := "res://assets/data/events.json"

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
