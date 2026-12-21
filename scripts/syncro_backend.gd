extends Node

const SUPABASE_URL := "https://ornbzyefxrhjlczgdked.supabase.co"
const SUPABASE_KEY := "sb_publishable_QVkBBZmsIiuSa8BqAXr1Kw_YAe7kDeQ"

func _headers() -> PackedStringArray:
	var token := str(GameState.get_meta("auth_access_token", ""))
	return PackedStringArray([
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + token,
		"Content-Type: application/json",
		"Accept: application/json"
	])

func _call(method: int, path: String, payload: Variant = null, prefer: String = "") -> Dictionary:
	var token := str(GameState.get_meta("auth_access_token", ""))
	if token.is_empty():
		return {"ok": false, "error": "กรุณาเข้าสู่ระบบใหม่"}
	var req := HTTPRequest.new()
	req.timeout = 20
	add_child(req)
	var headers := _headers()
	if not prefer.is_empty():
		headers.append("Prefer: " + prefer)
	var body := "" if payload == null else JSON.stringify(payload)
	var err := req.request(SUPABASE_URL + path, headers, method, body)
	if err != OK:
		req.queue_free()
		return {"ok": false, "error": "เริ่มการเชื่อมต่อไม่ได้: " + error_string(err)}
	var response = await req.request_completed
	req.queue_free()
	var status := int(response[1])
	var raw: String = response[3].get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else []
	if status < 200 or status >= 300:
		var message := "คำขอล้มเหลว (" + str(status) + ")"
		if parsed is Dictionary:
			message = str(parsed.get("message", parsed.get("details", parsed.get("hint", message))))
		return {"ok": false, "error": message, "status": status}
	return {"ok": true, "data": parsed}

func search_profile(username: String) -> Dictionary:
	var safe_name := username.strip_edges().uri_encode()
	return await _call(HTTPClient.METHOD_GET, "/rest/v1/syncro_profiles?select=id,username,display_name&username=eq." + safe_name + "&limit=1")

func send_friend_request(receiver_id: String) -> Dictionary:
	var sender_id := str(GameState.get_meta("auth_user", {}).get("id", ""))
	return await _call(HTTPClient.METHOD_POST, "/rest/v1/syncro_friend_requests", {"sender_id": sender_id, "receiver_id": receiver_id}, "return=representation")

func incoming_requests() -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/rest/v1/syncro_friend_requests?select=id,sender_id,receiver_id,status,created_at&status=eq.pending&order=created_at.desc")

func respond_friend_request(request_id: String, accepted: bool) -> Dictionary:
	return await _call(HTTPClient.METHOD_PATCH, "/rest/v1/syncro_friend_requests?id=eq." + request_id.uri_encode() + "&status=eq.pending", {"status": "accepted" if accepted else "declined", "updated_at": Time.get_datetime_string_from_system(true)}, "return=representation")

func save_world(world_data: Dictionary) -> Dictionary:
	var owner_id := str(GameState.get_meta("auth_user", {}).get("id", ""))
	if owner_id.is_empty():
		return {"ok": false, "error": "ไม่พบรหัสบัญชี"}
	var existing := await _call(HTTPClient.METHOD_GET, "/rest/v1/syncro_world_saves?select=id&owner_id=eq." + owner_id.uri_encode() + "&slug=eq.farm-life&limit=1")
	if not existing.ok:
		return existing
	var rows: Array = existing.data if existing.data is Array else []
	if rows.is_empty():
		return await _call(HTTPClient.METHOD_POST, "/rest/v1/syncro_world_saves", {"owner_id": owner_id, "slug": "farm-life", "world_name": "SYNCRO Farm Life", "world_data": world_data}, "return=representation")
	return await _call(HTTPClient.METHOD_PATCH, "/rest/v1/syncro_world_saves?owner_id=eq." + owner_id.uri_encode() + "&slug=eq.farm-life", {"world_data": world_data, "updated_at": Time.get_datetime_string_from_system(true)}, "return=representation")

func load_world() -> Dictionary:
	var owner_id := str(GameState.get_meta("auth_user", {}).get("id", ""))
	if owner_id.is_empty():
		return {"ok": false, "error": "ไม่พบรหัสบัญชี"}
	return await _call(HTTPClient.METHOD_GET, "/rest/v1/syncro_world_saves?select=world_data&owner_id=eq." + owner_id.uri_encode() + "&slug=eq.farm-life&limit=1")
