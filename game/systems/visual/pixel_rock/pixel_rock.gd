class_name PixelRock
extends RefCounted
## Draws big rocks in pixel art with pixel_rock.gdshader (no baked texture, any size and shape).
## The canvas item must use material(): call PixelRock.draw_rock() from its _draw().

const SHADER: Shader = preload("res://systems/visual/pixel_rock/pixel_rock.gdshader")
## Outline thickness in world units (≈ 3 screen pixels at 1080p).
const OUTLINE: float = 1.5


## A material for one node that draws rocks; `rim` lights the far edge.
static func material(rim: Color) -> ShaderMaterial:
	var rock := ShaderMaterial.new()
	rock.shader = SHADER
	rock.set_shader_parameter(&"rim", Color(rim, 1.0))
	return rock


## Draws the polygon `outline` (local points around `center`) as a shaded rock of `radius`.
static func draw_rock(canvas: CanvasItem, outline: PackedVector2Array, center: Vector2, radius: float) -> void:
	var width: float = clampf(OUTLINE / maxf(radius, 1.0), 0.0, 1.0)
	var middle := Color(0.0, width, 0.0)
	var rim := Color(1.0, width, 0.0)
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		canvas.draw_primitive(PackedVector2Array([center, a, b]), PackedColorArray([middle, rim, rim]),
				PackedVector2Array([Vector2.ZERO, (a - center) / radius, (b - center) / radius]))
