class_name SimHunters
extends RefCounted
## Rumour, and the hunters it brings: who sends them, the lord's three answers,
## and what winning and losing do. See hub specs, suspicion-and-hunters.md (S3 to S8).
## Static and without state. `engine` is the SimEngine, or a test's stand-in.

## What the lord can answer with, in the order of the choices.
const ANSWERS: Array[String] = ["body", "mind", "soul"]


## Step 3 of the end of a waking moon. The chance is settled before any roll.
static func rumour(engine) -> void:
	var map: SimMap = engine.map
	var chance := map.rumour_chance()
	if chance <= 0:
		return
	for id in map.held_ids():
		if engine.roll(chance, "rumour", id):
			map.change_suspicion(id, SimBalance.RUMOUR_GAIN, "rumour")


## The province that will send hunters, or "" if nobody comes. To be asked before
## the calendar moves, because Suspicion may fade then.
static func sender(engine) -> String:
	var map: SimMap = engine.map
	var id := map.most_suspected()
	if id == "" or map.provinces[id]["suspicion"] < SimBalance.HUNTERS_COME_AT:
		return ""
	return id


## The chance to withstand hunters awake, as SimLord.work_out_chance returns it.
## attribute_name is the id or the name: "body" and "Body" give the same label.
static func chance(attribute_name: String, attribute: int, fortification: int,
		wounded: bool) -> Dictionary:
	var parts := [
		_part("Base", SimBalance.HUNTERS_BASE),
		_part("%s %d" % [attribute_name.capitalize(), attribute],
				SimBalance.HUNTERS_PER_ATTRIBUTE * attribute),
		_part("Fortification", SimBalance.HUNTERS_PER_FORTIFICATION * fortification),
	]
	if wounded:
		parts.append(_part("Wounded", -SimBalance.HUNTERS_WOUNDED_PENALTY))
	return SimLord.work_out_chance(parts)


## The three answers, in the form of time-and-moon.md R19.
static func choices(engine) -> Array:
	var lord: SimLord = engine.lord
	var result := []
	for attribute in ANSWERS:
		var found := chance(attribute, lord.get(attribute), engine.fortification, lord.wounded)
		result.append({
			"available": true,
			"reason": "",
			"chance": found["chance"],
			"parts": found["parts"],
		})
	return result


## One visit of hunters from `province`, the same awake and asleep. Returns
## whether the lord won.
static func resolve(engine, province: String, chance: int) -> bool:
	var lord: SimLord = engine.lord
	var map: SimMap = engine.map
	var won: bool = engine.roll(chance, "hunters", province)
	engine.reign["hunters_faced"] += 1
	if won:
		engine.reign["hunters_beaten"] += 1
	# It only ever falls: a sleeper can be found while it is already lower.
	var suspicion: int = map.provinces[province]["suspicion"]
	map.change_suspicion(
			province, mini(0, SimBalance.HUNTERS_SUSPICION_AFTER - suspicion), "hunters")
	if not won:
		lord.change("blood", -SimBalance.HUNTERS_BLOOD_LOSS, "hunters")
		lord.wound("hunters")
	return won


static func _part(label: String, value: int) -> Dictionary:
	return {"label": label, "value": value}
