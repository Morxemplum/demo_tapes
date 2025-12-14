local psg = RequireDependency("library_pseudogame", "pseudogame", "main.lua", true)
require("modules.patches.track_pseudogame")
require("modules.patches.namespaced_bindings")

-- GLOBAL ATTRIBUTES

Camera = {
    offset_pos = {x = 0, y = 0, z = 0}, -- Additional position controls for the camera
    euler_angles = {x = 0, y = 0, z = 0}, -- Additional rotation controls for the camera, in euler angles (radians)
    fov = 90 -- Field of View. A more absolute zoom-like attribute.
}

-- Given a position, make the camera look at the position
function Camera.look_at(tx, ty, tz)
    local dx = tx - Camera.offset_pos.x
    local dy = ty - Camera.offset_pos.y
    local dz = tz - Camera.offset_pos.z

    local yaw = math.atan2(dx, dz)

    local dxz = math.sqrt(dx ^ 2 + dz ^ 2)
    local pitch = math.atan2(dy, dxz)

    Camera.euler_angles.x = yaw
    Camera.euler_angles.y = pitch
    Camera.euler_angles.z = 0 -- roll
end

Canvas = {
    scale = {x = 1, y = 1},
    skew = {x = 0, y = 0}, -- Skewing the canvas (degrees)
    rotation = 0, -- Rotating the canvas (degrees)
    distance = 1, -- How far the canvas should be from the camera. This controls the "zoom" of the level

    background_below = true -- Should the background be below the 3D effects, like an extrusion? Or on the canvas, like refracting/reflecting?
}

-- FUNCTIONS

local function project_3D(x, y, z)
    if z < 1e-9 then
        z = 1e-9
    end
    local factor = math.atan(Camera.fov / 2 * math.pi / 180) / z
    return x * factor, y * factor
end

local function spatial_scale_factor()
    -- get dimensions
    local width = psg.PseudoGame.graphics.screen:get_width()
    local height = psg.PseudoGame.graphics.screen:get_height()
    return math.max(width, height)
end

local function player_spatial_position(game)
    game = game or psg.PseudoGame.instances[1]
    local x, y = unpack(game.player.pos)
    local z = 0
    local scale_factor = spatial_scale_factor()

    local _skew_y = psg.PseudoGame.graphics.effects:rotate(math.rad(-Canvas.skew.y))
    local _skew_x = psg.PseudoGame.graphics.effects:rotate(math.rad(-Canvas.skew.x))
    local _rotate = psg.PseudoGame.graphics.effects:rotate(math.rad(Canvas.rotation))

    -- Apply Canvas transformations
    x, y = _rotate(x, y)
    x = x / scale_factor * Canvas.scale.x
    y = y / scale_factor * Canvas.scale.y
    y, z = _skew_y(y, z)
    x, z = _skew_x(x, z)
    z = z + Canvas.distance

    return x * scale_factor, y * scale_factor, z
end

-- cache for transformed collections, indexed by the original ones
local _three_dimension_collections = {}
-- draws a polygon collection in 3D at a specified depth. An optional 3D depth value is given to apply 3D color transformations
local function draw_collection(collection, depth, layer)
    layer = layer or 0
    local _skew_y = psg.PseudoGame.graphics.effects:rotate(math.rad(-Canvas.skew.y))
    local _skew_x = psg.PseudoGame.graphics.effects:rotate(math.rad(-Canvas.skew.x))
    local _rotate = psg.PseudoGame.graphics.effects:rotate(math.rad(Canvas.rotation))

    local scale_factor = spatial_scale_factor()
    -- define the transformation function once instead of every time in the loop
    local function transformation(x, y, r, g, b, a)
        -- take our depth and make that our Z value
        local z = depth

        -- Rotate the canvas first to avoid stretching artifacts
        x, y = _rotate(x, y)

        -- normalize coordinates based on a scale factor from our screen
        x = x / scale_factor * Canvas.scale.x
        y = y / scale_factor * Canvas.scale.y

        -- To apply our "skew", which are rotations on the canvas itself, we rotate them
        -- before applying our camera transformations, as our canvas is centered at origin.
        y, z = _skew_y(y, z)
        x, z = _skew_x(x, z)

        -- Translate our canvas in the Z direction to get our distance
        -- In addition, apply our positional camera offset
        x = x - Camera.offset_pos.x
        y = y - Camera.offset_pos.y
        z = z + Canvas.distance - Camera.offset_pos.z

        -- If we have rotation offset, apply it
        if (Camera.euler_angles.x ~= 0 or Camera.euler_angles.y ~= 0 or Camera.euler_angles.z ~= 0) then
            local _rotate_x = psg.PseudoGame.graphics.effects:rotate(Camera.euler_angles.x)
            local _rotate_y = psg.PseudoGame.graphics.effects:rotate(Camera.euler_angles.y)
            local _rotate_z = psg.PseudoGame.graphics.effects:rotate(Camera.euler_angles.z)

            x, z = _rotate_x(x, z)
            y, z = _rotate_y(y, z)
            x, y = _rotate_z(x, y)
        end

        -- project the 3D coordinates onto a 2D plane
        x, y = project_3D(x, y, z)

        -- Any polys that are clipping in front of the near plane should be invisible.
        if z <= 1e-9 then
            return x * scale_factor, y * scale_factor, 0, 0, 0, 0
        end

        -- apply 3D color transforms
        if layer > 0 and r then
            r = r / Level.style.spatial.get_darken_mult()
            g = g / Level.style.spatial.get_darken_mult()
            b = b / Level.style.spatial.get_darken_mult()
            a = a / Level.style.spatial.get_alpha_mult() - Level.style.spatial.get_alpha_falloff() * (layer - 1)
            if (a < 0) then
                a = 0
            end
        end
        return x * scale_factor, y * scale_factor, r, g, b, a
    end

    -- cache the transformed collections in a table (recreating them every frame would be very inefficient)
    _three_dimension_collections[collection] = _three_dimension_collections[collection]
        or psg.PseudoGame.graphics.PolygonCollection:new()
    local transformed = _three_dimension_collections[collection]

    -- copy the polygon data from the original collection and transform it
    local gen = transformed:generator()
    for polygon in collection:iter() do
        gen():copy_data_transformed(polygon, transformation)
    end

    -- draw the transformed collection
    psg.PseudoGame.graphics.screen:draw_polygon_collection(transformed)
end

local function draw(game)
    game = game or psg.PseudoGame.instances[1]
    if not game then
        return
    end
    -- Apply 3D perspective to our game collections and draw them
    if Canvas.background_below then
        draw_collection(game.component_collections.background, Level.style.spatial.get_spacing() * Level.style.spatial.get_depth())
    else
        draw_collection(game.component_collections.background, 0)
    end
    -- Draw our 3D layers before the canvas
    for i = Level.style.spatial.get_depth(), 1, -1 do
        draw_collection(game.component_collections.walls, Level.style.spatial.get_spacing() * i, i)
        draw_collection(game.pivot.polygon_collection, Level.style.spatial.get_spacing() * i, i)
        draw_collection(game.component_collections.player, Level.style.spatial.get_spacing() * i, i)
    end
    -- Draw canvas
    draw_collection(game.component_collections.walls, 0)
    draw_collection(game.component_collections.pivot, 0)
    draw_collection(game.component_collections.player, 0)
end

return {
    spatial_scale_factor = spatial_scale_factor,
    player_spatial_position = player_spatial_position,
    draw = draw
}