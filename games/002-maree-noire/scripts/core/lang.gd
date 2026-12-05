class_name Lang
extends RefCounted
## Languages (docs/STANDARDS.md: most of Steam is not French). French is the
## source text and the key: with no table the game reads as before.
## data/i18n/<locale>.json maps French to the language; it is validated
## on load (a translation whose %-placeholders differ is dropped, so a
## format never breaks). Labels and buttons translate exact keys by
## themselves; assembled text goes through Lang.t() before formatting.

const LOCALES := ["fr", "en"]
const NAMES := {"fr": "Français", "en": "English"}

static var _loaded := {}


## The player's language on first launch: French for French systems,
## English otherwise.
static func default_locale() -> String:
	return "fr" if OS.get_locale_language() == "fr" else "en"


static func apply(locale: String) -> void:
	if not LOCALES.has(locale):
		locale = "fr"
	if locale != "fr" and not _loaded.has(locale):
		_loaded[locale] = true
		var translation := load_table("res://data/i18n/%s.json" % locale, locale)
		if translation != null:
			TranslationServer.add_translation(translation)
	TranslationServer.set_locale(locale)


static func t(text: String) -> String:
	return TranslationServer.translate(text)


## A Translation from a JSON table {locale, messages: {french: text}}.
static func load_table(path: String, locale: String) -> Translation:
	var root: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not root is Dictionary or not (root as Dictionary).get("messages") is Dictionary:
		push_warning("lang: %s unreadable" % path)
		return null
	var translation := Translation.new()
	translation.locale = locale
	var messages: Dictionary = root.messages
	for key: Variant in messages:
		if key is String and messages[key] is String and same_placeholders(key, messages[key]):
			translation.add_message(key, messages[key])
		else:
			push_warning("lang: %s dropped" % str(key).substr(0, 40))
	return translation


## %d, %s, %.1f... in the same order on both sides.
static func same_placeholders(a: String, b: String) -> bool:
	return _placeholders(a) == _placeholders(b)


static func _placeholders(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var regex := RegEx.create_from_string("%[-+0-9.]*[a-z%]")
	for m in regex.search_all(text):
		out.append(m.get_string().right(1))
	return out
