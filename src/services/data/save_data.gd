extends RefCounted
class_name SaveData

var save_type: Enums.DataType
var save_id: String
var version: int
var data: Dictionary
var owner: Variant


func _init(
	p_save_type: Enums.DataType,
	p_save_id: String,
	p_version: int,
) -> void:
	save_type = p_save_type
	save_id = p_save_id
	version = p_version
	data = {}
	owner = null


func set_data() -> void:
	push_error("SaveData.set_data must be overridden")
	return


func copy_data() -> void:
	push_error("SaveData.copy_data must be overridden")
	return
