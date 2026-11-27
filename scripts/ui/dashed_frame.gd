class_name DashedFrame
extends MarginContainer

var stroke_color: Color = UWPalette.INK_TECHNICAL
var fill_color: Color = Color(1.0, 1.0, 1.0, 0.42)
var dash_length: float = 6.0
var stroke_width: float = 1.5


func _init(pad_x: int = 16, pad_y: int = 12) -> void:
	add_theme_constant_override("margin_left", pad_x)
	add_theme_constant_override("margin_right", pad_x)
	add_theme_constant_override("margin_top", pad_y)
	add_theme_constant_override("margin_bottom", pad_y)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, fill_color, true)
	var tl := Vector2(1.0, 1.0)
	var tr := Vector2(size.x - 1.0, 1.0)
	var br := Vector2(size.x - 1.0, size.y - 1.0)
	var bl := Vector2(1.0, size.y - 1.0)
	draw_dashed_line(tl, tr, stroke_color, stroke_width, dash_length, true)
	draw_dashed_line(tr, br, stroke_color, stroke_width, dash_length, true)
	draw_dashed_line(br, bl, stroke_color, stroke_width, dash_length, true)
	draw_dashed_line(bl, tl, stroke_color, stroke_width, dash_length, true)
