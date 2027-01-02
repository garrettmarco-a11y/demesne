class_name PlayArea
extends PanelContainer
## The game in progress: the top line, the lord, the map, the chosen and the
## hovered province, and the log. See hub specs, play-screen.md, P4 and P6 to P9.
## It only shows; no rule is worked out here.

const THOUSAND := 1000

var _engine: SimEngine
var _names: UiNames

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


func _ready() -> void:
	_map_view.province_hovered.connect(func(_id: String) -> void: _refresh_hover())
	_map_view.province_selected.connect(func(_id: String) -> void: _refresh_province())


## Called when the data has been loaded and has no errors.
func setup(engine: SimEngine, names: UiNames, picker: MapPicker) -> void:
	_engine = engine
	_names = names
	_map_view.setup(engine.map, picker, names)


## Clears what is left of the last game. The caller refreshes afterwards.
func start_game() -> void:
	_last_action_label.text = ""
	_log_text.text = "%s\n%s" % [
		_names.date(_engine.months_passed), _names.text("log.opening")]
	_map_view.select(_engine.map.home_id())


func refresh() -> void:
	_refresh_top()
	_refresh_lord()
	_refresh_province()
	_refresh_hover()
	_map_view.refresh()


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

	var sleep := SimStillness.preview(_engine)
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
