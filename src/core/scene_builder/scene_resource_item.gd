extends RefCounted
class_name SceneResourceItem

var file_name: StringName
var file_type: Enums.AssetType


func _init(p_file_name: StringName, p_file_type: Enums.AssetType) -> void:
	file_name = p_file_name
	file_type = p_file_type
