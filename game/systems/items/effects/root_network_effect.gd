class_name RootNetworkEffect
extends ItemEffect
## Red de raíces: a hit ties the enemy to the ones around it, and part of every
## hit on one of them reaches the others.

@export var links: int = 3
@export var link_range: float = 280.0
@export var duration: float = 4.0
@export_range(0.0, 1.0) var shared_damage: float = 0.3
@export var max_webs: int = 10
@export var color: Color = Color(0.24, 1.0, 0.63)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Web:
	## members[0] is the enemy that was hit; lives tell reused enemies apart.
	var members: Array[Enemy] = []
	var lives: Array[int] = []
	var time_left: float = 0.0

	func holds(enemy: Enemy) -> bool:
		var index: int = members.find(enemy)
		return index >= 0 and lives[index] == enemy.life_id

	func prune() -> void:
		for i: int in range(members.size() - 1, -1, -1):
			if not members[i].is_active or members[i].life_id != lives[i]:
				members.remove_at(i)
				lives.remove_at(i)


class Runtime:
	extends ItemEffectNode

	var webs: Array[Web] = []


	func _setup() -> void:
		if spawner == null:
			return
		player.hit_dealt.connect(_on_hit_dealt)
		spawner.wave_cleared.connect(_clear.unbind(1))
		add_sketch(_paint, 0)


	func _on_hit_dealt(target: Node2D, _at: Vector2, amount: float, _critical: bool) -> void:
		var enemy: Enemy = target as Enemy
		if enemy == null or not is_fighting():
			return
		var data: RootNetworkEffect = effect as RootNetworkEffect
		var web: Web = null
		for candidate: Web in webs:
			if candidate.holds(enemy):
				web = candidate
				break
		if web == null:
			# A dead enemy ties nobody.
			if enemy.is_active and webs.size() < data.max_webs:
				_tie(enemy, data)
			return
		# A copy: killing the last enemy clears the wave and the webs.
		for other: Enemy in web.members.duplicate():
			if other != enemy and other.is_active and web.holds(other):
				other.take_damage(amount * data.shared_damage)


	func _tie(enemy: Enemy, data: RootNetworkEffect) -> void:
		var near: Array[Enemy] = []
		for other: Enemy in spawner.get_active_enemies():
			if other != enemy and other.global_position.distance_to(enemy.global_position) <= data.link_range \
					and not _is_tied(other):
				near.append(other)
		if near.is_empty():
			return
		var center: Vector2 = enemy.global_position
		near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
			return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
		var web := Web.new()
		web.time_left = data.duration
		web.members.append(enemy)
		web.members.append_array(near.slice(0, data.links))
		for member: Enemy in web.members:
			web.lives.append(member.life_id)
		webs.append(web)
		Sfx.play_at(&"item_root_network", center)


	func _is_tied(enemy: Enemy) -> bool:
		for web: Web in webs:
			if web.holds(enemy):
				return true
		return false


	func _physics_process(delta: float) -> void:
		for i: int in range(webs.size() - 1, -1, -1):
			webs[i].time_left -= delta
			webs[i].prune()
			if webs[i].time_left <= 0.0 or webs[i].members.size() < 2:
				webs.remove_at(i)


	func _paint(canvas: CanvasItem) -> void:
		var data: RootNetworkEffect = effect as RootNetworkEffect
		for web: Web in webs:
			var fade: float = minf(1.0, web.time_left * 2.0)
			for i: int in range(1, web.members.size()):
				var from: Vector2 = web.members[0].global_position
				var to: Vector2 = web.members[i].global_position
				var side: Vector2 = (to - from).orthogonal().normalized() * 14.0
				var root := PackedVector2Array([from, from.lerp(to, 0.3) + side, from.lerp(to, 0.7) - side, to])
				canvas.draw_polyline(root, Color(0.45, 0.3, 0.18, 0.9 * fade), 6.0)
				canvas.draw_polyline(root, Color(data.color, 0.8 * fade), 2.0)


	func _clear() -> void:
		webs.clear()
