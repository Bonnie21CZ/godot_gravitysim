extends Node

var Particle = preload("res://scenes/particle.tscn")
var active_particles: Array = []

const PARTICLE_DIAMETER = 25.0
const G = 1000.0
const SOFTENING = 15.0
const N_PARTICLES = 25
const RESTITUTION = 0.8 # Lower = loses more energy and clumps faster

func _ready():
	print("running")
	for i in range(N_PARTICLES):
		var p = Particle.instantiate()
		var viewportSize = get_viewport().get_visible_rect().size
		
		var sprite = p.get_node("Sprite2D")
		var collider = p.get_node("CollisionShape2D")
		
		collider.shape = collider.shape.duplicate()
		collider.shape.radius = PARTICLE_DIAMETER / 2.0
		
		# Set exact sprite size and apply random colors
		if sprite.texture:
			var tex_size = sprite.texture.get_size()
			sprite.scale = Vector2(PARTICLE_DIAMETER / tex_size.x, PARTICLE_DIAMETER / tex_size.y)
		sprite.modulate = Color.from_hsv(randf(), 0.9, 0.9)
		
		p.position = Vector2(
			randf_range(PARTICLE_DIAMETER * 0.5, viewportSize.x - PARTICLE_DIAMETER * 0.5),
			randf_range(PARTICLE_DIAMETER * 0.5, viewportSize.y - PARTICLE_DIAMETER * 0.5)
		)

		# Give them some initial random velocity so they orbit instead of instantly clumping
		p.set_meta("velocity", Vector2(randf_range(-50, 50), randf_range(-50, 50)))
		p.set_meta("mass", 100.0)
		
		p.visible = true
		add_child(p)
		active_particles.append(p) # FIX: tracking array updated!

func _physics_process(delta):
	# ==========================================
	# STEP 1: CALCULATE GRAVITY FORCES
	# ==========================================
	for i in range(active_particles.size()):
		var p1 = active_particles[i]
		var p1_pos = p1.position
		var p1_vel = p1.get_meta("velocity")
		var p1_mass = p1.get_meta("mass")
		
		for j in range(active_particles.size()):
			if i == j: continue 
			
			var p2 = active_particles[j]
			var p2_mass = p2.get_meta("mass")
			
			var direction = p2.position - p1_pos
			var distance_squared = direction.length_squared()
			
			var force_magnitude = G * (p1_mass * p2_mass) / (distance_squared + SOFTENING)
			var acceleration = direction.normalized() * (force_magnitude / p1_mass)
			
			p1_vel += acceleration * delta
			
		p1.set_meta("velocity", p1_vel)

	# ==========================================
	# STEP 1.5: RESOLVE COLLISIONS (DROP IN LOCATION)
	# ==========================================
	for i in range(active_particles.size()):
		var p1 = active_particles[i]
		
		for j in range(i + 1, active_particles.size()): 
			var p2 = active_particles[j]
			
			var direction = p2.position - p1.position
			var distance = direction.length()
			
			if distance < PARTICLE_DIAMETER:
				if distance == 0: 
					direction = Vector2.UP
					distance = 1.0
				
				var normal = direction / distance 
				
				# De-penetration (Push them apart so they don't overlap)
				var overlap = PARTICLE_DIAMETER - distance
				p1.position -= normal * (overlap * 0.5)
				p2.position += normal * (overlap * 0.5)
				
				# Impulse Resolution (The lossy bounce)
				var p1_vel = p1.get_meta("velocity")
				var p2_vel = p2.get_meta("velocity")
				
				var relative_velocity = p2_vel - p1_vel
				var vel_along_normal = relative_velocity.dot(normal)
				
				if vel_along_normal < 0:
					var impulse_scalar = -(1.0 + RESTITUTION) * vel_along_normal
					impulse_scalar /= 2.0 
					
					var impulse = normal * impulse_scalar
					p1_vel -= impulse
					p2_vel += impulse
					
					p1.set_meta("velocity", p1_vel)
					p2.set_meta("velocity", p2_vel)

	# ==========================================
	# STEP 2: UPDATE POSITIONS & SCREEN WRAP
	# ==========================================
	var viewport_size = get_viewport().get_visible_rect().size
	var radius = PARTICLE_DIAMETER / 2.0

	for p in active_particles:
		var vel = p.get_meta("velocity")
		p.position += vel * delta
		
		# Horizontal Wrapping
		if p.position.x < -radius:
			p.position.x = viewport_size.x + radius
		elif p.position.x > viewport_size.x + radius:
			p.position.x = -radius
			
		# Vertical Wrapping
		if p.position.y < -radius:
			p.position.y = viewport_size.y + radius
		elif p.position.y > viewport_size.y + radius:
			p.position.y = -radius
