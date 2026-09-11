class_name GateRegistrar
extends RefCounted
## Shared registration token for [InputGateManager] consumers.


var registrar_id: StringName = &""
var is_blocked: bool = false
## Scene node that owns this registrar.
var host: Node = null
## [StringName] action_id → [GateAction].
var actions: Dictionary = {}


func set_actions(p_actions: Dictionary) -> void:
	actions.clear()
	for action_id: StringName in p_actions:
		var action: GateAction = p_actions[action_id] as GateAction
		if action == null:
			push_error(
				"GateRegistrar.set_actions: null action for id '%s' on '%s'"
				% [action_id, registrar_id]
			)
			continue
		if action.action_id != action_id:
			push_error(
				"GateRegistrar.set_actions: key '%s' != action.action_id '%s'"
				% [action_id, action.action_id]
			)
			continue
		set_action(action)
	actions = GateSort.sort_actions_by_priority(actions)

func set_action(action: GateAction) -> void:
	if action == null:
		return
	if action.action_id.is_empty():
		push_error("GateRegistrar.set_action: action_id is empty")
		return
	if actions.has(action.action_id):
		push_error(
			"GateRegistrar.set_action: duplicate action_id '%s' on '%s'"
			% [action.action_id, registrar_id]
		)
		return
	action.registrar = self
	actions[action.action_id] = action


func get_action(action_id: StringName) -> GateAction:
	return actions.get(action_id, null) as GateAction

func has_action(action_id: StringName) -> bool:
	return actions.has(action_id)

func remove_action(action_id: StringName) -> void:
	actions.erase(action_id)

func clear_actions() -> void:
	actions.clear()
