class_name CancellationRegistration
extends RefCounted

var _token: CancellationToken
var _key: int = -1


func _init(token: CancellationToken, key: int) -> void:
	_token = token
	_key = key


func dispose() -> CancellationRegistration:
	if _token != null:
		_token.unregister(_key)
		_token = null
		_key = -1
	return null
