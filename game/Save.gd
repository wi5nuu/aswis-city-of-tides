extends RefCounted
## Alternating slots retain the previous complete save if a write is interrupted.
var folder := "user://"
func _read(slot: int) -> Dictionary:
	var file := FileAccess.open(folder + "harbor%d.sav" % slot, FileAccess.READ)
	if file == null or file.get_length() > 200000:
		return {}
	var signature := file.get_line()
	var payload := file.get_buffer(file.get_length() - file.get_position())
	if payload.is_empty() or signature.length() != 64: return {}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	if hash.finish().hex_encode() != signature:
		return {}
	var data = bytes_to_var(payload)
	if typeof(data) != TYPE_DICTIONARY or data.get("version") != 1 or typeof(data.get("player")) != TYPE_DICTIONARY:
		return {}
	return data

func latest() -> Dictionary:
	var a := _read(0)
	var b := _read(1)
	return a if int(a.get("generation", -1)) > int(b.get("generation", -1)) else b

func write(data: Dictionary) -> bool:
	var generation := int(latest().get("generation", -1)) + 1
	data["generation"] = generation
	data["version"] = 1
	var bytes := var_to_bytes(data)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var file := FileAccess.open(folder + "harbor%d.sav" % (generation % 2), FileAccess.WRITE)
	if file == null:
		return false
	file.store_line(hash.finish().hex_encode())
	file.store_buffer(bytes)
	file.flush()
	file.close()
	return _read(generation % 2).get("generation") == generation
