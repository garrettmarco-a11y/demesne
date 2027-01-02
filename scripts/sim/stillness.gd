class_name SimStillness
extends RefCounted
## The long sleep: its length, each moon of it, discovery and waking. See hub
## specs, stillness.md (S3 to S13). When a sleep begins, and what follows waking,
## belong to the engine.
## Static and without state. `engine` is the SimEngine, or a test's stand-in.


## In moons.
static func length(tether: int) -> int:
	return SimBalance.STILLNESS_LENGTHS[tether]


## What a sleep would be if it began now. {} before the first game.
static func preview(engine) -> Dictionary:
	if engine.phase == "none":
		return {}
	var tether: int = engine.lord.tether
	return {"tether": tether, "length": length(tether), "chance": _found_chance(engine)}


## One whole sleep, until the lord is awake or destroyed. cause is "chosen" or
## "forced". Fills engine.last_sleep.
static func sleep(engine, cause: String) -> void:
	var lord: SimLord = engine.lord
	var record := {
		"cause": cause,
		"tether": lord.tether,
		"length": length(lord.tether),
		"moons_slept": 0,
		"from_months_passed": engine.months_passed,
		"to_months_passed": engine.months_passed,
		"discovered": false,
		"hunters_province": "",
		"hunters_beaten": false,
		"survived": true,
		"before": _state(engine),
		"after": {},
		"provinces_lost": [],
		"log_from": engine.log.size(),
		"log_to": 0,
	}
	engine.reign["sleeps"] += 1
	engine.note("sleep_began", "", "stillness" if cause == "chosen" else "moon_end")

	while record["moons_slept"] < record["length"] and not record["discovered"]:
		record["moons_slept"] += 1
		engine.move_calendar(true)
		_lose_grip_and_blood(engine, record["moons_slept"])
		if _is_found(engine):
			record["discovered"] = true
			_meet_hunters(engine, record)

	record["survived"] = not lord.destroyed
	if record["survived"]:
		engine.note("woke", "", "waking")
		lord.wake(not record["discovered"])

	record["to_months_passed"] = engine.months_passed
	record["after"] = _state(engine)
	record["provinces_lost"] = _lost(record["before"], record["after"])
	record["log_to"] = engine.log.size()
	engine.reign["longest_sleep"] = maxi(engine.reign["longest_sleep"], record["moons_slept"])
	engine.last_sleep = record


## Part b of a moon asleep. `moon` counts the moons of this sleep, from 1.
static func _lose_grip_and_blood(engine, moon: int) -> void:
	if moon % SimBalance.STILLNESS_GRIP_EVERY == 0:
		var map: SimMap = engine.map
		for id in map.ids:
			map.change_grip(id, -SimBalance.STILLNESS_GRIP_LOSS, "sleep")
	if moon % SimBalance.STILLNESS_BLOOD_EVERY == 0:
		engine.lord.change("blood", -SimBalance.STILLNESS_BLOOD_LOSS, "sleep")


## Part c. Nothing is drawn while nobody at home suspects.
static func _is_found(engine) -> bool:
	var chance := _found_chance(engine)
	return chance > 0 and engine.roll(chance, "sleep", engine.map.home_id())


## A background chance, so the limits of the lord's own rolls do not apply.
static func _found_chance(engine) -> int:
	var map: SimMap = engine.map
	var suspicion: int = map.provinces[map.home_id()]["suspicion"]
	return SimBalance.STILLNESS_FOUND_PER_SUSPICION * suspicion


## The hunters need not come from home, and nobody is asked for an answer.
static func _meet_hunters(engine, record: Dictionary) -> void:
	var province: String = engine.map.most_suspected()
	var chance: int = (
		SimBalance.STILLNESS_DEFENCE_BASE
		+ SimBalance.STILLNESS_DEFENCE_PER_FORTIFICATION * engine.fortification
	)
	engine.note("hunters_came", province, "sleep")
	record["hunters_province"] = province
	record["hunters_beaten"] = SimHunters.resolve(engine, province, chance)


## A copy of what a sleep can change, in the form of S11.
static func _state(engine) -> Dictionary:
	var lord: SimLord = engine.lord
	var map: SimMap = engine.map
	var provinces := {}
	for id in map.ids:
		var province: Dictionary = map.provinces[id]
		provinces[id] = {
			"people": province["people"],
			"grip": province["grip"],
			"suspicion": province["suspicion"],
			"held": map.is_held(id),
		}
	return {
		"blood": lord.blood,
		"wounded": lord.wounded,
		"starving_moons": lord.starving_moons,
		"provinces": provinces,
	}


## Ids held before and not after, in list order.
static func _lost(before: Dictionary, after: Dictionary) -> Array:
	return before["provinces"].keys().filter(func(id: String) -> bool:
		return before["provinces"][id]["held"] and not after["provinces"][id]["held"])
