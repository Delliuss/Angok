extends CanvasModulate
func _process(_delta: float) -> void:
	color = color.lerp(TimeCycle.get_current_tint(), 0.02)
