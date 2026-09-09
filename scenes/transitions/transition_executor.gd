class_name TransitionExecutor
extends RefCounted

## Enums.TransitionId → Callable(nodes: Array, duration: float = …) -> void
var _entries: Dictionary = {}

var _host: Node
var _transition_nodes: TransitionNodes


func _init(p_host: Node, p_transition_nodes: TransitionNodes) -> void:
	_host = p_host
	_transition_nodes = p_transition_nodes
	_entries[Enums.TransitionId.FADE_TO_BLACK] = _fade_to_black
	_entries[Enums.TransitionId.FADE_FROM_BLACK] = _fade_from_black


func play(id: Enums.TransitionId, duration: float = -1.0) -> bool:
	if not _entries.has(id):
		push_error("TransitionExecutor.play: no entry for TransitionId %s." % id)
		return false
	var nodes: Array = _transition_nodes.get_nodes(id)
	if nodes.is_empty():
		return false

	var action: Callable = _entries[id] as Callable
	if duration < 0.0:
		await action.call(nodes)
	else:
		await action.call(nodes, duration)
	return true


func _fade_to_black(nodes: Array, duration: float = 0.5) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	var tween: Tween = TransitionTweenFactory.create(
		_host,
		black_overlay,
		{"color:a": 1.0},
		duration
	)
	await tween.finished


func _fade_from_black(nodes: Array, duration: float = 0.5) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	var tween: Tween = TransitionTweenFactory.create(
		_host,
		black_overlay,
		{"color:a": 0.0},
		duration
	)
	await tween.finished
