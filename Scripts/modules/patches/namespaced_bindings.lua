--[[
    Written by Synth Morxemplum.

    One of the big proposals of Open Hexagon: Community Edition Lua scripting is that the prefix
    system (PREFIX_functionName) used by Open Hexagon 2's engine functions (bindings) will be 
    ditched in favor of a namespacing convention. This script incorporates such a convention for
    use in Open Hexagon 2.

    A couple of additional functions are incorporated as well, which you may find very useful.

    This patch is non-destructive, meaning you can still use the prefixed bindings as you wish and
    dependencies won't break.
]]


local callable = {
    __call = function(t, ...)
        return t.env[t.name](...)
    end
}
--[[ 
    Using the above metatable, makes a table that serves as a reference to a function in an 
    environment (by default, this will be the caller's environment).

    This needs to be done because there are libraries that can overwrite engine functions at
    any time (Pseudogame is a really good example). Directly mapping to the function values
    will not update to the overwritten functions, and this can lead to bugs with libraries.
]]
local function callable_func_ref(func_name, environment)
    environment = environment or getfenv(2)
    local t = {name = func_name, env = environment}
    setmetatable(t, callable)
    return t
end

-- ## DEFINE NAMESPACES ## --

Utility = {
    run_script = callable_func_ref("u_execScript"), -- Please just use my fix require script and use require instead
    run_dependency = callable_func_ref("u_execDependencyScript"),

    random_real = callable_func_ref("u_rndReal"), -- Or just use math.random()
    random_int_upper = callable_func_ref("u_rndIntUpper"), -- Or just use math.random(1, upper)
    random_int = callable_func_ref("u_rndInt"), -- Or just use math.random(lower, upper). Seriously, why is this needed?
    random_switch = callable_func_ref("u_rndSwitch"), -- Is this really necessary?!?!?

    get_seed = callable_func_ref("u_getAttemptRandomSeed"),
    in_menu = callable_func_ref("u_inMenu"),
    get_version_major = callable_func_ref("u_getVersionMajor"),
    get_version_minor = callable_func_ref("u_getVersionMinor"),
    get_version_micro = callable_func_ref("u_getVersionMicro"),
    get_version = {u_getVersionMajor(), u_getVersionMinor(), u_getVersionMicro()},
    get_version_str = callable_func_ref("u_getVersionString"),

    log = callable_func_ref("u_log"), -- print() is a less error prone function, but use this for messages to show up in imgui console

    -- DEPRECATED FUNCTIONS
    key_pressed = callable_func_ref("u_isKeyPressed"),
    mouse_pressed = callable_func_ref("u_isMouseButtonPressed"),
}

-- This namespace specifically categorizes functions related to game window functions
-- It didn't feel appropriate to put them in the Utility namespace and needed its own
Window = {
    width = callable_func_ref("u_getWidth"),
    height = callable_func_ref("u_getHeight")
}

Audio = {
    play_sound = callable_func_ref("a_playSound"),
    play_pack_sound = callable_func_ref("a_playPackSound"),
    beep_sound = callable_func_ref("a_overrideBeepSound"),
    increment_sound = callable_func_ref("a_overrideIncrementSound"),
    swap_sound = callable_func_ref("a_overrideSwapSound"),
    death_sound = callable_func_ref("a_overrideDeathSound"),

    music = {
        set = callable_func_ref("a_setMusic"),
        set_segment = callable_func_ref("a_setMusicSegment"),
        set_seconds = callable_func_ref("a_setMusicSeconds"),
        sync_to_difficulty = callable_func_ref("a_syncMusicToDM")
    }
}

Level = {
    flash = callable_func_ref("u_setFlashEffect"),
    flash_color = callable_func_ref("u_setFlashColor"),

    get_timer = callable_func_ref("l_getLevelTime"),
    pause_timer = callable_func_ref("u_haltTime"),
    halt_timer = callable_func_ref("u_haltTime"),
    reset_timer = callable_func_ref("l_resetTime"),

    is_tutorial = callable_func_ref("l_getTutorialMode"),
    toggle_tutorial = callable_func_ref("l_setTutorialMode"),
    is_official = callable_func_ref("l_getOfficial"),

    get_player_angle = callable_func_ref("u_getPlayerAngle"),
    set_player_angle = callable_func_ref("u_setPlayerAngle"),
    get_player_speed = callable_func_ref("l_getPlayerSpeedMult"),
    set_player_speed = callable_func_ref("l_setPlayerSpeedMult"),
    is_showing_player_trail = callable_func_ref("l_getShowPlayerTrail"),
    toggle_player_trail = callable_func_ref("l_setShowPlayerTrail"),

    swap_player = callable_func_ref("u_swapPlayer"),
    is_swap_enabled = callable_func_ref("l_getSwapEnabled"),
    toggle_swap = callable_func_ref("l_setSwapEnabled"),
    get_swap_cooldown = callable_func_ref("l_getSwapCooldownMult"),
    set_swap_cooldown = callable_func_ref("l_setSwapCooldownMult"),

    is_fast_spinning = callable_func_ref("u_isFastSpinning"),
    get_fast_spin = callable_func_ref("l_getFastSpin"),
    set_fast_spin = callable_func_ref("l_setFastSpin"),

    increment = callable_func_ref("u_forceIncrement"),
    is_incrementing = callable_func_ref("l_getIncEnabled"),
    toggle_increment = callable_func_ref("l_setIncEnabled"),
    get_increment_interval = callable_func_ref("l_getIncTime"),
    set_increment_interval = callable_func_ref("l_setIncTime"),
    num_increments = callable_func_ref("l_getCurrentIncrements"), -- Fairly useless function :P
    override_increment_count = callable_func_ref("l_setCurrentIncrements"), -- As the reference says, utterly useless function

    get_difficulty = callable_func_ref("u_getDifficultyMult"),

    get_speed = callable_func_ref("l_getSpeedMult"),
    get_adjusted_speed = callable_func_ref("u_getSpeedMultDM"),
    set_speed = callable_func_ref("l_setSpeedMult"),
    get_speed_increment = callable_func_ref("l_getSpeedInc"),
    set_speed_increment = callable_func_ref("l_setSpeedInc"),
    get_max_speed = callable_func_ref("l_getSpeedMax"),
    set_max_speed = callable_func_ref("l_setSpeedMax"),

    get_rotation = callable_func_ref("l_getRotation"),
    set_rotation = callable_func_ref("l_setRotation"),
    get_rotation_speed = callable_func_ref("l_getRotationSpeed"),
    set_rotation_speed = callable_func_ref("l_setRotationSpeed"),
    get_rotation_speed_increment = callable_func_ref("l_getRotationSpeedInc"),
    set_rotation_speed_increment = callable_func_ref("l_setRotationSpeedInc"),
    get_rotation_speed_max = callable_func_ref("l_getRotationSpeedMax"),
    set_rotation_speed_max = callable_func_ref("l_setRotationSpeedMax"),

    get_delay_mult = callable_func_ref("l_getDelayMult"),
    get_adjusted_delay_mult = callable_func_ref("u_getDelayMultDM"),
    set_delay_mult = callable_func_ref("l_setDelayMult"),
    get_delay_mult_increment = callable_func_ref("l_getDelayInc"),
    set_delay_mult_increment = callable_func_ref("l_setDelayInc"),
    get_delay_mult_min = callable_func_ref("l_getDelayMin"),
    set_delay_mult_min = callable_func_ref("l_setDelayMin"),
    get_delay_mult_max = callable_func_ref("l_getDelayMax"),
    set_delay_mult_max = callable_func_ref("l_setDelayMax"),

    get_pulse_min = callable_func_ref("l_getPulseMin"),
    set_pulse_min = callable_func_ref("l_setPulseMin"),
    get_pulse_max = callable_func_ref("l_getPulseMax"),
    set_pulse_max = callable_func_ref("l_setPulseMax"),
    get_pulse_speed = callable_func_ref("l_getPulseSpeed"),
    set_pulse_speed = callable_func_ref("l_setPulseSpeed"),
    get_pulse_speed_reverse = callable_func_ref("l_getPulseSpeedR"),
    set_pulse_speed_reverse = callable_func_ref("l_setPulseSpeedR"),
    get_pulse_delay = callable_func_ref("l_getPulseDelayMax"),
    set_pulse_delay = callable_func_ref("l_setPulseDelayMax"),
    get_pulse_initial_delay = callable_func_ref("l_getPulseInitialDelay"),
    set_pulse_initial_delay = callable_func_ref("l_setPulseInitialDelay"),
    is_pulse_manual = callable_func_ref("l_getManualPulseControl"),
    toggle_manual_pulse = callable_func_ref("l_setManualPulseControl"),
    get_pulse = callable_func_ref("l_getPulse"),
    set_pulse = callable_func_ref("l_setPulse"),
    get_pulse_direction = callable_func_ref("l_getPulseDirection"),
    set_pulse_direction = callable_func_ref("l_setPulseDirection"),
    get_pulse_current_delay = callable_func_ref("l_getPulseDelay"),
    set_pulse_current_delay = callable_func_ref("l_setPulseDelay"),

    get_beat_pulse = callable_func_ref("l_getBeatPulseMax"),
    set_beat_pulse = callable_func_ref("l_setBeatPulseMax"),
    get_beat_pulse_delay = callable_func_ref("l_getBeatPulseDelayMax"),
    set_beat_pulse_delay = callable_func_ref("l_setBeatPulseDelayMax"),
    get_beat_pulse_initial_delay = callable_func_ref("l_getBeatPulseInitialDelay"),
    set_beat_pulse_initial_delay = callable_func_ref("l_setBeatPulseInitialDelay"),
    get_beat_pulse_speed = callable_func_ref("l_getBeatPulseSpeedMult"),
    set_beat_pulse_speed = callable_func_ref("l_setBeatPulseSpeedMult"),
    is_beat_pulse_manual = callable_func_ref("l_getManualBeatPulseControl"),
    toggle_manual_beat_pulse = callable_func_ref("l_setManualBeatPulseControl"),
    get_current_beat_pulse = callable_func_ref("l_getBeatPulse"),
    set_current_beat_pulse = callable_func_ref("l_setBeatPulse"),
    get_current_beat_pulse_delay = callable_func_ref("l_getBeatPulseDelay"),
    set_current_beat_pulse_dealy = callable_func_ref("l_setBeatPulseDelay"),

    get_pivot_size = callable_func_ref("l_getRadiusMin"),
    set_pivot_size = callable_func_ref("l_setRadiusMin"),

    get_3d_requirement = callable_func_ref("l_get3dRequired"),
    require_3d = callable_func_ref("l_set3dRequired"),
    get_shader_requirement = callable_func_ref("l_getShadersRequired"),
    require_shaders = callable_func_ref("l_setShadersRequired"),

    get_camera_shake = callable_func_ref("l_getCameraShake"),
    set_camera_shake = callable_func_ref("l_setCameraShake"),

    get_sides = callable_func_ref("l_getSides"),
    set_sides = callable_func_ref("l_setSides"),
    get_sides_min = callable_func_ref("l_getSidesMin"),
    set_sides_min = callable_func_ref("l_setSidesMin"),
    get_sides_max = callable_func_ref("l_getSidesMax"),
    set_sides_max = callable_func_ref("l_setSidesMax"),
    toggle_side_changes = callable_func_ref("l_enableRndSideChanges"),

    track_global = callable_func_ref("l_addTracked"),
    untrack_global = callable_func_ref("l_removeTracked"),
    clear_tracked = callable_func_ref("l_clearTracked"),
    override_score = callable_func_ref("l_overrideScore"),

    walls = {
        get_skew_l = callable_func_ref("l_getWallSkewLeft"),
        set_skew_l = callable_func_ref("l_setWallSkewLeft"),
        get_skew_r = callable_func_ref("l_getWallSkewRight"),
        set_skew_r = callable_func_ref("l_setWallSkewRight"),
        get_angle_l = callable_func_ref("l_getWallAngleLeft"),
        set_angle_l = callable_func_ref("l_setWallAngleLeft"),
        get_angle_r = callable_func_ref("l_getWallAngleRight"),
        set_angle_r = callable_func_ref("l_setWallAngleRight"),
        get_spawn_distance = callable_func_ref("l_getWallSpawnDistance"),
        set_spawn_distance = callable_func_ref("l_setWallSpawnDistance"),

        clear = callable_func_ref("u_clearWalls"),

        -- Standard walls are influenced by level attributes, so they are placed here
        spawn = callable_func_ref("w_wall"),
        spawn_custom_speed = callable_func_ref("w_wallAdj"),
        spawn_accelerating = callable_func_ref("w_wallAcc"),
        spawn_hue_speed = callable_func_ref("w_wallHModSpeedData"),
        spawn_curve = callable_func_ref("w_wallHModCurveData"),
    },

    -- Styles are inherently tied to the level, so the style namespace is nested within the level namespace
    style = {
        set = callable_func_ref("s_setStyle"),

        is_oddly_sided_panel_darkened = callable_func_ref("l_getDarkenUnevenBackgroundChunk"),
        toggle_dark_oddly_sided_panel = callable_func_ref("l_setDarkenUnevenBackgroundChunk"),

        get_hue_min = callable_func_ref("s_getHueMin"),
        set_hue_min = callable_func_ref("s_setHueMin"),
        get_hue_max = callable_func_ref("s_getHueMax"),
        set_hue_max = callable_func_ref("s_setHueMax"),
        get_hue_increment = callable_func_ref("s_getHueInc"),
        set_hue_increment = callable_func_ref("s_setHueInc"),
        get_hue_ping_pong = callable_func_ref("s_getHuePingPong"),
        set_hue_ping_pong = callable_func_ref("s_setHuePingPong"),

        get_pulse_min = callable_func_ref("s_getPulseMin"),
        set_pulse_min = callable_func_ref("s_setPulseMin"),
        get_pulse_max = callable_func_ref("s_getPulseMax"),
        set_pulse_max = callable_func_ref("s_setPulseMax"),
        get_pulse_inc = callable_func_ref("s_getPulseInc"),
        set_pulse_inc = callable_func_ref("s_setPulseInc"),

        get_panel_swap_time = callable_func_ref("s_getMaxSwapTime"),
        set_panel_swap_time = callable_func_ref("s_setMaxSwapTime"),
        get_panel_radius = callable_func_ref("s_getBGTileRadius"),
        set_panel_radius = callable_func_ref("s_setBGTileRadius"),
        get_panel_offset = callable_func_ref("s_getBGColorOffset"),
        set_panel_offset = callable_func_ref("s_setBGColorOffset"),
        get_background_rotation = callable_func_ref("s_getBGRotationOffset"),
        set_background_rotation = callable_func_ref("s_setBGRotationOffset"),

        get_cap_color = callable_func_ref("s_getCapColorResult"),
        set_cap_color_to_main = callable_func_ref("s_setCapColorMain"),
        set_cap_color_to_darkened_main = callable_func_ref("s_setCapColorMainDarkened"),
        set_cap_color_to_panel = callable_func_ref("s_setCapColorByIndex"),

        get_main_color = callable_func_ref("s_getMainColor"),
        get_player_color = callable_func_ref("s_getPlayerColor"),
        get_text_color = callable_func_ref("s_getTextColor"),
        get_panel_color = callable_func_ref("s_getColor"),
        get_wall_color = callable_func_ref("s_getWallColor or s_getMainColor"),

        spatial = {
            get_depth = callable_func_ref("s_get3dDepth"),
            set_depth = callable_func_ref("s_set3dDepth"),
            get_spacing = callable_func_ref("s_get3dSpacing"),
            set_spacing = callable_func_ref("s_set3dSpacing"),
            get_darken_mult = callable_func_ref("s_get3dDarkenMult"),
            set_darken_mult = callable_func_ref("s_set3dDarkenMult"),
            get_alpha_mult = callable_func_ref("s_get3dAlphaMult"),
            set_alpha_mult = callable_func_ref("s_set3dAlphaMult"),
            get_alpha_falloff = callable_func_ref("s_get3dAlphaFalloff"),
            set_alpha_falloff = callable_func_ref("s_set3dAlphaFalloff"),
            get_perspective = callable_func_ref("s_get3dPerspectiveMult"),
            set_perspective = callable_func_ref("s_set3dPerspectiveMult"),

            get_skew = callable_func_ref("s_get3dSkew"),
            set_skew = callable_func_ref("s_set3dSkew"),
            get_skew_min = callable_func_ref("s_get3dPulseMin"),
            set_skew_min = callable_func_ref("s_set3dPulseMin"),
            get_skew_max = callable_func_ref("s_get3dPulseMax"),
            set_skew_max = callable_func_ref("s_set3dPulseMax"),
            get_skew_speed = callable_func_ref("s_get3dPulseSpeed"),
            set_skew_speed = callable_func_ref("s_set3dPulseSpeed"),

            get_override_color = callable_func_ref("s_get3DOverrideColor")
        }
    },

    -- Same logic applies to shaders
    shader = {
        get_id = callable_func_ref("shdr_getShaderId"),
        get_dependency_id = callable_func_ref("shdr_getDependencyShaderId"),

        set_float = callable_func_ref("shdr_setUniformF"),
        set_int = callable_func_ref("shdr_setUniformI"),

        set_vector2_float = callable_func_ref("shdr_setUniformFVec2"),
        set_vector2_int = callable_func_ref("shdr_setUniformIVec2"),
        set_vector3_float = callable_func_ref("shdr_setUniformFVec3"),
        set_vector3_int = callable_func_ref("shdr_setUniformIVec3"),
        set_vector4_float = callable_func_ref("shdr_setUniformFVec4"),
        set_vector4_int = callable_func_ref("shdr_setUniformIVec4"),

        set_frag = callable_func_ref("shdr_setActiveFragmentShader"),
        reset_frag = callable_func_ref("shdr_resetActiveFragmentShader"),
        reset_frags = callable_func_ref("shdr_resetAllActiveFragmentShaders"),
    }
}

Timelines = {
    main = {
        load = callable_func_ref("t_eval"),
        eval = callable_func_ref("t_eval"),
        kill = callable_func_ref("t_kill"),
        wait = callable_func_ref("t_wait"),
        wait_seconds = callable_func_ref("t_waitS"),
        wait_until = callable_func_ref("t_waitUntilS"),
        clear = callable_func_ref("t_clear"),
    },

    event = {
        load = callable_func_ref("e_eval"),
        eval = callable_func_ref("e_eval"),
        kill = callable_func_ref("e_kill"),
        stop_timer = callable_func_ref("e_stopTime"),
        stop_timer_seconds = callable_func_ref("e_stopTimeS"),
        wait = callable_func_ref("e_wait"),
        wait_seconds = callable_func_ref("e_waitS"),
        wait_until = callable_func_ref("e_waitUntilS"),

        add_temp_message = callable_func_ref("e_messageAdd"),
        add_message = callable_func_ref("e_messageAddImportant"),
        add_silent_message = callable_func_ref("e_messageAddImportantSilent"),
        clear_messages = callable_func_ref("e_clearMessages")
    },

    custom = {
        create = callable_func_ref("ct_create"),
        load = callable_func_ref("ct_eval"),
        eval = callable_func_ref("ct_eval"),
        kill = callable_func_ref("ct_kill"),
        stop_timer = callable_func_ref("ct_stopTime"),
        stop_timer_seconds = callable_func_ref("ct_stopTimeS"),
        wait = callable_func_ref("ct_wait"),
        wait_seconds = callable_func_ref("ct_waitS"),
        wait_until = callable_func_ref("ct_waitUntilS")
    }
}

Walls = {
    create = callable_func_ref("cw_create"),
    create_deadly = callable_func_ref("cw_createDeadly"),
    create_decoration = callable_func_ref("cw_createNoCollision"),

    destroy = callable_func_ref("cw_destroy"),

    get_vertex = callable_func_ref("cw_getVertexPos"),
    set_vertex = callable_func_ref("cw_setVertexPos"),
    get_vertices = callable_func_ref("cw_getVertexPos4"),
    set_vertices = callable_func_ref("cw_setVertexPos4"),
    move_vertex = callable_func_ref("cw_moveVertexPos"),
    move_vertices = callable_func_ref("cw_moveVertexPos4Same"),

    color_vertex = callable_func_ref("cw_setVertexColor"),
    color_vertices = callable_func_ref("cw_setVertexColor4"),
    set_color = callable_func_ref("cw_setVertexColor4Same"),

    can_collide = callable_func_ref("cw_getCollision"),
    toggle_collision = callable_func_ref("cw_setCollision"),
    is_deadly = callable_func_ref("cw_getDeadly"),
    toggle_deadly = callable_func_ref("cw_setDeadly"),
    get_killing_side = callable_func_ref("cw_getKillingSide"),
    set_killing_side = callable_func_ref("cw_setKillingSide"),

    clear = callable_func_ref("cw_clear")
}
