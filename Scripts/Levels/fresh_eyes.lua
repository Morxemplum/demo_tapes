u_execScript("fix_require.lua")
-- Include useful files or existing libraries. These are found in the `Scripts`
-- folder.
local utils = RequireDependency("ohvrvanilla", "base", "utils.lua")
local psg = RequireDependency("library_pseudogame", "pseudogame", "main.lua", true)

require("modules.patches.namespaced_bindings")
require("modules.loader")
local visuals_3D = require("modules.three_dimensions")
local wall_system = require("modules.wall_system.core")
local timelines = require("modules.timelines.core")
local pattern_manager = require("modules.patterns.fundamentals")
local basic_patterns = require("modules.patterns.basic_patterns")

local sliders = require("modules.music")
local beatmap = require("beatmaps.another_bistro")

-- hide the real game
psg.PseudoGame.hide_default_game()

-- create a fake game
local game = psg.PseudoGame.game.Game:new({
    components = {
        background = true,
        walls = true,
        player = true,
        pivot = true,
        pseudo3d = false,
    },
})

-- overwrite the real game's functions (mostly wall functions)
game:overwrite()
-- show a death effect when the player dies
Loaders.died = function() game.death_effect:death() end
-- show a death effect for 5/3 seconds when dying in invincible mode (that's what the real game does)
Loaders.collision = function() game.death_effect:invincible_death() end
-- overwriting game functions may cause issues, so it's important to undo it
Loaders.env_reset = function() game:restore() end

function Loaders.init()
    Level.set_speed(1)
    Level.set_speed_increment(0.125)
    Level.set_rotation_speed(0)
    Level.set_delay_mult(1)
    Level.set_fast_spin(0)
    Level.set_sides(6)

    Level.set_pulse_speed(0)
    Level.set_pulse_speed_reverse(0)
    Level.set_pulse_delay(0)
    Level.toggle_increment(false) -- We'll use a custom increment system

    -- Style tweaks
    Level.style.spatial.set_depth(10)
    Level.style.spatial.set_spacing(0.01)
    Level.style.spatial.set_darken_mult(1.5)
    Level.style.spatial.set_alpha_mult(1)
    Level.style.spatial.set_alpha_falloff(255 / Level.style.spatial.get_depth())

    Canvas.background_below = false
end

function Loaders.attempt_start()
    wall_system.add_wall_routine(pattern_manager.update_pointer)
    wall_system.add_wall_routine(wall_spawn_fade_in)
    pattern_manager.defaults.wall_args[1] = nil
    pattern_manager.defaults.wall_args[2] = Pack_RGBA(27, 206, 110, 255)
    Music.play()
end

function Loaders.attempt_end()
    Music.set_segment(math.random(1, #Music.segments))
end


local dead_time = 0

local skew_transition_time = 0
local skew_x_a = 0
local skew_y_a = 0
local skew_x_b = 0
local skew_y_b = 50

function Loaders.input_tick(frametime, movement, focus, swap)
    -- update our game
    game:update(frametime, movement, focus, swap)

    if (dead_time <= 2) then
        Canvas.skew.x = utils.lerp(skew_x_a, skew_x_b, skew_transition_time)
        Canvas.skew.y = utils.lerp(skew_y_a, skew_y_b, skew_transition_time)
    else
        Canvas.skew.x = 0
        Canvas.skew.y = 90
    end

    visuals_3D.draw()
    -- update the screen
    psg.PseudoGame.graphics.screen:update()
end

function Loaders.render_step(render_stage, delta_time)
    game.death_effect:ensure_tickrate(render_stage, delta_time, function(tick_delta)
        dead_time = dead_time + tick_delta / 60
        -- Custom death screen
        if dead_time > 2 then
            local scale_f = visuals_3D.spatial_scale_factor()
            local x, y, z = visuals_3D.player_spatial_position()
            Camera.offset_pos.x = x / scale_f + (math.cos(dead_time * 0.5) / 2)
            Camera.offset_pos.z = z / scale_f + (math.sin(dead_time * 0.5) / 2)
            Camera.offset_pos.y = -0.4
            Canvas.distance = 0
            Camera.look_at(x / scale_f, y / scale_f, z)
        end
        -- updating and drawing the game again is required for the death effect to show properly
        -- (make sure no game logic is progressing if `game.death_effect.dead == true`)
        Loaders.input_tick(tick_delta, 0, false, false)
    end)
end

local wall_colors = {
    Pack_RGBA(27, 206, 110, 255),
    Pack_RGBA(249, 229, 5, 255),
    Pack_RGBA(255, 151, 61, 255),
    Pack_RGBA(255, 255, 255, 255),
    Pack_RGBA(113, 247, 255, 255),
    Pack_RGBA(111, 152, 245, 255),
    Pack_RGBA(0, 160, 252, 255),
    Pack_RGBA(242, 195, 255, 255),
    Pack_RGBA(156, 136, 107, 255),
    Pack_RGBA(104, 122, 47, 255)
}
local color_i = #wall_colors + 1

local side = 0
local palette = {
    function() basic_patterns.inverse_barrage(side, 1) end,
    function() basic_patterns.invert_alts( math.random(2, 3) ) end,
    function() basic_patterns.barrage_spiral(side, Level.get_sides(), 50 * pattern_manager.side_distance_mult() * Level.get_delay_mult()) end,
    function() basic_patterns.barrage_spiral(side, 3, pattern_manager.adaptive_travel_distance() * 2 * Level.get_delay_mult()) end,
    function() basic_patterns.vortex_directional(side, math.random(3, 4)) end,
    function() basic_patterns.vortex_bidirectional(side, 3) end,
    function() basic_patterns.mirror_spiral() end,
    function() basic_patterns.mirror_spiral_bidirectional() end,
    function() basic_patterns.blocked_barrage_corridor(side, math.random(3, 4)) end,
    function() basic_patterns.inverse_split_barrage(side, math.random(2, 4)) end,
    function() basic_patterns.basic_tunnel(side, 2) end,
    function() basic_patterns.middle_tunnel(side, math.random(2, 3)) end,
    function() basic_patterns.half_tunnel(side, math.random(2, 3)) end,
    function() basic_patterns.equi_tunnel(side, math.random(2, 4)) end,
    function() basic_patterns.alt_tunnel(side, math.random(2, 3)) end
}
local palette_i = #palette + 1

function Loaders.pattern_loop()
    if (pattern_manager.can_spawn()) then
        if (color_i > #wall_colors) then
            utils.shuffle(wall_colors)
            color_i = 1
        end
        local color = wall_colors[color_i]
        pattern_manager.defaults.wall_args[2] = color
        color_i = color_i + 1
        -- Actual pattern selection code
        side = pattern_manager.random_side()
        if (palette_i > #palette) then
            utils.shuffle(palette)
            palette_i = 1
        end
        local p = palette[palette_i]
        local success, err = pcall(p)
        if not success then
            error("An error occurred in running a pattern: "..tostring(err))
        end
        palette_i = palette_i + 1
    end
end

local level_inc_pos = 0
local speed_inc = 1/30
local rotation_music_buff = 0.4
local base_rotation_speed = 0.05
local delay_mult = 1
local player_speed = 1

--[[
    Uses natural logarithm to make incrementation logarithmic instead of linear. This addresses that
    the relationship between speed and difficulty is not linear; changes at higher speeds 
    drastically increases difficulty compared to the same changes at lower speeds
]]
local function natural_incrementation(value)
    return math.log(value + 1) + 1
end

local function update_components(delta_time)
    wall_system.update_walls(delta_time)
    timelines.update(delta_time)
    Music.update(delta_time)
    sliders.update(delta_time)
end

local function bind_attributes(delta_time)
    local rotation_speed = (base_rotation_speed * -beatmap.consts.rotation_dir) + rotation_music_buff * beatmap.dict.bass * beatmap.consts.rotation_dir
    Canvas.rotation = Canvas.rotation + rotation_speed * 9.45 * delta_time
    Camera.fov = beatmap.dict.beat
    Level.style.set_background_rotation(beatmap.dict.turntable)
    Level.style.set_pulse_min(beatmap.dict.contrast)
    Level.style.set_pulse_max(beatmap.dict.contrast)
end

local function increment_attributes(delta_time)
    level_inc_pos = level_inc_pos + speed_inc * delta_time / 60
    local speed = natural_incrementation(level_inc_pos)
    rotation_music_buff = natural_incrementation(level_inc_pos) * 0.4
    base_rotation_speed = rotation_music_buff / 8
    Level.set_speed(speed)
    if speed > 3 then
        player_speed = 0.2 * speed + 0.4
        delay_mult = 0.25 * speed + 0.25
        Level.set_player_speed(player_speed)
        Level.set_delay_mult(delay_mult)
    end
end

--[[
    I would have improved the skew implementation to make it a lot cleaner and easier to interface 
    with my custom engine implementation, but since this community is filled with a bunch of 
    arrogant fucking idiots who can't seem to comprehend the concept of anyone trying something 
    new, I'm not gonna bother.

    For those idiots scraping through my code, fuck you once again.
]]
local function update_skew(delta_time)
    skew_transition_time = skew_transition_time + delta_time / (60 * 7)
    if skew_transition_time >= 1 then
        skew_transition_time = 0
        skew_x_a = skew_x_b
        skew_y_a = skew_y_b
        skew_x_b = math.random(-30, 30)
        skew_y_b = math.random(-30, 30)
    end
end

function Loaders.tick(delta_time)
    update_components(delta_time)
    bind_attributes(delta_time)
    increment_attributes(delta_time)
    update_skew(delta_time)
end

-- Bind our loader functions to the engine functions
Loaders:bind()