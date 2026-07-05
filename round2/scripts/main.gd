extends Node2D

func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.02, 0.025, 0.03))
	draw_string(ThemeDB.fallback_font, Vector2(36, 58), "Anchor Racer", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, Color(0.9, 0.92, 0.88))
