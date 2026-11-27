class_name SpeechBubble
extends MarginContainer

var tail_width: float = 12.0


func _init() -> void:
	add_theme_constant_override("margin_left", 24)
	add_theme_constant_override("margin_right", 14)
	add_theme_constant_override("margin_top", 8)
	add_theme_constant_override("margin_bottom", 8)


func _draw() -> void:
	var box_rect := Rect2(Vector2(tail_width, 1.0), Vector2(size.x - tail_width - 2.0, size.y - 2.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = UWPalette.PAPER_WHITE
	sb.border_color = UWPalette.INK_PRIMARY
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.06, 0.08, 0.12, 0.08)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, box_rect)

	# Crisp speech pointer on lower-left pointing toward Contestant glyph
	var base_y := size.y - 14.0
	var tip := Vector2(2.0, base_y + 4.0)
	var p_top := Vector2(tail_width + 2.0, base_y - 6.0)
	var p_bot := Vector2(tail_width + 2.0, base_y + 5.0)
	draw_colored_polygon(PackedVector2Array([tip, p_top, p_bot]), UWPalette.PAPER_WHITE)
	draw_line(tip, p_top, UWPalette.INK_PRIMARY, 2.0, true)
	draw_line(tip, p_bot, UWPalette.INK_PRIMARY, 2.0, true)
