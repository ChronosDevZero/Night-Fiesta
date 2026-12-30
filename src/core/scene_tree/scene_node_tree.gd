extends RefCounted
class_name SceneNodeTree

## Linked scene chain. Named SceneNodeTree because Godot owns SceneTree.

var first: SceneNode
## scene_id int → node (avoids resolve_next / circular .next walks).
var _nodes_by_id: Dictionary = {}

var _cancelable := CancelableObject.new()
var _director: SceneDirector
var _current: SceneNode


func _init(p_first: SceneNode) -> void:
	first = p_first


func index_node(node: SceneNode) -> void:
	if node == null:
		return
	_nodes_by_id[int(node.scene_id)] = node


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
	_nodes_by_id.clear()


func start() -> void:
	if _director == null:
		push_error("SceneNodeTree.start: director is null")
		return
	_director.play_node(_current)


## Resume mid-run: seek [param bookmark] scene, then Director catch-up to line.
func start_from_bookmark(bookmark: DialogueBookmark) -> void:
	if _director == null:
		push_error("SceneNodeTree.start_from_bookmark: director is null")
		return
	if bookmark == null or not bookmark.has_progress:
		start()
		return
	var target: SceneNode = find_node_by_scene_id(bookmark.get_scene_id())
	if target == null:
		push_error(
			"SceneNodeTree.start_from_bookmark: no node for scene_id %s"
			% bookmark.scene_id
		)
		start()
		return
	_current = target
	_director.play_node_from_bookmark(target, bookmark)


func play_at(node: SceneNode) -> void:
	if _director == null:
		push_error("SceneNodeTree.play_at: director is null")
		return
	if node == null:
		push_error("SceneNodeTree.play_at: node is null")
		return
	_current = node
	_director.play_node(node)


func get_first_night_node() -> SceneNode:
	return find_node_by_scene_id(Enums.SceneId.INTRO)


func get_menu_node() -> SceneNode:
	return find_node_by_scene_id(Enums.SceneId.MAIN_MENU)


func find_node_by_scene_id(p_scene_id: Enums.SceneId) -> SceneNode:
	return _nodes_by_id.get(int(p_scene_id), null) as SceneNode


func get_current() -> SceneNode:
	return _current


func _on_scene_finished(node: SceneNode) -> void:
	if node != _current:
		push_error("SceneNodeTree: scene_finished for unexpected node")
		return
	var following: SceneNode = node.get_following()
	if following == null:
		push_error("SceneNodeTree: no following node after %s" % node.scene_id)
		if _director != null:
			_director.force_end_game()
		return
	_current = following
	_director.play_node.call_deferred(_current)
