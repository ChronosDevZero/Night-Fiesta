extends RefCounted
class_name SceneNodeTree

## Linked scene chain. Named SceneNodeTree because Godot owns SceneTree.

var first: SceneNode
## Linked from Orchestrator.root_token. Reminted on god hop only.
var token: CancellationToken

var _director: SceneDirector
var _current: SceneNode
var _root_token: CancellationToken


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


func bind_root_token(p_root_token: CancellationToken) -> void:
	if p_root_token == null:
		push_error("SceneNodeTree.bind_root_token: root is null")
		return
	_root_token = p_root_token
	token = CancellationToken.create_linked(_root_token)
	if _director != null:
		_director.bind_play_token(token)


## God hop only: cancel cascade, then mint a fresh tree token and re-link director/builder.
func cancel_and_remint() -> void:
	cancel_play()
	remint_from_root()


func cancel_play() -> void:
	if token != null:
		token.cancel()


func remint_from_root() -> void:
	if _root_token == null:
		push_error("SceneNodeTree.remint_from_root: root token is null")
		return
	token = CancellationToken.create_linked(_root_token)
	if _director != null:
		_director.remint_play_token(token)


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
