-- TinyUI styles for Shot Window. Only draw extra layers so switching back to
-- Blizzard or disabling the module leaves the game's own textures intact.
local _, private = ...
local ns = private.ShotWindow

local styles = {
    tiny = { name = "tiny", flat = true, track = { 0.04, 0.085, 0.10, 0.85 }, accent = { 0.39, 0.81, 0.73 } },
    dark = { name = "dark", flat = true, track = { 0.07, 0.07, 0.08, 0.85 }, accent = { 0.50, 0.82, 1 } },
}
local bars = {}
local names = { "SwingTimerRangedFrame", "SwingTimerMainHandFrame", "SwingTimerOffHandFrame" }

local function Layers(frame, bar, fill)
    local background = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetAllPoints(frame)
    local progress = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    progress:SetAllPoints(fill)
    local layers = { background = background, progress = progress }
    bars[bar] = layers
    return layers
end

function ns.SkinSwingBars()
    local db = ns.DB()
    local style = db.enabled and styles[db.style] or nil
    ns.activeStyle = style
    for _, name in ipairs(names) do
        local frame = _G[name]
        local bar = frame and frame.StatusBar
        local layers = bars[bar]
        if bar and style then
            local fill = bar:GetStatusBarTexture()
            if fill then
                layers = layers or Layers(frame, bar, fill)
                layers.background:SetColorTexture(unpack(style.track))
                layers.progress:SetColorTexture(unpack(style.accent))
            end
        end
        if layers then
            layers.background:SetShown(style ~= nil)
            layers.progress:SetShown(style ~= nil)
        end
    end
end
