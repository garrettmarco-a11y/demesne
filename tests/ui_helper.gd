extends RefCounted
## Plays the real screen with real events, without a window: play-screen.md,
## "Testing scenes without a window". Not a test itself. Use:
##     const UiHelper := preload("res://tests/ui_helper.gd")
##     var ui := UiHelper.new()
##     await ui.open()
##     await ui.start()
##     ...
##     ui.close()
## Every call that sends something waits a frame, so it needs `await`.

const SCENE_PATH := "res://scenes/main.tscn"
const SIZE := Vector2i(1440, 900)

var main: MainScreen
var viewport: SubViewport


## Opens the screen in a viewport of its own; the root window is too small.
func open() -> MainScreen:
	viewport = SubViewport.new()
	viewport.size = SIZE
	_tree().root.add_child(viewport)
	# As a window does when the mouse enters it. Without this no control is told
	# that the mouse has left it.
	viewport.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	main = (load(SCENE_PATH) as PackedScene).instantiate()
	viewport.add_child(main)
	await frame()
	return main


## Call it at the end of each test.
func close() -> void:
	viewport.free()


func frame() -> void:
	await _tree().process_frame


## The control of that name, or null.
func find(name: String) -> Control:
	return main.find_child(name, true, false) as Control


## Clicks the middle of a control, scrolled into view. Returns whether its
## `pressed` signal fired. A control that is not shown gets no click.
func click(name: String) -> bool:
	var control := find(name)
	if control == null or not control.is_visible_in_tree():
		return false
	var parent := control.get_parent()
	while parent != null and parent != viewport:
		if parent is ScrollContainer:
			parent.ensure_control_visible(control)
		parent = parent.get_parent()
	await frame()
	var fired := [false]
	var on_pressed := func() -> void: fired[0] = true
	if control is BaseButton:
		control.pressed.connect(on_pressed)
	await click_at(middle(control))
	if control is BaseButton:
		control.pressed.disconnect(on_pressed)
	return fired[0]


## Moves to a point of the canvas and clicks there.
func click_at(point: Vector2) -> void:
	_send_move(point)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		viewport.push_input(event, true)
	await frame()


## Turns the wheel so many times at a point, up or down.
func wheel_at(point: Vector2, button: MouseButton, times: int) -> void:
	_send_move(point)
	for i in times:
		for pressed: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = button
			event.pressed = pressed
			viewport.push_input(event, true)
	await frame()


func move_to(point: Vector2) -> void:
	_send_move(point)
	await frame()


## Clicks the name field and types, one key for each character.
func type(text: String) -> void:
	await click("NameEdit")
	for letter in text:
		_send_key(KEY_NONE, letter.unicode_at(0))
	await frame()


## Presses a key that is not a letter, such as KEY_ENTER.
func press(key: Key) -> void:
	_send_key(key, 0)
	await frame()


func start(name := "Radu") -> void:
	await type(name)
	await click("BeginButton")
	await frame()


## Whether the control is there and visible in the tree.
func shown(name: String) -> bool:
	var control := find(name)
	return control != null and control.is_visible_in_tree()


func text(name: String) -> String:
	var control := find(name)
	if control == null:
		return "no control %s" % name
	if control is RichTextLabel:
		return control.get_parsed_text()
	return control.get("text")


func middle(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size / 2.0)


func _send_move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)


func _send_key(key: Key, unicode: int) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.unicode = unicode
		event.pressed = pressed
		viewport.push_input(event, true)


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
