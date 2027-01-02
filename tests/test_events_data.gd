extends RefCounted
## The event data and its loader: V1, V25 to V28 and V30 of hub/specs/events.md.
## The tests that play events are in tests/test_events.gd.

const DATA_PATH := "res://assets/data/events.json"

## Written out from E15, E16 and hub/reference/stage-1-events.md, not read from
## the file under test. A choice is [text, check, costs, success, failure]:
## - check is "attribute modifier", or "" for none
## - costs and effects are "what amount" or "what amount target", or "wound"
## - failure is null where there is no check
const EXPECTED := [
	{
		"id": "gates_of_trajan",
		"title": "News from the South",
		"text": "A pedlar says the Bulgarians have broken the Emperor's army in a mountain pass. Armed men are walking home by every road.",
		"checked": "step_4",
		"condition": {"type": "date", "year": 986, "month": 8},
		"choices": [
			["Take in the deserters", "mind 0", ["food 2"], ["iron 4"], ["suspicion 2 home"]],
			["Feed on the stragglers", "", [], ["blood 2", "tether -1"], null],
			["Bar the gate", "", [], [], null],
		],
	},
	{
		"id": "first_death",
		"title": "The First One",
		"text": "They weigh less than you expected. Someone will come looking by morning.",
		"checked": "any",
		"condition": {"type": "killed", "at_least": 1},
		"choices": [
			["Bury them with the proper words", "soul 0", [], ["tether 1"], ["suspicion 1 that_province"]],
			["Leave them for the wolves", "mind 10", [], ["suspicion -1 that_province"], ["suspicion 1 that_province"]],
			["Leave them where they will be found", "", [], ["grip 1 that_province", "suspicion 2 that_province"], null],
		],
	},
	{
		"id": "second_province",
		"title": "A Second Hearth",
		"text": "The headmen come together, which they have never done, to ask what you will want from them.",
		"checked": "any",
		"condition": {"type": "held", "at_least": 2},
		"choices": [
			["Ask for iron", "", [], ["iron 4"], null],
			["Ask for grain", "", [], ["food 4"], null],
			["Ask for nothing", "", [], ["suspicion -1 every_held"], null],
		],
	},
	{
		"id": "the_priest",
		"title": "The Priest at the Door",
		"text": "A priest has walked up from the valley alone. He asks whether you were baptised, and when.",
		"checked": "any",
		"condition": {"type": "suspicion", "at_least": 5},
		"choices": [
			["Answer him truthfully", "soul -10", [], ["suspicion -3 highest_suspicion", "tether 1"], ["suspicion 2 highest_suspicion"]],
			["Give to his church", "", ["food 3"], ["suspicion -2 highest_suspicion"], null],
			["See that he does not walk down again", "", [], ["blood 2", "tether -1", "suspicion 1 highest_suspicion"], null],
		],
	},
	{
		"id": "the_steward",
		"title": "The Steward Asks",
		"text": "Your steward has grown old in your service. You had not noticed until tonight.",
		"checked": "any",
		"condition": {"type": "value", "name": "iron", "at_least": 10},
		"choices": [
			["Let them rest, with land", "", ["iron 3"], ["tether 1"], null],
			["Keep them working", "", [], ["iron 2"], null],
			["Give them a little of your blood", "", ["blood 1"], ["mind 1"], null],
		],
	},
	{
		"id": "mirror_night",
		"title": "No One You Know",
		"text": "You try to recall your mother's face and find you have been picturing a stranger.",
		"checked": "any",
		"condition": {"type": "value", "name": "tether", "at_most": 4},
		"choices": [
			["Sit with it until dawn is close", "soul 0", [], ["tether 1"], []],
			["Let her go", "", [], ["body 1", "tether -1"], null],
			["Have someone paint her as you describe", "", ["iron 3"], ["tether 1"], null],
		],
	},
	{
		"id": "the_starving",
		"title": "What Hunger Says",
		"text": "The whole house can hear you walking.",
		"checked": "step_7",
		"condition": {"type": "value", "name": "starving_moons", "at_least": 1},
		"choices": [
			["Drink from the livestock", "", ["food 2"], ["blood 1"], null],
			["Drink from a servant who offers", "mind 0", [], ["blood 2"], ["blood 2", "tether -1"]],
			["Endure", "soul 0", [], ["soul 1"], ["tether -1"]],
		],
	},
	{
		"id": "pecheneg_riders",
		"title": "Riders from the East",
		"text": "Pecheneg horsemen are camped on your border. They want tribute, or a reason to leave.",
		"checked": "any",
		"condition": {"type": "held", "at_least": 3},
		"choices": [
			["Pay them", "", ["iron 5"], [], null],
			["Walk into their camp at night", "body 0", [], ["blood 3", "suspicion -1 every_held"], ["wound"]],
			["Let them take what they want", "", [], ["grip -1 weakest_held", "people -15 weakest_held"], null],
		],
	},
	{
		"id": "waking_strange",
		"title": "A Change of Voices",
		"text": "The people below still say your name, but they say it wrong.",
		"checked": "any",
		"condition": {"type": "slept", "at_least": 12},
		"choices": [
			["Learn how they speak now", "", [], ["mind 1"], null],
			["Correct them", "body 10", [], ["grip 1 every_held"], ["suspicion 1 every_held"]],
			["Listen a while before you go down", "", [], ["suspicion -2 every_held"], null],
		],
	},
	{
		"id": "the_rival",
		"title": "A Letter Without a Seal",
		"text": "It is addressed to you by the name you had when you were alive. It says only: these were mine.",
		"checked": "any",
		"condition": {"type": "held", "at_least": 4},
		"choices": [
			["Burn it", "", [], [], null],
			["Answer it", "mind -10", [], ["iron 5", "food 5"], ["grip -2 weakest_held"]],
			["Hang it where visitors will see", "soul 0", [], ["grip 1 every_held"], ["suspicion 1 every_held"]],
		],
	},
]

const ENDINGS_IN_1036 := {
	"ending_demesne": "From the mountains to the river, every hearth is lit by your leave. You are not finished. You have only stopped being hungry.",
	"ending_time": "Thirty-six moons. You know the names of their children now, and which of them will be buried by the time you learn the next.",
	"ending_destroyed": "They were afraid of you, and they came anyway. You had forgotten people could do that.",
	"ending_sleep": "You close your eyes in the year 1036. When you open them there is a road through your hall, and lights on it that are not fire.",
}

const TEST_GRANARY := """{
	"id": "test_granary",
	"title": "A Full Granary",
	"text": "There is more grain than the hall can eat.",
	"checked": "any",
	"condition": {"type": "value", "name": "food", "at_least": 6},
	"choices": [
		{
			"text": "Feast the village",
			"costs": [{"what": "food", "amount": 4}],
			"success": [{"type": "change_province", "what": "suspicion", "target": "every_held", "amount": -1}]
		},
		{
			"text": "Sell it",
			"check": {"attribute": "mind", "modifier": 5},
			"success": [{"type": "change", "what": "iron", "amount": 3}],
			"failure": [{"type": "change_province", "what": "suspicion", "target": "highest_suspicion", "amount": 1}]
		},
		{"text": "Keep it", "success": []}
	]
}"""

## In a broken value: take the key away instead of changing it.
const REMOVE := "<remove>"

## One thing broken in the real data, and the lines it must give, without
## "events.json: " in front. A case is [path, new value, line, line...].
const BROKEN := [
	# Shape: a required key is missing.
	[["events"], REMOVE, '"events" is missing'],
	[["endings"], REMOVE, '"endings" is missing'],
	[["events", 3, "id"], REMOVE, 'events[3]: "id" is missing'],
	[["events", 3, "title"], REMOVE, 'events[3] (the_priest): "title" is missing'],
	[["events", 3, "text"], REMOVE, 'events[3] (the_priest): "text" is missing'],
	[["events", 3, "checked"], REMOVE, 'events[3] (the_priest): "checked" is missing'],
	[["events", 3, "condition"], REMOVE, 'events[3] (the_priest): "condition" is missing'],
	[["events", 3, "choices"], REMOVE, 'events[3] (the_priest): "choices" is missing'],
	[["events", 3, "condition", "type"], REMOVE, 'events[3] (the_priest).condition: "type" is missing'],
	[["events", 3, "condition", "at_least"], REMOVE, 'events[3] (the_priest).condition: "at_least" is missing'],
	[["events", 0, "condition", "year"], REMOVE, 'events[0] (gates_of_trajan).condition: "year" is missing'],
	[["events", 0, "condition", "month"], REMOVE, 'events[0] (gates_of_trajan).condition: "month" is missing'],
	[["events", 4, "condition", "name"], REMOVE, 'events[4] (the_steward).condition: "name" is missing'],
	[["events", 3, "choices", 1, "text"], REMOVE, 'events[3] (the_priest).choices[1]: "text" is missing'],
	[["events", 3, "choices", 1, "success"], REMOVE, 'events[3] (the_priest).choices[1]: "success" is missing'],
	[["events", 3, "choices", 0, "check", "attribute"], REMOVE, 'events[3] (the_priest).choices[0].check: "attribute" is missing'],
	[["events", 3, "choices", 0, "check", "modifier"], REMOVE, 'events[3] (the_priest).choices[0].check: "modifier" is missing'],
	[["events", 3, "choices", 1, "costs", 0, "what"], REMOVE, 'events[3] (the_priest).choices[1].costs[0]: "what" is missing'],
	[["events", 3, "choices", 1, "costs", 0, "amount"], REMOVE, 'events[3] (the_priest).choices[1].costs[0]: "amount" is missing'],
	[["events", 3, "choices", 0, "success", 0, "type"], REMOVE, 'events[3] (the_priest).choices[0].success[0]: "type" is missing'],
	[["events", 3, "choices", 0, "success", 0, "what"], REMOVE, 'events[3] (the_priest).choices[0].success[0]: "what" is missing'],
	[["events", 3, "choices", 0, "success", 0, "target"], REMOVE, 'events[3] (the_priest).choices[0].success[0]: "target" is missing'],
	[["events", 3, "choices", 0, "success", 1, "amount"], REMOVE, 'events[3] (the_priest).choices[0].success[1]: "amount" is missing'],
	# Shape: a value has the wrong type.
	[[], [], 'is not an object'],
	[["events"], {}, 'events: is not an array'],
	[["endings"], [], 'endings: is not an object'],
	[["events", 3], "x", 'events[3]: is not an object'],
	[["events", 3, "id"], 3, 'events[3].id: is not a string'],
	[["events", 3, "title"], 3, 'events[3] (the_priest).title: is not a string'],
	[["events", 3, "text"], null, 'events[3] (the_priest).text: is not a string'],
	[["events", 3, "checked"], true, 'events[3] (the_priest).checked: is not a string'],
	[["events", 3, "condition"], [], 'events[3] (the_priest).condition: is not an object'],
	[["events", 3, "condition", "type"], 1, 'events[3] (the_priest).condition.type: is not a string'],
	[["events", 3, "condition", "at_least"], "5", 'events[3] (the_priest).condition.at_least: is not a number'],
	[["events", 3, "choices"], {}, 'events[3] (the_priest).choices: is not an array'],
	[["events", 3, "choices", 1], [], 'events[3] (the_priest).choices[1]: is not an object'],
	[["events", 3, "choices", 1, "text"], [], 'events[3] (the_priest).choices[1].text: is not a string'],
	[["events", 3, "choices", 0, "check"], "soul", 'events[3] (the_priest).choices[0].check: is not an object'],
	[["events", 3, "choices", 0, "check", "modifier"], true, 'events[3] (the_priest).choices[0].check.modifier: is not a number'],
	[["events", 3, "choices", 1, "costs"], {}, 'events[3] (the_priest).choices[1].costs: is not an array'],
	[["events", 3, "choices", 1, "costs", 0], 3, 'events[3] (the_priest).choices[1].costs[0]: is not an object'],
	[["events", 3, "choices", 1, "success"], {}, 'events[3] (the_priest).choices[1].success: is not an array'],
	[["events", 3, "choices", 0, "failure"], null, 'events[3] (the_priest).choices[0].failure: is not an array'],
	[["events", 3, "choices", 0, "failure", 0], "wound", 'events[3] (the_priest).choices[0].failure[0]: is not an object'],
	[["endings", "ending_time"], 36, 'endings.ending_time: is not a string'],
	# Shape: a key that does not belong.
	[["version"], 1, 'the key "version" is not one of events, endings'],
	[["events", 3, "titel"], "x", 'events[3] (the_priest): the key "titel" is not one of id, title, text, checked, condition, choices'],
	[["events", 3, "condition", "at_most"], 9, 'events[3] (the_priest).condition: the key "at_most" is not one of type, at_least'],
	[["events", 3, "choices", 2, "cost"], [], 'events[3] (the_priest).choices[2]: the key "cost" is not one of text, success, check, costs, failure'],
	[["events", 3, "choices", 0, "check", "bonus"], 1, 'events[3] (the_priest).choices[0].check: the key "bonus" is not one of attribute, modifier'],
	[["events", 3, "choices", 1, "costs", 0, "type"], "x", 'events[3] (the_priest).choices[1].costs[0]: the key "type" is not one of what, amount'],
	[["events", 3, "choices", 0, "success", 1, "target"], "home", 'events[3] (the_priest).choices[0].success[1]: the key "target" is not one of type, what, amount'],
	[["events", 7, "choices", 1, "failure", 0, "amount"], 1, 'events[7] (pecheneg_riders).choices[1].failure[0]: the key "amount" is not one of type'],
	# Shape: an unknown word.
	[["events", 3, "checked"], "step_5", 'events[3] (the_priest).checked: "step_5" is not one of any, step_7, step_4'],
	[["events", 3, "condition", "type"], "suspicon", 'events[3] (the_priest).condition.type: "suspicon" is not one of date, killed, held, suspicion, value, slept'],
	[["events", 4, "condition", "name"], "grip", 'events[4] (the_steward).condition.name: "grip" is not one of body, mind, soul, blood, tether, starving_moons, iron, food'],
	[["events", 3, "choices", 0, "check", "attribute"], "souls", 'events[3] (the_priest).choices[0].check.attribute: "souls" is not one of body, mind, soul'],
	[["events", 3, "choices", 1, "costs", 0, "what"], "tether", 'events[3] (the_priest).choices[1].costs[0].what: "tether" is not one of iron, food, blood'],
	[["events", 3, "choices", 0, "success", 1, "type"], "add", 'events[3] (the_priest).choices[0].success[1].type: "add" is not one of change, change_province, wound'],
	[["events", 3, "choices", 0, "success", 1, "what"], "grip", 'events[3] (the_priest).choices[0].success[1].what: "grip" is not one of body, mind, soul, blood, tether, iron, food'],
	[["events", 3, "choices", 0, "success", 0, "what"], "iron", 'events[3] (the_priest).choices[0].success[0].what: "iron" is not one of grip, suspicion, people'],
	[["events", 3, "choices", 0, "success", 0, "target"], "severin", 'events[3] (the_priest).choices[0].success[0].target: "severin" is not one of that_province, home, highest_suspicion, every_held, weakest_held'],
	# Numbers.
	[["events", 0, "condition", "year"], 986.5, 'events[0] (gates_of_trajan).condition.year: 986.5 is not a whole number'],
	[["events", 3, "condition", "at_least"], 4.5, 'events[3] (the_priest).condition.at_least: 4.5 is not a whole number'],
	[["events", 3, "choices", 0, "check", "modifier"], 0.5, 'events[3] (the_priest).choices[0].check.modifier: 0.5 is not a whole number'],
	[["events", 3, "choices", 1, "costs", 0, "amount"], 1.5, 'events[3] (the_priest).choices[1].costs[0].amount: 1.5 is not a whole number'],
	[["events", 3, "choices", 0, "success", 1, "amount"], 1.5, 'events[3] (the_priest).choices[0].success[1].amount: 1.5 is not a whole number'],
	[["events", 3, "choices", 0, "success", 1, "amount"], 0, 'events[3] (the_priest).choices[0].success[1].amount: must not be 0'],
	[["events", 3, "choices", 1, "costs", 0, "amount"], 0, 'events[3] (the_priest).choices[1].costs[0].amount: 0 is below 1'],
	[["events", 3, "condition", "at_least"], 0, 'events[3] (the_priest).condition.at_least: 0 is below 1'],
	[["events", 5, "condition", "at_most"], -1, 'events[5] (mirror_night).condition.at_most: -1 is below 0'],
	[["events", 0, "condition", "month"], 0, 'events[0] (gates_of_trajan).condition.month: 0 is not from 1 to 12'],
	[["events", 0, "condition", "month"], 13, 'events[0] (gates_of_trajan).condition.month: 13 is not from 1 to 12'],
	# Ids.
	[["events", 3, "id"], "first_death", 'events[3] (first_death).id: "first_death" is already the id of events[1]'],
	[["events", 3, "id"], "The_priest", 'events[3].id: "The_priest" is not lower-case letters, digits and _, starting with a letter'],
	[["events", 3, "id"], "3_priests", 'events[3].id: "3_priests" is not lower-case letters, digits and _, starting with a letter'],
	[["events", 3, "id"], "the priest", 'events[3].id: "the priest" is not lower-case letters, digits and _, starting with a letter'],
	[["events", 3, "id"], "the_priest\n", 'events[3].id: "the_priest\\n" is not lower-case letters, digits and _, starting with a letter'],
	[["events", 3, "id"], "", 'events[3].id: "" is not lower-case letters, digits and _, starting with a letter'],
	# Pairs.
	[["events", 0, "checked"], "any", 'events[0] (gates_of_trajan).checked: must be "step_4" for the condition date'],
	[["events", 3, "checked"], "step_4", 'events[3] (the_priest).checked: "step_4" is only for the condition date'],
	[["events", 4, "condition", "at_most"], 12, 'events[4] (the_steward).condition: must have exactly one of at_least, at_most'],
	[["events", 4, "condition", "at_least"], REMOVE, 'events[4] (the_steward).condition: must have exactly one of at_least, at_most'],
	[["events", 3, "choices", 0, "check"], REMOVE, 'events[3] (the_priest).choices[0]: has failure without check'],
	[["events", 3, "choices", 0, "failure"], REMOVE, 'events[3] (the_priest).choices[0]: has check without failure'],
	[["events", 3, "choices", 0, "success", 0, "target"], "that_province", 'events[3] (the_priest).choices[0].success[0].target: "that_province" is only for the condition killed'],
	# Choices.
	[["events", 3, "choices", 2], REMOVE, 'events[3] (the_priest).choices: has 2 choices, not exactly 3'],
	[["events", 3, "choices", 3], {"text": "x", "success": []}, 'events[3] (the_priest).choices: has 4 choices, not exactly 3'],
	[["events", 3, "choices"], [], 'events[3] (the_priest).choices: has 0 choices, not exactly 3'],
	[["events", 4, "choices", 1, "costs"], [{"what": "food", "amount": 1}], 'events[4] (the_steward).choices: has no choice without a cost'],
	[["events", 3, "choices", 1, "costs", 1], {"what": "food", "amount": 1}, 'events[3] (the_priest).choices[1].costs[1].what: "food" is in the costs twice'],
	# Texts.
	[["events", 3, "title"], "", 'events[3] (the_priest).title: is empty'],
	[["events", 3, "text"], " ", 'events[3] (the_priest).text: is empty'],
	[["events", 3, "choices", 1, "text"], "", 'events[3] (the_priest).choices[1].text: is empty'],
	[["endings", "ending_time"], "", 'endings.ending_time: is empty'],
	[["events", 3, "title"], "A {", 'events[3] (the_priest).title: has { or } in it'],
	[["events", 3, "text"], "In {year}", 'events[3] (the_priest).text: has { or } in it'],
	[["events", 3, "choices", 1, "text"], "A }", 'events[3] (the_priest).choices[1].text: has { or } in it'],
	[["endings", "ending_sleep"], "In {yaer}", 'endings.ending_sleep: has a brace other than in {year}'],
	[["endings", "ending_sleep"], "In {{year}}", 'endings.ending_sleep: has a brace other than in {year}'],
	# Endings.
	[["endings", "ending_demesne"], REMOVE, 'endings: "ending_demesne" is missing'],
	[["endings", "ending_time"], REMOVE, 'endings: "ending_time" is missing'],
	[["endings", "ending_destroyed"], REMOVE, 'endings: "ending_destroyed" is missing'],
	[["endings", "ending_sleep"], REMOVE, 'endings: "ending_sleep" is missing'],
	[["endings", "ending_victory"], "x", 'endings: the key "ending_victory" is not one of ending_demesne, ending_time, ending_destroyed, ending_sleep'],
	# Several problems from one change are all reported.
	[["events", 3, "condition"], {"type": "suspicon", "at_leest": 5},
		'events[3] (the_priest).condition.type: "suspicon" is not one of date, killed, held, suspicion, value, slept',
		'events[3] (the_priest).condition: the key "at_leest" is not one of type, at_least, at_most, year, month, name'],
]

## Every id E13 reserves, written out from time-and-moon.md.
const RESERVED := [
	"hunt_gentle", "hunt_kill", "study", "meditate", "bind_fear", "bind_bargain",
	"bind_awe", "fortify", "bounty", "stillness", "wait", "hunters", "moon_end",
	"income", "rumour", "calendar", "fading", "growth", "sleep", "waking", "new_moon",
]


# --- V1 ---


func test_v1_real_file_loads() -> String:
	var events := SimEvents.new()
	var errors := events.load_file(DATA_PATH)
	if not errors.is_empty() or not events.errors.is_empty():
		return "unexpected errors: %s" % [errors]
	var ids := events._events.map(func(entry): return entry["id"])
	var expected_ids := EXPECTED.map(func(entry): return entry["id"])
	return "" if ids == expected_ids else "ids or order are %s" % [ids]


func test_v1_every_event_is_as_specified() -> String:
	var events := _loaded()
	for row in EXPECTED:
		var expected: Dictionary = row.duplicate(true)
		expected["choices"] = row["choices"].map(_expand_choice)
		var got := events.event(row["id"])
		if got != expected:
			return "%s is\n%s\nexpected\n%s" % [row["id"], got, expected]
	return ""


func test_numbers_become_ints() -> String:
	return _find_float(_loaded()._events, "events")


# --- V25 ---


func test_v25_ending_texts() -> String:
	var events := _loaded()
	for id in ENDINGS_IN_1036:
		var text := events.ending_text(id, 1036)
		if text != ENDINGS_IN_1036[id]:
			return "%s is: %s" % [id, text]
		if text.contains("{"):
			return "%s still has a brace" % id
	return "" if events.ending_text("ending_sleep", 986).contains("in the year 986.") else "the year is not filled in"


# --- V26 ---


func test_v26_each_problem_is_reported() -> String:
	for case in BROKEN:
		var text := JSON.stringify(_broken(_real_data(), case[0], case[1]))
		var expected: Array = case.slice(2).map(func(line): return "events.json: " + line)
		var message := _expect_refused(text, expected)
		if message != "":
			return "%s: %s" % [case[0], message]
	return ""


func test_v26_reserved_ids() -> String:
	for id in RESERVED:
		var text := JSON.stringify(_broken(_real_data(), ["events", 3, "id"], id))
		var message := _expect_refused(text, ["events.json: events[3] (%s).id: \"%s\" is already used by the log" % [id, id]])
		if message != "":
			return message
	return ""


func test_v26_number_too_large_to_be_whole() -> String:
	var text := FileAccess.get_file_as_string(DATA_PATH).replace("\"year\": 986", "\"year\": 1e300")
	var events := _loaded()
	var errors := events.load_text(text)
	if errors.size() != 1 or not errors[0].begins_with("events.json: events[0] (gates_of_trajan).condition.year: "):
		return "errors are %s" % [errors]
	return _nothing_kept(events)


func test_v26_not_json() -> String:
	var lines := FileAccess.get_file_as_string(DATA_PATH).split("\n")
	lines[40] = "oops"
	for case in [["\n".join(lines), "events.json: line 41: "], ["", "events.json: line "], ["hello", "events.json: line 1: "]]:
		var events := _loaded()
		var errors := events.load_text(case[0])
		if errors.size() != 1 or not errors[0].begins_with(case[1]) or errors[0].ends_with(": "):
			return "expected one line starting '%s', got %s" % [case[1], errors]
		var message := _nothing_kept(events)
		if message != "":
			return message
	return ""


# --- V27 (`new_game` comes with the engine) ---


func test_v27_two_mistakes_give_two_errors() -> String:
	var data: Variant = _broken(_real_data(), ["events", 1, "title"], "")
	data = _broken(data, ["events", 8, "condition", "at_least"], 0)
	return _expect_refused(JSON.stringify(data), [
		"events.json: events[1] (first_death).title: is empty",
		"events.json: events[8] (waking_strange).condition.at_least: 0 is below 1",
	])


# --- V28 ---


func test_v28_missing_file() -> String:
	print("  (the next error line is expected)")
	var events := _loaded()
	var errors := events.load_file("res://assets/data/no_such_folder/events.json")
	if errors != ["events.json: cannot be opened"] or events.errors != errors:
		return "errors are %s" % [errors]
	return _nothing_kept(events)


# --- V30 ---


func test_v30_no_event_in_the_scripts() -> String:
	var words := []
	for row in EXPECTED:
		words.append_array([row["id"], row["title"], row["text"]])
		for choice in row["choices"]:
			words.append(choice[0])
	var paths := _files_in("res://scripts")
	if not "res://scripts/sim/events.gd" in paths:
		return "the scripts were not found: %s" % [paths]
	for path in paths:
		var source := FileAccess.get_file_as_string(path)
		for word in words:
			if source.contains(word):
				return "%s contains '%s'" % [path, word]
	return ""


# --- An event added with data alone, and copies ---


func test_an_event_can_be_added_with_data_alone() -> String:
	var data := _real_data()
	data["events"].append(JSON.parse_string(TEST_GRANARY))
	var events := SimEvents.new()
	var errors := events.load_text(JSON.stringify(data))
	if not errors.is_empty():
		return "unexpected errors: %s" % [errors]
	var title = events.event("test_granary").get("title")
	return "" if title == "A Full Granary" else "title is %s" % title


func test_event_returns_a_copy() -> String:
	var events := _loaded()
	var first := events.event("the_priest")
	var before := first.duplicate(true)
	first["title"] = "changed"
	first["condition"]["at_least"] = 99
	first["choices"][0]["success"][0]["amount"] = 99
	first["choices"].remove_at(2)
	return "" if events.event("the_priest") == before else "the change reached the kept data"


func test_unknown_ids_give_nothing() -> String:
	var events := _loaded()
	if events.event("no_such_event") != {}:
		return "an unknown event is not {}"
	return "" if events.ending_text("no_such_ending", 986) == "" else "an unknown ending is not empty"


func test_a_good_load_clears_old_errors() -> String:
	var events := SimEvents.new()
	events.load_text("{}")
	if events.errors.size() != 2:
		return "expected two missing keys, got %s" % [events.errors]
	events.load_text(FileAccess.get_file_as_string(DATA_PATH))
	return "" if events.errors.is_empty() and events._events.size() == 10 else "errors are %s" % [events.errors]


# --- Helpers ---


func _loaded() -> SimEvents:
	var events := SimEvents.new()
	events.load_file(DATA_PATH)
	return events


func _real_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


## Sets or removes the value at `path`. An index just past the end appends.
func _broken(data: Variant, path: Array, value: Variant) -> Variant:
	if path.is_empty():
		return value
	var parent: Variant = data
	for key in path.slice(0, -1):
		parent = parent[key]
	var last: Variant = path[-1]
	if value is String and value == REMOVE:
		if parent is Array:
			parent.remove_at(last)
		else:
			parent.erase(last)
	elif parent is Array and last == parent.size():
		parent.append(value)
	else:
		parent[last] = value
	return data


## Loads over good data, so that anything left from before would show.
func _expect_refused(text: String, expected: Array) -> String:
	var events := _loaded()
	var errors := events.load_text(text)
	if errors != expected or events.errors != expected:
		return "errors are\n%s\nexpected\n%s" % ["\n".join(errors), "\n".join(expected)]
	return _nothing_kept(events)


func _nothing_kept(events: SimEvents) -> String:
	if not events._events.is_empty():
		return "events were kept"
	for row in EXPECTED:
		if events.event(row["id"]) != {}:
			return "%s was kept" % row["id"]
	for id in ENDINGS_IN_1036:
		if events.ending_text(id, 1036) != "":
			return "%s was kept" % id
	return ""


func _expand_choice(row: Array) -> Dictionary:
	var choice := {"text": row[0], "success": row[3].map(_expand_effect)}
	if row[1] != "":
		var check: PackedStringArray = row[1].split(" ")
		choice["check"] = {"attribute": check[0], "modifier": int(check[1])}
		choice["failure"] = row[4].map(_expand_effect)
	if not row[2].is_empty():
		choice["costs"] = row[2].map(func(cost):
			return {"what": cost.split(" ")[0], "amount": int(cost.split(" ")[1])})
	return choice


func _expand_effect(words: String) -> Dictionary:
	var parts := words.split(" ")
	if parts.size() == 1:
		return {"type": words}
	if parts.size() == 2:
		return {"type": "change", "what": parts[0], "amount": int(parts[1])}
	return {"type": "change_province", "what": parts[0], "target": parts[2], "amount": int(parts[1])}


func _find_float(value: Variant, at: String) -> String:
	if value is float:
		return "%s is a float" % at
	if value is Array or value is Dictionary:
		for key in (value if value is Dictionary else range(value.size())):
			var message := _find_float(value[key], "%s.%s" % [at, key])
			if message != "":
				return message
	return ""


func _files_in(folder: String) -> Array:
	var paths := []
	for file in DirAccess.get_files_at(folder):
		paths.append(folder + "/" + file)
	for sub in DirAccess.get_directories_at(folder):
		paths.append_array(_files_in(folder + "/" + sub))
	return paths
