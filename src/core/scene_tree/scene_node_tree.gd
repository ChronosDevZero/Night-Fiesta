extends RefCounted
class_name SceneNodeTree

## Linked scene chain. Named SceneNodeTree because Godot owns SceneTree.

var first: SceneNode

var _director: SceneDirector
var _current: SceneNode


func _init(p_first: SceneNode) -> void:
	first = p_first


func init(p_director: SceneDirector) -> void:
	if first == null:
		push_error("SceneNodeTree.init: first is null")
		return
	if p_director == null:
		push_error("SceneNodeTree.init: director is null")
		return
	if _director != null and _director.scene_finished.is_connected(_on_scene_finished):
		_director.scene_finished.disconnect(_on_scene_finished)
	_director = p_director
	_current = first
	_director.scene_finished.connect(_on_scene_finished)


func start() -> void:
	_director.play_node(_current)


func _on_scene_finished(node: SceneNode) -> void:
	if node != _current:
		push_error("SceneNodeTree: scene_finished for unexpected node")
		return
	if node.next == null:
		return
	_current = node.next
	_director.play_node.call_deferred(_current)
