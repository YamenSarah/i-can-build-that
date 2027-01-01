class_name ToolChoice
extends RefCounted
## One button in the tool tray.

var id: StringName
var label: String
## A tool that can't be used right now is shown but dimmed.
var usable := true


static func make(key: StringName, text: String, can_use := true) -> ToolChoice:
	var choice := ToolChoice.new()
	choice.id = key
	choice.label = text
	choice.usable = can_use
	return choice
