class_name Achievements
extends Node
## Succès (playtest 10: "succès Steam"). The ids are the API names to enter
## in Steamworks (docs/PUBLISHING.md), so one list serves both: unlocked
## here, kept with lifetime counters in user://maree_achievements.cfg, and
## handed to the store through Platform (Steam when GodotSteam is in the
## build); without it the game keeps them itself.

signal unlocked(id: String, title: String)

const PATH := "user://maree_achievements.cfg"
## id: [title, description, secret]. Secret ones hide the quest until done.
const LIST := {
	"ROUND_1": ["Première marée", "Survivre à la première manche.", false],
	"ROUND_5": ["Coefficient 50", "Atteindre la manche 5.", false],
	"ROUND_10": ["Coefficient 100", "Atteindre la manche 10.", false],
	"ROUND_20": ["Vive-eau d'équinoxe", "Atteindre la manche 20.", false],
	"KILLS_500": ["Cinq cents à la mer", "500 Noyés renvoyés à la mer.", false],
	"HEADSHOTS_100": ["Œil de gendarme", "100 tirs à la tête.", false],
	"PLANKS_50": ["Charpentier de marine", "50 planches clouées aux brèches.", false],
	"DOOR_QUAY": ["Le Quai", "Ouvrir la grille du Quai.", false],
	"POWER": ["Courant rétabli", "Réarmer le disjoncteur général.", false],
	"DOOR_BASIN": ["Le Bassin", "Ouvrir une porte étanche du Bassin de marée.", false],
	"DOOR_DIKE": ["Sur la digue", "Ouvrir la grille de la Digue.", false],
	"LANTERN": ["Cent cinq marches", "Monter jusqu'à la lanterne du phare.", false],
	"SLUICE_6": ["Chasse d'eau", "Noyer 6 Noyés d'une seule chasse de la vanne.", false],
	"GUARDIAN": ["Le scaphandrier", "Renvoyer le Gardien de la Fosse au fond.", false],
	"RHUM": ["Encore un verre", "Être relevé par le Rhum de l'Écluse.", false],
	"FOG": ["Nuit de brume", "Survivre à une nuit de brume.", false],
	"UPGRADE": ["Grande marée", "Réveiller une arme à l'établi de la marée.", false],
	"CHEST": ["Caisse de bord", "Ouvrir la caisse de bord.", false],
	"WAVE": ["Lame de fond", "Ramasser le flotteur de verre.", false],
	"ABSENTS": ["Les absents", "Porter les six croix de cire à l'ossuaire.", false],
	"JOB": ["Les feux de Job", "Rallumer les feux de Job Le Bihan et lire son livre.", false],
	"RELIEF": ["La relève", "Ramener Yves Le Bihan à son père.", false],
	"RADIOS": ["À l'écoute", "Le phare a répondu.", true],
	"VIAL": ["Rendu à la mer", "Une fiole tiède.", true],
	"LENS": ["Le phare appelle", "La lentille de secours est montée.", true],
	"ENDING": ["Ce que le phare appelle", "Tenir jusqu'au bout de la nuit.", true],
}
## Lifetime counters: id: [counter, target].
const COUNTERS := {"KILLS_500": ["kills", 500], "HEADSHOTS_100": ["headshots", 100], "PLANKS_50": ["planks", 50]}
## Quest stages that unlock a secret achievement.
const QUEST := {2: "RADIOS", 3: "VIAL", 6: "LENS", 7: "ENDING"}

## Tests and tools leave the player's own file alone.
var persist := true
var path := PATH
var done: Dictionary = {}
var counters: Dictionary = {}
var _dirty := false


func _ready() -> void:
	load_file()


func load_file() -> void:
	done.clear()
	counters.clear()
	if not persist:
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for id: String in LIST:
		if cfg.has_section_key("done", id):
			done[id] = str(cfg.get_value("done", id))
	for counter: String in ["kills", "headshots", "planks"]:
		counters[counter] = maxi(int(cfg.get_value("counters", counter, 0)), 0)


func is_done(id: String) -> bool:
	return done.has(id)


func unlock(id: String) -> bool:
	if done.has(id) or not LIST.has(id):
		return false
	done[id] = Time.get_datetime_string_from_system(false, true)
	Platform.set_achievement(id)
	_dirty = true
	save()
	unlocked.emit(id, String(LIST[id][0]))
	print("MAREE_ACHIEVEMENT %s" % id)
	return true


## A lifetime counter goes up; saved at the next round or unlock.
func add(counter: String, amount: int = 1) -> void:
	counters[counter] = int(counters.get(counter, 0)) + amount
	_dirty = true
	for id: String in COUNTERS:
		if COUNTERS[id][0] == counter and int(counters[counter]) >= int(COUNTERS[id][1]):
			unlock(id)


func progress(id: String) -> String:
	if not COUNTERS.has(id) or done.has(id):
		return ""
	return "%d / %d" % [mini(int(counters.get(COUNTERS[id][0], 0)), int(COUNTERS[id][1])), int(COUNTERS[id][1])]


func save() -> void:
	if not persist or not _dirty:
		return
	_dirty = false
	var cfg := ConfigFile.new()
	for id: String in done:
		cfg.set_value("done", id, done[id])
	for counter: String in counters:
		cfg.set_value("counters", counter, counters[counter])
	cfg.save(path)


## Lines for the Extras screen: earned first, then the rest (secret ones
## masked, counters with their progress).
func describe() -> Array:
	var earned := []
	var rest := []
	for id: String in LIST:
		var spec: Array = LIST[id]
		var got := done.has(id)
		var name := Lang.t(spec[0] if got or not spec[2] else "Succès secret")
		var text := Lang.t(spec[1] if got or not spec[2] else "Quelque chose, au bout de la nuit.")
		var extra := progress(id)
		(earned if got else rest).append("%s — %s%s" % [name, text, ("  %s" % extra) if not extra.is_empty() else ""])
	var lines := []
	if not earned.is_empty():
		lines.append(Lang.t("OBTENUS"))
		lines.append_array(earned)
		lines.append("")
	if not rest.is_empty():
		lines.append(Lang.t("À OBTENIR"))
		lines.append_array(rest)
	return lines
