extends RefCounted

const Catalog := preload("res://sailing/fitting_catalog.gd")
const PATH := "user://mdfestical-r01.save"
const VERSION := 1

static func write(state: Dictionary) -> Error:
	var file := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var({"version": VERSION, "state": state}, false)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	return DirAccess.rename_absolute(PATH + ".tmp", PATH)

static func read() -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null or file.get_length() > 1048576 or file.get_length() < 16:
		return {}
	var envelope: Variant = file.get_var(false)
	if envelope is not Dictionary or envelope.get("version") != VERSION:
		return {}
	var state: Variant = envelope.get("state")
	if state is Dictionary and state.get("seed") is int and state.get("position") is Vector3 			and state.get("world") is Dictionary and state.get("inventory") is Dictionary 			and state.get("world").get("raft") is Transform3D 			and state.get("world").get("anchor") is bool 			and state.get("world").get("taken") is Array and state.get("world").get("opened") is Array:
		if state.world.has("fittings") and not Catalog.valid(state.world.fittings):
			return {}
		var plan: Variant = state.get("world").get("plan")
		if plan is Array and not plan.is_empty() and plan.size() <= 81:
			var cells: Dictionary = {}
			for value: Variant in plan:
				if value is not Array or value.size() != 2 or value[0] is not int or value[1] is not int:
					return {}
				var cell := Vector2i(value[0], value[1])
				if absi(cell.x) > 4 or absi(cell.y) > 4 or cells.has(cell):
					return {}
				cells[cell] = true
			if cells.has(Vector2i.ZERO) and state.position.is_finite() and state.world.raft.is_finite():
				for key: String in ["wood", "pearl", "relic"]:
					if state.inventory.get(key) is not int or state.inventory[key] < 0:
						return {}
				return state
	return {}
