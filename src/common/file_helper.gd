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


## Promote [param temp_path] onto [param target_path], keeping the previous target as
## [param backup_path]. Does not delete the live target before a backup exists.
## Windows-safe: remove existing backup, rename target → backup, rename temp → target.
static func promote_temp_with_backup(
	target_path: String,
	temp_path: String,
	backup_path: String,
) -> bool:
	if not FileAccess.file_exists(temp_path):
		push_error("failed to promote: temp missing %s" % temp_path)
		return false
	if FileAccess.file_exists(target_path):
		if FileAccess.file_exists(backup_path):
			var remove_back: Error = DirAccess.remove_absolute(backup_path)
			if remove_back != OK:
				push_error("failed to remove backup %s" % backup_path)
				return false
		var rename_to_back: Error = DirAccess.rename_absolute(target_path, backup_path)
		if rename_to_back != OK:
			push_error("failed to rename %s to %s" % [target_path, backup_path])
			return false
	var rename_temp: Error = DirAccess.rename_absolute(temp_path, target_path)
	if rename_temp != OK:
		push_error("failed to rename %s to %s" % [temp_path, target_path])
		return false
	return true
