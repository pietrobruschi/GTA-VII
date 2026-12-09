extends RefCounted
## Preload the twelve portraits while the existing loading artwork is visible.
static var _catalog: RefCounted
static var _requests: Array[String] = []
static var _held: Array[Resource] = []
static var _requested: bool = false

static func request_preload() -> void:
	if _requested:
		return
	_requested = true
	var file: FileAccess = FileAccess.open("res://data/content/m02_gang.json", FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	for question: Dictionary in data.get("questions", []):
		for image: Dictionary in question.get("images", []):
			var path: String = str(image.get("path", ""))
			if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
				_requests.append(path)

static func get_catalog() -> RefCounted:
	if _catalog != null:
		return _catalog
	request_preload()
	for path: String in _requests:
		var status: int = ResourceLoader.load_threaded_get_status(path)
		if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			var resource: Resource = ResourceLoader.load_threaded_get(path)
			if resource != null:
				_held.append(resource)
	var factory: Script = load("res://missions/m02/gang_catalog.gd")
	_catalog = factory.new() as RefCounted
	_catalog.call("load_catalog")
	_held.clear()
	return _catalog

static func clear_cache() -> void:
	_catalog = null
	_requests.clear()
	_held.clear()
	_requested = false
