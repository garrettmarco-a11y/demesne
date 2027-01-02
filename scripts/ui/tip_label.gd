class_name TipLabel
extends Label
## A label whose tooltip wraps and hides what is behind it. Godot shows a tooltip
## as one line, however long, on a ground that lets other text through.

## The widest a line of a tooltip gets, in canvas units.
const TIP_WIDTH := 420.0
const TIP_COLOR := Color("#2A2D33")
const TIP_PADDING := 8.0


func _make_custom_tooltip(for_text: String) -> Object:
	return wrapped_tip(for_text)


## The label to show for a tooltip. Any control can return it from its own
## _make_custom_tooltip.
static func wrapped_tip(for_text: String) -> Label:
	var tip := Label.new()
	tip.text = for_text
	var ground := StyleBoxFlat.new()
	ground.bg_color = TIP_COLOR
	ground.set_content_margin_all(TIP_PADDING)
	tip.add_theme_stylebox_override("normal", ground)
	var width := ThemeDB.fallback_font.get_string_size(
			for_text, HORIZONTAL_ALIGNMENT_LEFT, -1, ThemeDB.fallback_font_size).x
	if width + 2.0 * TIP_PADDING > TIP_WIDTH:
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = TIP_WIDTH
		# The height of a label that wraps follows from the width it has.
		tip.size.x = TIP_WIDTH
	return tip
