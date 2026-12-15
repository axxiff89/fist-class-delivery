class_name HazardView
extends Node2D
## Greifarme der Sortieranlage (vor den Figuren gezeichnet).

const ARM := Color("9aa0b4")
const ARM_DARK := Color("5b6072")
const CLAW := Color("e0b040")

var world: World


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null or world.level_phase != World.LevelPhase.FIGHT:
		return
	for arm in world.arms:
		var px := arm.x / World.FP
		var py := arm.y / World.FP
		var claw_y := py - 150
		var open := 10.0
		match arm.phase:
			GrabArm.Phase.AIM:
				# Kurz vor dem Zupacken etwas tiefer und zitternd
				if arm.timer < 20:
					claw_y += 20
					px += (world.tick_count % 2) * 2 - 1
			GrabArm.Phase.STRIKE:
				var t := GrabArm.STRIKE_FRAMES - arm.timer
				claw_y = py - 90 if t < 10 else py - 90 - (t - 10) * 6
				open = 3.0
			_:
				claw_y = py - 170
		draw_rect(Rect2(px - 14, 48, 28, 10), ARM_DARK)
		draw_rect(Rect2(px - 2, 58, 4, claw_y - 58), ARM)
		draw_rect(Rect2(px - 10, claw_y - 6, 20, 8), ARM_DARK)
		draw_line(Vector2(px - 6, claw_y), Vector2(px - 6 - open, claw_y + 16), CLAW, 3)
		draw_line(Vector2(px + 6, claw_y), Vector2(px + 6 + open, claw_y + 16), CLAW, 3)
		draw_line(Vector2(px - 6 - open, claw_y + 16), Vector2(px - 2, claw_y + 22), CLAW, 3)
		draw_line(Vector2(px + 6 + open, claw_y + 16), Vector2(px + 2, claw_y + 22), CLAW, 3)
