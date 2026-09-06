extends RefCounted
class_name SaveData

var _save_type: Enums.DataType
var _save_id: String
var _version: int
var _data :Dictionary
var _owner: Variant


func _init(
	p_save_type: Enums.DataType, 
	p_save_id: String, 
	p_version: int
) -> void:
	_save_type = p_save_type
	_save_id = p_save_id
	_version = p_version
	_data = {}
	_owner = null


func set_data() -> void:
	push_error("SaveData.set_data must be overridden")
	return


func copy_data() -> void:
	push_error("SaveData.copy_data must be overridden")
	return
