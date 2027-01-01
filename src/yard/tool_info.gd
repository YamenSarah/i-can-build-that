class_name ToolInfo
extends RefCounted
## One tool: what it is called, what it is for, and which stages use it.

var id: StringName
var name: String
var job: String
## The stage that first needs it.
var first_stage: StringName
## Every stage that uses it.
var stages: Array[StringName] = []
