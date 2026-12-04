class_name Sfx
extends RefCounted
## Named sound effects routed through SoundManager. A sound named `x` loads from
## res://assets/audio/x.ogg; variants x_2.ogg, x_3.ogg are rotated by play_variant().
## Missing files are skipped, so sounds can be added later just by dropping them in.

## Fallbacks for sounds that have no file of their own yet.
const FALLBACK := {&"chime": "res://assets/discovery.wav"}

static var enabled := true
static var _streams := {}
static var _variant_index := {}


static func stream(id: StringName) -> AudioStream:
	if not _streams.has(id):
		var path := "res://assets/audio/%s.ogg" % id
		if not ResourceLoader.exists(path):
			path = FALLBACK.get(id, "")
		_streams[id] = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	return _streams[id]


static func play(id: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	var s := stream(id)
	if enabled and s and _manager():
		var player: AudioStreamPlayer = _manager().play_sound_with_pitch(s, pitch)
		if player:
			player.volume_db = volume_db


static func ui(id: StringName, pitch := 1.0) -> void:
	var s := stream(id)
	if enabled and s and _manager():
		_manager().play_ui_sound_with_pitch(s, pitch)


## Play `id`, `id_2` or `id_3` in turn, with a little pitch spread, so repeated
## sounds (footsteps) don't machine-gun.
static func play_variant(id: StringName, spread := 0.06, volume_db := -9.0) -> void:
	var options: Array[StringName] = []
	for suffix in ["", "_2", "_3"]:
		var candidate := StringName(String(id) + suffix)
		if stream(candidate):
			options.append(candidate)
	if options.is_empty():
		return
	var index: int = (_variant_index.get(id, -1) + 1 + randi() % maxi(1, options.size() - 1)) % options.size()
	_variant_index[id] = index
	play(options[index], randf_range(1.0 - spread, 1.0 + spread), volume_db)


static func _manager() -> Node:
	return Engine.get_singleton("SoundManager") if Engine.has_singleton("SoundManager") else null
