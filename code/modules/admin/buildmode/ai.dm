/datum/build_mode/ai
	name = "AI"
	icon_state = "buildmode9"
	var/list/selected_mobs = list()
	var/list/selection_images = list()
	var/list/marquee_images = list()
	var/copied_faction
	var/drag_selection_active = FALSE
	var/drag_selected_count = 0
	var/turf/drag_start_turf
	var/turf/drag_end_turf
	var/icon/marquee_north_icon
	var/icon/marquee_south_icon
	var/icon/marquee_east_icon
	var/icon/marquee_west_icon

/datum/build_mode/ai/Destroy()
	ClearMarquee()
	DeselectAll()
	selected_mobs = null
	selection_images = null
	marquee_images = null
	copied_faction = null
	return ..()

/datum/build_mode/ai/Help()
	to_chat(user, SPAN_NOTICE("***********************************************************"))
	to_chat(user, SPAN_NOTICE("Left Click + drag                 = Select AI-controlled mobs in area"))
	to_chat(user, SPAN_NOTICE("Left Click + drag + Shift         = Add mobs in area to selection"))
	to_chat(user, SPAN_NOTICE("Left Click on non-mob             = Deselect all"))
	to_chat(user, SPAN_NOTICE("Left Click on AI mob              = Select/Deselect mob"))
	to_chat(user, SPAN_NOTICE("Left Click + Alt on AI mob        = Toggle hostility"))
	to_chat(user, SPAN_NOTICE("Left Click + Shift on AI mob      = Toggle AI"))
	to_chat(user, SPAN_NOTICE("Left Click + Ctrl on living mob   = Copy faction"))
	to_chat(user, SPAN_NOTICE("Right Click + Ctrl on living mob  = Paste copied faction"))
	to_chat(user, SPAN_NOTICE("Right Click on enemy mob          = Command selected mobs to attack"))
	to_chat(user, SPAN_NOTICE("Right Click on allied mob         = Command selected mobs to follow"))
	to_chat(user, SPAN_NOTICE("Right Click + Shift on any mob    = Command selected mobs to follow"))
	to_chat(user, SPAN_NOTICE("Right Click on tile               = Command selected mobs to move there"))
	to_chat(user, SPAN_NOTICE("Right Click + Shift on tile       = Move there without engaging enemies"))
	to_chat(user, SPAN_NOTICE("Right Click + Alt on any atom     = Command selected mobs to attack it"))
	to_chat(user, SPAN_NOTICE("***********************************************************"))

/datum/build_mode/ai/OnClick(var/atom/A, var/list/parameters)
	if(parameters["left"])
		if(isliving(A))
			var/mob/living/target = A

			if(parameters["shift"])
				if(!target.has_AI())
					to_chat(user, SPAN_WARNING("\The [target] is not AI controlled."))
					return
				var/datum/ai_holder/holder = target.ai_holder
				if(target.get_AI_stance() == AI_STANCE_SLEEP)
					if(holder.go_wake())
						to_chat(user, SPAN_NOTICE("\The [target]'s AI has been enabled."))
					else
						to_chat(user, SPAN_WARNING("\The [target]'s AI could not be enabled."))
				else
					holder.go_sleep()
					to_chat(user, SPAN_NOTICE("\The [target]'s AI has been disabled."))
				return

			if(parameters["alt"])
				if(!target.has_AI())
					to_chat(user, SPAN_WARNING("\The [target] is not AI controlled."))
					return
				var/datum/ai_holder/holder = target.ai_holder
				holder.hostile = !holder.hostile
				to_chat(user, SPAN_NOTICE("\The [target] is now [holder.hostile ? "hostile" : "passive"]."))
				return

			if(parameters["ctrl"])
				copied_faction = CopyFaction(target.faction)
				to_chat(user, SPAN_NOTICE("Copied faction '[copied_faction]'."))
				return

			if(!target.has_AI())
				to_chat(user, SPAN_WARNING("\The [target] is not AI controlled."))
				return

			if(target in selected_mobs)
				DeselectMob(target)
				to_chat(user, SPAN_NOTICE("Deselected \the [target]."))
			else
				SelectMob(target)
				to_chat(user, SPAN_NOTICE("Selected \the [target]."))
			return

		DeselectAll()
		return

	if(!parameters["right"])
		return

	if(parameters["ctrl"] && isliving(A))
		if(isnull(copied_faction))
			to_chat(user, SPAN_WARNING("Copy a faction with Left Click + Ctrl before pasting."))
			return
		var/mob/living/target = A
		target.faction = CopyFaction(copied_faction)
		to_chat(user, SPAN_NOTICE("Pasted faction '[copied_faction]'."))
		return

	if(parameters["alt"])
		var/commanded_count = 0
		for(var/mob/living/selected_mob as anything in selected_mobs)
			if(QDELETED(selected_mob) || !selected_mob.has_AI())
				continue
			if(selected_mob.ai_holder.give_target(A))
				commanded_count++
		to_chat(user, SPAN_NOTICE("Commanded [commanded_count] mobs to attack \the [A]."))
		return

	if(isliving(A))
		var/mob/living/target = A
		var/attacking_count = 0
		var/following_count = 0
		for(var/mob/living/selected_mob as anything in selected_mobs)
			if(QDELETED(selected_mob) || !selected_mob.has_AI())
				continue
			var/datum/ai_holder/holder = selected_mob.ai_holder
			if(selected_mob.AIIsAlly(target) || !holder.hostile || parameters["shift"])
				if(holder.set_follow(target))
					following_count++
			else if(holder.give_target(target))
				attacking_count++

		var/message = "Commanded "
		if(attacking_count)
			message += "[attacking_count] mobs to attack \the [target]"
			if(following_count)
				message += ", and "
			else
				message += "."
		if(following_count)
			message += "[following_count] mobs to follow \the [target]."
		if(!attacking_count && !following_count)
			message += "0 mobs."
		to_chat(user, SPAN_NOTICE(message))
		return

	if(isturf(A))
		var/turf/destination = A
		var/moved_count = 0
		var/placed_count = 0
		for(var/mob/living/selected_mob as anything in selected_mobs)
			if(QDELETED(selected_mob) || !selected_mob.has_AI())
				continue
			var/datum/ai_holder/holder = selected_mob.ai_holder
			holder.home_turf = destination
			if(selected_mob.get_AI_stance() == AI_STANCE_SLEEP)
				selected_mob.forceMove(destination)
				placed_count++
			else if(holder.give_destination(destination, 1, parameters["shift"]))
				moved_count++
		var/message = "Commanded [moved_count] mobs to move to \the [destination]"
		message += ", and manually placed [placed_count] of them."
		to_chat(user, SPAN_NOTICE(message))

/datum/build_mode/ai/OnDrag(client/source, atom/from_atom, atom/to_atom, params)
	var/list/parameters = params2list(params)
	if(!parameters["left"])
		return

	if(!source.drag_start)
		drag_selection_active = TRUE
		drag_selected_count = 0
		ClearMarquee()
		if(!parameters["shift"])
			DeselectAll()

	var/turf/start_turf = get_turf(from_atom)
	var/turf/end_turf = get_turf(to_atom)
	if(!start_turf || !end_turf || start_turf.z != end_turf.z)
		drag_start_turf = start_turf
		drag_end_turf = null
		ClearMarquee()
		return

	if(drag_start_turf == start_turf && drag_end_turf == end_turf)
		return
	drag_start_turf = start_turf
	drag_end_turf = end_turf
	UpdateMarquee()

/datum/build_mode/ai/OnDragEnd()
	if(!drag_selection_active)
		return

	if(drag_start_turf && drag_end_turf)
		var/low_x = min(drag_start_turf.x, drag_end_turf.x)
		var/low_y = min(drag_start_turf.y, drag_end_turf.y)
		var/high_x = max(drag_start_turf.x, drag_end_turf.x)
		var/high_y = max(drag_start_turf.y, drag_end_turf.y)
		for(var/mob/living/target as anything in GLOB.living_mob_list)
			if(target.z != drag_start_turf.z || !target.has_AI())
				continue
			if(target.x < low_x || target.x > high_x || target.y < low_y || target.y > high_y)
				continue
			if(SelectMob(target))
				drag_selected_count++

	to_chat(user, SPAN_NOTICE("Area-selected [drag_selected_count] AI-controlled mobs."))
	ClearMarquee()
	drag_selection_active = FALSE
	drag_selected_count = 0
	drag_start_turf = null
	drag_end_turf = null

/datum/build_mode/ai/proc/UpdateMarquee()
	if(!drag_start_turf || !drag_end_turf || !user.client)
		ClearMarquee()
		return

	if(!marquee_north_icon)
		marquee_north_icon = icon('icons/blanks/32x32.dmi', "nothing")
		marquee_north_icon.DrawBox("#FFFFFF", 1, 31, 32, 32)
		marquee_south_icon = icon('icons/blanks/32x32.dmi', "nothing")
		marquee_south_icon.DrawBox("#FFFFFF", 1, 1, 32, 2)
		marquee_east_icon = icon('icons/blanks/32x32.dmi', "nothing")
		marquee_east_icon.DrawBox("#FFFFFF", 31, 1, 32, 32)
		marquee_west_icon = icon('icons/blanks/32x32.dmi', "nothing")
		marquee_west_icon.DrawBox("#FFFFFF", 1, 1, 2, 32)

	ClearMarquee()
	var/low_x = min(drag_start_turf.x, drag_end_turf.x)
	var/low_y = min(drag_start_turf.y, drag_end_turf.y)
	var/high_x = max(drag_start_turf.x, drag_end_turf.x)
	var/high_y = max(drag_start_turf.y, drag_end_turf.y)
	for(var/x in low_x to high_x)
		AddMarqueeEdge(marquee_north_icon, locate(x, high_y, drag_start_turf.z))
		AddMarqueeEdge(marquee_south_icon, locate(x, low_y, drag_start_turf.z))
	for(var/y in low_y to high_y)
		AddMarqueeEdge(marquee_east_icon, locate(high_x, y, drag_start_turf.z))
		AddMarqueeEdge(marquee_west_icon, locate(low_x, y, drag_start_turf.z))

/datum/build_mode/ai/proc/AddMarqueeEdge(icon/edge_icon, turf/edge_turf)
	if(!edge_turf)
		return
	var/image/edge_image = image(icon = edge_icon, loc = edge_turf, layer = FLOAT_LAYER)
	edge_image.plane = ABOVE_LIGHTING_PLANE
	edge_image.color = "#00FF00"
	edge_image.alpha = 220
	user.client.images += edge_image
	marquee_images += edge_image

/datum/build_mode/ai/proc/ClearMarquee()
	if(user?.client)
		user.client.images -= marquee_images
	marquee_images.Cut()

/datum/build_mode/ai/proc/SelectMob(mob/living/target)
	if(QDELETED(target) || target in selected_mobs || !target.has_AI() || !user.client)
		return FALSE

	var/image/selection_image = image(icon = target, loc = target)
	selection_image.color = "#00FF00"
	selection_image.alpha = 100
	selection_image.plane = target.plane
	selection_image.layer = target.layer + 0.1
	user.client.images += selection_image
	selected_mobs += target
	selection_images[target] = selection_image
	RegisterSignal(target, COMSIG_QDELETING, PROC_REF(OnSelectedMobDeleting))
	RegisterSignal(target, COMSIG_ATOM_DIR_CHANGE, PROC_REF(OnSelectedMobDirectionChanged))
	return TRUE

/datum/build_mode/ai/proc/DeselectMob(mob/living/target)
	if(!(target in selected_mobs))
		return

	UnregisterSignal(target, list(COMSIG_QDELETING, COMSIG_ATOM_DIR_CHANGE))
	user.client?.images -= selection_images[target]
	selection_images -= target
	selected_mobs -= target

/datum/build_mode/ai/proc/DeselectAll()
	for(var/mob/living/target as anything in selected_mobs.Copy())
		DeselectMob(target)

/datum/build_mode/ai/proc/OnSelectedMobDirectionChanged(mob/living/target, old_dir, new_dir)
	SIGNAL_HANDLER
	var/image/selection_image = selection_images[target]
	if(selection_image)
		selection_image.dir = target.dir

/datum/build_mode/ai/proc/OnSelectedMobDeleting(mob/living/target)
	SIGNAL_HANDLER
	DeselectMob(target)

/datum/build_mode/ai/proc/CopyFaction(faction)
	if(!islist(faction))
		return faction
	var/list/faction_list = faction
	return faction_list.Copy()
