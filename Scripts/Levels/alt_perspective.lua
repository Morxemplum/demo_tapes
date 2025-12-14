-- Assuming the canvas follows a 1920x1080 size
BOUND_X = 960
BOUND_Y = 540

local function perspective_alt(polygon, skew, FOV)
    local function rotate(x, y, z, angle, a_x, a_y, a_z) 
        -- Normalize the axis
        local mag = math.sqrt(a_x ^ 2 + a_y ^ 2 + a_z ^ 2)
        local na_x = a_x / mag
        local na_y = a_y / mag
        local na_z = a_z / mag

        -- Get the sine and cosine from the angle (assumed in radians)
        local cos = math.cos(angle)
        local sin = math.sin(angle)

        local x1 = x * cos
        local y1 = y * cos
        local z1 = z * cos

        -- Cross product the axis with the position and multiply it by sin
        local x2 = (na_y * z - na_z * y) * sin
        local y2 = (na_z * x - na_x * z) * sin 
        local z2 = (na_x * y - na_y * x) * sin

        -- Calculate dot product of normalized axis with position
        local dot = x * na_x + y * na_y + z * na_z
        -- normalized_axis * (dot product) * (1 - cos)
        local x3 = na_x * dot * (1 - cos)
        local y3 = na_y * dot * (1 - cos)
        local z3 = na_z * dot * (1 - cos)

        return x1 + x2 + x3, y1 + y2 + y3, z1 + z2 + z3
    end

    local function project_ndc(x, y, z, fov, distance)
        if z <= -distance then
            return nil, nil
        end
        local factor = math.atan(fov / 2 * math.pi / 180) / (distance + z)
        local px = x * factor
        local py = -y * factor

        return px, py
    end

    local function clip_poly(poly, bound_f)
        local output = {}
        local px, py = poly[#poly][1], poly[#poly][2]
        local prev_inside = bound_f(px, py)

        for i = 1, #poly do
            local cx, cy = poly[i][1], poly[i][2]
            local curr_inside = bound_f(cx, cy)

            if curr_inside then
                if not prev_inside then
                    local nx, ny = bound_f(px, py, cx, cy, true)
                    table.insert(output, {nx, ny})
                end
                table.insert(output, {cx, cy})
            elseif prev_inside then
                local nx, ny = bound_f(px, py, cx, cy, true)
                table.insert(output, {nx, ny})
            end

            px, py, prev_inside = cx, cy, curr_inside
        end

        return output
    end

    local function clip_to_viewport(poly)
        -- left
        poly = clip_poly(poly, function(px, py, qx, qy, inter)
            if inter then
                local t = (px + BOUND_X) / (px - qx)
                return -BOUND_X, py + t * (qy - py)
            end
            return px >= -BOUND_X
        end)
        if poly.vertex_count == 0 then return {} end

         -- right
        poly = clip_poly(poly, function(px, py, qx, qy, inter)
            if inter then
                local t = (BOUND_X - px) / (qx - px)
                return BOUND_X, py + t * (qy - py)
            end
            return px <= BOUND_X
        end)
        if poly.vertex_count == 0 then return {} end

        -- bottom
        poly = clip_poly(poly, function(px, py, qx, qy, inter)
            if inter then
                local t = (py + BOUND_Y) / (py - qy)
                return px + t * (qx - px), -BOUND_Y
            end
            return py >= -BOUND_Y
        end)
        if poly.vertex_count == 0 then return {} end

        -- top
        poly = clip_poly(poly, function(px, py, qx, qy, inter)
            if inter then
                local t = (BOUND_Y - py) / (qy - py)
                return px + t * (qx - px), BOUND_Y
            end
            return py <= BOUND_Y
        end)

        return poly
    end

    local ndc_poly = {}
    for i = 1, polygon.vertex_count do
        local x, y = polygon:get_vertex_pos(i)
        local z = 0 -- We'll presume that everything has a Z coordinate of 0 for right now

        local rx, ry, rz = rotate(x, y, z, math.rad(skew), 1, 0, 0) -- Skew rotation

        local xp, yp = project_ndc(rx, ry, rz, FOV, 1)

        if xp and yp then
            table.insert(ndc_poly, {xp, yp})
        end
    end
    if #ndc_poly == 0 then return false end

    local clipped = clip_to_viewport(ndc_poly)

    for i, coord in ipairs(clipped) do
        local px = coord[1] * 90 
        local py = -coord[2] * 90
        polygon:set_vertex_pos(i, px, py)
    end

    return true
end