class_name Places
## The scenes that can be picked from the title screen.

const TITLE := "res://ui/title_screen.tscn"
## Where a new game starts.
const FIRST := "res://world/jungle/jungle.tscn"
const ALL: Dictionary[String, String] = {
	"res://world/jungle/jungle.tscn": "Jungle temple",
	"res://world/village/village.tscn": "Village at dusk",
	"res://world/village/pub_talk.tscn": "Pub scene",
	"res://enemies/guardian/guardian_arena.tscn": "Temple guardian",
	"res://world/arena.tscn": "Practice arena",
}
