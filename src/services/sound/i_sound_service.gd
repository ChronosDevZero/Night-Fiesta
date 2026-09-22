class_name ISoundService
extends IService

func play(id: StringName):
	push_error("ISoundService.play must be overridden")

func pause(id: StringName):
	push_error("ISoundService.play must be overridden")

func stop(id: StringName):
	push_error("ISoundService.play must be overridden")

func resume(id: StringName):
	push_error("ISoundService.play must be overridden")

func stop_kind(kind: Enums.SoundKind):
	push_error("ISoundService.play must be overridden")

func stop_all():
	push_error("ISoundService.play must be overridden")
