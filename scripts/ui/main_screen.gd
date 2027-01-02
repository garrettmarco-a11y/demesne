class_name MainScreen
extends Control
## The whole screen: loads the data, asks for the lord's name, begins a game and
## shows it. See hub specs, play-screen.md, P4, P5 and P11.

## The only words outside the data, because they must show when names.json fails.
const ERROR_HEADING := "The game data cannot be used."
const MAP_IMAGE_PATH := "res://assets/map/regions.png"
const MIN_WINDOW_SIZE := Vector2i(1152, 720)

var engine := SimEngine.new()
## The generator given to new_game, null before the first game.
var rng: RandomNumberGenerator
var names := UiNames.new()
var picker: MapPicker

@onready var _play_area: PlayArea = %PlayArea
@onready var _start_screen: Control = %StartScreen
@onready var _name_prompt: Label = %NamePrompt
@onready var _name_edit: LineEdit = %NameEdit
@onready var _name_hint: Label = %NameHint
@onready var _begin_button: Button = %BeginButton
@onready var _error_screen: Control = %ErrorScreen
@onready var _error_title: Label = %ErrorTitle
@onready var _error_list: Label = %ErrorList


func _ready() -> void:
	get_window().min_size = MIN_WINDOW_SIZE
	_name_edit.text_changed.connect(func(_text: String) -> void: _refresh_start_screen())
	_name_edit.text_submitted.connect(func(_text: String) -> void: _begin())
	_begin_button.pressed.connect(_begin)
	_play_area.action_pressed.connect(_act)
	names.load_file()
	check_data()


## Shows the engine's state again, and every fixed word again from `names`.
func refresh() -> void:
	if _error_screen.visible:
		return  # there may be no words and no provinces to show
	_refresh_start_screen()
	if engine.phase != "none":
		_play_area.refresh()


## Shows the first screen, or the error screen if any of the data is bad.
func check_data() -> void:
	# The picker belongs to the map data, which may have been loaded again.
	picker = MapPicker.new(_map_image(), engine.map)
	var errors: Array[String] = []
	for found: Array in [names.errors, engine.map.errors, picker.errors, engine.events.errors]:
		errors.append_array(found)
	if not errors.is_empty():
		_show_errors(errors)
		return
	_play_area.setup(engine, names, picker)
	_error_screen.hide()
	_play_area.hide()
	_start_screen.show()
	_refresh_start_screen()
	_name_edit.grab_focus()


func _begin() -> void:
	var lord_name := _typed_name()
	if lord_name == "":
		return
	rng = RandomNumberGenerator.new()
	rng.randomize()
	var result := engine.new_game(rng, lord_name)
	if not result["ok"]:
		_show_errors([result["reason"]])
		return
	names.gloss = true
	_play_area.start_game()
	refresh()
	_start_screen.hide()
	_play_area.show()


func _act(action_id: String, args: Dictionary) -> void:
	var result := engine.act(action_id, args)
	if not result["ok"]:
		_play_area.show_refusal(action_id, args, result["reason"])
		refresh()
		return
	_after_call(result["entries"], true)


## Shows what came of a call to the engine, in the order of play-screen.md P11.
## The log and the play area come last, so that nothing is given away early.
func _after_call(entries: Array, is_action: bool) -> void:
	_play_area.add_entries(entries, is_action)
	refresh()


func _refresh_start_screen() -> void:
	var no_name := _typed_name() == ""
	_name_prompt.text = names.text("start.prompt")
	_name_hint.text = names.text("start.no_name") if no_name else ""
	_begin_button.text = names.text("start.begin")
	_begin_button.disabled = no_name


func _typed_name() -> String:
	return _name_edit.text.strip_edges()


func _show_errors(errors: Array[String]) -> void:
	for line in errors:
		printerr(line)
	_error_title.text = ERROR_HEADING
	_error_list.text = "\n".join(errors)
	_start_screen.hide()
	_play_area.hide()
	_error_screen.show()


## Null if the image cannot be read; the picker reports that.
func _map_image() -> Image:
	var texture := load(MAP_IMAGE_PATH) as Texture2D
	return texture.get_image() if texture != null else null
