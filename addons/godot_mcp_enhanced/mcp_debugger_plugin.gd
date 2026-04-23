@tool
extends EditorDebuggerPlugin

# Editor-side debugger plugin. Routes mcp:* messages between the editor
# plugin (HTTP handlers) and runtime_bridge.gd running inside the game
# process via Godot's built-in debugger channel.

signal screenshot_received(request_id: int, base64_png: String, error: String)


func _has_capture(capture: String) -> bool:
	return capture == "mcp"


# EditorDebuggerPlugin._capture keeps the full "mcp:" prefix on the message.
func _capture(message: String, data: Array, _session_id: int) -> bool:
	if message == "mcp:screenshot_response":
		var rid: int = int(data[0]) if data.size() > 0 else 0
		var b64: String = data[1] if data.size() > 1 else ""
		var err: String = data[2] if data.size() > 2 else ""
		screenshot_received.emit(rid, b64, err)
		return true
	return false


func has_active_session() -> bool:
	for session in get_sessions():
		if session.is_active():
			return true
	return false


func request_screenshot(request_id: int) -> bool:
	for session in get_sessions():
		if session.is_active():
			session.send_message("mcp:request_screenshot", [request_id])
			return true
	return false
