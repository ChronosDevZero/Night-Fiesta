extends RefCounted
class_name SceneNodeTree

## Linked scene chain. Named SceneNodeTree because Godot owns SceneTree.

var first: SceneNode

var _cancelable := CancelableObject.new()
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


## Optional. Null → Tree is its own lifetime root.
func bind_root_token(p_root_token: CancellationToken = null) -> void:
	if _cancelable.object_token != null:
		return
	_cancelable.bind(p_root_token, _on_object_cancelled)
	if _director != null:
		_director.bind_lifetime_token(_cancelable.object_token)


func get_object_token() -> CancellationToken:
	return _cancelable.object_token


func _on_object_cancelled() -> void:
	if _director != null and _director.scene_finished.is_connected(_on_scene_finished):
		_director.scene_finished.disconnect(_on_scene_finished)
	_director = null
	_current = null
	first = null


func start() -> void:
	_director.play_node(_current)


func get_current() -> SceneNode:
	return _current


func _on_scene_finished(node: SceneNode) -> void:
	if node != _current:
		push_error("SceneNodeTree: scene_finished for unexpected node")
		return
	if node.next == null:
		return
	_current = node.next
	_director.play_node.call_deferred(_current)
