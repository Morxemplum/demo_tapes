require("modules.patches.namespaced_bindings")
local wall_system = require("modules.wall_system.core")
local listeners = require("modules.wall_system.listeners")

local wall_builder = {x1 = 0, y1 = 0, x2 = 0, y2 = 0, x3 = 0, y3 = 0, x4 = 0, y4 = 0, gravity = false}

--[[
    By default, walls will spawn at the level's "wall spawn distance" attribute, but certain styles and
    3D perspective systems can reveal where walls spawn in the level, which is unintentional. Furthering
    the spawn distance is not always a good solution, as doing so will take longer for walls to reach the 
    player. With high skews or 3D perspectives, you'll need to increase this value dramatically.

    Instead, it's best that the wall should spawn invisibly, and "fade in". This value, subtracted from the 
    wall spawn distance, will be the furthest distance that a wall will be fully visible.
]]
WALL_SPAWN_VISIBILITY_DISTANCE = 100

-- HELPER FUNCTIONS

-- Inverse linear interpolation function. Takes two number values, initial
-- and final, and then a third number "value". Returns the percentage of
-- "value" between initial and final.
local function inverse_lerp(initial, final, value)
    return (value - initial) / (final - initial)
end

-- WALL PRESETS

-- A gravitated wall that has its vertices positioned to revolve around the pivot
function Common_Wall(start_angle, end_angle, thickness, spawn_distance, packed_color)
    thickness = thickness or 40
    spawn_distance = spawn_distance or Level.walls.get_spawn_distance()

    wall_builder.x1 = math.cos(start_angle) * (spawn_distance + thickness)
    wall_builder.y1 = math.sin(start_angle) * (spawn_distance + thickness)
    wall_builder.x2 = math.cos(end_angle) * (spawn_distance + thickness)
    wall_builder.y2 = math.sin(end_angle) * (spawn_distance + thickness)
    wall_builder.x3 = math.cos(end_angle) * spawn_distance
    wall_builder.y3 = math.sin(end_angle) * spawn_distance
    wall_builder.x4 = math.cos(start_angle) * spawn_distance
    wall_builder.y4 = math.sin(start_angle) * spawn_distance
    wall_builder.gravity = true

    local wall = wall_system.create(wall_builder)
    local handle = wall_system.get_handle(wall)
    if packed_color then
        if type(packed_color) == "number" then
            wall_system.change_color(wall, packed_color)
        elseif type(packed_color) == "table" then
            for i = 1, #packed_color do
                if packed_color[i] then
                    wall_system.change_vertex_color(wall, i, packed_color[i])
                end
            end
        end
    end
    -- Set the wall completely invisible for "fade in" animation
    Walls.set_color(handle, 0, 0, 0, 0)
    listeners.apply_spawn_animation(wall)

    -- Set gravity back to "default" value
    wall_builder.gravity = false

    -- Temporary workaround to introduce forgiveness to wall collisions while a full collision handling system isn't yet available
    Walls.toggle_deadly(handle, false)
    Walls.set_killing_side(handle, 0)

    return wall
end

-- By default, a Common_Wall will adapt to a changing speed multiplier. 
-- This function takes the speed multiplier upon creation and gravitates at that speed for the entire lifetime, ignoring speed multiplier changes
function Constant_Wall(start_angle, end_angle, thickness, spawn_distance, packed_color)
    thickness = thickness or 40
    spawn_distance = spawn_distance or Level.walls.get_spawn_distance()

    wall_builder.x1 = math.cos(start_angle) * (spawn_distance + thickness)
    wall_builder.y1 = math.sin(start_angle) * (spawn_distance + thickness)
    wall_builder.x2 = math.cos(end_angle) * (spawn_distance + thickness)
    wall_builder.y2 = math.sin(end_angle) * (spawn_distance + thickness)
    wall_builder.x3 = math.cos(end_angle) * spawn_distance
    wall_builder.y3 = math.sin(end_angle) * spawn_distance
    wall_builder.x4 = math.cos(start_angle) * spawn_distance
    wall_builder.y4 = math.sin(start_angle) * spawn_distance
    wall_builder.gravity = true
    wall_builder.gravitation_speed = Level.get_speed()

    local wall = wall_system.create(wall_builder)
    if packed_color then
        if type(packed_color) == "number" then
            wall_system.change_color(wall, packed_color)
        elseif type(packed_color) == "table" then
            for i = 1, #packed_color do
                if packed_color[i] then
                    wall_system.change_vertex_color(wall, i, packed_color[i])
                end
            end
        end
    end
    wall_builder.gravity = false
    -- Set gravitation_speed for wall builder back to nil, as it's an "optional" attribute
    wall_builder.gravitation_speed = nil

    -- Temporary workaround to introduce forgiveness to wall collisions while a full collision handling system isn't yet available
    local handle = wall_system.get_handle(wall)
    Walls.toggle_deadly(handle, false)
    Walls.set_killing_side(handle, 0)

    return wall
end

-- A common_wall, but has some additional calculations to ensure that walls are aligned with the pivot
function Common_Polygonal_Wall(side, thickness, spawn_distance, num_sides, packed_color)
    thickness = thickness or 40
    num_sides = num_sides or Level.get_sides()
    spawn_distance = spawn_distance or Level.walls.get_spawn_distance()

    side = side % num_sides
    local side_length = 360 / num_sides

    local wall_pos = Common_Wall(math.rad(-side_length/2 + side_length * side), math.rad(side_length/2 + side_length * side), thickness, spawn_distance, packed_color)

    return wall_pos
end

-- A common_polygonal_wall, but it adds a preset listener that allows for the wall to adapt to the pivot changing its number of sides
function Common_Polygonal_Wall_Adaptive(side, thickness, spawn_distance, packed_color)
    thickness = thickness or 40
    spawn_distance = spawn_distance or Level.walls.get_spawn_distance()
    side = math.floor(side)

    local wall = Common_Polygonal_Wall(side, thickness, spawn_distance, Level.get_sides(), packed_color)
    listeners.add_listener(wall, LISTENER_TYPE.SIDES_CHANGE, adjust_wall_to_side_change, wall)

    return wall
end


-- ## LISTENER PRESETS ## --

-- A preset event where the wall opacity is adjusted based on its distance from the wall spawn distance
-- This is a hardcoded listener function
function wall_spawn_fade_in_opacity(index)
    -- Find the center for the edge facing the player
    local center_x, center_y = _WALL_V3_POS_X[index], _WALL_V3_POS_Y[index]
    local distance = math.sqrt(center_x ^ 2 + center_y ^ 2)

    return math.max(inverse_lerp(Level.walls.get_spawn_distance(), Level.walls.get_spawn_distance() - WALL_SPAWN_VISIBILITY_DISTANCE, distance), 0)
end

-- A preset listener event where, if the amount of sides in a level changes, the wall realigns itself to the new pivot
function adjust_wall_to_side_change(index, side, new_sides)
    new_sides = new_sides or Level.get_sides()

    side = side % new_sides
    local side_length = 360 / new_sides

    -- Delete walls that are on deleted sides
    if (side > new_sides - 1) then
        wall_system.delete(index)
        return
    end

    local start_angle = math.rad(-side_length/2 + side_length * side)
    local end_angle = math.rad(side_length/2 + side_length * side)
    -- Reposition the vertices to align with the new pivot
    for i = 1, 4 do
        local x, y = _WALL_POS_X_LUT[i][index], _WALL_POS_Y_LUT[i][index]
        local mag = math.sqrt(x ^ 2 + y ^ 2) -- Get current distance

        local angle = end_angle
        if i == 1 or i == 4 then
            angle = start_angle
        end

        wall_system.set_vertex_position(index, i, math.cos(angle) * mag, math.sin(angle) * mag)
    end
end