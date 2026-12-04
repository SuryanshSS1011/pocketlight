class_name Levels
extends RefCounted
## The adventure is played as short levels. Each one starts from a fixed story state,
## keeps Milo inside its own rooms, and ends with a clear win. Levels unlock in order;
## which ones are unlocked, finished, and which stars were found is the campaign save.

const CAMPAIGN := "user://pocketlight-levels.json"

## id, name, blurb, rooms Milo may use, starting room and spawn, starting charge,
## story flags already true when the level starts, memories already held, the level's
## lantern stars, and a one-line goal for the level card.
const LIST := [
	{
		"id": "lamp",
		"name": "Light the Lamp",
		"blurb": "The garden is dark. Reach Nia’s workshop, rewire the lantern circuit and find Milo’s old photograph.",
		"goal": "Rewire the circuit and find the photograph",
		"rooms": ["courtyard", "workshop"],
		"room": "courtyard",
		"spawn": "default",
		"battery": 75.0,
		"flags": [],
		"memories": [],
		"stars": ["courtyard_bench", "courtyard_tree", "courtyard_high", "workshop_rafter"],
	},
	{
		"id": "crossing",
		"name": "Moonpond Crossing",
		"blurb": "Team up with Pip to raise the broken crossing, slip past the shadow wisps and return his lost invitation.",
		"goal": "Open the crossing and return Pip’s invitation",
		"rooms": ["pond"],
		"room": "pond",
		"spawn": "from_courtyard",
		"battery": 80.0,
		"flags": ["repaired", "lens", "speaker"],
		"memories": ["photograph"],
		"stars": ["pond_dock", "pond_lily", "pond_stones"],
	},
	{
		"id": "song",
		"name": "The Archive Song",
		"blurb": "Play back Nia’s lost song in the dark archive, then carry every memory to the beacon.",
		"goal": "Restore the song and light the beacon",
		"rooms": ["archive"],
		"room": "archive",
		"spawn": "from_pond",
		"battery": 80.0,
		"flags": ["repaired", "lens", "speaker", "pip_joined", "bridge", "delivered"],
		"memories": ["photograph", "postcard"],
		"stars": ["archive_shelf", "archive_high"],
	},
]

## Highest level index the player may start (0-based).
var unlocked := 0
## Level ids finished at least once.
var completed: Array[String] = []
## Every lantern star and echo ever found, across all levels.
var stars: Array[String] = []
var echoes: Array[String] = []
## Fastest finish per level id, in seconds.
var best_time: Dictionary = {}


static func count() -> int:
	return LIST.size()


static func info(index: int) -> Dictionary:
	return LIST[clampi(index, 0, LIST.size() - 1)]


static func index_of_room(room: String) -> int:
	for i in LIST.size():
		if room in LIST[i].rooms:
			return i
	return 0


func is_unlocked(index: int) -> bool:
	return index >= 0 and index <= unlocked and index < LIST.size()


func is_completed(index: int) -> bool:
	return index >= 0 and index < LIST.size() and String(LIST[index].id) in completed


## Stars of one level found so far (on any run).
func stars_found(index: int) -> int:
	var found := 0
	for id in LIST[index].stars:
		if id in stars:
			found += 1
	return found


## First level that isn't finished yet, or the last level once all are done.
func next_unfinished() -> int:
	for i in LIST.size():
		if not is_completed(i):
			return mini(i, unlocked)
	return LIST.size() - 1


## Record a win. Returns true if it unlocked a new level.
func finish(index: int, found_stars: Array, found_echoes: Array, seconds: float) -> bool:
	var id: String = LIST[index].id
	if id not in completed:
		completed.append(id)
	for s in found_stars:
		if str(s) not in stars:
			stars.append(str(s))
	for e in found_echoes:
		if str(e) not in echoes:
			echoes.append(str(e))
	if seconds > 0.0 and (not best_time.has(id) or seconds < float(best_time[id])):
		best_time[id] = seconds
	var before := unlocked
	unlocked = clampi(maxi(unlocked, index + 1), 0, LIST.size() - 1)
	return unlocked > before


func has_progress() -> bool:
	return unlocked > 0 or not completed.is_empty()


func serialize() -> Dictionary:
	return {"version": 1, "unlocked": unlocked, "completed": completed, "stars": stars, "echoes": echoes, "best_time": best_time}


func restore(data: Dictionary) -> void:
	unlocked = clampi(int(data.get("unlocked", 0)), 0, LIST.size() - 1)
	completed.clear()
	var ids := LIST.map(func(l): return l.id)
	for id in data.get("completed", []):
		if str(id) in ids and str(id) not in completed:
			completed.append(str(id))
	stars.clear()
	for id in data.get("stars", []):
		if str(id) not in stars:
			stars.append(str(id))
	echoes.clear()
	for id in data.get("echoes", []):
		if str(id) not in echoes:
			echoes.append(str(id))
	best_time.clear()
	var times = data.get("best_time", {})
	if times is Dictionary:
		for id in times:
			if str(id) in ids and typeof(times[id]) in [TYPE_INT, TYPE_FLOAT]:
				best_time[str(id)] = float(times[id])


static func format_time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]
