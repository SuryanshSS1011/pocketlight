class_name GuideScreen
extends Screen
## "How to play", shown when a new game starts: the goal, the win and loss, and the
## three core mechanics in one glance.

const TIPS := [
	["Light is life", "Darkness and shadow wisps drain the handheld. Stand in lamplight to recharge. If the light runs out, the garden goes dark."],
	["Jump", "Hop over wisps and low walls, thump the ground to shake hidden stars loose, and leap for Lantern Stars."],
	["Lens and speaker", "Rewire Nia’s circuit to unlock them. The lens (L) reveals hidden things, the speaker (M) hears forgotten sounds. Both use power."],
	["Three short levels", "Each level has one goal at the top of the screen. Reach it to unlock the next. Stars and echoes are optional, but they fill the final sky."],
]


func build() -> void:
	shade(0.72)
	var root := UI.panel(Rect2(190, 70, 900, 660), self)
	var heading := UI.label("How to play", Rect2(40, 24, 820, 64), root, "TitleLabel", 46)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in TIPS.size():
		var y := 112 + i * 118
		UI.label(TIPS[i][0], Rect2(56, y, 780, 36), root, "GoldLabel", 24)
		UI.wrapped(TIPS[i][1], Rect2(56, y + 36, 790, 72), root, "BodyLabel", 19)
	var go := UI.button("Let’s go", Rect2(300, 580, 300, 58), root, func(): game.resume(), "AccentButton")
	Juice.pop_in(root)
	focus_later(go)
