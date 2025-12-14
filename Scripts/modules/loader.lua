require("modules.patches.namespaced_bindings")

local function no_op(...)
    return
end

Loaders = {
    init = no_op,
    attempt_start = no_op,
    pattern_loop = no_op,
    level_up = no_op,
    attempt_end = no_op,
    tick = no_op,
    input_tick = no_op,
    swapped = no_op,
    died = no_op,
    collision = no_op,
    env_reset = no_op,
    render_step = no_op
}

function Loaders:bind()
    onInit = self.init
    onLoad = function()
        -- Fix a bug with onLoad code being ran in the menu. 
        -- I don't care if it's for debug purposes. It's unintended behavior.
        if (not Utility.in_menu()) then
            self.attempt_start()
        end
    end
    onStep = self.pattern_loop
    onIncrement = self.level_up
    onUnload = self.attempt_end
    onUpdate = self.tick
    onInput = self.input_tick
    onCursorSwap = self.swapped
    onDeath = self.died
    onPreDeath = self.collision
    onPreUnload = self.env_reset
    onRenderStage = self.render_step
end