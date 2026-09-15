extends RefCounted
class_name SceneBuildingItemsCatalogue

var backgrounds: Dictionary[StringName, SceneBuildingItem] = {}
var actor_sprites: Dictionary[StringName, SceneBuildingItem] = {}
var background_music: Dictionary[StringName, SceneBuildingItem] = {}
var sound_effects: Dictionary[StringName, SceneBuildingItem] = {}
var dialogues: Dictionary[StringName, SceneBuildingItem] = {}
var packed_scenes: Dictionary[StringName, SceneBuildingItem] = {}
var voice_lines: Dictionary[StringName, SceneBuildingItem] = {}
