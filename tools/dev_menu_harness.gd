extends Node
## Headed regression for #110. Run: godot --path . res://tools/dev_menu_harness.tscn

const InputDriver := preload("res://tools/harness/input_driver.gd")
const HarnessRunner := preload("res://tools/harness/harness_runner.gd")
const DEV_MENU_SCENE := preload("res://src/ui/dev_menu.tscn")

var _driver: InputDriver
var _cancel_reached_parent := false


func _ready() -> void:
	_driver = InputDriver.new(get_tree(), get_viewport())
	var runner := HarnessRunner.new(get_tree(), get_viewport(), "res://tools/shots")
	await get_tree().process_frame  # Let the scene's deferred setup finish.
	await runner.run([
		{"name": "dev_menu_open", "fn": _case_open},
		{"name": "dev_menu_close", "fn": _case_close},
		{"name": "dev_menu_inert", "fn": _case_inert},
	])


## Godot delivers unhandled input to children first. Keep listening while paused.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_cancel_reached_parent = true


func _case_open() -> bool:
	await _driver.tap_key(KEY_ESCAPE)
	return (get_tree().paused and $MapSystem/DevMenu/Root.visible
			and not $MapSystem/MapEditor.editing_enabled and not _cancel_reached_parent)


func _case_close() -> bool:
	_cancel_reached_parent = false
	await _driver.tap_key(KEY_ESCAPE)
	return (not get_tree().paused and not $MapSystem/DevMenu/Root.visible
			and $MapSystem/MapEditor.editing_enabled and not _cancel_reached_parent)


func _case_inert() -> Dictionary:
	# Replace the bound instance with the same overlay without a map_system_path.
	$MapSystem/DevMenu.free()
	$MapSystem.add_child(DEV_MENU_SCENE.instantiate())
	await get_tree().process_frame
	_cancel_reached_parent = false
	await _driver.tap_key(KEY_ESCAPE)
	var shown: bool = $MapSystem/DevMenu/Root.visible
	var paused := get_tree().paused
	return {
		"ok": _cancel_reached_parent and not shown and not paused,
		"detail": "passed through=%s visible=%s paused=%s" % [_cancel_reached_parent, shown, paused],
	}
