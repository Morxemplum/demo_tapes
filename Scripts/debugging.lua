require("modules.wall_system.core")

-- Useful debug function to print out all of you walls with the default tables
local function print_walls() 
    for i = 1, #_WALL_ID do
        u_log("WALL "..i)
        u_log("\tID: ".._WALL_ID[i])

        u_log("\tV1_POS: (".._WALL_V1_POS_X[i]..", ".._WALL_V1_POS_Y[i]..")")
        u_log("\tV2_POS: (".._WALL_V2_POS_X[i]..", ".._WALL_V2_POS_Y[i]..")")
        u_log("\tV3_POS: (".._WALL_V3_POS_X[i]..", ".._WALL_V3_POS_Y[i]..")")
        u_log("\tV4_POS: (".._WALL_V4_POS_X[i]..", ".._WALL_V4_POS_Y[i]..")")

        u_log("\tV1_PACKED_COLOR: "..tostring(_WALL_V1_COLOR[i]))
        u_log("\tV2_PACKED_COLOR: "..tostring(_WALL_V2_COLOR[i]))
        u_log("\tV3_PACKED_COLOR: "..tostring(_WALL_V3_COLOR[i]))
        u_log("\tV4_PACKED_COLOR: "..tostring(_WALL_V4_COLOR[i]))

        u_log("\tDECORATION: "..tostring(_WALL_DECORATION[i]))

        u_log("\tGRAVITY: "..tostring(_WALL_GRAVITY[i]))
        u_log("\tGRAVITATION SPEED: "..tostring(_WALL_GRAVITATION_SPEED[i])) 
    end
end

Debug = {
    print_walls = print_walls
}