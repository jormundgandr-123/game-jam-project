class_name GameData
extends RefCounted

## Loads and validates Data/game_data.json.
## Everything the game plays with (settings, actions, scoring, taxes, problems)
## lives in that file. This script only fills in defaults, clamps values and
## reports anything a person needs to fix, so a bad edit never breaks the run.

const DEFAULT_SETTINGS := {
	"start_mood": 50,
	"start_funds": 10000,
	"days_per_round": 7,
	"evidence_max": 3,
	"mood_min": 0,
	"mood_max": 100,
}

const DEFAULT_APPROACHES := ["Blame", "Point out"]

const DEFAULT_ACTIONS := [
	{"id": "intelligence", "title": "Intelligence operation", "funds": 4000, "days": 3, "reliability": "++++-", "reliable": true},
	{"id": "expert", "title": "Expert advice", "funds": 2000, "days": 1, "reliability": "+++", "reliable": true},
	{"id": "hunch", "title": "Confident advice", "funds": 500, "days": 1, "reliability": "---", "reliable": false},
	{"id": "social_media", "title": "Social media", "funds": 2000, "days": 1, "reliability": "++++", "reliable": true},
]

const DEFAULT_SPEECH := {
	"approval_threshold": 60,
	"mood_deltas": [
		{"min_score": 80, "delta": 12},
		{"min_score": 60, "delta": 6},
		{"min_score": 40, "delta": -10},
		{"min_score": 0, "delta": -16},
	],
}

const DEFAULT_TAX_TIERS := [
	{"min_mood": 70, "willingness": "High", "rate": 0.6},
	{"min_mood": 40, "willingness": "Medium", "rate": 0.35},
	{"min_mood": 0, "willingness": "Low", "rate": 0.15},
]

const DEFAULT_INTEL := {
	"source_line": "Source: {country} desk, day {day}.",
	"reliable_caution_line": "Analysts caution that the file is still thin.",
	"reliable_confirm_line": "A second source corroborates the first report.",
	"unreliable_panel_line": "A television panel spent an hour on the crisis.",
	"unreliable_pundit_line": "The pundit insists {country} is behind everything.",
	"unreliable_note_line": "No documents were shown. The host called it a certainty.",
}


static func load_from(path: String) -> Dictionary:
	var issues: Array[String] = []
	if not FileAccess.file_exists(path):
		issues.append("Missing %s, so the built-in training problem is used." % path)
		return {"data": fallback(), "issues": issues}
	var text := FileAccess.get_file_as_string(path)
	var parser := JSON.new()
	if parser.parse(text) != OK:
		issues.append("%s line %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return {"data": fallback(), "issues": issues}
	if typeof(parser.data) != TYPE_DICTIONARY:
		issues.append("%s must hold a JSON object at the top level." % path)
		return {"data": fallback(), "issues": issues}
	return {"data": normalize(parser.data, issues), "issues": issues}


static func normalize(raw: Dictionary, issues: Array[String]) -> Dictionary:
	var approaches := _name_list(raw.get("approaches", DEFAULT_APPROACHES), "approaches", issues)
	return {
		"settings": _settings(raw.get("settings", {}), issues),
		"approaches": approaches,
		"actions": _actions(raw.get("actions", DEFAULT_ACTIONS), issues),
		"speech": _speech(raw.get("speech", {}), issues),
		"tax_tiers": _tax_tiers(raw.get("taxes", {}), issues),
		"intel": _intel(raw.get("intel", {}), issues),
		"problems": _problems(raw.get("problems", []), approaches, issues),
	}


static func fallback() -> Dictionary:
	var issues: Array[String] = []
	var problem := {
		"id": "training_exercise",
		"title": "The Missing Memo",
		"memo": "The data file could not be read, so the ministry runs a training exercise instead. Restore Data/game_data.json to play the real problems.",
		"culprit": 1,
		"approach": "Blame",
		"mistake": 0,
		"mistakes": ["They lost the file", "They blamed the intern"],
		"intel_clue": "The memo was last opened on Country B's shared drive at 23:40.",
		"countries": [
			{
				"name": "Country A",
				"dossier": "Training dummy. Keeps tidy archives.",
				"facts": [
					{"text": "A's archive is stamped and dated.", "is_true": false},
					{"text": "A asked for a copy of the memo.", "is_true": false},
				],
			},
			{
				"name": "Country B",
				"dossier": "Training dummy. Shares a drive with the ministry.",
				"facts": [
					{"text": "B's shared drive logged the memo at 23:40.", "is_true": true},
					{"text": "B's clerk deleted the shortcut.", "is_true": true},
				],
			},
		],
	}
	return normalize({
		"approaches": DEFAULT_APPROACHES,
		"actions": DEFAULT_ACTIONS,
		"problems": [problem],
	}, issues)


static func _settings(raw: Variant, issues: Array[String]) -> Dictionary:
	var out: Dictionary = DEFAULT_SETTINGS.duplicate()
	if typeof(raw) != TYPE_DICTIONARY:
		issues.append("\"settings\" must be an object; defaults are used.")
		return out
	for key in DEFAULT_SETTINGS:
		if raw.has(key):
			out[key] = _number(raw, key, DEFAULT_SETTINGS[key])
	if int(out["evidence_max"]) < 1:
		issues.append("settings.evidence_max must be at least 1; using 1.")
		out["evidence_max"] = 1
	if int(out["days_per_round"]) < 1:
		issues.append("settings.days_per_round must be at least 1; using 1.")
		out["days_per_round"] = 1
	if int(out["mood_max"]) <= int(out["mood_min"]):
		issues.append("settings.mood_max must be above mood_min; defaults are used.")
		out["mood_min"] = DEFAULT_SETTINGS["mood_min"]
		out["mood_max"] = DEFAULT_SETTINGS["mood_max"]
	out["start_mood"] = clampi(int(out["start_mood"]), int(out["mood_min"]), int(out["mood_max"]))
	return out


static func _name_list(raw: Variant, field: String, issues: Array[String]) -> Array:
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for entry in raw:
			var name := str(entry).strip_edges()
			if not name.is_empty() and not out.has(name):
				out.append(name)
	if out.is_empty():
		issues.append("\"%s\" needs at least one name; defaults are used." % field)
		out = DEFAULT_APPROACHES.duplicate()
	return out


static func _actions(raw: Variant, issues: Array[String]) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		issues.append("\"actions\" must be a list; defaults are used.")
		return DEFAULT_ACTIONS.duplicate(true)
	var index := 0
	for entry in raw:
		index += 1
		if typeof(entry) != TYPE_DICTIONARY:
			issues.append("action %d is not an object; skipped." % index)
			continue
		var title := str(entry.get("title", "")).strip_edges()
		if title.is_empty():
			issues.append("action %d has no title; skipped." % index)
			continue
		out.append({
			"id": str(entry.get("id", "action_%d" % index)),
			"title": title,
			"funds": maxi(int(_number(entry, "funds", 0)), 0),
			"days": maxi(int(_number(entry, "days", 0)), 0),
			"reliability": str(entry.get("reliability", "")),
			"reliable": bool(entry.get("reliable", true)),
			"intel": _action_intel(entry.get("intel", {})),
		})
	if out.is_empty():
		issues.append("No usable actions; defaults are used.")
		out = DEFAULT_ACTIONS.duplicate(true)
	return out


static func _speech(raw: Variant, issues: Array[String]) -> Dictionary:
	var out: Dictionary = DEFAULT_SPEECH.duplicate(true)
	if typeof(raw) != TYPE_DICTIONARY:
		issues.append("\"speech\" must be an object; defaults are used.")
		return out
	for key in DEFAULT_SPEECH:
		if key != "mood_deltas" and raw.has(key):
			out[key] = _number(raw, key, DEFAULT_SPEECH[key])
	var deltas: Array = []
	for entry in raw.get("mood_deltas", []):
		if typeof(entry) == TYPE_DICTIONARY and entry.has("delta"):
			deltas.append({"min_score": int(_number(entry, "min_score", 0)), "delta": int(_number(entry, "delta", 0))})
	if deltas.is_empty():
		issues.append("\"speech.mood_deltas\" is empty or invalid; defaults are used.")
	else:
		out["mood_deltas"] = deltas
	return out


static func _tax_tiers(raw: Variant, issues: Array[String]) -> Array:
	var out: Array = []
	var tiers: Variant = DEFAULT_TAX_TIERS
	if typeof(raw) == TYPE_DICTIONARY:
		tiers = raw.get("tiers", [])
	elif typeof(raw) == TYPE_ARRAY:
		tiers = raw
	elif raw != null:
		issues.append("\"taxes\" must be an object with a \"tiers\" list; defaults are used.")
		tiers = []
	if typeof(tiers) != TYPE_ARRAY:
		tiers = []
	for entry in tiers:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		out.append({
			"min_mood": int(_number(entry, "min_mood", 0)),
			"willingness": str(entry.get("willingness", "Low")),
			"rate": clampf(float(_number(entry, "rate", 0.0)), 0.0, 5.0),
		})
	if out.is_empty():
		issues.append("No usable tax tiers; defaults are used.")
		return DEFAULT_TAX_TIERS.duplicate(true)
	return out


static func _intel(raw: Variant, issues: Array[String]) -> Dictionary:
	var out: Dictionary = DEFAULT_INTEL.duplicate()
	if typeof(raw) != TYPE_DICTIONARY:
		issues.append("\"intel\" must be an object; defaults are used.")
		return out
	for key in DEFAULT_INTEL:
		if raw.has(key) and not str(raw[key]).strip_edges().is_empty():
			out[key] = str(raw[key])
	return out


static func _action_intel(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in DEFAULT_INTEL:
		if raw.has(key) and not str(raw[key]).strip_edges().is_empty():
			out[key] = str(raw[key])
	return out


static func _problems(raw: Variant, approaches: Array, issues: Array[String]) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		issues.append("\"problems\" must be a list; the built-in training problem is used.")
		return [fallback()["problems"][0]]
	var index := 0
	for entry in raw:
		index += 1
		if typeof(entry) != TYPE_DICTIONARY:
			issues.append("problem %d is not an object; skipped." % index)
			continue
		var title := str(entry.get("title", "")).strip_edges()
		if title.is_empty():
			issues.append("problem %d has no title; skipped." % index)
			continue
		var where := "problem \"%s\"" % title
		var countries := _countries(entry.get("countries", []), where, issues)
		if countries.size() < 2:
			issues.append("%s needs at least two countries; skipped." % where)
			continue
		var culprit_wanted := int(_number(entry, "culprit", 0))
		var culprit := clampi(culprit_wanted, 0, countries.size() - 1)
		if culprit != culprit_wanted:
			issues.append("%s: culprit %d is out of range, using %d." % [where, culprit_wanted, culprit])
		var mistakes: Array = []
		for mistake in entry.get("mistakes", []):
			var text := str(mistake).strip_edges()
			if not text.is_empty():
				mistakes.append(text)
		if mistakes.is_empty():
			mistakes = ["They misread the room"]
			issues.append("%s has no mistakes; a default one was added." % where)
		var mistake_wanted := int(_number(entry, "mistake", 0))
		var mistake := clampi(mistake_wanted, 0, mistakes.size() - 1)
		if mistake != mistake_wanted:
			issues.append("%s: mistake %d is out of range, using %d." % [where, mistake_wanted, mistake])
		var approach := str(entry.get("approach", ""))
		if not approaches.has(approach):
			issues.append("%s: approach \"%s\" is not listed in \"approaches\"; using \"%s\"." % [where, approach, approaches[0]])
			approach = approaches[0]
		var points := _points(entry.get("points", {}), approaches, countries.size(), mistakes.size(), where, issues)
		var clue := str(entry.get("intel_clue", ""))
		if clue.is_empty():
			issues.append("%s has no intel_clue, so good intel reveals no clue." % where)
		out.append({
			"id": str(entry.get("id", "problem_%d" % index)),
			"title": title,
			"memo": str(entry.get("memo", "")),
			"culprit": culprit,
			"approach": approach,
			"points": points,
			"mistake": mistake,
			"mistakes": mistakes,
			"intel_clue": clue,
			"countries": countries,
		})
	if out.is_empty():
		issues.append("No usable problems; the built-in training problem is used.")
		out.append(fallback()["problems"][0])
	return out


static func _countries(raw: Variant, where: String, issues: Array[String]) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		issues.append("%s: \"countries\" must be a list." % where)
		return out
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var name := str(entry.get("name", "")).strip_edges()
		if name.is_empty():
			issues.append("%s: a country has no name; skipped." % where)
			continue
		var facts: Array = []
		for fact in entry.get("facts", []):
			if typeof(fact) != TYPE_DICTIONARY:
				continue
			var text := str(fact.get("text", "")).strip_edges()
			if text.is_empty():
				continue
			facts.append({"text": text, "is_true": bool(fact.get("is_true", false))})
		if facts.is_empty():
			issues.append("%s / %s has no facts to file as evidence." % [where, name])
		out.append({
			"name": name,
			"dossier": str(entry.get("dossier", "")),
			"facts": facts,
			"intel": _country_intel(entry.get("intel", {})),
		})
	return out


static func _country_intel(raw: Variant) -> Dictionary:
	var out := {"clue": {}, "actions": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var clue: Variant = raw.get("clue", {})
	if typeof(clue) == TYPE_DICTIONARY:
		var clue_text := str(clue.get("text", "")).strip_edges()
		if not clue_text.is_empty():
			out["clue"] = {"text": clue_text, "is_true": bool(clue.get("is_true", false)), "points": int(_number(clue, "points", 0))}
	var actions: Variant = raw.get("actions", {})
	if typeof(actions) == TYPE_DICTIONARY:
		for key in actions:
			out["actions"][str(key)] = _action_intel(actions[key])
	return out


static func _points(raw: Variant, approaches: Array, country_count: int, mistake_count: int, where: String, issues: Array[String]) -> Dictionary:
	var out := {"approach": {}, "countries": [], "mistakes": []}
	if typeof(raw) != TYPE_DICTIONARY:
		issues.append("%s has no \"points\" table; flat defaults are used." % where)
	else:
		var approach_raw: Variant = raw.get("approach", {})
		if typeof(approach_raw) == TYPE_DICTIONARY:
			for name in approaches:
				out["approach"][name] = int(_number(approach_raw, name, 10.0))
		out["countries"] = _point_list(raw.get("countries", []), country_count)
		out["mistakes"] = _point_list(raw.get("mistakes", []), mistake_count)
	if out["approach"].is_empty():
		for name in approaches:
			out["approach"][name] = 10
	return out


static func _point_list(raw: Variant, count: int) -> Array:
	var out: Array = []
	for i in count:
		var value: Variant = raw[i] if typeof(raw) == TYPE_ARRAY and i < raw.size() else 10
		if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT:
			out.append(int(value))
		elif typeof(value) == TYPE_STRING and str(value).is_valid_float():
			out.append(int(float(str(value))))
		else:
			out.append(10)
	return out


static func _number(source: Dictionary, key: String, fallback_value: Variant) -> float:
	var value: Variant = source.get(key, fallback_value)
	if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT:
		return float(value)
	if typeof(value) == TYPE_STRING and str(value).is_valid_float():
		return float(str(value))
	return float(fallback_value)
