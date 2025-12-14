-- System is based on my wall design draft
-- https://docs.google.com/document/d/1dFmGNM7XmkWu3VyHf-_PbGV4Fi6zDc7zux11B32Z-Co/edit?usp=sharing

local psg = RequireDependency("library_pseudogame", "pseudogame", "main.lua", true)
require("modules.patches.namespaced_bindings")
require("modules.patches.track_pseudogame")
local bit = require("bit")

local game = psg.PseudoGame.instances[1]

-- THE TABLES
_WALL_ID = {} -- Will have the corresponding values for Open Hexagon 2's ID system (Also will be useful for establishing a heap)

_WALL_V1_POS_X = {}
_WALL_V1_POS_Y = {}
_WALL_V2_POS_X = {}
_WALL_V2_POS_Y = {}
_WALL_V3_POS_X = {}
_WALL_V3_POS_Y = {}
_WALL_V4_POS_X = {}
_WALL_V4_POS_Y = {}

-- Open Hexagon 2 uses 24-bit color, so we can just pack in 32 bits and not need FFI (which Open Hexagon 2 nukes)
_WALL_V1_COLOR = {}
_WALL_V2_COLOR = {}
_WALL_V3_COLOR = {}
_WALL_V4_COLOR = {}

_WALL_DECORATION = {}
-- We're not gonna worry about kill sides at the moment, as we're gonna use Open Hexagon 2's collision logic

_WALL_GRAVITY = {}
_WALL_GRAVITATION_SPEED = {}

-- LOOKUP TABLES FOR EASIER INDEXING
-- These store references, and not copies.
_WALL_POS_X_LUT = {_WALL_V1_POS_X, _WALL_V2_POS_X, _WALL_V3_POS_X, _WALL_V4_POS_X}
_WALL_POS_Y_LUT = {_WALL_V1_POS_Y, _WALL_V2_POS_Y, _WALL_V3_POS_Y, _WALL_V4_POS_Y}
_WALL_COLOR_LUT = {_WALL_V1_COLOR, _WALL_V2_COLOR, _WALL_V3_COLOR, _WALL_V4_COLOR}

-- OTHER USEFUL SETTINGS

-- BASIC HELPER FUNCTIONS

-- Pack_RGBA: Takes individual channel RGBA values and packs them into a 32-bit integer.
function Pack_RGBA(r, g, b, a) 
    return bit.bor(
        bit.lshift(bit.band(r, 0xff), 24),
        bit.lshift(bit.band(g, 0xff), 16),
        bit.lshift(bit.band(b, 0xff), 8),
        bit.band(a, 0xff)
    )
end

-- Unpack_Color: Takes a 32-bit integer representing a packed color and returns 4 integers that represent each RGBA channel
function Unpack_Color(color)
    return bit.rshift(color, 24), 
        bit.rshift(bit.band(color, 0xff0000), 16),
        bit.rshift(bit.band(color, 0xff00), 8),
        bit.band(color, 0xff)
end

-- FUNDAMENTAL WALL FUNCTIONS

-- To stop excess table creation, we're gonna use a global table
-- RESET will change all values back to false after updating a wall, if true
UPDATE_WALL = {pos1 = false, pos2 = false, pos3 = false, pos4 = false,
    color1 = false, color2 = false, color3 = false, color4 = false, color_all = false,
    decoration = false,

    RESET = false}
-- Apply all of our changes to a wall based on what we want to change.
-- This is only needed in Open Hexagon 2, as in Engine 3 these tables will be part of the engine and *be* the data
local function update_attributes(pos)
    local handle = _WALL_ID[pos]

    if UPDATE_WALL.pos1 then
        Walls.set_vertex(handle, 0, _WALL_V1_POS_X[pos], _WALL_V1_POS_Y[pos])
    end
    if UPDATE_WALL.pos2 then
        Walls.set_vertex(handle, 1, _WALL_V2_POS_X[pos], _WALL_V2_POS_Y[pos])
    end
    if UPDATE_WALL.pos3 then
        Walls.set_vertex(handle, 2, _WALL_V3_POS_X[pos], _WALL_V3_POS_Y[pos])
    end
    if UPDATE_WALL.pos4 then
        Walls.set_vertex(handle, 3, _WALL_V4_POS_X[pos], _WALL_V4_POS_Y[pos])
    end

    local r, g, b, a = 0, 0, 0, 0
    if UPDATE_WALL.color_all then
        -- This assumes we're in the case where all vertices share the same color
        if (_WALL_V1_COLOR[pos]) then
            r, g, b, a = Unpack_Color(_WALL_V1_COLOR[pos])
        else
            if game then r, g, b, a = game.style:get_color() end
        end
        Walls.color_vertices(handle, r, g, b, a)
    else
        -- Do defined colors first
        if UPDATE_WALL.color1 then
            r, g, b, a = Unpack_Color(_WALL_V1_COLOR[pos])
            Walls.color_vertex(handle, 0, r, g, b, a)
        end
        if UPDATE_WALL.color2 then
            r, g, b, a = Unpack_Color(_WALL_V2_COLOR[pos])
            Walls.color_vertex(handle, 1, r, g, b, a)
        end
        if UPDATE_WALL.color3 then
            r, g, b, a = Unpack_Color(_WALL_V3_COLOR[pos])
            Walls.color_vertex(handle, 2, r, g, b, a)
        end
        if UPDATE_WALL.color4 then
            r, g, b, a = Unpack_Color(_WALL_V4_COLOR[pos])
            Walls.color_vertex(handle, 3, r, g, b, a)
        end
        --[[
        -- Automatically update undefined color overrides with the level color
        r, g, b, a = PseudoGame.game.Game.style:get_wall_color()
        if _WALL_V1_COLOR[pos] == nil then
            cw_setVertexColor(handle, 0, r, g, b, a)
        end
        if _WALL_V2_COLOR[pos] == nil then
            cw_setVertexColor(handle, 1, r, g, b, a)
        end
        if _WALL_V3_COLOR[pos] == nil then
            cw_setVertexColor(handle, 2, r, g, b, a)
        end
        if _WALL_V4_COLOR[pos] == nil then
            cw_setVertexColor(handle, 3, r, g, b, a)
        end
        ]]
    end

    if UPDATE_WALL.decoration then
        Walls.toggle_collision(handle, not _WALL_DECORATION[pos])
    end
end

-- Create a wall and put its attributes into the parallel tables
local function create(attributes)
    -- Accept individual vertex colors, a value from a "color" table / direct packed color value, or nil (fallback to the style's wall color)
    -- Individual vertex colors have highest priority and will override color table values
    local general_color = nil
    if attributes.color then
        if type(attributes.color) == "table" then
            general_color = Pack_RGBA(unpack(attributes.color))
        else
            general_color = math.floor(attributes.color)
        end
        UPDATE_WALL.color_all = true
    end

    local v1_color_override = nil
    if (attributes.r1 or attributes.g1 or attributes.b1 or attributes.a1) then
        attributes.r1 = attributes.r1 or 0
        attributes.g1 = attributes.g1 or 0
        attributes.b1 = attributes.b1 or 0
        attributes.a1 = attributes.a1 or 255

        v1_color_override = Pack_RGBA(attributes.r1, attributes.g1, attributes.b1, attributes.a1)
        UPDATE_WALL.color_all = false
        UPDATE_WALL.color1 = true
    end

    local v2_color_override = nil
    if (attributes.r2 or attributes.g2 or attributes.b2 or attributes.a2) then
        attributes.r2 = attributes.r2 or 0
        attributes.g2 = attributes.g2 or 0
        attributes.b2 = attributes.b2 or 0
        attributes.a2 = attributes.a2 or 255

        v2_color_override = Pack_RGBA(attributes.r2, attributes.g2, attributes.b2, attributes.a2)
        UPDATE_WALL.color_all = false
        UPDATE_WALL.color2 = true
    end

    local v3_color_override = nil
    if (attributes.r3 or attributes.g3 or attributes.b3 or attributes.a3) then
        attributes.r3 = attributes.r3 or 0
        attributes.g3 = attributes.g3 or 0
        attributes.b3 = attributes.b3 or 0
        attributes.a3 = attributes.a3 or 255

        v3_color_override = Pack_RGBA(attributes.r3, attributes.g3, attributes.b3, attributes.a3)
        UPDATE_WALL.color_all = false
        UPDATE_WALL.color3 = true
    end

    local v4_color_override = nil
    if (attributes.r4 or attributes.g4 or attributes.b4 or attributes.a4) then
        attributes.r4 = attributes.r4 or 0
        attributes.g4 = attributes.g4 or 0
        attributes.b4 = attributes.b4 or 0
        attributes.a4 = attributes.a4 or 255

        v4_color_override = Pack_RGBA(attributes.r4, attributes.g4, attributes.b4, attributes.a4)
        UPDATE_WALL.color_all = false
        UPDATE_WALL.color4 = true
    end

    -- Remaining optional attributes
    attributes.decoration = attributes.decoration or false
    --attributes.kill_sides = attributes.kill_sides or 15 -- Identical to deadly

    attributes.gravity = attributes.gravity or false
    attributes.gravitation_speed = attributes.gravitation_speed or false

    local position = nil
    -- Find an available slot in our wall tables
    for i = 1, #_WALL_ID do
        if not _WALL_ID[i] then
            position = i
            break
        end
    end
    -- Else allocate a new slot
    if position == nil then
        position = #_WALL_ID + 1
    end

    -- Create our wall and get the ID
    local id = Walls.create()

    -- Insert our values into the tables
    _WALL_ID[position] = id

    _WALL_V1_POS_X[position] = attributes.x1
    _WALL_V1_POS_Y[position] = attributes.y1
    _WALL_V2_POS_X[position] = attributes.x2
    _WALL_V2_POS_Y[position] = attributes.y2
    _WALL_V3_POS_X[position] = attributes.x3
    _WALL_V3_POS_Y[position] = attributes.y3
    _WALL_V4_POS_X[position] = attributes.x4
    _WALL_V4_POS_Y[position] = attributes.y4

    _WALL_V1_COLOR[position] = v1_color_override or general_color or false
    _WALL_V2_COLOR[position] = v2_color_override or general_color or false
    _WALL_V3_COLOR[position] = v3_color_override or general_color or false
    _WALL_V4_COLOR[position] = v4_color_override or general_color or false

    _WALL_DECORATION[position] = attributes.decoration
    Walls.toggle_deadly(id, true)

    _WALL_GRAVITY[position] = attributes.gravity
    _WALL_GRAVITATION_SPEED[position] = attributes.gravitation_speed

    -- Apply our attributes to our custom wall
    UPDATE_WALL.pos1 = true
    UPDATE_WALL.pos2 = true
    UPDATE_WALL.pos3 = true
    UPDATE_WALL.pos4 = true
    UPDATE_WALL.decoration = true
    local reset = UPDATE_WALL.RESET
    UPDATE_WALL.RESET = true -- We want this to be the default behavior for every new wall created
    update_attributes(position)

    UPDATE_WALL.RESET = reset

    return position
end

-- A queue that has positions of deleted walls added to them. Useful for keeping track of recently removed walls
local _REMOVED_WALLS = {}
REMOVED_WALLS = {}
_TRACK_REMOVED_WALLS = true
-- Destroys the wall object, and is flagged as nil in the ID table.
local function delete(pos)
    local handle = _WALL_ID[pos]
    Walls.destroy(handle)
    -- Instead of setting the value to nil, set it to false. 
    -- By setting it to nil, Lua can end up shifting elements in the table and desyncing the tables.
    -- In the context of our wall system, we'll treat "false" in non-boolean attributes as "undefined"
    _WALL_ID[pos] = false

    if _TRACK_REMOVED_WALLS then
        for i = 1, #REMOVED_WALLS do
            if REMOVED_WALLS[i] == pos then
                table.remove(REMOVED_WALLS, i)
                break
            end
        end
        REMOVED_WALLS[#REMOVED_WALLS + 1] = pos
    end
end

setmetatable(REMOVED_WALLS, { 
    __index = _REMOVED_WALLS,
    __newindex = function(_, key, value)
        if value == nil then
            return
        end
        _REMOVED_WALLS[key] = value

        if type(_remove_wall_listeners) == "function" then
            _remove_wall_listeners(value)
            table.remove(_REMOVED_WALLS, key)
        end
    end
})

-- Given a position, gets the custom wall handle associated with the wall
local function get_handle(pos)
    return _WALL_ID[pos]
end

-- Directly set the position of a vertex in the wall
local function set_vertex_position(pos, vertex, x, y)
    local handle = _WALL_ID[pos]

    _WALL_POS_X_LUT[vertex][pos] = x or _WALL_POS_X_LUT[pos]
    _WALL_POS_Y_LUT[vertex][pos] = y or _WALL_POS_Y_LUT[pos]
    Walls.set_vertex(handle, vertex - 1, _WALL_POS_X_LUT[vertex][pos], _WALL_POS_Y_LUT[vertex][pos])
end

-- Takes a wall vertex and translates it by offset values
local function translate_vertex(pos, vertex, dx, dy) 
    local handle = _WALL_ID[pos]
    dx = dx or 0
    dy = dy or 0

    _WALL_POS_X_LUT[vertex][pos] = _WALL_POS_X_LUT[vertex][pos] + dx
    _WALL_POS_Y_LUT[vertex][pos] = _WALL_POS_Y_LUT[vertex][pos] + dy
    Walls.move_vertex(handle, vertex - 1, dx, dy)
end

-- Takes a wall and translates the entire wall by offset value
local function translate(pos, dx, dy)
    local handle = _WALL_ID[pos]
    dx = dx or 0
    dy = dy or 0

    for i = 1, 4 do
        _WALL_POS_X_LUT[i][pos] = _WALL_POS_X_LUT[i][pos] + dx
        _WALL_POS_Y_LUT[i][pos] = _WALL_POS_Y_LUT[i][pos] + dy
    end

    Walls.move_vertices(handle, dx, dy, dx, dy, dx, dy, dx, dy)
end

-- Takes a wall and displaces the entire wall to the given XY position.
-- Vertex 1 is considered the anchor coordinate that will be at the exact XY position
local function displace(pos, x, y)
    local handle = _WALL_ID[pos]

    local x21 = _WALL_V2_POS_X[pos] - _WALL_V1_POS_X[pos]
    local y21 = _WALL_V2_POS_Y[pos] - _WALL_V1_POS_Y[pos]
    local x31 = _WALL_V3_POS_X[pos] - _WALL_V1_POS_X[pos]
    local y31 = _WALL_V3_POS_Y[pos] - _WALL_V1_POS_Y[pos]
    local x41 = _WALL_V4_POS_X[pos] - _WALL_V1_POS_X[pos]
    local y41 = _WALL_V4_POS_Y[pos] - _WALL_V1_POS_Y[pos]

    _WALL_V1_POS_X[pos] = x
    _WALL_V1_POS_Y[pos] = y
    _WALL_V2_POS_X[pos] = x + x21
    _WALL_V2_POS_Y[pos] = y + y21
    _WALL_V3_POS_X[pos] = x + x31
    _WALL_V3_POS_Y[pos] = y + y31
    _WALL_V4_POS_X[pos] = x + x41
    _WALL_V4_POS_Y[pos] = y + y41

    Walls.move_vertices(handle, _WALL_V1_POS_X[pos], _WALL_V1_POS_Y[pos], _WALL_V2_POS_X[pos], _WALL_V2_POS_Y[pos], _WALL_V3_POS_X[pos], _WALL_V3_POS_Y[pos], _WALL_V4_POS_X[pos], _WALL_V4_POS_Y[pos])
end

-- TODO: We'll assume pivot will always be at 0, 0. But maybe make this code more adaptive?
local pivot_radius = Level.get_pivot_size() * 0.7
local despawn_radius = Level.walls.get_spawn_distance() * 2
if (despawn_radius <= Level.walls.get_spawn_distance()) then
    error("Despawn distance of gravitating walls is less than or equal to wall spawn distance ("..despawn_radius.." <= "..l_getWallSpawnDistance()..")")
end
-- Gravitate the wall either towards or away from the pivot (usually the center of the screen).
local function gravitate(pos, delta_time)
    local speed = _WALL_GRAVITATION_SPEED[pos] or Level.get_speed()

    local movement = speed * 5 * delta_time
    local verts_inside = 0
    local verts_outside = 0
    local must_delete = false
    for i = 1, 4 do
        local x, y = _WALL_POS_X_LUT[i][pos], _WALL_POS_Y_LUT[i][pos]
        local mag = math.sqrt(x ^ 2 + y ^ 2)
        -- Vertices inside the pivot don't move by gravitation
        if mag <= pivot_radius then
            verts_inside = verts_inside + 1
            if verts_inside == 4 then
                must_delete = true
                break
            end
        else
            -- Vertices outside despawn, do keep moving.
            if mag >= despawn_radius then
                verts_outside = verts_outside + 1
                if verts_outside == 4 then
                    must_delete = true
                    break
                end
            end
            set_vertex_position(pos, i, x - x / mag * movement, y - y / mag * movement)
        end
    end

    if must_delete then
        delete(pos)
    end
end

-- Set a wall speed override, allowing for a wall to gravitate at a different speed
local function set_gravitation_speed(pos, speed)
    _WALL_GRAVITATION_SPEED[pos] = speed
end

local function get_despawn_distance()
    return despawn_radius
end

local function set_despawn_distance(radius)
    if (radius <= Level.walls.get_spawn_distance() + 1e-5) then
        despawn_radius = Level.wall.get_spawn_distance() + 1e-5
    else
        despawn_radius = radius
    end
end

-- Changes the color of the wall, for all 4 vertices.
local function change_color(pos, packed_color)
    local handle = _WALL_ID[pos]

    for i = 1, 4 do
        _WALL_COLOR_LUT[i][pos] = packed_color
    end

    local r, g, b, a = Unpack_Color(packed_color)
    Walls.set_color(handle, r, g, b, a)
end

-- Changes the color of a vertex for the wall
local function change_vertex_color(pos, vertex, packed_color)
    local handle = _WALL_ID[pos]
    _WALL_COLOR_LUT[vertex][pos] = packed_color
    local r, g, b, a = Unpack_Color(packed_color)
    Walls.color_vertex(handle, vertex - 1, r, g, b, a)
end

-- Function that will take a wall and set the color to the wall_color attribute in Pseudogame's style
local function sync_color_to_style(pos)
    local handle = _WALL_ID[pos]
    local r, g, b, a = 0, 0, 0, 0
    if game then r, g, b, a = game.style:get_color() end
    Walls.set_color(handle, r, g, b, a)
end

-- Removes any color overrides present on the wall
local function unset_colors(pos)
    for i = 1, 4 do
        _WALL_COLOR_LUT[i][pos] = nil
    end
    sync_color_to_style(pos)
end

-- Change whether the wall is considered decoration, or not.
local function set_decoration(pos, dec)
    local handle = _WALL_ID[pos]
    _WALL_DECORATION[pos] = dec
    Walls.toggle_collision(handle, not dec)
end

-- Given a wall, will take all four vertex positions and average them to get the center position
local function calculate_center(pos)
    return (_WALL_V1_POS_X[pos] + _WALL_V2_POS_X[pos] + _WALL_V3_POS_X[pos] + _WALL_V4_POS_X[pos]) / 4,
    (_WALL_V1_POS_Y[pos] + _WALL_V2_POS_Y[pos] + _WALL_V3_POS_Y[pos] + _WALL_V4_POS_Y[pos]) / 4
end


-- A table full of Lua functions that will be invoked in update_walls for each wall
local WALL_SCHEDULE = {}

local function add_func_to_wall_schedule(lua_func)
    WALL_SCHEDULE[#WALL_SCHEDULE + 1] = lua_func
end

local function remove_wall_schedule(index)
    table.remove(WALL_SCHEDULE, index)
end

local function remove_func_from_wall_schedule(lua_func)
    for i = 1, #WALL_SCHEDULE do
        if WALL_SCHEDULE[i] == lua_func then
            remove_wall_schedule(i)
            break
        end
    end
end

-- A table full of Lua functions that will be invoked in update_walls, not bound to walls
local WALL_ROUTINES = {}

local function add_wall_routine(lua_func)
    WALL_ROUTINES[#WALL_ROUTINES + 1] = lua_func
end

local function remove_wall_routine(index)
    table.remove(WALL_ROUTINES, index)
end

local function remove_func_from_wall_routines(lua_func)
    for i = 1, #WALL_ROUTINES do
        if WALL_ROUTINES[i] == lua_func then
            remove_wall_routine(i)
            break
        end
    end
end

-- Go through all of the walls in our tables, and update values that would need to be updated per-frame
-- You'll want to call this function in one of the core game functions that runs per frame.
local function update_walls(delta_time)
    for i = 1, #_WALL_ID do
        if _WALL_ID[i] then
            local uncolored = true
            for j = 1, 4 do
                if _WALL_COLOR_LUT[j][i] then
                    uncolored = false
                    break
                end
            end

            if uncolored then
                sync_color_to_style(i)
            end

            for _, func in pairs(WALL_SCHEDULE) do
                func(i)
                if not _WALL_ID[i] then
                    goto update_walls_continue
                end
            end
            if _WALL_GRAVITY[i] then
                gravitate(i, delta_time)
            end
        end
        -- This is only possible because LuaJIT supports goto
        ::update_walls_continue::
    end

    for _, func in pairs(WALL_ROUTINES) do
        func(delta_time)
    end
end

-- Take all of our functions and core attributes and put them in a namespace
return {
    game = game,

    update_attributes = update_attributes,
    create = create,
    delete = delete,

    get_handle = get_handle,

    set_vertex_position = set_vertex_position,
    translate_vertex = translate_vertex,
    translate = translate,
    displace = displace,
    gravitate = gravitate,
    set_gravitation_speed = set_gravitation_speed,
    get_despawn_distance = get_despawn_distance,
    set_despawn_distance = set_despawn_distance,

    change_color = change_color,
    change_vertex_color = change_vertex_color,
    sync_color_to_style = sync_color_to_style,
    unset_colors = unset_colors,

    set_decoration = set_decoration,

    calculate_center = calculate_center,

    add_func_to_wall_schedule = add_func_to_wall_schedule,
    remove_wall_schedule = remove_wall_schedule,
    remove_func_from_wall_schedule = remove_func_from_wall_schedule,

    add_wall_routine = add_wall_routine,
    remove_wall_routine = remove_wall_routine,
    remove_func_from_wall_routines = remove_func_from_wall_routines,

    update_walls = update_walls
}
