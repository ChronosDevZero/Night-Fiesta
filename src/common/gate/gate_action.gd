class_name GateAction
extends RefCounted
## Shared row for [InputGateManager] dispatch.


var action_id: StringName = &""
## Lower runs first when the gate ticks multiple actions on one registrar.
var priority: int = 0
var enabled: bool = true
var run_in_physics: bool = false
var registrar: GateRegistrar = null
