class_name DirectorInstructionRunner
extends RefCounted
## Compile + step execution for scene files and dialogue `do run` lines.
## Callables still bind to SceneDirector; this owns the loop / file read.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


## Run one instruction line from dialogue (same bracket syntax as scene files).
func run(line: String) -> void:
	await run_compiled(PackedStringArray([line]))


## Run several instruction lines in order (honours each line's [wait] and playback pause).
func run_many(lines: Array) -> void:
	var packed := PackedStringArray()
	for item: Variant in lines:
		packed.append(str(item))
	await run_compiled(packed)


func run_compiled(lines: PackedStringArray) -> void:
	if _director == null:
		return
	var generation: int = _director._play_generation
	var steps: Array[InstructionStep] = InstructionCompiler.compile(lines, _director)
	var session: DirectorPlaySession = _director._play_session
	for step: InstructionStep in steps:
		await session.wait_while_paused()
		if generation != _director._play_generation or session.is_play_cancelled():
			return
		if (
			_director._midload_helper != null
			and _director._midload_helper.should_skip_step(step)
		):
			continue
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await session.wait_while_paused()
		if generation != _director._play_generation or session.is_play_cancelled():
			return


## Scene-file step loop: mid-load skip, end_game, end_scene break.
## Early-exits leave director `_busy` false when stale/end_game already finished play.
func execute_scene_steps(steps: Array[InstructionStep], generation: int) -> void:
	if _director == null:
		return
	var session: DirectorPlaySession = _director._play_session
	for step: InstructionStep in steps:
		await session.wait_while_paused()
		if session.is_play_stale(generation):
			return
		if session.try_finish_end_game(generation):
			return
		if (
			_director._midload_helper != null
			and _director._midload_helper.should_skip_step(step)
		):
			continue
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await session.wait_while_paused()
		if session.is_play_stale(generation):
			return
		if session.try_finish_end_game(generation):
			return
		if _director._end_scene:
			return


## Read + compile + execute one scene instruction file (after catalogue is built).
func play_scene_file(node: SceneNode, generation: int) -> void:
	if _director == null or node == null:
		return
	var lines: PackedStringArray = read_instruction_lines(node.instruction_path)
	if lines.is_empty() and not node.instruction_path.is_empty():
		if generation == _director._play_generation:
			_director._finish_play()
		return
	var steps: Array[InstructionStep] = InstructionCompiler.compile(lines, _director)
	await execute_scene_steps(steps, generation)


func read_instruction_lines(path: String) -> PackedStringArray:
	if path.is_empty():
		return PackedStringArray()
	if not FileAccess.file_exists(path):
		push_error("DirectorInstructionRunner: instruction file missing: %s" % path)
		return PackedStringArray()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(
			"DirectorInstructionRunner: failed to open %s (%s)"
			% [path, FileAccess.get_open_error()]
		)
		return PackedStringArray()
	var text: String = file.get_as_text()
	file.close()
	return text.split("\n", false)
