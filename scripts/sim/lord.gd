class_name SimLord
extends RefCounted
## The lord: their numbers and limits, how every chance is worked out, and the
## rules that concern only the lord. See hub specs, lord-and-actions.md.
## The engine decides when each rule runs and whether an action is available.

## Least and most of every number that change() may touch.
const LIMITS := {
	"body": [SimBalance.ATTRIBUTE_MIN, SimBalance.ATTRIBUTE_MAX],
	"mind": [SimBalance.ATTRIBUTE_MIN, SimBalance.ATTRIBUTE_MAX],
	"soul": [SimBalance.ATTRIBUTE_MIN, SimBalance.ATTRIBUTE_MAX],
	"blood": [SimBalance.BLOOD_MIN, SimBalance.BLOOD_MAX],
	"tether": [SimBalance.TETHER_MIN, SimBalance.TETHER_MAX],
}

var body: int = SimBalance.ATTRIBUTE_START
var mind: int = SimBalance.ATTRIBUTE_START
var soul: int = SimBalance.ATTRIBUTE_START
var blood: int = SimBalance.BLOOD_START
var tether: int = SimBalance.TETHER_START
var wounded := false
## Waking moons in a row that ended at 0 Blood.
var starving_moons: int = 0
var destroyed := false

## Called with each log entry, in the form of time-and-moon.md R20 but without
## months_passed, which the engine adds. While it is not valid nothing is logged.
var log_entry: Callable


func start_game() -> void:
	body = SimBalance.ATTRIBUTE_START
	mind = SimBalance.ATTRIBUTE_START
	soul = SimBalance.ATTRIBUTE_START
	blood = SimBalance.BLOOD_START
	tether = SimBalance.TETHER_START
	wounded = false
	starving_moons = 0
	destroyed = false


## The one way to change a number in LIMITS. What passes a limit is lost.
## Returns the change really made.
func change(what: String, amount: int, why: String) -> int:
	if not LIMITS.has(what):
		push_error("SimLord.change: unknown number %s" % what)
		return 0
	var before: int = get(what)
	var now := clampi(before + amount, LIMITS[what][0], LIMITS[what][1])
	set(what, now)
	_log_change(what, now - before, now, why)
	return now - before


## An id. The words for it are the interface's.
func blood_state() -> String:
	if blood >= SimBalance.BLOOD_SATIATED_FROM:
		return "satiated"
	if blood >= SimBalance.BLOOD_HUNGRY_FROM:
		return "hungry"
	return "starving"


## Adds up the parts and applies the limits. A limit that changes the total
## becomes a part of its own, so the parts always add up to the chance.
static func work_out_chance(parts: Array, cap: int = SimBalance.CHANCE_MAX) -> Dictionary:
	var finished := parts.duplicate(true)
	var chance := 0
	for part: Dictionary in parts:
		chance += part["value"]
	if chance > cap:
		finished.append(_part("At most %d" % cap, cap - chance))
		chance = cap
	if chance < SimBalance.CHANCE_MIN:
		finished.append(
			_part("At least %d" % SimBalance.CHANCE_MIN, SimBalance.CHANCE_MIN - chance)
		)
		chance = SimBalance.CHANCE_MIN
	return {"chance": chance, "parts": finished}


func hunt_chance() -> Dictionary:
	return work_out_chance([
		_part("Base", SimBalance.HUNT_BASE),
		_part("Body %d" % body, SimBalance.HUNT_PER_BODY * body),
	])


## Mind counts, whichever attribute is studied.
func study_chance() -> Dictionary:
	return work_out_chance([
		_part("Base", SimBalance.STUDY_BASE),
		_part("Mind %d" % mind, SimBalance.STUDY_PER_MIND * mind),
	], SimBalance.STUDY_CAP)


func meditate_chance() -> Dictionary:
	return work_out_chance([
		_part("Base", SimBalance.MEDITATE_BASE),
		_part("Soul %d" % soul, SimBalance.MEDITATE_PER_SOUL * soul),
	], SimBalance.MEDITATE_CAP)


## attribute is "body", "mind" or "soul". Returns whether the roll succeeded.
func study(attribute: String, rng: RandomNumberGenerator) -> bool:
	var success := _roll(study_chance()["chance"], "study", rng)
	if success:
		change(attribute, SimBalance.STUDY_GAIN, "study")
	return success


## Returns whether the roll succeeded.
func meditate(rng: RandomNumberGenerator) -> bool:
	var success := _roll(meditate_chance()["chance"], "meditate", rng)
	if success:
		change("tether", SimBalance.MEDITATE_GAIN, "meditate")
	return success


## The last part of a successful hunt to the death.
func pay_for_kill(rng: RandomNumberGenerator) -> void:
	if tether <= SimBalance.TETHER_MIN:
		return
	if (
		tether > SimBalance.KILL_TETHER_ALWAYS_ABOVE
		or _roll(SimBalance.KILL_TETHER_LOW_CHANCE, "hunt_kill", rng)
	):
		change("tether", -SimBalance.KILL_TETHER_LOSS, "hunt_kill")


## Step 1 of the end of a waking moon. What counts is Blood after the loss.
func end_moon_hunger(rng: RandomNumberGenerator) -> void:
	change("blood", -SimBalance.MOON_BLOOD_LOSS, "moon_end")
	if blood > SimBalance.BLOOD_MIN:
		_set_starving_moons(0, "moon_end")
		return
	_set_starving_moons(starving_moons + 1, "moon_end")
	if (
		tether > SimBalance.TETHER_MIN
		and _roll(SimBalance.STARVING_TETHER_CHANCE, "moon_end", rng)
	):
		change("tether", -SimBalance.STARVING_TETHER_LOSS, "moon_end")


## A wound from any cause. The second one destroys the lord, who stays wounded.
func wound(why: String) -> void:
	if not wounded:
		wounded = true
		_log_change("wounded", 1, 1, why)
	elif not destroyed:
		destroyed = true
		_log_change("destroyed", 1, 1, why)


## undisturbed: the lord was not found during the sleep.
func wake(undisturbed: bool) -> void:
	change("blood", -SimBalance.WAKING_BLOOD_LOSS, "waking")
	_set_starving_moons(0, "waking")
	if undisturbed and wounded:
		wounded = false
		_log_change("wounded", -1, 0, "waking")


static func _part(label: String, value: int) -> Dictionary:
	return {"label": label, "value": value}


func _set_starving_moons(now: int, why: String) -> void:
	var difference := now - starving_moons
	starving_moons = now
	_log_change("starving_moons", difference, now, why)


## One draw, logged before the changes it causes.
func _roll(chance: int, why: String, rng: RandomNumberGenerator) -> bool:
	var roll := rng.randi_range(1, SimBalance.ROLL_MAX)
	var success := roll <= chance
	_log({
		"kind": "roll",
		"province": "",
		"chance": chance,
		"roll": roll,
		"success": success,
		"why": why,
	})
	return success


func _log_change(what: String, difference: int, now: int, why: String) -> void:
	if difference == 0:
		return
	_log({
		"kind": "change",
		"what": what,
		"province": "",
		"change": difference,
		"now": now,
		"why": why,
	})


func _log(entry: Dictionary) -> void:
	if log_entry.is_valid():
		log_entry.call(entry)
