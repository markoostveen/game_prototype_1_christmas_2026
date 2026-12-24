class_name Port
extends RefCounted
## A belt socket on a building. `dir` points outwards.

var b: Building
var is_input := true
var pos := Vector3.ZERO
var dir := Vector3.RIGHT
var idx := 0
var belt: Belt = null


func gpos() -> Vector3:
	return b.global_transform * pos


func gdir() -> Vector3:
	return (b.global_transform.basis * dir).normalized()
