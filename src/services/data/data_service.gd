class_name DataService
extends IDataService

const SAVE_DIR = "user://saves"
const SAVE_PATH = "user://saves/save.json"
const SAVE_TEMP_PATH = "user://saves/save.json.temp"
const FILE_FORMAT: int = 1

var _factry := SaveDataFactory.new()
var _entries: Dictionary = {}

func _init() -> void:
	_load_file_into()


func _load_file_into():
	var json = JSON.new()
	var data = json.parse_string(SAVE_PATH)
	pass

func load_data(
	p_owner: Variant,
	save_type: String,
	save_id: String,
	version: int
) -> void:
	if p_owner == null || not is_instance_valid(p_owner) :
		push_error("the owner is not valid")
		return
	
	if save_type == null || save_id == null:
		push_error("save_type and save_id field must not be empty")
		return
	
	if not _factry.has_type(save_type):
		push_error("save_type must be registered first")


func save() -> void:
	pass


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.DATA
