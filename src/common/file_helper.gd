class_name FileHelper
extends RefCounted


static func ensure_dir(dir_path: String) -> bool:
	if DirAccess.dir_exists_absolute(dir_path):
		return true
	var make_dir_error: Error = DirAccess.make_dir_recursive_absolute(dir_path)
	if make_dir_error != OK:
		push_error("failed to create %s" % dir_path)
		return false
	return true


static func replace_file(target_path: String, source_path: String) -> bool:
	if FileAccess.file_exists(target_path):
		var remove_error: Error = DirAccess.remove_absolute(target_path)
		if remove_error != OK:
			push_error("failed to remove %s" % target_path)
			return false
	var rename_error: Error = DirAccess.rename_absolute(source_path, target_path)
	if rename_error != OK:
		push_error("failed to rename %s to %s" % [source_path, target_path])
		return false
	return true
