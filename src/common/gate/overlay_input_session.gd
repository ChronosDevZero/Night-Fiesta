class_name OverlayInputSession
extends RefCounted
## Register overlay actions + optional gate block layer; teardown pops then unregisters.


var _host: Node
var _input_service: InputService
var _input_registrar: InputRegistrar
var _gate_pushed: bool = false


func _init(host: Node) -> void:
	_host = host


func get_input_service() -> InputService:
	return ensure_service()


func get_registrar() -> InputRegistrar:
	return _input_registrar


func ensure_service() -> InputService:
	if _input_service != null:
		return _input_service
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	return _input_service


## Creates (or replaces) the overlay registrar. Returns null if InputService/host missing.
func register(registrar_id: StringName, configs: Array[InputActionConfig]) -> InputRegistrar:
	unregister()
	if _host == null or not is_instance_valid(_host):
		push_error("OverlayInputSession.register: host is null")
		return null
	if ensure_service() == null:
		push_error("OverlayInputSession.register: InputService missing")
		return null
	_input_registrar = _input_service.create_registrar(registrar_id, configs, _host)
	return _input_registrar


func unregister() -> void:
	if _input_service == null or _input_registrar == null:
		_input_registrar = null
		return
	_input_service.unregister_consumer(_input_registrar)
	_input_registrar = null


## Push [method GateService.block_all_except], keeping this registrar (+ god_mode by default).
func push_gate(
	extra_keep: Array[GateRegistrar] = [],
	keep_god_mode: bool = true,
) -> void:
	if _gate_pushed:
		return
	if ensure_service() == null:
		return
	var keep: Array[GateRegistrar] = []
	if _input_registrar != null:
		keep.append(_input_registrar)
	for registrar: GateRegistrar in extra_keep:
		if registrar != null and not keep.has(registrar):
			keep.append(registrar)
	if keep_god_mode:
		var god_reg: GateRegistrar = _input_service.get_registrar(&"god_mode")
		if god_reg != null and not keep.has(god_reg):
			keep.append(god_reg)
	_input_service.block_all_except(keep)
	_gate_pushed = true


func pop_gate() -> void:
	if not _gate_pushed:
		return
	if _input_service != null:
		_input_service.restore_blocked()
	_gate_pushed = false


## Pop gate (if pushed) then unregister. Safe to call from cancel / finish.
func teardown() -> void:
	pop_gate()
	unregister()
