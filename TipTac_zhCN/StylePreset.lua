local _, ns = ...
-- Optional, user-invoked preset. Translation alone never changes TipTac settings.
function ns.ApplyStyle()
    if InCombatLockdown() then
        print("TipTac：请脱离战斗后再应用样式。")
        return
    end
    local loaded = C_AddOns.LoadAddOn("TipTacOptions")
    if not loaded or not TipTacOptions or not TipTac then
        print("TipTac：设置模块未就绪，请先输入 /tip。")
        return
    end
    local lib = LibStub:GetLibrary("LibFroznFunctions-1.0")
    local db = lib:CreateDbWithLibAceDB("TipTac_Config")
    local baseName = "调整前备份-" .. date("%m%d-%H%M%S")
    local backupName, suffix = baseName, 2
    while TipTac_Config.profiles[backupName] do
        backupName = baseName .. "-" .. suffix
        suffix = suffix + 1
    end
    -- Copy values without renaming or editing the current profile's identity.
    TipTac_Config.profiles[backupName] = CopyTable(db.profile)
    local style = {
        gttScale = 1, modifyFonts = true, fontFace = "Fonts\\ARKai_T.ttf",
        fontSize = 16, fontFlags = "", fontSizeDeltaHeader = 2, fontSizeDeltaSmall = -1,
        enableBackdrop = true, tipColor = {0.035, 0.04, 0.055, 0.94},
        tipBorderColor = {0.5, 0.43, 0.31, 0.85}, backdropEdgeSize = 10, backdropInsets = 3,
        gradientTip = false, reactColoredBackdrop = false, reactColoredBorder = false,
        classColoredBorder = false, colorNameByClass = true, alwaysCompareItems = false,
        showTargetedBy = false, showPlayerGender = false, showCurrentUnitSpeed = false,
        showMount = false, showGuildRank = false, showGuildMemberNote = false,
        showGuildOfficerNote = false, showPlayerLocation = "none", showTarget = "last",
        targetYouText = "<<你>>", enableAuras = false, enableIcons = false,
        enableBars = true, healthBar = true, healthBarText = "percent", hideDefaultBar = true,
        barFontFace = "Fonts\\ARKai_T.ttf", barFontSize = 13, barFontFlags = "",
        barHeight = 5, manaBar = false, powerBar = false, castBar = false,
        enableAnchor = true, anchorWorldUnitType = "normal", anchorWorldUnitPoint = "BOTTOMRIGHT",
        anchorWorldTipType = "normal", anchorWorldTipPoint = "BOTTOMRIGHT",
        anchorFrameUnitType = "normal", anchorFrameUnitPoint = "BOTTOMRIGHT",
        anchorFrameTipType = "normal", anchorFrameTipPoint = "BOTTOMRIGHT",
    }
    for key, value in pairs(style) do db.profile[key] = value end
    TipTac:ClearAllPoints()
    -- Leave the lower-right damage meter clear; use the actual UI coordinate space.
    TipTac:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", UIParent:GetWidth() - 110, 205)
    db.profile.left, db.profile.top = TipTac:GetLeft(), TipTac:GetTop()
    TipTac:Hide()
    TipTac:ApplyConfig()
    TipTacOptions:BuildCategoryList()
    TipTacOptions:BuildCategoryPage()
    print("TipTac：已应用简洁 4K 样式。原配置已备份为“" .. backupName .. "”，可在配置方案中切换恢复。")
end
