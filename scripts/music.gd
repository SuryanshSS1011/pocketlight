class_name Music
extends RefCounted
## Picks the music for each part of the game. Tracks load from res://assets/audio/music/;
## anything missing falls back to the original garden ambience loop.

const FALLBACK: AudioStream = preload("res://assets/garden-ambience.wav")
const TRACKS := {
	&"title": "title",
	&"courtyard": "garden",
	&"workshop": "garden",
	&"pond": "moonpond",
	&"archive": "archive",
	&"ending": "ending",
}

static var current: AudioStream


static func for_area(area: StringName) -> AudioStream:
	var path := "res://assets/audio/music/%s.ogg" % TRACKS.get(area, "garden")
	if ResourceLoader.exists(path):
		return load(path)
	return null if area in [&"title", &"ending"] else FALLBACK


## Crossfade to the area's track. Does nothing if that track is already playing.
static func play(area: StringName, fade := 1.5) -> void:
	var manager := Engine.get_singleton("SoundManager") if Engine.has_singleton("SoundManager") else null
	if manager == null:
		return
	var track := for_area(area)
	if track == null:
		manager.stop_music(fade)
		current = null
		return
	if track == current and manager.is_music_playing(track):
		return
	current = track
	manager.play_music(track, fade)


static func stop(fade := 1.0) -> void:
	current = null
	if Engine.has_singleton("SoundManager"):
		Engine.get_singleton("SoundManager").stop_music(fade)
