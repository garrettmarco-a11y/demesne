extends RefCounted
## The log in words: C8 and C9 of hub/specs/play-screen.md, and its rules for a
## long sleep. The entries are written out in the form of time-and-moon.md R20,
## and the lines are copied from the specs, not read from names.json.

const SCRIPT_PATH := "res://scripts/ui/ui_log.gd"
## ț is U+021B, ș is U+0219.
const MEHEDINTI := "Mehedin\u021Bi"
const STILLNESS := "Nemi\u0219carea (the Stillness)"

const LOST := "is no longer yours. It pays nothing until you hold it again."


# --- Hunting ---

func test_c8_a_failed_hunt() -> String:
	for why: String in ["hunt_gentle", "hunt_kill"]:
		var message := _one([
			_change("actions_left", -1, 2, why),
			_roll(65, 66, why, "severin"),
			_change("suspicion", 1, 1, why, "severin"),
		], "Your prey gets away and talks. Suspicion in Severin +1, now 1. Rolled 66, needed 65 or less.")
		if message != "":
			return "%s: %s" % [why, message]
	return ""


func test_c8_a_gentle_hunt() -> String:
	return _one([
		_change("actions_left", -1, 2, "hunt_gentle"),
		_roll(65, 40, "hunt_gentle", "severin"),
		_change("blood", 1, 3, "hunt_gentle"),
	], "You feed gently in Severin. Blood +1, now 3. Rolled 40, needed 65 or less.")


func test_a_gentle_hunt_with_blood_full() -> String:
	return _one([
		_change("actions_left", -1, 2, "hunt_gentle"),
		_roll(65, 65, "hunt_gentle", "gorj"),
	], "You feed gently in Gorj. Rolled 65, needed 65 or less.")


func test_a_killing_at_tether_4_that_costs_tether() -> String:
	return _one(_killing() + [
		_roll(25, 25, "hunt_kill"),
		_change("tether", -1, 3, "hunt_kill"),
	], "You feed to the death in Severin. Blood +3, now 5. Someone is missed. "
		+ "Suspicion in Severin +2, now 2. The one you fed on is dead. People in Severin -1, now 99. "
		+ "You have taken a life. Tether -1, now 3. Rolled 40, needed 65 or less.")


func test_a_killing_at_tether_4_that_costs_none() -> String:
	return _one(_killing() + [_roll(25, 26, "hunt_kill")],
		"You feed to the death in Severin. Blood +3, now 5. Someone is missed. "
		+ "Suspicion in Severin +2, now 2. The one you fed on is dead. People in Severin -1, now 99. "
		+ "You have taken a life and feel little. Rolled 40, needed 65 or less.")


# --- The lord's other actions ---

func test_c8_study() -> String:
	var attributes := {"body": "Body", "mind": "Mind", "soul": "Soul"}
	for what: String in attributes:
		var message := _one([
			_change("actions_left", -1, 2, "study"),
			_roll(60, 60, "study"),
			_change(what, 1, 6, "study"),
		], "Your study of %s bears fruit. %s +1, now 6. Rolled 60, needed 60 or less."
				% [attributes[what], attributes[what]])
		if message != "":
			return message
	return _one([_change("actions_left", -1, 2, "study"), _roll(60, 61, "study")],
		"You study and learn nothing new. Rolled 61, needed 60 or less.")


func test_c8_meditation() -> String:
	return _first_fault([
		_one([
			_change("actions_left", -1, 2, "meditate"),
			_roll(75, 75, "meditate"),
			_change("tether", 1, 7, "meditate"),
		], "You sit in silence and remember who you were. Tether +1, now 7. "
			+ "Rolled 75, needed 75 or less."),
		_one([_change("actions_left", -1, 2, "meditate"), _roll(75, 76, "meditate")],
			"You sit in silence and nothing comes. Rolled 76, needed 75 or less."),
	])


func test_c8_waiting_and_lying_down() -> String:
	return _first_fault([
		_one([_change("actions_left", -1, 2, "wait")], "You wait and do nothing."),
		_one([_change("actions_left", -2, 0, "stillness")], "You make ready to sleep."),
	])


func test_c8_fortify_and_bounty() -> String:
	return _first_fault([
		_one([
			_change("actions_left", -1, 2, "fortify"),
			_change("iron", -6, 1, "fortify"),
			_change("fortification", 1, 1, "fortify"),
		], "You fortify the hall. Iron -6, now 1. Fortification +1, now 1."),
		_one([
			_change("actions_left", -1, 2, "bounty"),
			_change("food", -3, 0, "bounty"),
			_change("suspicion", -3, 4, "bounty", "gorj"),
		], "You give bounty in Gorj. Food -3, now 0. Suspicion -3, now 4."),
	])


# --- Binding ---

func test_c8_binding_by_fear() -> String:
	return _first_fault([
		_one([
			_change("actions_left", -1, 2, "bind_fear"),
			_roll(35, 35, "bind_fear", "mehedinti"),
			_change("suspicion", 2, 2, "bind_fear", "mehedinti"),
			_change("grip", 2, 2, "bind_fear", "mehedinti"),
		], MEHEDINTI + " bends to fear. Rolled 35, needed 35 or less. "
			+ "Suspicion in " + MEHEDINTI + " +2, now 2: you ruled by fear. "
			+ "Grip on " + MEHEDINTI + " +2, now 2 (7 needed): bound by fear."),
		_one([
			_change("actions_left", -1, 2, "bind_fear"),
			_roll(35, 36, "bind_fear", "mehedinti"),
			_change("suspicion", 2, 2, "bind_fear", "mehedinti"),
		], MEHEDINTI + " does not bend to fear. Rolled 36, needed 35 or less. "
			+ "Suspicion in " + MEHEDINTI + " +2, now 2: you ruled by fear."),
	])


func test_c8_binding_by_bargain() -> String:
	return _first_fault([
		_one([
			_change("actions_left", -1, 2, "bind_bargain"),
			_change("iron", -2, 1, "bind_bargain"),
			_roll(40, 12, "bind_bargain", "dolj"),
			_change("grip", 1, 5, "bind_bargain", "dolj"),
			_note("province_gained", "bind_bargain", "dolj"),
		], "Iron -2: offered to Dolj in bargain. Dolj takes your bargain. Rolled 12, needed 40 or less. "
			+ "Grip on Dolj +1, now 5 (5 needed): bound by bargain. Dolj is yours."),
		_one([
			_change("actions_left", -1, 2, "bind_bargain"),
			_change("food", -2, 0, "bind_bargain"),
			_roll(40, 41, "bind_bargain", "dolj"),
		], "Food -2: offered to Dolj in bargain. Dolj keeps your gift and promises nothing. "
			+ "Rolled 41, needed 40 or less."),
	])


func test_c8_binding_by_awe() -> String:
	return _first_fault([
		_one([
			_change("actions_left", -1, 2, "bind_awe"),
			_change("blood", -1, 1, "bind_awe"),
			_roll(30, 7, "bind_awe", "gorj"),
			_change("grip", 2, 4, "bind_awe", "gorj"),
		], "Blood -1: spent to awe Gorj. Gorj kneels in awe. Rolled 7, needed 30 or less. "
			+ "Grip on Gorj +2, now 4 (9 needed): bound by awe."),
		_one([
			_change("actions_left", -1, 2, "bind_awe"),
			_change("blood", -1, 1, "bind_awe"),
			_roll(30, 31, "bind_awe", "gorj"),
			_change("suspicion", 1, 1, "bind_awe", "gorj"),
		], "Blood -1: spent to awe Gorj. Gorj is not awed. Rolled 31, needed 30 or less. "
			+ "Suspicion in Gorj +1, now 1: they saw what you are."),
	])


# --- The end of a moon ---

func test_c8_hunger() -> String:
	return _first_fault([
		_one([
			_change("blood", -1, 1, "moon_end"),
			_change("starving_moons", -2, 0, "moon_end"),
		], "Another moon passes and you grow hungrier. Blood -1, now 1. "
			+ "You are no longer Starving. Starving moons -2, now 0."),
		_one([
			_change("blood", -1, 0, "moon_end"),
			_change("starving_moons", 1, 1, "moon_end"),
			_roll(10, 10, "moon_end"),
			_change("tether", -1, 6, "moon_end"),
		], "Another moon passes and you grow hungrier. Blood -1, now 0. "
			+ "You end the moon Starving. Starving moons +1, now 1. "
			+ "Hunger wears at you. Tether -1, now 6."),
		_one([_change("starving_moons", 1, 2, "moon_end"), _roll(10, 11, "moon_end")],
			"You end the moon Starving. Starving moons +1, now 2."),
	])


func test_c8_income() -> String:
	return _first_fault([
		_one([_change("iron", 3, 3, "income", "severin")], "Severin pays 3 Iron."),
		# List order. The Iron of Severin is not joined with anything.
		_one([
			_change("food", 1, 1, "income", "dolj"),
			_change("iron", 1, 1, "income", "mehedinti"),
			_change("food", 1, 2, "income", "mehedinti"),
			_change("iron", 3, 4, "income", "severin"),
		], "Dolj pays 1 Food. " + MEHEDINTI + " pays 1 Iron and 1 Food. Severin pays 3 Iron."),
		# Iron and then Food, but of two provinces.
		_one([
			_change("iron", 2, 2, "income", "gorj"),
			_change("food", 1, 1, "income", "olt"),
		], "Gorj pays 2 Iron. Olt pays 1 Food."),
	])


func test_c8_rumour() -> String:
	return _first_fault([
		# Each rumour has the numbers of its own roll.
		_one([
			_roll(30, 7, "rumour", "dolj"),
			_change("suspicion", 1, 10, "rumour", "dolj"),
			_roll(30, 60, "rumour", "mehedinti"),
			_roll(30, 30, "rumour", "severin"),
			_change("suspicion", 1, 4, "rumour", "severin"),
		], "Dolj: Suspicion +1, now 10. People are talking (30%, rolled 7). "
			+ "Severin: Suspicion +1, now 4. People are talking (30%, rolled 30)."),
		_lines_are([
			_roll(15, 16, "rumour", "dolj"),
			_roll(15, 3, "rumour", "severin"),  # already at 10
		], []),
	])


func test_c8_fading() -> String:
	return _one([
		_change("suspicion", -1, 9, "fading", "dolj"),
		_change("suspicion", -1, 0, "fading", "severin"),
	], "Time passes and people forget. Dolj: Suspicion -1, now 9. Severin: Suspicion -1, now 0.")


func test_c8_growth() -> String:
	var entries := []
	for id: String in ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]:
		entries.append(_change("people", 5, 105, "growth", id, 12))
	return _first_fault([
		_lines_are(entries, [[12, "A year has passed and the people have grown: Dolj +5, now 105; "
			+ "Gorj +5, now 105; " + MEHEDINTI + " +5, now 105; Olt +5, now 105; "
			+ "Oltenia Plains +5, now 105; Severin +5, now 105."]]),
		_one([_change("people", 1, 21, "growth", "olt")],
			"A year has passed and the people have grown: Olt +1, now 21."),
	])


func test_the_calendar_and_a_new_moon_show_nothing() -> String:
	return _first_fault([
		_lines_are([
			_change("months_passed", 1, 1, "calendar", "", 1),
			_change("waking_moons_ended", 1, 1, "calendar", "", 1),
			_change("actions_left", 3, 3, "new_moon", "", 1),
		], []),
		_lines_are([], []),
	])


## The moon end of time-and-moon.md section 8, one line for each cause.
func test_a_whole_moon_end_has_a_line_for_each_cause() -> String:
	return _first_fault([
		_lines_are([
			_change("actions_left", -1, 0, "wait", "", 3),
			_change("blood", -1, 0, "moon_end", "", 3),
			_change("starving_moons", 1, 1, "moon_end", "", 3),
			_roll(10, 42, "moon_end", "", 3),
			_change("iron", 1, 3, "income", "mehedinti", 3),
			_change("food", 1, 2, "income", "mehedinti", 3),
			_change("iron", 3, 6, "income", "severin", 3),
			_roll(15, 12, "rumour", "mehedinti", 3),
			_change("suspicion", 1, 10, "rumour", "mehedinti", 3),
			_roll(15, 63, "rumour", "severin", 3),
			_change("months_passed", 1, 4, "calendar", "", 4),
			_change("waking_moons_ended", 1, 4, "calendar", "", 4),
			_note("hunters_came", "hunters", "mehedinti", 4),
		], [
			[3, "You wait and do nothing."],
			[3, "Another moon passes and you grow hungrier. Blood -1, now 0. "
				+ "You end the moon Starving. Starving moons +1, now 1."],
			[3, MEHEDINTI + " pays 1 Iron and 1 Food. Severin pays 3 Iron."],
			[3, MEHEDINTI + ": Suspicion +1, now 10. People are talking (15%, rolled 12)."],
			[4, "Hunters have come to the hall from " + MEHEDINTI + "."],
		]),
		_lines_are([
			_roll(55, 38, "hunters", "mehedinti", 4),
			_change("suspicion", -5, 5, "hunters", "mehedinti", 4),
			_note("event_shown", "the_starving", "", 4),
		], [[4, "The hunters are beaten (55%, rolled 38). " + MEHEDINTI + ": Suspicion -5, now 5."]]),
		_lines_are([
			_change("food", -2, 0, "the_starving", "", 4),
			_change("blood", 1, 1, "the_starving", "", 4),
			_change("actions_left", 3, 3, "new_moon", "", 4),
		], [[4, "Food -2, now 0. Blood +1, now 1."]]),
	])


# --- Hunters ---

func test_hunters_met_awake() -> String:
	return _first_fault([
		_one([_note("hunters_came", "hunters", "dolj")], "Hunters have come to the hall from Dolj."),
		_one([
			_roll(55, 55, "hunters", "dolj"),
			_change("suspicion", -5, 5, "hunters", "dolj"),
		], "The hunters are beaten (55%, rolled 55). Dolj: Suspicion -5, now 5."),
		_one([
			_roll(55, 80, "hunters", "severin"),
			_change("suspicion", -5, 5, "hunters", "severin"),
			_change("blood", -1, 0, "hunters"),
			_change("wounded", 1, 1, "hunters"),
		], "The hunters win (55%, rolled 80). Severin: Suspicion -5, now 5. "
			+ "Blood -1, now 0. You are Wounded."),
		_one([
			_roll(45, 46, "hunters", "severin"),
			_change("suspicion", -4, 5, "hunters", "severin"),
			_change("blood", -2, 1, "hunters"),
			_change("destroyed", 1, 1, "hunters"),
			_note("game_over", "ending_destroyed"),
		], "The hunters win (45%, rolled 46). Severin: Suspicion -4, now 5. "
			+ "Blood -2, now 1. You were already Wounded. You are destroyed."),
	])


# --- Events ---

func test_c8_an_event() -> String:
	return _first_fault([
		_lines_are([_note("event_shown", "the_priest")], []),
		_one([
			_roll(55, 40, "the_priest"),
			_change("suspicion", -3, 2, "the_priest", "gorj"),
			_change("tether", 1, 8, "the_priest"),
		], "It works (55%, rolled 40). Gorj: Suspicion -3, now 2. Tether +1, now 8."),
		_one([_roll(65, 66, "pecheneg_riders"), _change("wounded", 1, 1, "pecheneg_riders")],
			"It fails (65%, rolled 66). You are Wounded."),
	])


func test_an_event_that_makes_a_province_held() -> String:
	return _one([
		_change("grip", 1, 9, "first_death", "gorj"),
		_note("province_gained", "first_death", "gorj"),
		_change("suspicion", 2, 4, "first_death", "gorj"),
	], "Grip on Gorj +1, now 9 (9 needed). Gorj is yours. Gorj: Suspicion +2, now 4.")


func test_an_event_that_loses_a_province() -> String:
	return _one([
		_change("grip", -1, 4, "pecheneg_riders", "dolj"),
		_note("province_lost", "pecheneg_riders", "dolj"),
		_change("people", -15, 85, "pecheneg_riders", "dolj"),
	], "Grip on Dolj -1, now 4 (5 needed). Dolj " + LOST + " People in Dolj -15, now 85.")


## The example of P12. Each group is one call to the engine.
func test_c9_the_example() -> String:
	return _first_fault([
		_one([_change("actions_left", -1, 2, "wait")], "You wait and do nothing."),
		_one([_change("actions_left", -1, 1, "wait")], "You wait and do nothing."),
		_one([
			_change("actions_left", -1, 0, "hunt_kill"),
			_roll(65, 40, "hunt_kill", "severin"),
			_change("blood", 3, 5, "hunt_kill"),
			_change("suspicion", 2, 2, "hunt_kill", "severin"),
			_change("people", -1, 99, "hunt_kill", "severin"),
			_change("tether", -1, 6, "hunt_kill"),
			_note("event_shown", "first_death", "severin"),
		], "You feed to the death in Severin. Blood +3, now 5. Someone is missed. "
			+ "Suspicion in Severin +2, now 2. The one you fed on is dead. "
			+ "People in Severin -1, now 99. You have taken a life. Tether -1, now 6. "
			+ "Rolled 40, needed 65 or less."),
		_lines_are([
			_roll(75, 12, "first_death", "severin"),
			_change("suspicion", -1, 1, "first_death", "severin"),
			_change("blood", -1, 4, "moon_end"),
			_change("iron", 3, 3, "income", "severin"),
			_change("months_passed", 1, 1, "calendar", "", 1),
			_change("waking_moons_ended", 1, 1, "calendar", "", 1),
			_change("actions_left", 3, 3, "new_moon", "", 1),
		], [
			[0, "It works (75%, rolled 12). Severin: Suspicion -1, now 1."],
			[0, "Another moon passes and you grow hungrier. Blood -1, now 4."],
			[0, "Severin pays 3 Iron."],
		]),
	])


# --- A sleep ---

func test_a_sleep_of_60_moons_is_added_up() -> String:
	return _lines_are(_example_a(), [
		[8, "You lie down in " + STILLNESS + "."],
		[68, "While you slept, people forgot. " + MEHEDINTI + ": Suspicion -4, now 0."],
		[68, "While you slept, the people multiplied. People in Dolj +26, now 126. "
			+ "People in Gorj +26, now 126. People in " + MEHEDINTI + " +26, now 126. "
			+ "People in Olt +26, now 126. People in Oltenia Plains +26, now 126. "
			+ "People in Severin +26, now 126."],
		[68, "While you slept, the years took their share. Blood -4, now 0. "
			+ "Grip on Dolj -2, now 4 (5 needed). Grip on " + MEHEDINTI + " -2, now 7 (7 needed). "
			+ "Grip on Olt -1, now 0 (5 needed). Grip on Severin -1, now 9 (9 needed). Dolj " + LOST],
		[68, "You wake. Your wound has closed."],
	])


func test_a_sleep_that_hunters_ended() -> String:
	return _lines_are(_example_b() + [
		_note("woke", "waking", "", 6),
		_change("blood", -1, 1, "waking", "", 6),
		_note("event_shown", "the_priest", "", 6),
	], [
		[4, "You lie down in " + STILLNESS + "."],
		[6, "While you slept, people forgot. Gorj: Suspicion -1, now 7. Severin: Suspicion -1, now 5."],
		[6, "You are found asleep. Hunters have come from Gorj."],
		[6, "The hunters win (50%, rolled 51). Gorj: Suspicion -2, now 5. "
			+ "Blood -2, now 2. You are Wounded."],
		[6, "You wake. Blood -1, now 1."],
	])


## Nobody wakes, so the stretch runs to the end of the entries.
func test_a_sleep_that_ends_in_destruction() -> String:
	var entries := _example_b()
	entries[-1] = _change("destroyed", 1, 1, "hunters", "", 6)
	entries.append(_note("game_over", "ending_destroyed", "", 6))
	return _lines_are(entries, [
		[4, "You lie down in " + STILLNESS + "."],
		[6, "While you slept, people forgot. Gorj: Suspicion -1, now 7. Severin: Suspicion -1, now 5."],
		[6, "You are found asleep. Hunters have come from Gorj."],
		[6, "The hunters win (50%, rolled 51). Gorj: Suspicion -2, now 5. "
			+ "Blood -2, now 2. You were already Wounded. You are destroyed."],
	])


## The waking moon before the sleep fades and grows too, and is not added up.
func test_a_forced_sleep_after_a_moon_end() -> String:
	return _lines_are([
		_change("starving_moons", 1, 3, "moon_end", "", 11),
		_roll(10, 50, "moon_end", "", 11),
		_change("months_passed", 1, 12, "calendar", "", 12),
		_change("waking_moons_ended", 1, 12, "calendar", "", 12),
		_change("suspicion", -1, 2, "fading", "olt", 12),
		_change("people", 5, 105, "growth", "olt", 12),
		_note("sleep_began", "moon_end", "", 12),
		_change("months_passed", 1, 13, "calendar", "", 13),
		_note("woke", "waking", "", 13),
		_change("starving_moons", -3, 0, "waking", "", 13),
		_change("actions_left", 3, 3, "new_moon", "", 13),
	], [
		[11, "You end the moon Starving. Starving moons +1, now 3."],
		[12, "Time passes and people forget. Olt: Suspicion -1, now 2."],
		[12, "A year has passed and the people have grown: Olt +5, now 105."],
		[12, "You have starved too long. " + STILLNESS + " takes you."],
		[13, "You wake."],
	])


# --- The rest ---

func test_the_lines_made_by_the_screen_have_their_texts() -> String:
	var names := _names()
	var opening := names.text("log.opening")
	var latest := names.text("log.last", {"line": "You wait and do nothing."})
	if opening != "You wake in your hall. They already know to bar their doors.":
		return "log.opening is '%s'" % opening
	if latest != "Last action: You wait and do nothing.":
		return "log.last is '%s'" % latest
	return ""


## Keys and ids are in lower case without spaces; a word to show is not.
func test_no_words_to_show_are_in_the_script() -> String:
	var source := FileAccess.get_file_as_string(SCRIPT_PATH)
	if source == "":
		return "the script could not be read"
	var quoted := RegEx.create_from_string("\"([^\"]*)\"")
	var allowed := RegEx.create_from_string("^[a-z0-9_.%]*$")
	var found := 0
	for line in source.split("\n"):
		for text in quoted.search_all(line.get_slice("#", 0)):
			found += 1
			var inside := text.get_string(1)
			if not inside in [" ", "; "] and allowed.search(inside) == null:
				return "'%s' is in the script" % inside
	return "" if found > 0 else "no quoted string was found"


# --- Entries ---

func _change(what: String, change: int, now: int, why: String, province := "", months := 0) -> Dictionary:
	return {"kind": "change", "months_passed": months, "what": what, "province": province,
		"change": change, "now": now, "why": why}


func _roll(chance: int, roll: int, why: String, province := "", months := 0) -> Dictionary:
	return {"kind": "roll", "months_passed": months, "province": province, "chance": chance,
		"roll": roll, "success": roll <= chance, "why": why}


func _note(what: String, why: String, province := "", months := 0) -> Dictionary:
	return {"kind": "note", "months_passed": months, "what": what, "province": province, "why": why}


## A killing in Severin up to what it does to Tether.
func _killing() -> Array:
	return [
		_change("actions_left", -1, 2, "hunt_kill"),
		_roll(65, 40, "hunt_kill", "severin"),
		_change("blood", 3, 5, "hunt_kill"),
		_change("suspicion", 2, 2, "hunt_kill", "severin"),
		_change("people", -1, 99, "hunt_kill", "severin"),
	]


## Example A of stillness.md: 60 moons from February 987, nobody comes.
func _example_a() -> Array:
	var people := {12: [5, 105], 24: [5, 110], 36: [5, 115], 48: [5, 120], 60: [6, 126]}
	var fading := {9: 3, 12: 2, 15: 1, 18: 0}  # Mehedinti, by months_passed
	var blood := {7: 3, 14: 2, 21: 1, 28: 0}  # by moon of the sleep
	var grip := {
		24: [["dolj", 5], ["mehedinti", 8], ["olt", 0], ["severin", 9]],
		48: [["dolj", 4], ["mehedinti", 7]],
	}
	var entries := [_note("sleep_began", "stillness", "", 8)]
	for moon in range(1, 61):
		var months := 8 + moon
		entries.append(_change("months_passed", 1, months, "calendar", "", months))
		if fading.has(months):
			entries.append(_change("suspicion", -1, fading[months], "fading", "mehedinti", months))
		if people.has(months):
			for id: String in ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]:
				entries.append(_change("people", people[months][0], people[months][1], "growth", id, months))
		for fallen: Array in grip.get(moon, []):
			entries.append(_change("grip", -1, fallen[1], "sleep", fallen[0], months))
			if fallen == ["dolj", 4]:
				entries.append(_note("province_lost", "sleep", "dolj", months))
		if blood.has(moon):
			entries.append(_change("blood", -1, blood[moon], "sleep", "", months))
	entries.append(_note("woke", "waking", "", 68))
	entries.append(_change("wounded", -1, 0, "waking", "", 68))
	return entries


## Example B of stillness.md, up to the wound.
func _example_b() -> Array:
	return [
		_note("sleep_began", "stillness", "", 4),
		_change("months_passed", 1, 5, "calendar", "", 5),
		_roll(6, 50, "sleep", "severin", 5),
		_change("months_passed", 1, 6, "calendar", "", 6),
		_change("suspicion", -1, 7, "fading", "gorj", 6),
		_change("suspicion", -1, 5, "fading", "severin", 6),
		_roll(5, 5, "sleep", "severin", 6),
		_note("hunters_came", "sleep", "gorj", 6),
		_roll(50, 51, "hunters", "gorj", 6),
		_change("suspicion", -2, 5, "hunters", "gorj", 6),
		_change("blood", -2, 2, "hunters", "", 6),
		_change("wounded", 1, 1, "hunters", "", 6),
	]


# --- Helpers ---

func _names() -> UiNames:
	var names := UiNames.new()
	names.load_file()
	return names


## The entries, all of months_passed 0, make exactly this one line.
func _one(entries: Array, wanted: String) -> String:
	return _lines_are(entries, [[0, wanted]])


## `wanted` has [months_passed, text] for each line. Also checks what holds for
## every call: nothing given is changed, and no key or placeholder is shown.
func _lines_are(entries: Array, wanted: Array) -> String:
	var map := SimMap.new()
	map.load_file()
	map.start_game()
	var entries_before := entries.duplicate(true)
	var provinces_before := map.provinces.duplicate(true)
	var got := UiLog.lines(entries, _names(), map)
	if entries != entries_before:
		return "the entries were changed"
	if map.provinces != provinces_before:
		return "the map was changed"
	for line: Dictionary in got:
		for mark: String in ["{", "}", "[", "]"]:
			if line["text"].contains(mark):
				return "a line has %s in it: %s" % [mark, line["text"]]
	var wanted_lines := wanted.map(func(line: Array) -> Dictionary:
		return {"months_passed": line[0], "text": line[1]})
	return "" if got == wanted_lines else "got %s, wanted %s" % [got, wanted_lines]


func _first_fault(messages: Array) -> String:
	for message: String in messages:
		if message != "":
			return message
	return ""
