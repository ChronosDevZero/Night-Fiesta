class_name TransitionTweenFactory
extends RefCounted
## Builds parallel property tweens for transition / balloon motion.


static func create(
	host: Node,
	target: Object,
	properties: Dictionary,
	duration: float,
	trans_type: Tween.TransitionType = Tween.TRANS_LINEAR,
	ease_type: Tween.EaseType = Tween.EASE_IN_OUT
) -> Tween:
	var tween: Tween = host.create_tween()
	tween.set_parallel(true)
	tween.set_trans(trans_type)
	tween.set_ease(ease_type)
	for property_name: String in properties:
		tween.tween_property(target, NodePath(property_name), properties[property_name], duration)
	return tween
