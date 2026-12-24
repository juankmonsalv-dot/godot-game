class_name DarkEdgesEffect
extends ItemEffect
## Corona rota (curse): the edges of the arena are dark on every floor. A small
## circle around the ship is always lit; the Farol makes it wider.

@export var depth: float = 340.0
@export_range(0.0, 1.0) var darkness: float = 0.93
@export var light_radius: float = 130.0
@export var lantern_radius: float = 320.0


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	const SHADER: Shader = preload("res://systems/items/effects/dark_edges.gdshader")

	var shade: ColorRect


	func _setup() -> void:
		var data: DarkEdgesEffect = effect as DarkEdgesEffect
		shade = ColorRect.new()
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.z_index = 20
		var ink := ShaderMaterial.new()
		ink.shader = SHADER
		ink.set_shader_parameter(&"depth", data.depth)
		ink.set_shader_parameter(&"darkness", data.darkness)
		shade.material = ink
		shade.hide()
		player.get_parent().add_child.call_deferred(shade)
		tree_exiting.connect(shade.queue_free)


	func _process(_delta: float) -> void:
		shade.visible = is_fighting()
		if not shade.visible:
			return
		var data: DarkEdgesEffect = effect as DarkEdgesEffect
		# The spawner's bounds stop a little before the walls.
		var area: Rect2 = get_arena().grow(48.0)
		shade.position = area.position
		shade.size = area.size
		var ink: ShaderMaterial = shade.material as ShaderMaterial
		ink.set_shader_parameter(&"area_size", area.size)
		ink.set_shader_parameter(&"light_at", player.global_position - area.position)
		ink.set_shader_parameter(&"light_radius", data.lantern_radius if player.has_meta(LanternEffect.LIGHT) else data.light_radius)
