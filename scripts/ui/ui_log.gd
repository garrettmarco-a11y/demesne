class_name UiLog
extends RefCounted
## Turns the log entries of one call to the engine (time-and-moon.md R20) into
## the lines the player reads. See hub specs, play-screen.md P12. The sentences
## are in names.json; this file only chooses among them and joins them.
## Static and without state.

## Causes whose line ends with the numbers of their first roll.
const ROLL_SHOWN_LAST: Array[String] = ["hunt_gentle", "hunt_kill", "study", "meditate"]
## Causes that are added up over a sleep, in the order of their lines.
const ADDED_UP_ASLEEP: Array[String] = ["fading", "growth", "sleep"]
const CALENDAR := "calendar"


## One call's entries in, an Array of {"months_passed": int, "text": String} out.
## Changes neither the entries nor the map.
static func lines(entries: Array, names: UiNames, map: SimMap) -> Array:
	var result := []
	var from := 0
	while from < entries.size():
		var asleep := _after_note(entries, "sleep_began", from)
		result.append_array(_lines_of_runs(entries.slice(from, asleep), names, map))
		var awake := _before_note(entries, "woke", asleep)
		result.append_array(_lines_of_sleep(entries.slice(asleep, awake), names, map))
		from = awake
	return result


# --- Runs ---

static func _lines_of_runs(entries: Array, names: UiNames, map: SimMap) -> Array:
	var result := []
	var from := 0
	while from < entries.size():
		var why: String = entries[from]["why"]
		var to := from + 1
		while to < entries.size() and entries[to]["why"] == why:
			to += 1
		var run := entries.slice(from, to)
		var sentences := _sentences_of(why, run, names, map)
		_add_line(result, run[-1]["months_passed"], "lead." + why, sentences, run, names, map)
		from = to
	return result


static func _sentences_of(why: String, run: Array, names: UiNames, map: SimMap) -> Array[String]:
	match why:
		"income":
			return _income(run, names, map)
		"growth":
			return _growth(run, names, map)
	var sentences := _sentences(run, names, map)
	if why in ROLL_SHOWN_LAST:
		for entry: Dictionary in run:
			if entry["kind"] == "roll":
				sentences.append(names.text("log.rolled", _values(entry, entry, run, names, map)))
				break
	return sentences


## One text for each entry, by the table of keys in P12. Some are empty.
static func _sentences(run: Array, names: UiNames, map: SimMap) -> Array[String]:
	var sentences: Array[String] = []
	var last_roll := {}
	var rolls := 0
	for entry: Dictionary in run:
		if entry["kind"] == "roll":
			last_roll = entry
			rolls += 1
		sentences.append(names.first(
				_keys(entry, last_roll, rolls), _values(entry, last_roll, run, names, map)))
	return sentences


## An Iron entry and the Food entry of the same province after it are one sentence.
static func _income(run: Array, names: UiNames, map: SimMap) -> Array[String]:
	var sentences: Array[String] = []
	var i := 0
	while i < run.size():
		var entry: Dictionary = run[i]
		var next: Dictionary = run[i + 1] if i + 1 < run.size() else {}
		if (entry["what"] == "iron" and next.get("what") == "food"
				and next["province"] == entry["province"]):
			var values := _values(entry, {}, run, names, map)
			values["iron"] = absi(entry["change"])
			values["food"] = absi(next["change"])
			sentences.append(names.text("income.both", values))
			i += 2
		else:
			sentences.append_array(_sentences([entry], names, map))
			i += 1
	return sentences


## The whole growth of a year is one sentence.
static func _growth(run: Array, names: UiNames, map: SimMap) -> Array[String]:
	var items: Array[String] = []
	for entry: Dictionary in run:
		items.append(names.text("growth.item", _values(entry, {}, run, names, map)))
	return [names.text("growth.line", {"list": "; ".join(items)})]


# --- A sleep ---

## The entries between falling asleep and waking. What the years did is added up
## and comes first, all dated to the last moon of the sleep; then the rest.
static func _lines_of_sleep(entries: Array, names: UiNames, map: SimMap) -> Array:
	var last_moon := 0
	var sums := {}  # why to the added-up changes, each by what and province
	var lost := []
	var rest := []
	for entry: Dictionary in entries:
		var why: String = entry["why"]
		if entry["kind"] == "change" and why == CALENDAR:
			last_moon = entry["months_passed"]
		elif entry["kind"] == "change" and why in ADDED_UP_ASLEEP:
			_add_up(sums.get_or_add(why, {}), entry)
		elif entry["kind"] == "note" and entry["what"] == "province_lost":
			lost.append(entry)
		else:
			rest.append(entry)

	var result := []
	for why in ADDED_UP_ASLEEP:
		var run: Array = sums.get(why, {}).values()
		if why == "sleep":
			run.append_array(lost)
		_add_line(result, last_moon, "lead.asleep." + why,
				_sentences(run, names, map), run, names, map)
	result.append_array(_lines_of_runs(rest, names, map))
	return result


static func _add_up(sums: Dictionary, entry: Dictionary) -> void:
	var key := [entry["what"], entry["province"]]
	if not sums.has(key):
		sums[key] = entry.duplicate()  # the log itself stays as it is
		return
	sums[key]["change"] += entry["change"]
	sums[key]["now"] = entry["now"]


## The place after the first such note, or the end.
static func _after_note(entries: Array, what: String, from: int) -> int:
	return mini(_before_note(entries, what, from) + 1, entries.size())


## The place of the first such note, or the end.
static func _before_note(entries: Array, what: String, from: int) -> int:
	for i in range(from, entries.size()):
		if entries[i]["kind"] == "note" and entries[i]["what"] == what:
			return i
	return entries.size()


# --- One line, one entry ---

## Adds the line made of a run's sentences, or nothing if all of them are empty.
static func _add_line(result: Array, months_passed: int, lead: String, sentences: Array[String],
		run: Array, names: UiNames, map: SimMap) -> void:
	var shown := sentences.filter(func(sentence: String) -> bool: return sentence != "")
	if shown.is_empty():
		return
	if names.has(lead):
		shown.push_front(names.text(lead, {"province": _province_name(run[0], run, map)}))
	result.append({"months_passed": months_passed, "text": " ".join(shown)})


## The keys an entry's text may have, first to last. `last_roll` is {} before
## the first roll of the run; `rolls` counts them up to this entry.
static func _keys(entry: Dictionary, last_roll: Dictionary, rolls: int) -> Array[String]:
	var why: String = entry["why"]
	var outcome := ""
	if not last_roll.is_empty():
		outcome = "success" if last_roll["success"] else "failure"
	var keys: Array[String] = []
	match entry["kind"]:
		"roll":
			if rolls > 1:
				keys.append("roll.%s.%d.%s" % [why, rolls, outcome])
			keys.append("roll.%s.%s" % [why, outcome])
			keys.append("roll.%s" % outcome)
		"change":
			var own := "change.%s.%s" % [why, entry["what"]]
			if outcome != "":
				keys.append("%s.%s" % [own, outcome])
			keys.append("%s.%s" % [own, "up" if entry["change"] > 0 else "down"])
			keys.append(own)
			keys.append("change.%s" % entry["what"])
			keys.append("change.lord" if entry["province"] == "" else "change.province")
		"note":
			keys.append("note.%s.%s" % [why, entry["what"]])
			keys.append("note.%s" % entry["what"])
	return keys


static func _values(entry: Dictionary, last_roll: Dictionary, run: Array, names: UiNames,
		map: SimMap) -> Dictionary:
	var values := {"province": _province_name(entry, run, map)}
	if not last_roll.is_empty():
		values["chance"] = last_roll["chance"]
		values["roll"] = last_roll["roll"]
	if entry["kind"] == "change":
		values["change"] = entry["change"]
		values["n"] = entry["change"]  # UiNames leaves out its sign
		values["now"] = entry["now"]
		# Counters have no name, and no text that needs one.
		var term: String = "term.%s" % entry["what"]
		if names.has(term):
			values["name"] = names.text(term)
		if entry["what"] == "grip":
			values["needed"] = map.grip_needed(entry["province"])
	return values


## The entry's own province, or else that of the first entry in the run with one.
static func _province_name(entry: Dictionary, run: Array, map: SimMap) -> String:
	for candidate: Dictionary in [entry] + run:
		if candidate["province"] != "":
			return map.provinces[candidate["province"]]["name"]
	return ""
