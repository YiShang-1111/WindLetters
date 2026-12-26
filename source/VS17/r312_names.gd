extends RefCounted
## Canonical player-facing city name. Older R3 saves use the journal title
## as a primary key. Keep that key on disk for rollback, never in the UI.
const COUNTRY := "魔法使之国"
const GATE := COUNTRY + " · 南门"
const OLD_REGION_ID := "罗贝塔"
const OLD_GATE_KEY := "南门 · " + OLD_REGION_ID
const OLD_LIGHT_ID := OLD_REGION_ID + " · " + COUNTRY

static func letters_for_display(data: Dictionary) -> Dictionary:
	return _map_gate(data, OLD_GATE_KEY, GATE)

static func letters_for_save(data: Dictionary) -> Dictionary:
	return _map_gate(data, GATE, OLD_GATE_KEY)

static func _map_gate(data: Dictionary, source: String, target: String) -> Dictionary:
	if not data.has(source):
		return data
	# Entries are chronological. Erasing and appending the renamed key
	# would incorrectly mark this as the most recently received letter.
	var ordered := {}
	for key in data:
		if key != source:
			ordered[key] = data[key]
		elif not data.has(target):
			ordered[target] = data[key]
	return ordered
