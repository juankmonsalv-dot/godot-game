class_name WallPortalBehavior
extends BulletBehavior
## "Portal de pared": a bullet that reaches a wall comes out of the opposite
## one and keeps flying, able to hit the same enemies again. Bounces are used
## first; a mine only sticks once the portals are spent (BulletSynergies
## orders the hooks). Numbers in BulletSynergies (Wall portal group).

const COLOR_IN: Color = Color(0.25, 0.7, 1.0)
const COLOR_OUT: Color = Color(1.0, 0.6, 0.2)
const WORLD_MASK: int = 1 << 4
const MAX_DISTANCE: float = 6000.0
## Distance kept from the walls so the bullet is never inside one.
const MARGIN: float = 10.0


func get_kind() -> StringName:
	return &"wall_portal"


func on_wall(bullet: PlayerProjectile, contact: Vector2) -> bool:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var used: int = bullet.memo.get(&"portals", 0)
	if bullet.parked or used >= rules.portal_uses:
		return false
	var back: Vector2 = -bullet.velocity.normalized()
	var margin: float = MARGIN + bullet.get_hit_radius()
	var from: Vector2 = contact + back * margin
	var ray := PhysicsRayQueryParameters2D.create(from, from + back * MAX_DISTANCE, WORLD_MASK)
	var wall: Dictionary = bullet.get_world_2d().direct_space_state.intersect_ray(ray)
	if wall.is_empty():
		return false
	var exit: Vector2 = (wall["position"] as Vector2) - back * margin
	bullet.memo[&"portals"] = used + 1
	bullet.clear_hits()
	bullet.set_lifetime(bullet.get_stats().lifetime * rules.portal_lifetime_ratio)
	bullet.teleport(exit)
	_flash(contact, COLOR_IN)
	_flash(exit, COLOR_OUT)
	Sfx.play_at(&"bullet_portal", exit)
	return true


func _flash(at: Vector2, color: Color) -> void:
	NeonFx.ring(at, color, 34.0)
	NeonFx.ring(at, color.lightened(0.5), 18.0)
	NeonFx.hit(at, color)
