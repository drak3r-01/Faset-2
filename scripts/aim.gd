class_name Aim
## Aide à la visée. Les boules volent : sans aide, toucher un joueur qui court demande
## de deviner où il sera. Ici, viser le joueur suffit : le lancer tient compte de sa
## course et de la chute de la boule, puis la boule corrige légèrement en vol.

const RANGE := 65.0
## Par réglage : marge autour du corps (m), ouverture (rad), correction en vol (rad/s).
const LEVELS: Array[Dictionary] = [
	{"name": "Aucune", "pad": 0.0, "cone": 0.0, "steer": 0.0},
	{"name": "Légère", "pad": 0.25, "cone": 0.018, "steer": 0.3},
	{"name": "Normale", "pad": 0.45, "cone": 0.036, "steer": 0.65},
	{"name": "Forte", "pad": 0.75, "cone": 0.06, "steer": 1.1},
]
const FORGIVE := 0.18  ## la boule d'un humain touche un peu plus large que ce qu'on voit


static func speed(power: float) -> float:
	return lerpf(Game.BALL_SPEED, Game.HEAVY_SPEED, power)


## Direction qui atteint `spot` malgré la pesanteur.
static func lob(from: Vector3, spot: Vector3, power: float) -> Vector3:
	var time := from.distance_to(spot) / speed(power)
	return (spot + Vector3(0, 0.5 * Game.BALL_GRAVITY * time * time, 0) - from).normalized()


## L'ennemi que vise `p` : {player, spot}, ou {} si personne n'est assez près du viseur.
static func target(p: Player, game: Game, level: int, power := 0.0) -> Dictionary:
	var help := LEVELS[level]
	if level == 0:
		return {}
	var eye := p.eye_pos()
	var dir := p.aim()
	var best := {}
	var best_off := 1.0
	for o: Player in game.players.values():
		if o == p or not o.alive or game.allies(p, o) or o.safe_until > game.now:
			continue
		var gap := o.global_position - eye
		if gap.length_squared() > RANGE * RANGE or gap.dot(dir) < 0.5:
			continue
		var lead := o.motion * (gap.length() / speed(power))
		lead.y = 0.0
		# on vise le corps là où il est, ou déjà là où il va : les deux comptent
		for ahead: Vector3 in [Vector3.ZERO, lead]:
			var foot := o.global_position + ahead
			var close := Geometry3D.get_closest_points_between_segments(eye, eye + dir * RANGE,
				foot + Vector3(0, 0.35, 0), foot + Vector3(0, o.height_now() - 0.2, 0))
			var room := Player.RADIUS * o.bulk() + float(help.pad) + eye.distance_to(close[0]) * float(help.cone)
			var off := close[0].distance_to(close[1]) / room
			if off < best_off:
				var spot := close[1] - ahead
				if game.ray(eye, spot).is_empty() or game.ray(eye, o.eye_pos()).is_empty():
					best_off = off
					best = {"player": o, "spot": spot, "lead": lead}
	return best


## {dir, target} : la direction du lancer et l'identifiant de l'ennemi suivi (0 = personne).
static func solve(p: Player, game: Game, level: int, power: float) -> Dictionary:
	var eye := p.eye_pos()
	var found := target(p, game, level, power)
	if not found.is_empty():
		return {"dir": lob(eye, found.spot + found.lead, power), "target": found.player.pid}
	# sans cible, la boule arrive exactement où pointe le viseur
	var dir := p.aim()
	var hit := game.ray(eye, eye + dir * RANGE)
	return {"dir": lob(eye, hit.position if hit else eye + dir * RANGE, power), "target": 0}


## Courbe la trajectoire vers `o`, sans jamais faire demi-tour.
static func steer(vel: Vector3, from: Vector3, o: Player, rate: float, dt: float) -> Vector3:
	var chest := o.global_position + Vector3(0, o.height_now() * 0.65, 0)
	var gap := chest - from
	var fast := vel.length()
	if gap.dot(vel) <= 0.0:
		return vel
	var time := gap.length() / fast
	var want := gap + o.motion * time * 0.9 + Vector3(0, 0.5 * Game.BALL_GRAVITY * time * time, 0)
	var angle := vel.angle_to(want)
	return vel if angle < 0.001 else vel.normalized().slerp(want.normalized(), minf(rate * dt / angle, 1.0)) * fast
