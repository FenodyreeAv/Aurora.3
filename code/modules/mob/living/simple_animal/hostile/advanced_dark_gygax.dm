/mob/living/simple_animal/hostile/advanced_dark_gygax
	var/deflect_chance = 25
	var/special_attack_min_range = 1
	var/special_attack_max_range = 7
	var/special_attack_cooldown = 10 SECONDS
	var/next_special_attack = 0

	name = "advanced dark Gygax"
	desc = "An experimental exosuit built from advanced materials and armed with next-generation weaponry."
	icon = 'icons/mob/mecha.dmi'
	icon_state = "darkgygax_adv"
	icon_living = "darkgygax_adv"
	icon_dead = "darkgygax_adv-broken"
	faction = "syndicate"
	mob_size = MOB_LARGE
	speed = 0

	maxhealth = 450
	health = 450
	melee_damage_lower = 30
	melee_damage_upper = 30
	attacktext = "slams its armored fist into"
	attack_sound = 'sound/weapons/heavysmash.ogg'

	natural_armor = list(
		MELEE = ARMOR_MELEE_MAJOR,
		BULLET = ARMOR_BALLISTIC_RIFLE,
		LASER = ARMOR_LASER_MAJOR,
		ENERGY = ARMOR_ENERGY_RESISTANT,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_SHIELDED,
	)

	min_oxy = 0
	max_oxy = 0
	min_tox = 0
	max_tox = 0
	min_co2 = 0
	max_co2 = 0
	min_n2 = 0
	max_n2 = 0
	minbodytemp = 0

	ranged = TRUE
	ranged_attack_range = 7
	projectiletype = /obj/projectile/energy/advanced_dark_gygax_homing_bolt
	projectilesound = 'sound/weapons/wave.ogg'
	ai_holder_type = /datum/ai_holder/simple_animal/hostile/adv_dark_gygax

/mob/living/simple_animal/hostile/advanced_dark_gygax/Initialize(mapload)
	. = ..()

/mob/living/simple_animal/hostile/advanced_dark_gygax/instantiate_hud(datum/hud/HUD, ui_style, ui_color, ui_alpha)
	SHOULD_CALL_PARENT(FALSE)
	HUD.advanced_dark_gygax_hud(ui_style, ui_color, ui_alpha)

/datum/hud/proc/advanced_dark_gygax_hud(ui_style, ui_color, ui_alpha)
	adding = list()
	var/atom/movable/screen/intent_button = new
	intent_button.name = "act_intent"
	intent_button.set_dir(SOUTHWEST)
	intent_button.icon = ui_style
	intent_button.icon_state = "intent_[mymob.a_intent]"
	intent_button.screen_loc = ui_acti
	intent_button.color = ui_color
	intent_button.alpha = ui_alpha
	adding += intent_button
	action_intent = intent_button
	mymob.client.screen += adding


/mob/living/simple_animal/hostile/advanced_dark_gygax/Life(seconds_per_tick, times_fired)
	. = ..()
	if(QDELETED(src) || stat == DEAD)
		return
	adjustBruteLoss(-2)
	adjustFireLoss(-2)

/mob/living/simple_animal/hostile/advanced_dark_gygax/isSynthetic() //Means anti-material weapons (PEAC) deal their extra damage, also makes robot gibs.
	return TRUE

/mob/living/simple_animal/hostile/advanced_dark_gygax/adjustHalLoss(amount) //Does not suffer damage from pain.
	return FALSE

/mob/living/simple_animal/hostile/advanced_dark_gygax/adjustToxLoss(amount) //Does not suffer damage from toxins.
	return FALSE

/mob/living/simple_animal/hostile/advanced_dark_gygax/adjustOxyLoss(amount) //Does not breath.
	return FALSE

/mob/living/simple_animal/hostile/advanced_dark_gygax/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if(prob(deflect_chance))
		visible_message(SPAN_WARNING("\The [hitting_projectile] is deflected by \the [src]'s armor!"))
		return BULLET_ACT_BLOCK
	return ..()

/mob/living/simple_animal/hostile/advanced_dark_gygax/AICheckSpecialAttack(atom/target)
	if(!target || QDELETED(target) || world.time < next_special_attack)
		return FALSE
	var/target_distance = get_dist(src, target)
	return target_distance >= special_attack_min_range && target_distance <= special_attack_max_range

/mob/living/simple_animal/hostile/advanced_dark_gygax/AISpecialAttack(atom/target)
	if(!AICheckSpecialAttack(target))
		return AI_ATTACK_FAILED

	switch(a_intent)
		if(I_DISARM)
			electric_defense()
		if(I_HURT)
			launch_rockets(target)
		if(I_GRAB)
			launch_microsingularity(target)
		else
			return AI_ATTACK_FAILED
	next_special_attack = world.time + special_attack_cooldown
	return AI_ATTACK_SUCCESS

/mob/living/simple_animal/hostile/advanced_dark_gygax/UnarmedAttack(atom/A, proximity_flag)
	if(proximity_flag && try_player_special_attack(A))
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/advanced_dark_gygax/RangedAttack(atom/A, params)
	if(try_player_special_attack(A))
		setClickCooldown(attack_delay)
		set_last_found_target(A)
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/advanced_dark_gygax/proc/try_player_special_attack(atom/target)
	if(!AICheckSpecialAttack(target) || !see_target(target))
		return FALSE
	return AISpecialAttack(target) == AI_ATTACK_SUCCESS

/mob/living/simple_animal/hostile/advanced_dark_gygax/proc/electric_defense()
	set waitfor = FALSE

	visible_message(SPAN_WARNING("\The [src] begins charging its exterior with electricity!"))
	playsound(src, 'sound/magic/LightningShock.ogg', 100, TRUE, extrarange = 30)

	for(var/pulse = 1 to 10)
		if(QDELETED(src))
			return
		for(var/mob/living/L in range(3, src))
			if(L == src || L.stat)
				continue
			L.apply_damage(pulse * 2, DAMAGE_BURN)
			if(!QDELETED(L) && L.ai_holder)
				L.ai_holder.react_to_attack(src)
		sleep(1 SECOND)

	if(QDELETED(src))
		return

	visible_message(SPAN_WARNING("The charged field around \the [src] discharges in a blinding flash!"))
	playsound(src, 'sound/magic/LightningShock.ogg', 100, TRUE, extrarange = 30)
	tesla_zap(src, 5, 20000, FALSE)
	for(var/mob/living/L in viewers(src))
		if(L == src)
			continue
		var/direction_to_source = get_dir(L, src)
		if(L.dir && (L.dir & direction_to_source))
			L.flash_act(intensity = FLASH_PROTECTION_MODERATE, override_blindness_check = FALSE, affect_silicon = TRUE)

/mob/living/simple_animal/hostile/advanced_dark_gygax/proc/launch_rockets(atom/target)
	set waitfor = FALSE

	if(QDELETED(target))
		return
	Beam(target, time = 3.5 SECONDS, maxdistance = INFINITY)
	visible_message(SPAN_WARNING("\The [src] deploys a missile rack!"))
	sleep(0.5 SECONDS)

	for(var/shot_number = 1 to 3)
		if(QDELETED(src) || QDELETED(target))
			break
		var/turf/target_turf = get_turf(target)
		if(!target_turf)
			break
		visible_message(SPAN_WARNING("\The [src] fires a rocket into the air!"))
		var/obj/projectile/arc/advanced_dark_gygax_rocket/rocket = new(get_turf(src))
		rocket.firer = src
		rocket.fired_from = src
		rocket.old_style_target(target_turf, src)
		playsound(src, 'sound/weapons/rocketlaunch.ogg', 100, TRUE)
		rocket.fire()
		sleep(1 SECOND)

/mob/living/simple_animal/hostile/advanced_dark_gygax/proc/launch_microsingularity(atom/target)
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return
	visible_message(SPAN_WARNING("\The [src] fires an energetic sphere into the air!"))
	face_atom(target_turf)
	fire_projectile(/obj/projectile/advanced_dark_gygax_sphere, target_turf, 'sound/weapons/laser3.ogg', firer = src)

/obj/projectile/energy/advanced_dark_gygax_homing_bolt
	name = "homing bolt"
	icon_state = "plasma_bolt"
	damage = 20
	damage_type = DAMAGE_BURN
	check_armor = LASER
	accuracy = 5 //A homing projectile shouldn't miss
	speed = 2

/obj/projectile/energy/advanced_dark_gygax_homing_bolt/fire(angle, atom/direct_target)
	var/atom/target = direct_target ? direct_target : original
	if(target)
		set_homing_target(target)

	var/initial_pixel_speed_multiplier = pixel_speed_multiplier
	// The base fire proc moves immediately, so slow that first step as well.
	pixel_speed_multiplier = 0.5 / SSprojectiles.global_pixel_speed
	. = ..()
	if(QDELETED(src))
		return
	pixel_speed_multiplier = initial_pixel_speed_multiplier
	set_pixel_speed(0.5)

/obj/projectile/arc
	plane = ABOVE_GAME_PLANE
	speed = 2
	var/fired_dir
	var/distance_to_fly
	var/visual_y_offset = -16
	var/projectile_speed_modifier = 0.5
	var/arc_height_multiplier = 1
	var/obj/effect/projectile_shadow/shadow

/obj/projectile/arc/Initialize()
	. = ..()
	shadow = new(get_turf(src))

/obj/projectile/arc/Destroy()
	QDEL_NULL(shadow)
	return ..()

/obj/projectile/arc/Bump()
	SHOULD_CALL_PARENT(FALSE)
	return

/obj/projectile/arc/CanPass(atom/blocker, movement_dir, blocker_opinion)
	SHOULD_CALL_PARENT(FALSE)
	return TRUE

/obj/projectile/arc/scan_crossed_hit(atom/movable/A)
	SHOULD_CALL_PARENT(FALSE)
	return

/obj/projectile/arc/scan_moved_turf()
	SHOULD_CALL_PARENT(FALSE)
	return

/obj/projectile/arc/on_entered(datum/source, atom/movable/AM)
	SHOULD_CALL_PARENT(FALSE)
	SIGNAL_HANDLER
	return

/obj/projectile/arc/proc/calculate_initial_pixel_distance(atom/user, atom/target)
	var/datum/point/start_point = new(user)
	var/datum/point/target_point = new(target)
	return pixel_length_between_points(start_point, target_point)

/obj/projectile/arc/proc/distance_flown()
	var/datum/point/starting_point = new(starting)
	return pixel_length_between_points(trajectory, starting_point)

/obj/projectile/arc/old_style_target(atom/target, atom/source)
	. = ..()
	fired_dir = get_dir(source, target)
	distance_to_fly = calculate_initial_pixel_distance(source, target)

/obj/projectile/arc/fire(angle, atom/direct_target)
	var/initial_pixel_speed_multiplier = pixel_speed_multiplier
	// Match the first synchronous movement to the arc speed; the base fire proc moves immediately.
	pixel_speed_multiplier = projectile_speed_modifier / SSprojectiles.global_pixel_speed
	. = ..()
	if(QDELETED(src))
		return
	pixel_speed_multiplier = initial_pixel_speed_multiplier
	set_pixel_speed(projectile_speed_modifier)

/obj/projectile/arc/pixel_move(trajectory_multiplier, hitscanning = FALSE)
	. = ..()
	if(QDELETED(src) || !trajectory || isnull(distance_to_fly))
		return

	var/pixels_flown = distance_flown()
	if(pixels_flown >= distance_to_fly)
		on_range()
		return

	var/arc_progress = clamp(pixels_flown / distance_to_fly, 0, 1)
	var/new_visual_degree = 45 + (90 * arc_progress)
	if(fired_dir & EAST)
		adjust_rotation(new_visual_degree)
	else if(fired_dir & WEST)
		adjust_rotation(-new_visual_degree)

	var/arc_max_pixel_height = distance_to_fly / 2
	var/sine_position = arc_progress * 180
	var/pixel_z_position = (arc_max_pixel_height * sin(sine_position) * arc_height_multiplier) + visual_y_offset
	animate(src, pixel_z = pixel_z_position, time = 1, flags = ANIMATION_END_NOW)

	if(shadow)
		shadow.forceMove(loc)
		shadow.pixel_x = pixel_x
		shadow.pixel_y = pixel_y + visual_y_offset

/obj/projectile/arc/on_range()
	if(loc)
		var/turf/impact_turf = get_turf(original)
		if(!impact_turf)
			impact_turf = get_turf(src)
		on_impact(impact_turf)
	return ..()

/obj/projectile/arc/proc/on_impact(turf/target)
	return

/obj/effect/projectile_shadow
	name = "projectile shadow"
	icon = 'icons/obj/projectiles.dmi'
	icon_state = "bullet"
	color = "#111111"
	alpha = 96
	anchored = TRUE
	animate_movement = 0

/obj/projectile/arc/advanced_dark_gygax_rocket
	name = "rocket"
	icon_state = "missile"
	color = "#FF8C00"
	damage = 0
	can_hit_turfs = TRUE

/obj/projectile/arc/advanced_dark_gygax_rocket/on_impact(turf/target)
	SHOULD_CALL_PARENT(FALSE)
	if(!target)
		return
	explosion(target, -1, 1, 2, 4, adminlog = FALSE, source_mob = firer)

/obj/projectile/advanced_dark_gygax_sphere
	name = "micro singularity sphere"
	icon_state = "bluespace"
	damage = 0
	can_hit_turfs = TRUE

/obj/projectile/advanced_dark_gygax_sphere/on_hit(atom/target, blocked = 0, def_zone = null)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .
	var/turf/impact_turf = get_turf(target)
	if(impact_turf)
		new /obj/effect/temporary_effect/pulse/microsingulo(impact_turf)

/obj/effect/temporary_effect/pulse/microsingulo
	name = "micro singularity"
	desc = "It's sucking everything in!"
	icon = 'icons/obj/objects.dmi'
	icon_state = "bhole3"
	light_range = 4
	light_power = 5
	light_color = "#2ECCFA"
	pulses_remaining = 10
	pulse_delay = 0.5 SECONDS
	var/pull_radius = 3
	var/pull_strength = STAGE_THREE

/obj/effect/temporary_effect/pulse/microsingulo/on_pulse()
	for(var/atom/A in range(pull_radius, src))
		A.singularity_pull(src, pull_strength)

/datum/ai_holder/simple_animal/hostile/adv_dark_gygax
	conserve_ammo = TRUE
	var/closest_desired_distance = 1

	var/electric_defense_radius = 3
	var/microsingulo_radius = 3
	var/rocket_explosive_radius = 2

	var/electric_defense_threshold = 2
	var/microsingulo_threshold = 2

/datum/ai_holder/simple_animal/hostile/adv_dark_gygax/on_engagement(atom/the_target)
	var/list/risky_intents = list(I_GRAB, I_HURT)
	if(holder.a_intent in risky_intents)
		var/closest_distance = 1
		switch(holder.a_intent)
			if(I_HURT)
				closest_distance = rocket_explosive_radius + 1
			if(I_GRAB)
				closest_distance = microsingulo_radius + 1

		if(get_dist(holder, the_target) <= closest_distance && world.time >= next_movement)
			var/turf/retreat_turf = get_step_away(holder, the_target, closest_distance)
			if(retreat_turf && holder.AIMove(retreat_turf) == AI_MOVEMENT_SUCCESS)
				next_movement = world.time + holder.AIMovementDelay()
	else if(get_dist(holder, the_target) > closest_desired_distance && world.time >= next_movement)
		var/turf/approach_turf = get_step_towards(holder, the_target)
		if(approach_turf && holder.AIMove(approach_turf) == AI_MOVEMENT_SUCCESS)
			next_movement = world.time + holder.AIMovementDelay()

///Picks which special attack to use next. Electric defense if swarmed, micro-singularity if people are clustered, rockets otherwise.
/datum/ai_holder/simple_animal/hostile/adv_dark_gygax/pre_special_attack(atom/the_target)
	if(isliving(the_target))
		var/mob/living/target = the_target
		var/nearby_targets = 0
		var/list/potential_targets = list_targets()
		for(var/atom/movable/AM in potential_targets)
			if(get_dist(holder, AM) > electric_defense_radius || !can_attack(AM))
				continue
			nearby_targets++

		if(nearby_targets >= electric_defense_threshold || get_dist(target, holder) <= electric_defense_radius)
			holder.a_intent = I_DISARM
			return

		nearby_targets = 0
		for(var/atom/movable/AM in potential_targets)
			if(get_dist(target, AM) > microsingulo_radius || !can_attack(AM))
				continue
			if(AM.anchored)
				nearby_targets--
			else
				nearby_targets++

		if(nearby_targets >= microsingulo_threshold)
			holder.a_intent = I_GRAB
		else
			holder.a_intent = I_HURT
	else if(get_dist(holder, the_target) >= rocket_explosive_radius + 1)
		holder.a_intent = I_HURT
	else
		holder.a_intent = I_DISARM
