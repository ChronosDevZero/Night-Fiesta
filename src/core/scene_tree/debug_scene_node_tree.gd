extends SceneNodeTree
class_name DebugSceneNodeTree

## Debug night chain (doubly-linked DebugSceneNode). God hop: cancel → wipe → remint → play.


const _ACTION_PREV: StringName = &"god_mode_prev"
const _ACTION_NEXT: StringName = &"god_mode_next"
const _ACTION_REPLAY: StringName = &"god_mode_replay"

var _input_service: InputService
var _input_registrar: InputRegistrar


func goto_prev() -> void:
	var current_debug: DebugSceneNode = _current as DebugSceneNode
	if current_debug == null:
		push_error("DebugSceneNodeTree.goto_prev: current is not DebugSceneNode")
		return
	var target: DebugSceneNode = current_debug.prev
	if target == null:
		target = current_debug
	_hop(target)


func goto_next() -> void:
	var current_debug: DebugSceneNode = _current as DebugSceneNode
	if current_debug == null:
		push_error("DebugSceneNodeTree.goto_next: current is not DebugSceneNode")
		return
	var target: DebugSceneNode = current_debug.next as DebugSceneNode
	if target == null:
		target = current_debug
	_hop(target)


func replay_current() -> void:
	var current_debug: DebugSceneNode = _current as DebugSceneNode
	if current_debug == null:
		push_error("DebugSceneNodeTree.replay_current: current is not DebugSceneNode")
		return
	_hop(current_debug)


## Host must be a live Node (Orchestrator). No extra Node required.
func register_nav_input(host: Node) -> void:
	unregister_nav_input()
	if host == null:
		push_error("DebugSceneNodeTree.register_nav_input: host is null")
		return
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	if _input_service == null:
		push_error("DebugSceneNodeTree.register_nav_input: InputService missing")
		return
	var prev_kinds: Array[int] = [Enums.InputKind.GOD_MODE_PREV]
	var next_kinds: Array[int] = [Enums.InputKind.GOD_MODE_NEXT]
	var replay_kinds: Array[int] = [Enums.InputKind.GOD_MODE_REPLAY]
	var configs: Array[InputActionConfig] = [
		_input_service.make_input_config(
			_ACTION_PREV,
			prev_kinds,
			_on_god_prev,
			0,
			true,
			false,
		),
		_input_service.make_input_config(
			_ACTION_NEXT,
			next_kinds,
			_on_god_next,
			0,
			true,
			false,
		),
		_input_service.make_input_config(
			_ACTION_REPLAY,
			replay_kinds,
			_on_god_replay,
			0,
			true,
			false,
		),
	]
	var registrar_id := StringName("god_mode_%d" % host.get_instance_id())
	_input_registrar = _input_service.create_registrar(registrar_id, configs, host)


func unregister_nav_input() -> void:
	if _input_service == null or _input_registrar == null:
		_input_service = null
		_input_registrar = null
		return
	_input_service.unregister_consumer(_input_registrar)
	_input_service = null
	_input_registrar = null


func _on_god_prev(inputs: Dictionary) -> void:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.GOD_MODE_PREV):
		return
	goto_prev()


func _on_god_next(inputs: Dictionary) -> void:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.GOD_MODE_NEXT):
		return
	goto_next()


func _on_god_replay(inputs: Dictionary) -> void:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.GOD_MODE_REPLAY):
		return
	replay_current()


func _hop(target: DebugSceneNode) -> void:
	if target == null:
		push_error("DebugSceneNodeTree._hop: target is null")
		return
	if _director == null:
		push_error("DebugSceneNodeTree._hop: director is null")
		return

	# New hop while hopping: cancel again (no ignore).
	_director.abort_play_for_hop()
	cancel_play()
	_clear_presentation_sync()

	var stage_owner: Node = _director.get_stage_owner()
	if stage_owner != null and stage_owner.has_method(&"despawn_all_packed"):
		stage_owner.call(&"despawn_all_packed")
	else:
		push_error("DebugSceneNodeTree._hop: stage owner missing despawn_all_packed")

	if _director.builder != null:
		_director.builder.wipe_catalogue()
	else:
		push_error("DebugSceneNodeTree._hop: builder is null")

	if _director.game_state != null:
		_director.game_state.reset_all()
	else:
		push_error("DebugSceneNodeTree._hop: game_state is null")

	remint_from_root()
	_current = target
	_director.play_node(_current)


func _clear_presentation_sync() -> void:
	if _director.dialogue_handler != null:
		_director.dialogue_handler.abort()
	if _director.log_handler != null:
		_director.log_handler.force_close()
	if _director.actor_handler != null:
		_director.actor_handler.clear()
	if _director.transition_handler != null:
		_director.transition_handler.stop()
	_director.set_playback_paused(false)
