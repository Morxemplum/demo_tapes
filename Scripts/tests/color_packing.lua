require("modules.wall_system.core")

-- Tests RGBA packing and unpacking quick and dirty, by generating random valid RGBA values
local function QnD_rgba_packing(cases)
    local passed = 0
    for i = 1, cases do
        local r = math.random(0, 255)
        local g = math.random(0, 255)
        local b = math.random(0, 255)
        local a = math.random(0, 255)
        local packed_color = Pack_RGBA(r, g, b, a)
        local ur, ug, ub, ua = Unpack_Color(packed_color)

        if (r == ur and g == ug and b == ub and a == ua) then
            passed = passed + 1
        else
            u_log("GENERATED COLOR: ("..r..", "..g..", "..b..", "..a..")")
            u_log("\tFAILED!")
            u_log("\tPACKED COLOR: "..packed_color)
            u_log("\tRESTORED COLOR: ("..ur..", "..ug..", "..ub..", "..ua..")")
        end
    end
    u_log("Ran "..cases.." cases. Passed "..passed.." ("..(passed/cases * 100).."%)")
    return passed/cases == 1
end

-- Tests RGBA packing and unpacking with all possible RGBA values
-- WARNING: This test may take a while to run.
local function RGBA_packing_full_range()
    local passed = 0
    for r = 0, 255 do
        for g = 0, 255 do
            for b = 0, 255 do
                for a = 0, 255 do
                    local packed_color = Pack_RGBA(r, g, b, a)
                    local ur, ug, ub, ua = Unpack_Color(packed_color)

                    if (r == ur and g == ug and b == ub and a == ua) then
                        passed = passed + 1
                    else
                        u_log("GENERATED COLOR: ("..r..", "..g..", "..b..", "..a..")")
                        u_log("\tFAILED!")
                        u_log("\tPACKED COLOR: "..packed_color)
                        u_log("\tRESTORED COLOR: ("..ur..", "..ug..", "..ub..", "..ua..")")
                        return false -- If we get a failed case, just immediate terminate the tests 
                    end
                end
            end
        end
    end
    u_log("All cases passed! ("..passed..")")
    return true
end

return {QnD_rgba_packing, RGBA_packing_full_range}