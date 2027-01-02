extends RefCounted
## The action cards and the log on the screen: C1 to C7 and C10 to C12 of
## hub/specs/play-screen.md, by real clicks. The texts are written out here,
## copied from P10 and P12. C8 and C9 are in test_ui_log.gd.

const UiHelper := preload("res://tests/ui_helper.gd")
const SimHelper := preload("res://tests/sim_helper.gd")
const EVENT_IDS := [
	"gates_of_trajan", "first_death", "second_province", "the_priest", "the_steward",
	"mirror_night", "the_starving", "pecheneg_riders", "waking_strange", "the_rival",
]
const PROVINCE_IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
const OPENING := "June 986\nYou wake in your hall. They already know to bar their doors."
## ș is U+0219.
const STILLNESS := "Nemi\u0219carea (the Stillness)"
## A corner of the map's background.
const NOWHERE := Vector2(3, 3)
const RIGHT_CARDS := ["HuntGentle", "HuntKill", "BindFear", "BindBargain", "BindAwe", "Bounty"]
const LEFT_CARDS := ["Study", "Meditate", "Fortify", "Stillness", "Wait"]

## Every button in the order of P10: its card, action, args without the
## province, and name.
const BUTTONS := {
	"HuntGentleButton": ["HuntGentle", "hunt_gentle", {}, "Hunt gently"],
	"HuntKillButton": ["HuntKill", "hunt_kill", {}, "Hunt to the death"],
	"BindFearButton": ["BindFear", "bind_fear", {}, "Bind by fear"],
	"BindBargainIronButton": ["BindBargain", "bind_bargain", {"pay": "iron"}, "2 Iron"],
	"BindBargainFoodButton": ["BindBargain", "bind_bargain", {"pay": "food"}, "2 Food"],
	"BindAweButton": ["BindAwe", "bind_awe", {}, "Bind by awe"],
	"BountyButton": ["Bounty", "bounty", {}, "Give bounty"],
	"StudyBodyButton": ["Study", "study", {"attribute": "body"}, "Body"],
	"StudyMindButton": ["Study", "study", {"attribute": "mind"}, "Mind"],
	"StudySoulButton": ["Study", "study", {"attribute": "soul"}, "Soul"],
	"MeditateButton": ["Meditate", "meditate", {}, "Meditate"],
	"FortifyButton": ["Fortify", "fortify", {}, "Fortify the hall"],
	"StillnessButton": ["Stillness", "stillness", {}, STILLNESS],
	"WaitButton": ["Wait", "wait", {}, "Wait"],
}
const EFFECTS := {
	"HuntGentle": "Blood +1. If it fails, Suspicion +1.",
	"HuntKill": "Blood +3, Suspicion +2, and someone dies.",
	"BindFear": "Grip +2 if it works. Suspicion +2 either way.",
	"BindBargain": "Grip +1 if it works. The price is paid either way.",
	"BindAwe": "Costs 1 Blood. Grip +2, or Suspicion +1 if it fails.",
	"Bounty": "Costs 3 Food. Suspicion here falls by 3.",
	"Study": "+1 to the one you choose, if it works.",
	"Meditate": "Tether +1 if it works.",
	"Fortify": "Costs 6 Iron. Hunters are 10 easier to withstand.",
	"Stillness": "Sleep. This moon ends first, and the actions you have left are lost.",
	"Wait": "Let one action go.",
}


# --- The cards ---

func test_the_gentle_hunt_at_the_start() -> String:
	var ui := await _started()
	var problem := _compare(ui, {
		"HuntGentleButton": "Hunt gently: 65%",
		"HuntGentleText": "Blood +1. If it fails, Suspicion +1.",
		"HuntGentleParts": "Base 40, Body 5 +25",
	})
	ui.close()
	return problem


func test_c1_every_card_shows_its_options() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	var problem := _order_problem(ui)
	for rich: bool in [false, true]:
		if rich:
			_make_all_possible(engine)
			engine.lord.mind = 10
			engine.lord.tether = 3
			engine.food = 1
			ui.main.refresh()
		for id: String in PROVINCE_IDS:
			await _choose_province(ui, id)
			if problem == "":
				problem = _cards_problem(ui, id)
	ui.close()
	return problem


func test_c1_the_tooltips() -> String:
	var ui := await _started()
	var wanted := {
		"HuntKillButton": "A death costs 1 Tether. At 4 or below it does so only 25 times in 100. "
			+ "If the hunt fails, nobody dies and Suspicion rises by 1.",
		"StillnessButton": "How long %s would last if it began now. " % STILLNESS
			+ "This moon ends first, and what happens in it can change both.",
		"WaitButton": "",
	}
	var problem := ""
	for name: String in wanted:
		if ui.find(name).tooltip_text != wanted[name]:
			problem = "the tooltip of %s is '%s'" % [name, ui.find(name).tooltip_text]
	ui.close()
	return problem


func test_c2_the_parts_add_up_to_the_chance() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	var problem := ""
	for tether: int in [7, 3]:
		engine.lord.tether = tether
		for value: int in [0, 5, 8, 10]:
			for attribute: String in ["body", "mind", "soul"]:
				engine.lord.set(attribute, value)
			ui.main.refresh()
			var checked := 0
			for name: String in BUTTONS:
				if not ui.text(name).ends_with("%"):
					continue
				checked += 1
				var chance := int(ui.text(name).get_slice(": ", 1))
				var parts := ui.text(BUTTONS[name][0] + "Parts")
				var sum := 0
				for part in parts.split(", "):
					sum += int(part.get_slice(" ", part.get_slice_count(" ") - 1))
				if problem == "" and sum != chance:
					problem = "%s: '%s' does not add up" % [ui.text(name), parts]
			if problem == "" and checked != 10:
				problem = "%d buttons have a chance" % checked
	if problem == "" and ui.text("BindFearParts") != "Base 20, Body 10 +50, Defence 3 -15, Low Tether +10":
		problem = "binding has the parts '%s'" % ui.text("BindFearParts")
	if problem == "" and ui.text("StudyParts") != "Base 40, Mind 10 +40, At most 70 -10":
		problem = "study has the parts '%s'" % ui.text("StudyParts")
	ui.close()
	return problem


func test_c3_an_action_that_cannot_be_used() -> String:
	# Buttons, the province chosen, the state, and the reason.
	var far := "Out of reach. Olt is not yours and borders nothing you hold."
	var cases := [
		[["HuntGentleButton"], "severin", {"blood": 0},
			"You are starving. You could not stop before they were dead."],
		[["HuntKillButton"], "olt", {},
			"Olt is not yours and does not border anything you hold."],
		[["BindFearButton"], "severin", {"grip": 12},
			"Your Grip on Severin is as strong as it can be (12)."],
		[["BindFearButton"], "olt", {}, far],
		[["BindBargainIronButton", "BindBargainFoodButton"], "severin", {"food": 1},
			"A bargain costs 2 Iron or 2 Food. You have 0 Iron and 1 Food."],
		[["BindAweButton"], "severin", {"blood": 0}, "Awe costs 1 Blood and you have none."],
		[["BountyButton"], "severin", {}, "Nobody here suspects you."],
		[["BountyButton"], "severin", {"suspicion": 4, "food": 2}, "This costs 3 Food. You have 2."],
		[["StudyBodyButton", "StudyMindButton", "StudySoulButton"], "severin",
			{"body": 10, "mind": 10, "soul": 10},
			"Your Body is already 10, as high as it can go. Your Mind is already 10, as high as it can go. "
			+ "Your Soul is already 10, as high as it can go."],
		[["MeditateButton"], "severin", {}, "Meditation cannot strengthen your Tether any further."],
		[["FortifyButton"], "severin", {"iron": 5}, "This costs 6 Iron. You have 5."],
		[["FortifyButton"], "severin", {"fortification": 3}, "The hall is as strong as it can be made."],
		[["StillnessButton", "WaitButton"], "severin", {"pending": "event"},
			"Something else needs your answer first."],
	]
	var ui := await _started()
	var engine := ui.main.engine
	var problem := ""
	for case: Array in cases:
		var old := {}
		await _choose_province(ui, case[1])
		for what: String in case[2]:
			var holder: Variant = _holder(engine, what)
			old[what] = holder[what]
			holder[what] = case[2][what]
		ui.main.refresh()
		if problem == "":
			problem = await _refused_problem(ui, case[0], case[3])
		for what: String in old:
			_holder(engine, what)[what] = old[what]
	ui.close()
	return problem


func test_c3_with_an_event_pending_nothing_can_be_done() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	engine.events.happened.erase("the_steward")
	_make_all_possible(engine)
	ui.main.refresh()
	var clicked := await ui.click("WaitButton")
	var problem := "" if clicked and engine.pending == "event" else "no event came"
	if problem == "":
		problem = await _all_refused_problem(ui, "Something else needs your answer first.",
				"Something is waiting for your answer first.")
	ui.close()
	return problem


func test_c3_with_the_game_over_nothing_can_be_done() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	engine.waking_moons_ended = 35
	engine.actions_left = 1
	_make_all_possible(engine)
	ui.main.refresh()
	var clicked := await ui.click("WaitButton")
	var problem := "" if clicked and engine.phase == "over" else "the game is not over"
	if problem == "":
		problem = await _all_refused_problem(ui, "The story has ended.", "The reign is over.")
	ui.close()
	return problem


func test_c4_a_card_with_only_some_buttons_enabled() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	engine.iron = 2
	engine.food = 1
	engine.lord.body = 10
	ui.main.refresh()
	var problem := _compare(ui, {
		"BindBargainTitle": "Bind by bargain",
		"BindBargainText": EFFECTS["BindBargain"]
			+ " Not enough Food. A bargain costs 2 and you have 1.",
		"BindBargainParts": "Base 20, Mind 5 +25, Defence 3 -15",
		"StudyTitle": "Study",
		"StudyText": EFFECTS["Study"] + " Your Body is already 10, as high as it can go.",
		"StudyParts": "Base 40, Mind 5 +20",
	})
	var disabled := {"BindBargainIronButton": false, "BindBargainFoodButton": true,
		"StudyBodyButton": true, "StudyMindButton": false, "StudySoulButton": false}
	for name: String in disabled:
		if problem == "" and ui.find(name).disabled != disabled[name]:
			problem = "%s is wrongly enabled or disabled" % name
	ui.close()
	return problem


func test_c5_a_click_does_what_the_engine_does() -> String:
	var problem := ""
	for name: String in BUTTONS:
		var ui := await _started()
		var main := ui.main
		main.rng.seed = 33
		_make_all_possible(main.engine)
		main.refresh()
		await _choose_province(ui, "gorj")

		var twin := SimEngine.new()
		var rng := RandomNumberGenerator.new()
		twin.new_game(rng, "Radu")
		rng.seed = 33
		twin.events.happened = EVENT_IDS.duplicate()
		_make_all_possible(twin)
		var button: Array = BUTTONS[name]
		var result := twin.act(button[1], _args_of(name, "gorj"))

		if not await ui.click(name):
			problem = "%s does not work" % name
		elif not result["ok"] or main.engine.snapshot() != twin.snapshot():
			problem = "%s does something else than act" % name
		else:
			var spent: Dictionary = main.engine.log[0]
			var wanted := -3 if button[1] == "stillness" else -1
			if spent["what"] != "actions_left" or spent["change"] != wanted:
				problem = "%s spends %s" % [name, spent]
			elif name != "StillnessButton" \
					and ui.text("ActionsLabel") != "Actions left: 2":
				problem = "after %s the screen was not refreshed" % name
		ui.close()
		if problem != "":
			break
	return problem


func test_c6_without_a_province() -> String:
	var ui := await _started()
	_make_all_possible(ui.main.engine)
	ui.main.refresh()
	var before := _texts_of(ui, LEFT_CARDS)
	await ui.click_at(ui.find("MapView").global_position + NOWHERE)
	var problem := "" if _texts_of(ui, LEFT_CARDS) == before else "the left cards changed"
	var snapshot := ui.main.engine.snapshot()
	for name: String in BUTTONS:
		var button: Array = BUTTONS[name]
		if problem != "" or not button[0] in RIGHT_CARDS:
			continue
		problem = _compare(ui, {name: button[3], button[0] + "Text": "Choose a province first."})
		if problem == "" and ui.shown(button[0] + "Parts"):
			problem = "%s shows parts" % button[0]
		if problem == "" and (not ui.find(name).disabled or await ui.click(name)):
			problem = "%s can be pressed" % name
	if problem == "" and ui.main.engine.snapshot() != snapshot:
		problem = "the game changed"
	await _choose_province(ui, "gorj")
	if problem == "":
		problem = _cards_problem(ui, "gorj")
	ui.close()
	return problem


# --- After a press ---

func test_c7_the_last_action_of_a_moon() -> String:
	var ui := await _started()
	var problem := ""
	for i in 3:
		if not await ui.click("WaitButton"):
			problem = "the button does not work"
	if problem == "":
		problem = _compare(ui, {
			"DateLabel": "July 986",
			"ActionsLabel": "Actions left: 3",
			"IronLabel": "Iron 3",
			"BloodLabel": "Blood 1 of 5: Hungry",
			"LastActionLabel": "Last action: You wait and do nothing.",
			"LogText": OPENING + "\nYou wait and do nothing.".repeat(3)
				+ "\nAnother moon passes and you grow hungrier. Blood -1, now 1."
				+ "\nSeverin pays 3 Iron.",
		})
	await ui.click("WaitButton")
	if problem == "" and not ui.text("LogText").ends_with(
			"Severin pays 3 Iron.\nJuly 986\nYou wait and do nothing."):
		problem = "July has no heading: %s" % ui.text("LogText")
	ui.close()
	return problem


func test_an_action_that_is_refused_says_why() -> String:
	var ui := await _started()
	var before := ui.main.engine.snapshot()
	# No click can do this, because the button is disabled.
	ui.find("PlayArea").action_pressed.emit("fortify", {})
	var problem := _compare(ui, {
		"LastActionLabel": "This costs 6 Iron. You have 0.", "LogText": OPENING})
	if problem == "" and ui.main.engine.snapshot() != before:
		problem = "the game changed"
	ui.close()
	return problem


# --- The log ---

func test_p12_the_example_by_clicks() -> String:
	var ui := await _started()
	ui.main.rng.seed = SimHelper.rng_for([[40, 40]]).seed
	var problem := ""
	for name: String in ["WaitButton", "WaitButton", "HuntKillButton"]:
		if not await ui.click(name):
			problem = "%s does not work" % name
	var kill := "You feed to the death in Severin. Blood +3, now 5. Someone is missed. " \
		+ "Suspicion in Severin +2, now 2. The one you fed on is dead. " \
		+ "People in Severin -1, now 99. You have taken a life. Tether -1, now 6. " \
		+ "Rolled 40, needed 65 or less."
	if problem == "":
		problem = _compare(ui, {
			"LogText": "\n".join([OPENING, "You wait and do nothing.", "You wait and do nothing.",
				kill, "Another moon passes and you grow hungrier. Blood -1, now 4.",
				"Severin pays 3 Iron."]),
			"LastActionLabel": "Last action: " + kill,
		})
	ui.close()
	return problem


func test_c10_two_whole_games_in_words() -> String:
	var problem := ""
	for game_seed: int in [1, 2]:
		if problem == "":
			problem = _random_game_problem(game_seed)
	return problem


func test_c11_a_sleep_of_600_moons() -> String:
	var ui := await _started()
	var engine := ui.main.engine
	engine.lord.tether = 1
	engine.lord.blood = 5
	engine.map.provinces["gorj"]["grip"] = 9
	engine.map.provinces["gorj"]["suspicion"] = 4
	ui.main.rng.seed = SimHelper.rng_for([[16, 100], [16, 100]]).seed
	ui.main.refresh()
	var clicked := await ui.click("StillnessButton")
	var shown := ui.text("LogText")
	var sleep := engine.last_sleep
	ui.close()
	if not clicked or sleep.get("moons_slept") != 600:
		return "the lord slept %s" % sleep.get("moons_slept")

	var lines := Array(shown.trim_prefix(OPENING + "\n").split("\n"))
	var heading := RegEx.create_from_string("^[A-Z][a-z]+ \\d+$")
	var headings := Array(shown.split("\n")).filter(
			func(line: String) -> bool: return heading.search(line) != null)
	if headings != ["June 986", "July 986", "July 1036"]:
		return "the headings are %s" % [headings]
	if lines.size() - 2 > 10:
		return "the call has %d lines" % (lines.size() - 2)
	var late := "\n".join(lines.slice(lines.find("July 1036")))
	for start: String in ["While you slept, people forgot.", "While you slept, the people multiplied.",
			"While you slept, the years took their share.", "You wake."]:
		if not late.contains("\n" + start):
			return "'%s' is not under July 1036" % start
	for id: String in PROVINCE_IDS:
		var name: String = engine.map.provinces[id]["name"]
		var before: Dictionary = sleep["before"]["provinces"][id]
		var after: Dictionary = sleep["after"]["provinces"][id]
		var starts := {"people": "People in %s ", "grip": "Grip on %s ",
			"suspicion": "%s: Suspicion "}
		for what: String in starts:
			var start: String = starts[what] % name
			var change: int = after[what] - before[what]
			if change == 0 and late.contains(start):
				return "%s did not change, but is in the log" % start
			if change != 0 and not late.contains("%s%+d, now %d" % [start, change, after[what]]):
				return "%s%+d is not in %s" % [start, change, late]
	return ""


func test_c12_a_long_log_is_at_its_end() -> String:
	var ui := await _started()
	var problem := ""
	for i in 60:
		ui.main.engine.lord.blood = 5
		if not await ui.click("WaitButton"):
			problem = "wait %d does not work" % i
			break
	var log_text: RichTextLabel = ui.find("LogText")
	var bar := log_text.get_v_scroll_bar()
	await ui.frame()
	if problem == "" and ui.main.engine.waking_moons_ended != 20:
		problem = "%d moons have passed" % ui.main.engine.waking_moons_ended
	if problem == "" and bar.max_value <= 5 * bar.page:
		problem = "the log is too short to scroll"
	if problem == "" and bar.value + bar.page < bar.max_value - 1.0:
		problem = "the log is at %s of %s" % [bar.value + bar.page, bar.max_value]
	await ui.wheel_at(ui.middle(log_text), MOUSE_BUTTON_WHEEL_UP, 500)
	if problem == "" and (bar.value != 0.0 or not ui.text("LogText").begins_with(OPENING)):
		problem = "the first line cannot be reached: %s" % bar.value
	ui.close()
	return problem


func test_a_second_game_has_an_empty_log() -> String:
	var ui := await _started()
	for i in 4:
		await ui.click("WaitButton")
	var problem := "" if ui.text("LogText").contains("July 986") else "the first game has no log"
	ui.main.check_data()
	(ui.find("NameEdit") as LineEdit).clear()
	await ui.start("Vlad")
	if problem == "":
		problem = _compare(ui, {"LogText": OPENING, "LastActionLabel": ""})
	ui.main.engine.events.happened = EVENT_IDS.duplicate()
	await ui.click("WaitButton")
	if problem == "":
		problem = _compare(ui, {"LogText": OPENING + "\nYou wait and do nothing."})
	ui.close()
	return problem


func test_a_lord_with_a_strange_name_can_act() -> String:
	var problem := ""
	for typed: String in ["[b]x[/b]", "{blood}"]:
		var ui := await _started(typed)
		await ui.click("WaitButton")
		if problem == "":
			problem = _compare(ui, {"LordNameLabel": typed,
				"LogText": OPENING + "\nYou wait and do nothing."})
		ui.close()
	return problem


## Two words in a row are taken for something to read.
func test_no_words_to_show_are_in_the_scripts() -> String:
	var quoted := RegEx.create_from_string("\"([^\"]*)\"")
	var words := RegEx.create_from_string("[A-Za-z]+ [A-Za-z]+")
	var found: Array[String] = []
	for file: String in ["action_card", "play_area", "main_screen", "tip_label"]:
		var source := FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % file)
		if source == "":
			return "%s could not be read" % file
		for line in source.split("\n"):
			if line.strip_edges().begins_with("#") or line.contains("push_error("):
				continue
			for text in quoted.search_all(line):
				if words.search(text.get_string(1)) != null:
					found.append(text.get_string(1))
	return "" if found == ["The game data cannot be used."] else "found %s" % [found]


# --- Helpers ---

## A game in which no event will come.
func _started(lord_name := "Radu") -> UiHelper:
	var ui := UiHelper.new()
	await ui.open()
	await ui.start(lord_name)
	ui.main.engine.events.happened = EVENT_IDS.duplicate()
	return ui


## A state in which all 14 buttons work, in Severin and in Gorj.
func _make_all_possible(engine: SimEngine) -> void:
	engine.iron = 10
	engine.food = 10
	engine.lord.blood = 3
	engine.lord.tether = 5
	engine.map.provinces["severin"]["suspicion"] = 3
	engine.map.provinces["gorj"]["suspicion"] = 3


## What holds a number of the state: the lord, Severin or the engine.
func _holder(engine: SimEngine, what: String) -> Variant:
	if what in ["body", "mind", "soul", "blood"]:
		return engine.lord
	if what in ["grip", "suspicion"]:
		return engine.map.provinces["severin"]
	return engine


func _choose_province(ui: UiHelper, id: String) -> void:
	var map_view := ui.find("MapView")
	var fit := MapPicker.fit(ui.main.picker.part_in_view, map_view.size)
	var pixel: Array = ui.main.engine.map.provinces[id]["label_point"]
	await ui.click_at(map_view.global_position + fit["offset"]
			+ (Vector2(pixel[0], pixel[1]) + Vector2(0.5, 0.5)) * fit["scale"])


func _args_of(name: String, province: String) -> Dictionary:
	var button: Array = BUTTONS[name]
	var args: Dictionary = button[2].duplicate()
	if button[0] in RIGHT_CARDS:
		args["province"] = province
	return args


## The first control that has another text, or is hidden although it has one.
func _compare(ui: UiHelper, wanted: Dictionary) -> String:
	for name: String in wanted:
		if ui.text(name) != wanted[name]:
			return "%s is '%s', not '%s'" % [name, ui.text(name), wanted[name]]
		if not ui.shown(name):
			return "%s is not shown" % name
	return ""


func _texts_of(ui: UiHelper, cards: Array) -> Dictionary:
	var texts := {}
	for name: String in BUTTONS:
		if BUTTONS[name][0] in cards:
			texts[name] = [ui.text(name), ui.find(name).disabled]
	for card: String in cards:
		texts[card] = [ui.text(card + "Text"), ui.text(card + "Parts"), ui.shown(card + "Parts")]
	return texts


## The cards come after the labels, in the order of P10.
func _order_problem(ui: UiHelper) -> String:
	for side: Array in [["ProvinceList", RIGHT_CARDS], ["LordList", LEFT_CARDS]]:
		var cards: Array = side[1]
		var names := ui.find(side[0]).get_children().map(
				func(node: Node) -> String: return str(node.name))
		if names.slice(-cards.size()) != cards.map(
				func(card: String) -> String: return card + "Card"):
			return "%s has %s" % [side[0], names]
	return ""


## Compares every card with the engine's options for the chosen province.
func _cards_problem(ui: UiHelper, province: String) -> String:
	var engine := ui.main.engine
	var options := engine.options()
	var texts := {}  # card to its effect and reasons
	var parts := {}
	for name: String in BUTTONS:
		var button: Array = BUTTONS[name]
		var args := _args_of(name, province)
		var option: Dictionary = options.filter(func(entry: Dictionary) -> bool:
			return entry["action"] == button[1] and entry["args"] == args)[0]
		var works := ": always works"
		if option["chance"] >= 0:
			works = ": %d%%" % option["chance"]
		var problem := _compare(ui, {name: button[3] + works})
		if problem == "" and ui.find(name).disabled == option["available"]:
			problem = "%s in %s is wrongly enabled or disabled" % [name, province]
		if problem != "":
			return problem

		var lines: Array = texts.get_or_add(button[0], [])
		if option["available"]:
			if not EFFECTS[button[0]] in lines:
				lines.push_front(EFFECTS[button[0]])
		else:
			var state: Dictionary = engine.map.provinces[province]
			var reason := ui.main.names.first(
					["reason.%s.%s" % [button[1], option["reason"]], "reason." + option["reason"]],
					{"iron": engine.iron, "food": engine.food, "blood": engine.lord.blood,
					"grip": state["grip"], "province": state["name"], "attribute": button[3]})
			if not reason in lines:
				lines.append(reason)
		var written: Array[String] = []
		for part: Dictionary in option["parts"]:
			var label: String = part["label"]
			written.append("%s %s" % [label.replace("low_tether", "Low Tether"),
				str(part["value"]) if written.is_empty() else "%+d" % part["value"]])
		parts[button[0]] = ", ".join(written)
	for card: String in texts:
		if not ui.shown(card + "Card"):
			return "%sCard is not shown" % card
		var problem := _compare(ui, {card + "Text": " ".join(texts[card])})
		if problem == "" and parts[card] != "":
			problem = _compare(ui, {card + "Parts": parts[card]})
		elif problem == "" and ui.shown(card + "Parts"):
			problem = "%s shows parts" % card
		if problem != "":
			return "in %s %s" % [province, problem]
	return ""


## The buttons, all of one reason, are there but do nothing.
func _refused_problem(ui: UiHelper, names: Array, reason: String) -> String:
	var before := ui.main.engine.snapshot()
	for name: String in names:
		var problem := _compare(ui, {BUTTONS[name][0] + "Text": reason})
		if problem != "":
			return problem
		if not ui.shown(name) or not ui.find(name).disabled:
			return "%s is hidden or enabled" % name
		if await ui.click(name):
			return "%s can be pressed" % name
	return "" if ui.main.engine.snapshot() == before else "a click on %s changed the game" % [names]


func _all_refused_problem(ui: UiHelper, reason: String, bind_reason: String) -> String:
	var log_before := ui.text("LogText")
	for name: String in BUTTONS:
		var is_bind: bool = BUTTONS[name][1].begins_with("bind_")
		var problem := await _refused_problem(ui, [name], bind_reason if is_bind else reason)
		if problem != "":
			return problem
	return "" if ui.text("LogText") == log_before else "the log changed"


# --- Whole games in words (C10) ---

func _random_game_problem(game_seed: int) -> String:
	var names := UiNames.new()
	names.load_file()
	var engine := SimEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = game_seed
	engine.new_game(rng, "Radu")
	var player := RandomNumberGenerator.new()
	player.seed = game_seed
	var month := 0
	var lines_seen := 0
	for turn in 2000:
		if engine.phase == "over":
			return "" if lines_seen > 50 else "game %d has only %d lines" % [game_seed, lines_seen]
		var entries: Array = _random_move(engine, player)["entries"]
		var lines := UiLog.lines(entries, names, engine.map)
		for line: Dictionary in lines:
			lines_seen += 1
			for mark: String in ["{", "}", "[", "]"]:
				if line["text"].contains(mark):
					return "game %d: %s" % [game_seed, line["text"]]
			if line["months_passed"] < month:
				return "game %d goes back in time at: %s" % [game_seed, line["text"]]
			month = line["months_passed"]
		for run: Array in _waking_runs(entries):
			var made := UiLog.lines(run, names, engine.map)
			if made.size() > 1 or (made.size() == 1 and not made[0] in lines):
				return "game %d: a run is not one line: %s" % [game_seed, made]
			var text: String = made[0]["text"] if made.size() == 1 else ""
			for entry: Dictionary in run:
				var wanted := _wanted_in_line(entry)
				if wanted != "" and not text.contains(wanted):
					return "game %d: '%s' is not in '%s' for %s" % [game_seed, wanted, text, entry]
	return "game %d does not end" % game_seed


func _random_move(engine: SimEngine, player: RandomNumberGenerator) -> Dictionary:
	if engine.pending != "":
		var choices: Array = engine.pending_info["choices"]
		var possible := range(choices.size()).filter(
				func(i: int) -> bool: return choices[i]["available"])
		return engine.choose(possible[player.randi_range(0, possible.size() - 1)])
	var options := engine.options().filter(
			func(option: Dictionary) -> bool: return option["available"])
	var option: Dictionary = options[player.randi_range(0, options.size() - 1)]
	return engine.act(option["action"], option["args"])


## The runs of entries with the same cause, without what happens in a sleep.
func _waking_runs(entries: Array) -> Array:
	var runs := []
	var asleep := false
	for entry: Dictionary in entries:
		var starts_anew := runs.is_empty()
		if entry["kind"] == "note" and entry["what"] == "woke":
			asleep = false
			starts_anew = true
		if asleep:
			continue
		if starts_anew or runs[-1][-1]["why"] != entry["why"]:
			runs.append([])
		runs[-1].append(entry)
		if entry["kind"] == "note" and entry["what"] == "sleep_began":
			asleep = true
	return runs


## What the line of an entry must have in it. "" if nothing, " " if only words.
func _wanted_in_line(entry: Dictionary) -> String:
	if entry["kind"] != "change":
		return ""
	var why: String = entry["why"]
	var what: String = entry["what"]
	match what:
		"months_passed", "waking_moons_ended":
			return ""
		"actions_left":
			return " " if why in ["wait", "stillness"] else ""
		"wounded", "destroyed":
			return " "
	if why == "waking" and what == "starving_moons":
		return ""
	if why == "income":
		return " %d " % absi(entry["change"])
	if (why == "bind_bargain" and what in ["iron", "food"]) or (why == "bind_awe" and what == "blood"):
		return " %+d:" % entry["change"]
	return " %+d, now %d" % [entry["change"], entry["now"]]
