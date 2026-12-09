class_name GangCatalog
extends RefCounted
## Explicit local portrait manifest. Diagnostic filenames stay outside presentation.

const DEFAULT_PATH: String = "res://data/content/m02_gang.json"
const QUESTION_COUNT: int = 3
const CHOICE_COUNT: int = 4

var questions: Array[Dictionary] = []
var errors: Array[String] = []
var textures: Dictionary = {}
var production_ready: bool = false


func load_catalog(path: String = DEFAULT_PATH) -> bool:
	questions.clear()
	textures.clear()
	errors.clear()
	production_ready = false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("Manifest dei ritratti mancante: " + path)
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		errors.append("Manifest dei ritratti non valido: %s, riga %d" % [path, parser.get_error_line()])
		return false
	var payload: Variant = parser.data
	if not payload is Dictionary or not payload.get("questions") is Array:
		errors.append("Il manifest deve contenere l'elenco questions: " + path)
		return false
	var source_questions: Array = payload.questions
	if source_questions.size() != QUESTION_COUNT:
		errors.append("Sono richiesti esattamente %d amici, trovati %d." % [QUESTION_COUNT, source_questions.size()])
	var pending_questions: Array[Dictionary] = []
	var pending_textures: Dictionary = {}
	var question_ids: Dictionary = {}
	var image_ids: Dictionary = {}
	var image_paths: Dictionary = {}
	for index: int in range(source_questions.size()):
		var source: Variant = source_questions[index]
		if not source is Dictionary:
			errors.append("Domanda %d: record non valido." % (index + 1))
			continue
		var id: String = _nonempty_string(source.get("id"))
		var display_name: String = _nonempty_string(source.get("display_name"))
		if id.is_empty() or question_ids.has(id):
			errors.append("Domanda %d: identificatore mancante o duplicato." % (index + 1))
		question_ids[id] = true
		if display_name.is_empty():
			errors.append("Domanda %d: nome visualizzato mancante." % (index + 1))
		var image_records: Variant = source.get("images")
		if not image_records is Array or image_records.size() != CHOICE_COUNT:
			errors.append("%s: sono richiesti esattamente quattro ritratti." % id)
			continue
		var images: Array[Dictionary] = []
		var correct_count: int = 0
		var correct_id: String = ""
		for image_index: int in range(image_records.size()):
			var entry: Variant = image_records[image_index]
			if not entry is Dictionary:
				errors.append("%s: ritratto %d non valido." % [id, image_index + 1])
				continue
			var image_id: String = _nonempty_string(entry.get("id"))
			var image_path: String = _nonempty_string(entry.get("path"))
			var filename: String = _nonempty_string(entry.get("original_filename"))
			if filename.is_empty():
				filename = image_path.get_file()
			if image_id.is_empty() or image_ids.has(image_id):
				errors.append("%s: identificatore del ritratto mancante o duplicato (%s)." % [id, filename])
			image_ids[image_id] = true
			if image_paths.has(image_path):
				errors.append("Ritratto riutilizzato: %s (%s)." % [filename, image_path])
			image_paths[image_path] = true
			if not entry.get("correct") is bool:
				errors.append("%s: il campo correct deve essere booleano." % filename)
				continue
			var is_correct: bool = entry.correct
			if is_correct:
				correct_count += 1
				correct_id = image_id
			var texture: Texture2D = _load_portrait(entry, image_path, filename)
			if texture != null:
				pending_textures[image_id] = texture
			images.append({"id": image_id, "texture": texture, "path": image_path, "correct": is_correct})
		if correct_count != 1:
			errors.append("%s: deve esserci un solo ritratto corretto, trovati %d." % [id, correct_count])
		pending_questions.append({"id": id, "display_name": display_name, "images": images, "correct_id": correct_id})
	if not errors.is_empty():
		# No partial catalog can reach the mission UI or recruit a partial gang.
		return false
	questions.assign(pending_questions)
	textures = pending_textures
	production_ready = questions.size() == QUESTION_COUNT and textures.size() == QUESTION_COUNT * CHOICE_COUNT
	return production_ready


func _load_portrait(entry: Dictionary, path: String, filename: String) -> Texture2D:
	if not path.begins_with("res://") or path.get_extension().to_lower() not in ["png", "jpg", "jpeg"]:
		errors.append("Percorso locale del ritratto non valido: %s (%s)." % [filename, path])
		return null
	if not ResourceLoader.exists(path):
		var reason: String = "Immagine non importata" if FileAccess.file_exists(path) else "Immagine mancante"
		errors.append("%s: %s (%s)." % [reason, filename, path])
		return null
	# Exported Godot textures use .ctex remaps, and original PNG/JPEG bytes are
	# normally absent from a PCK. Hash raw source only when it is actually present.
	if FileAccess.file_exists(path):
		var raw: FileAccess = FileAccess.open(path, FileAccess.READ)
		if raw != null:
			var header: PackedByteArray = raw.get_buffer(8)
			var is_png: bool = header.size() >= 8 and header.hex_encode() == "89504e470d0a1a0a"
			var is_jpeg: bool = header.size() >= 2 and header[0] == 255 and header[1] == 216
			if is_png or is_jpeg:
				var expected_size: Variant = entry.get("size")
				if entry.has("size") and (not (expected_size is int or expected_size is float) or int(expected_size) != raw.get_length()):
					errors.append("Dimensione del ritratto diversa dal manifest: " + filename)
					return null
				if entry.has("sha256") and (not entry.sha256 is String or FileAccess.get_sha256(path).to_lower() != str(entry.sha256).to_lower()):
					errors.append("Integrità SHA-256 del ritratto non valida: " + filename)
					return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
		errors.append("Immagine illeggibile: %s (%s)." % [filename, path])
		return null
	return texture


static func _nonempty_string(value: Variant) -> String:
	return value.strip_edges() if value is String else ""
