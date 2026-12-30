class_name GateSort
extends RefCounted
## Sort helpers for gate actions.


static func sort_actions_by_priority(actions: Dictionary) -> Dictionary:
	var entries: Array[Dictionary] = []
	for action_id: StringName in actions:
		var action: GateAction = actions[action_id] as GateAction
		if action == null:
			continue
		entries.append({"id": action_id, "action": action, "priority": action.priority})
	entries.sort_custom(_compare_action_entries)
	var sorted: Dictionary = {}
	for entry: Dictionary in entries:
		sorted[entry.id] = entry.action
	return sorted

static func _compare_action_entries(a: Dictionary, b: Dictionary) -> bool:
	return int(a.priority) < int(b.priority)
