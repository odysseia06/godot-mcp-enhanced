extends Node

# Runtime-side bridge for the godot-mcp-enhanced editor plugin.
#
# Registered as an autoload by plugin.gd so it runs in the game process
# (not the editor). When the editor plugin asks for a screenshot via the
# debugger channel, this script captures the running game's viewport,
# encodes it as PNG+base64, and sends it back.

const _CAPTURE_PREFIX := "mcp"


func _ready() -> void:
	if EngineDebugger.is_active() and not EngineDebugger.has_capture(_CAPTURE_PREFIX):
		EngineDebugger.register_message_capture(_CAPTURE_PREFIX, _on_mcp_message)


func _exit_tree() -> void:
	if EngineDebugger.is_active() and EngineDebugger.has_capture(_CAPTURE_PREFIX):
		EngineDebugger.unregister_message_capture(_CAPTURE_PREFIX)


# EngineDebugger strips the "mcp:" prefix before invoking this callback.
func _on_mcp_message(message: String, data: Array) -> bool:
	match message:
		"request_screenshot":
			var request_id: int = int(data[0]) if data.size() > 0 else 0
			_respond_with_screenshot(request_id)
			return true
	return false


func _respond_with_screenshot(request_id: int) -> void:
	var viewport := get_viewport()
	if viewport == null:
		EngineDebugger.send_message("mcp:screenshot_response", [request_id, "", "no viewport"])
		return

	# Viewport textures are only valid after a completed render pass.
	await RenderingServer.frame_post_draw

	var tex := viewport.get_texture()
	if tex == null:
		EngineDebugger.send_message("mcp:screenshot_response", [request_id, "", "no texture"])
		return

	var img := tex.get_image()
	if img == null or img.is_empty():
		EngineDebugger.send_message("mcp:screenshot_response", [request_id, "", "empty image"])
		return

	var png := img.save_png_to_buffer()
	if png.is_empty():
		EngineDebugger.send_message("mcp:screenshot_response", [request_id, "", "png encode failed"])
		return

	var b64 := Marshalls.raw_to_base64(png)
	EngineDebugger.send_message("mcp:screenshot_response", [request_id, b64, ""])
