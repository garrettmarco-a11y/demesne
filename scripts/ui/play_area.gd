class_name PlayArea
extends PanelContainer
## The game in progress: the top line, the lord, the map, the chosen and the
## hovered province, the actions and the log. See hub specs, play-screen.md, P4
## and P6 to P12. It only shows; no rule is worked out here.

## An action's button was pressed. `args` are those of the option it shows.
signal action_pressed(action_id: String, args: Dictionary)

const THOUSAND := 1000
## The lines of the latest call in the log, and all the older ones.
const LOG_NEW_COLOR := Color("#F2EFE6")
const LOG_OLD_COLOR := Color("#A8A8A8")

var _engine: SimEngine
var _names: UiNames
## Every line of the log with its headings, oldest first.
var _log_lines: Array[String] = []
## The months_passed of the last heading in the log.
var _log_month := 0
## What LastActionLabel shows: the keys it may have, first to last, and their
## values. No keys until there is something to show.
var _last_keys: Array[String] = []
var _last_values := {}

@onready var _map_view: MapView = %MapView
@onready var _hover_panel: Control = %HoverPanel
@onready var _last_action_label: Label = %LastActionLabel
@onready var _log_text: RichTextLabel = %LogText

@onready var _date_label: Label = %DateLabel
@onready var _actions_label: Label = %ActionsLabel
@onready var _moons_label: Label = %MoonsLabel
@onready var _iron_label: Label = %IronLabel
@onready var _food_label: Label = %FoodLabel

@onready var _lord_name_label: Label = %LordNameLabel
@onready var _body_label: Label = %BodyLabel
@onready var _mind_label: Label = %MindLabel
@onready var _soul_label: Label = %SoulLabel
@onready var _blood_label: Label = %BloodLabel
@onready var _tether_label: Label = %TetherLabel
@onready var _wound_label: Label = %WoundLabel
@onready var _starving_label: Label = %StarvingLabel
@onready var _fortification_label: Label = %FortificationLabel
@onready var _sleep_length_label: Label = %SleepLengthLabel
@onready var _sleep_chance_label: Label = %SleepChanceLabel

@onready var _province_name_label: Label = %ProvinceNameLabel
@onready var _grip_label: Label = %GripLabel
@onready var _suspicion_label: Label = %SuspicionLabel
@onready var _pays_label: Label = %PaysLabel
@onready var _defence_label: Label = %DefenceLabel
@onready var _hunter_warning_label: Label = %HunterWarningLabel
## The labels of each panel in the order of _province_texts().
@onready var _province_labels: Array[Label] = [
	_province_name_label, %ProvinceHeldLabel, _grip_label, _suspicion_label,
	%PeopleLabel, _pays_label, _defence_label,
]
@onready var _hover_labels: Array[Label] = [
	%HoverNameLabel, %HoverHeldLabel, %HoverGripLabel, %HoverSuspicionLabel,
	%HoverPeopleLabel, %HoverPaysLabel, %HoverDefenceLabel,
]
@onready var _cards: Array[ActionCard] = [
	%HuntGentleCard, %HuntKillCard, %BindFearCard, %BindBargainCard, %BindAweCard, %BountyCard,
	%StudyCard, %MeditateCard, %FortifyCard, %StillnessCard, %WaitCard,
]


func _ready() -> void:
	_map_view.province_hovered.connect(func(_id: String) -> void: _refresh_hover())
	_map_view.province_selected.connect(_on_province_selected)
	for card in _cards:
		card.pressed.connect(action_pressed.emit)


## Called when the data has been loaded and has no errors.
func setup(engine: SimEngine, names: UiNames, picker: MapPicker) -> void:
	_engine = engine
	_names = names
	_map_view.setup(engine.map, picker, names)


## Clears what is left of the last game. The caller refreshes afterwards.
func start_game() -> void:
	_last_keys = []
	_log_lines = []
	_log_month = _engine.months_passed
	_add_to_log([_names.date(_log_month), _names.text("log.opening")])
	_map_view.select(_engine.map.home_id())


## Adds what one call to the engine did to the log. The caller refreshes
## afterwards. `is_action` is true for `act`, whose first line stays in sight.
func add_entries(entries: Array, is_action: bool) -> void:
	var added: Array[String] = []
	var lines := UiLog.lines(entries, _names, _engine.map)
	for line: Dictionary in lines:
		if line["months_passed"] != _log_month:
			_log_month = line["months_passed"]
			added.append(_names.date(_log_month))
		added.append(line["text"])
	_add_to_log(added)
	if is_action and not lines.is_empty():
		_last_keys = ["log.last"]
		_last_values = {"line": lines[0]["text"]}


## Says why the engine refused an action. The caller refreshes afterwards.
func show_refusal(action_id: String, args: Dictionary, reason: String) -> void:
	_last_keys = ActionCard.reason_keys(action_id, reason)
	_last_values = _reason_values(args)


func refresh() -> void:
	_refresh_top()
	_refresh_lord()
	_refresh_province()
	_refresh_hover()
	_refresh_cards()
	_map_view.refresh()
	_last_action_label.text = "" if _last_keys.is_empty() \
			else _names.first(_last_keys, _last_values)


func _refresh_top() -> void:
	var date := _engine.date()
	_date_label.text = _names.text("date", {
		"month": _names.text("month.%d" % date["month"]), "year": date["year"]})
	_actions_label.text = _names.text("top.actions", {"actions": _engine.actions_left})
	_moons_label.text = _names.text("top.moons", {
		"moons": _engine.waking_moons_ended, "limit": SimBalance.WAKING_MOONS_LIMIT})
	_iron_label.text = _names.text("top.iron", {"iron": _engine.iron})
	_food_label.text = _names.text("top.food", {"food": _engine.food})


func _refresh_lord() -> void:
	var lord := _engine.lord
	_lord_name_label.text = _engine.lord_name
	_lord_name_label.tooltip_text = _engine.lord_name
	_show_attribute(_body_label, "body", lord.body)
	_show_attribute(_mind_label, "mind", lord.mind)
	_show_attribute(_soul_label, "soul", lord.soul)

	_blood_label.text = _names.text("lord.blood", {
		"blood": lord.blood, "state": _names.text("blood." + lord.blood_state())})
	_blood_label.tooltip_text = _names.tip("tip.blood")
	_tether_label.text = _names.text("lord.tether", {"tether": lord.tether})
	_tether_label.tooltip_text = _names.tip("tip.tether")
	_wound_label.text = _names.text("lord.wounded" if lord.wounded else "lord.not_wounded")
	_wound_label.tooltip_text = _names.tip("tip.wounded") if lord.wounded else ""
	_starving_label.visible = lord.starving_moons > 0
	_starving_label.text = _names.text("lord.starving", {"moons": lord.starving_moons})
	_starving_label.tooltip_text = _names.tip("tip.starving")
	_fortification_label.text = _names.text(
			"lord.fortification", {"value": _engine.fortification})

	var sleep := _engine.sleep_preview()
	_sleep_length_label.text = _names.text("sleep.length", {
		"length": _with_thousands(sleep["length"]), "count": sleep["length"]})
	_sleep_chance_label.text = _names.text(
			"sleep.chance" if sleep["chance"] > 0 else "sleep.no_chance",
			{"chance": sleep["chance"]})
	for label: Label in [_sleep_length_label, _sleep_chance_label]:
		label.tooltip_text = _names.tip("tip.sleep")


func _show_attribute(label: Label, attribute: String, value: int) -> void:
	label.text = _names.text("lord.number", {
		"name": _names.text("term." + attribute), "value": value})
	label.tooltip_text = _names.tip("tip." + attribute)


func _refresh_province() -> void:
	var id := _map_view.selected
	var chosen := id != ""
	for label in _province_labels:
		label.visible = chosen
	_hunter_warning_label.visible = false
	if not chosen:
		_province_name_label.text = _names.text("province.none")
		_province_name_label.show()
		return

	_fill(_province_labels, id)
	_grip_label.tooltip_text = _names.tip(
			"tip.grip", {"needed": _engine.map.grip_needed(id)})
	_suspicion_label.tooltip_text = _names.tip("tip.suspicion")
	_pays_label.tooltip_text = _names.tip("tip.pays")
	_defence_label.tooltip_text = _names.tip("tip.defence")
	_hunter_warning_label.text = _names.text("province.warning")
	_hunter_warning_label.visible = \
			_engine.map.provinces[id]["suspicion"] >= SimBalance.HUNTERS_COME_AT


func _on_province_selected(_id: String) -> void:
	_refresh_province()
	_refresh_cards()


func _refresh_cards() -> void:
	var options := _engine.options()
	for card in _cards:
		card.fill(options, _map_view.selected, _names, _reason_values)


## The values a reason may use (the end of P3), for an action with these args.
func _reason_values(args: Dictionary) -> Dictionary:
	var values := {"iron": _engine.iron, "food": _engine.food, "blood": _engine.lord.blood}
	if args.has("province"):
		var province: Dictionary = _engine.map.provinces[args["province"]]
		values["grip"] = province["grip"]
		values["province"] = province["name"]
	if args.has("attribute"):
		values["attribute"] = _names.text("term." + args["attribute"])
	return values


## Writes the whole log again, because the lines that were new are now old.
func _add_to_log(added: Array[String]) -> void:
	_log_text.text = ""
	_write_log(_log_lines, LOG_OLD_COLOR)
	if not _log_lines.is_empty() and not added.is_empty():
		_log_text.newline()
	_write_log(added, LOG_NEW_COLOR)
	_log_lines.append_array(added)
	_log_text.scroll_to_line(_log_text.get_line_count() - 1)


func _write_log(lines: Array[String], color: Color) -> void:
	_log_text.push_color(color)
	_log_text.add_text("\n".join(lines))
	_log_text.pop()


func _refresh_hover() -> void:
	_hover_panel.visible = _map_view.hovered != ""
	if _hover_panel.visible:
		_fill(_hover_labels, _map_view.hovered)


func _fill(labels: Array[Label], id: String) -> void:
	var texts := _province_texts(id)
	for i in labels.size():
		labels[i].text = texts[i]


func _province_texts(id: String) -> Array[String]:
	var map := _engine.map
	var province: Dictionary = map.provinces[id]
	return [
		province["name"],
		_names.text("province.held" if map.is_held(id) else "province.not_held"),
		_names.text("province.grip", {
			"grip": province["grip"], "needed": map.grip_needed(id)}),
		_names.text("province.suspicion", {"suspicion": province["suspicion"]}),
		_names.text("province.people", {"people": province["people"]}),
		_names.text("province.pays", {
			"yield": province["yield"],
			"resource": _names.text("resource." + province["resource"])}),
		_names.text("province.defence", {"defence": province["defence"]}),
	]


## 12000 as 12,000. The number is not negative.
static func _with_thousands(number: int) -> String:
	if number < THOUSAND:
		return str(number)
	@warning_ignore("integer_division")
	return "%s,%03d" % [_with_thousands(number / THOUSAND), number % THOUSAND]
