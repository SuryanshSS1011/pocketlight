class_name GameOverScreen
extends Screen
## Loss state: the handheld's battery ran flat and the garden went dark.
## "Try again" returns to the moment Milo last entered a room, with a fresh charge.


func build() -> void:
	shade(0.88)
	var root := UI.panel(Rect2(250, 150, 780, 500), self)
	var heading := UI.label("The lantern went out", Rect2(30, 32, 720, 70), root, "TitleLabel", 48)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lamp := UIArt.battery(root, Vector2(362, 128), func(): return 0.0, Color("e9a94b"), Color("4a3f5c"))
	lamp.scale = Vector2.ONE * 1.6
	var body := UI.wrapped("Milo’s handheld ran out of power, and the garden slipped back into the dark.\nTools drain the battery, and so does a dunk in the pond. Switch tools off when you don’t need them, and pick up spare batteries.", Rect2(60, 190, 660, 150), root, "BodyLabel", 21)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var found := "Stars found so far: %d of %d   •   Memories: %d of 3" % [game.progress.stars.size(), game.progress.STAR_IDS.size(), game.progress.memories.size()]
	UI.label(found, Rect2(30, 350, 720, 32), root, "MutedLabel", 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var retry := UI.button("Try again", Rect2(60, 404, 400, 62), root, func(): game.retry_from_checkpoint(), "AccentButton")
	UI.button("Home", Rect2(480, 404, 240, 62), root, func(): game.show_title())
	Juice.pop_in(root)
	focus_later(retry)


func on_back() -> void:
	game.retry_from_checkpoint()
