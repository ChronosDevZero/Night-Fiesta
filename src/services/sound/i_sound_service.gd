class_name ISoundService
extends IService

func play(_config: SoundPlayConfig) -> void:
	push_error("ISoundService.play must be overridden")

func pause(_config: SoundPlayConfig) -> void:
	push_error("ISoundService.play must be overridden")

func stop(_config: SoundPlayConfig) -> void:
	push_error("ISoundService.play must be overridden")

func resume(_config: SoundPlayConfig) -> void:
	push_error("ISoundService.play must be overridden")

func stop_kind(_kind: Enums.SoundKind) -> void:
	push_error("ISoundService.play must be overridden")

func stop_all() -> void:
	push_error("ISoundService.play must be overridden")
