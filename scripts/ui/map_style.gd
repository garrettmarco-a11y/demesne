class_name MapStyle
extends RefCounted
## Turns a province's numbers into the colours, texts and marks the map shows.
## See the map spec, M14 to M18. Sizes and widths are in screen pixels.

# The layers of the map (M14).
const BACKGROUND := Color("#0B0C0E")
const UNLOADED_FILL := Color("#191B1F")
const UNLOADED_OUTLINE := Color("#2A2D33")
const UNLOADED_OUTLINE_WIDTH := 1.0
const PROVINCE_OUTLINE := Color("#0B0C0E")
const PROVINCE_OUTLINE_WIDTH := 2.0
const HIGHLIGHT_EDGE := Color("#16130D")
const HIGHLIGHT := Color("#FFFFFF")
const HOVER_EDGE_WIDTH := 5.0
const HOVER_WIDTH := 2.0
const SELECTED_EDGE_WIDTH := 9.0
const SELECTED_WIDTH := 5.0

# The fill by Grip (M15).
const SLATE_LOW := Color("#33373E")
const SLATE_HIGH := Color("#4F5661")
const GOLD_LOW := Color("#C9A227")
const GOLD_HIGH := Color("#F0CC55")

# Labels and marks (M16).
const TEXT_ON_SLATE := Color("#F2EFE6")
const TEXT_ON_GOLD := Color("#16130D")
const PLATE := Color("#16130D")
const NAME_SIZE := 18
const NUMBERS_SIZE := 14
const TOWER_SIZE := Vector2(12, 14)
const MARK_WIDTH := 14.0
const MARK_CLOSED := "closed"
const MARK_OPEN := "open"
const MARK_ALARM := "alarm"
const MARK_CLOSED_COLOR := Color("#A8A8A8")
const MARK_OPEN_COLOR := Color("#FFB347")
const MARK_ALARM_COLOR := Color("#FF7A6B")


## What one loaded province shows. The caller gets needed and maximum from the
## rules.
static func province(grip: int, needed: int, maximum: int, suspicion: int,
		suspicion_max: int) -> Dictionary:
	var held := grip >= needed
	var fill: Color
	if held:
		fill = GOLD_LOW.lerp(GOLD_HIGH, _position(grip - needed, maximum - needed))
	else:
		fill = SLATE_LOW.lerp(SLATE_HIGH, _position(grip, needed))

	var mark := MARK_OPEN
	var mark_color := MARK_OPEN_COLOR
	if suspicion <= 0:
		mark = MARK_CLOSED
		mark_color = MARK_CLOSED_COLOR
	elif suspicion >= suspicion_max:
		mark = MARK_ALARM
		mark_color = MARK_ALARM_COLOR

	return {
		"fill": fill,
		"text": TEXT_ON_GOLD if held else TEXT_ON_SLATE,
		"tower": held,
		"grip_numbers": "%d/%d" % [grip, needed],
		"mark": mark,
		"mark_numbers": "%d/%d" % [suspicion, suspicion_max],
		"mark_color": mark_color,
	}


## How far along a range a value is, from 0 to 1. An empty range gives 0.
static func _position(value: int, length: int) -> float:
	return clampf(float(value) / length, 0.0, 1.0) if length > 0 else 0.0
