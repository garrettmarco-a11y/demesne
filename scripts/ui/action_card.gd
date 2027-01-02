class_name ActionCard
extends VBoxContainer
## One action: its button or buttons, what it does or why it cannot be used, and
## the parts of its chance. See hub specs, play-screen.md, P10. All of it comes
## from the options of the engine; nothing is worked out here.
##
## The scene gives a card its action and a name such as WaitCard. The card makes
## its own parts and names them after it: WaitButton, WaitText and WaitParts.

## A button was pressed. `args` are those of the option it shows.
signal pressed(action_id: String, args: Dictionary)

## The actions with a button for each value of one of their args: that arg, its
## values in order, and the key of the text that names a value.
const CHOICES := {
	"bind_bargain": {
		"arg": "pay", "values": SimActions.PAYMENTS, "name_key": "action.bind_bargain.%s"},
	"study": {"arg": "attribute", "values": SimActions.ATTRIBUTES, "name_key": "term.%s"},
}
const TIP_KEYS := {"hunt_kill": "tip.hunt_kill", "stillness": "tip.sleep"}
const SMALL_SIZE := 14
const PARTS_COLOR := Color("#A8A8A8")
const SEPARATION := 2
## The ground of a button in each of its states. Godot's own is too close to the
## colour of the panel to be seen as a button.
const BUTTON_COLORS := {
	"normal": Color("#343A46"),
	"hover": Color("#465063"),
	"pressed": Color("#262B34"),
	"disabled": Color("#1B1E24"),
}
const BUTTON_PADDING := 4.0
const BUTTON_RADIUS := 3

@export var action_id := ""

## Only for an action with several buttons, otherwise null.
var _title: Label
var _buttons: Array[Button] = []
## For each button the key of its name, and its args without the province.
var _name_keys: Array[String] = []
var _fixed_args: Array[Dictionary] = []
## For each button the args of the option it shows.
var _shown_args: Array[Dictionary] = []
var _text: Label
var _parts: Label


func _ready() -> void:
	add_theme_constant_override("separation", SEPARATION)
	var prefix := str(name).trim_suffix("Card")
	if CHOICES.has(action_id):
		var choice: Dictionary = CHOICES[action_id]
		_title = _add_label(prefix + "Title")
		var row := HBoxContainer.new()
		row.name = prefix + "Buttons"
		row.add_theme_constant_override("separation", SEPARATION)
		add_child(row)
		for value: String in choice["values"]:
			_add_button(row, prefix + value.capitalize() + "Button",
					choice["name_key"] % value, {choice["arg"]: value})
			# Three names with their chances do not fit side by side in 16.
			_buttons[-1].add_theme_font_size_override("font_size", SMALL_SIZE)
	else:
		_add_button(self, prefix + "Button", "action." + action_id, {})
	_text = _add_label(prefix + "Text")
	_text.add_theme_font_size_override("font_size", SMALL_SIZE)
	_parts = _add_label(prefix + "Parts")
	_parts.add_theme_font_size_override("font_size", SMALL_SIZE)
	_parts.add_theme_color_override("font_color", PARTS_COLOR)


## Shows the action's options. `province` is the chosen one, or "".
## `reason_values` gives the values for the text of a reason, from an option's args.
func fill(options: Array[Dictionary], province: String, names: UiNames,
		reason_values: Callable) -> void:
	if _title != null:
		_title.text = names.text("action." + action_id)
	for button in _buttons:
		button.tooltip_text = names.tip(TIP_KEYS[action_id]) if TIP_KEYS.has(action_id) else ""
	var needs_province: bool = SimActions.KEYS[action_id].has("province")
	if needs_province and province == "":
		_fill_without_province(names)
		return

	var available := false
	var reasons: Array[String] = []
	var parts: Array[String] = []
	for i in _buttons.size():
		var args := _fixed_args[i].duplicate()
		if needs_province:
			args["province"] = province
		var option := _option_of(options, args)
		_shown_args[i] = option["args"]
		_buttons[i].disabled = not option["available"]
		_buttons[i].text = names.text(
				"card.chance" if option["chance"] >= 0 else "card.certain",
				{"name": names.text(_name_keys[i]), "chance": option["chance"]})
		if option["available"]:
			available = true
		else:
			_add_once(reasons, names.first(reason_keys(action_id, option["reason"]),
					reason_values.call(option["args"])))
		if option["chance"] >= 0:
			_add_once(parts, parts_text(option["parts"], names))
	if available:
		reasons.push_front(names.text("action.%s.effect" % action_id))
	_text.text = " ".join(reasons)
	_parts.text = "\n".join(parts)
	_parts.visible = not parts.is_empty()


## The keys the text of a reason may have, first to last (P3).
static func reason_keys(action: String, reason: String) -> Array[String]:
	return ["reason.%s.%s" % [action, reason], "reason.%s" % reason]


## The parts of a chance in one line. Every value but the first has its sign.
static func parts_text(parts: Array, names: UiNames) -> String:
	var texts: Array[String] = []
	for part: Dictionary in parts:
		var label: String = part["label"]
		var label_key := "part." + label
		texts.append(names.text("card.part", {
			"label": names.text(label_key) if names.has(label_key) else label,
			"value": str(part["value"]) if texts.is_empty() else "%+d" % part["value"]}))
	return ", ".join(texts)


func _fill_without_province(names: UiNames) -> void:
	for i in _buttons.size():
		_buttons[i].disabled = true
		_buttons[i].text = names.text(_name_keys[i])
	_text.text = names.text("reason.no_province")
	_parts.hide()


func _option_of(options: Array[Dictionary], args: Dictionary) -> Dictionary:
	for option in options:
		if option["action"] == action_id and option["args"] == args:
			return option
	push_error("ActionCard: no option for %s with %s" % [action_id, args])
	return {"args": args, "available": false, "reason": "", "chance": -1, "parts": []}


func _add_button(parent: Node, button_name: String, name_key: String, args: Dictionary) -> void:
	var button := TipButton.new()
	button.name = button_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.disabled = true  # until it shows an option
	for state: String in BUTTON_COLORS:
		var ground := StyleBoxFlat.new()
		ground.bg_color = BUTTON_COLORS[state]
		ground.set_content_margin_all(BUTTON_PADDING)
		ground.set_corner_radius_all(BUTTON_RADIUS)
		button.add_theme_stylebox_override(state, ground)
	var index := _buttons.size()
	button.pressed.connect(func() -> void: pressed.emit(action_id, _shown_args[index]))
	parent.add_child(button)
	_buttons.append(button)
	_name_keys.append(name_key)
	_fixed_args.append(args)
	_shown_args.append({})


func _add_label(label_name: String) -> Label:
	var label := Label.new()
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


static func _add_once(texts: Array[String], text: String) -> void:
	if not texts.has(text):
		texts.append(text)


## A button whose tooltip wraps, like that of a TipLabel.
class TipButton:
	extends Button

	func _make_custom_tooltip(for_text: String) -> Object:
		return TipLabel.wrapped_tip(for_text)
