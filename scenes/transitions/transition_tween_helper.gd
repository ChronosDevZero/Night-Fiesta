class_name TransitionTweenHelper
extends RefCounted


static func tween_color_alpha(
	host: Node,
	rect: ColorRect,
	target_alpha: float,
	duration: float
) -> void:
	var tween: Tween = host.create_tween()
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(rect, "color:a", target_alpha, duration)
	await tween.finished
