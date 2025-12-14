require("modules.patches.namespaced_bindings")
local ws = require("modules.wall_system.core")

LISTENER_TYPE = {SIDES_CHANGE = 1}

local _LISTENERS = {}
local _SPAWNING_WALLS = {[-1] = -1}

-- ## LISTENER RELATED FUNCTIONS ## --

-- Given a wall, a listener type, a Lua function, and any function arguments, a listener is created and bound to the wall.
-- If the listener is triggered, it executes the associated Lua function with its function arguments
local function add_listener(index, l_type, func, ...)
    if not _LISTENERS[index] then
        _LISTENERS[index] = {}
    end
    _LISTENERS[index][l_type] = {func, ...}
end

-- Given a wall and a listener type, removes it from the wall
local function remove_listener(index, l_type)
    if _LISTENERS[index] and _LISTENERS[index][l_type] then
        _LISTENERS[index][l_type] = nil
        -- If no listeners remain, remove the wall from the listeners table
        if #_LISTENERS[index] == 0 then
            _LISTENERS[index] = nil
        end
    end
end

-- Apply the spawn animation to the wall by adding them to the spawning walls dictionary
local function apply_spawn_animation(index)
    _SPAWNING_WALLS[index] = 0
end

-- Given a wall index, when called, this will remove all listeners from a wall.
-- Useful to call in cases where the wall may no longer exist.
function _remove_wall_listeners(index)
    if _LISTENERS[index] then
        _LISTENERS[index] = nil
    end
    if _SPAWNING_WALLS[index] then
        _SPAWNING_WALLS[index] = nil
    end
end

-- ## TRIGGER FUNCTIONS ## --

local function _trigger_sides_changed()
    for _, listeners in pairs(_LISTENERS) do
        if listeners[LISTENER_TYPE.SIDES_CHANGE] then
           listeners[LISTENER_TYPE.SIDES_CHANGE][1](unpack(listeners[LISTENER_TYPE.SIDES_CHANGE], 2)) 
        end
    end
end

-- Helper function
local function apply_wall_spawn_fade_in(pos, opacity_mult)
    local handle = ws.get_handle(pos)
    local s_r, s_g, s_b, s_a = 0, 0, 0, 0
    if ws.game then s_r, s_g, s_b, s_a = ws.game.style:get_wall_color() end
    for i = 1,4 do
        if _WALL_COLOR_LUT[i][pos] then
            local r, g, b, a = Unpack_Color(_WALL_COLOR_LUT[i][pos])
            Walls.color_vertex(handle, i - 1, r, g, b, math.floor(a * opacity_mult))
        else
            Walls.color_vertex(handle, i - 1, s_r, s_g, s_b, math.floor(s_a * opacity_mult))
        end
    end
end

function wall_spawn_fade_in()
    for pos, opacity in pairs(_SPAWNING_WALLS) do
        -- The -1 is a dummy key
        if pos >= 0 then
            opacity = wall_spawn_fade_in_opacity(pos)
            if opacity >= 1 then
                -- Set the wall to its full color and delete it from the table
                apply_wall_spawn_fade_in(pos, 1)
                _SPAWNING_WALLS[pos] = nil
            else
                apply_wall_spawn_fade_in(pos, opacity)
            end
        end
    end
end

return {
    add_listener = add_listener,
    remove_listener = remove_listener,
    apply_spawn_animation = apply_spawn_animation
}


