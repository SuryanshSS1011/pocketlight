class_name Sfx
extends RefCounted
## Named sound effects routed through SoundManager. Missing files are skipped, so a
## sound can be added later just by dropping it into assets/audio/ with the right name.

const FILES := {
	&"chime": "res://assets/discovery.wav",
	&"note": "res://assets/discovery.wav",
}

static var enabled := true
static var _streams := {}


static func stream(id: StringName) -> AudioStream:
	if not _streams.has(id):
		var path: String = FILES.get(id, "res://assets/audio/%s.ogg" % id)
		_streams[id] = load(path) if ResourceLoader.exists(path) else null
	return _streams[id]


static func play(id: StringName, pitch := 1.0) -> void:
	var s := stream(id)
	if enabled and s and _manager():
		_manager().play_sound_with_pitch(s, pitch)


static func ui(id: StringName, pitch := 1.0) -> void:
	var s := stream(id)
	if enabled and s and _manager():
		_manager().play_ui_sound_with_pitch(s, pitch)


static func _manager() -> Node:
	return Engine.get_singleton("SoundManager") if Engine.has_singleton("SoundManager") else null
