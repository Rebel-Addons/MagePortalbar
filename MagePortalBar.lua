-- Exhaustive Horde Spell Registry (WotLK 3.3.5a)
local HordeTeleports = {
    "Teleport: Orgrimmar", "Teleport: Undercity", "Teleport: Thunder Bluff", "Teleport: Silvermoon",
    "Teleport: Stonard", "Teleport: Shattrath", "Teleport: Dalaran", "Ancient Teleport: Dalaran"
}
local HordePortals = {
    "Portal: Orgrimmar", "Portal: Undercity", "Portal: Thunder Bluff", "Portal: Silvermoon",
    "Portal: Stonard", "Portal: Shattrath", "Portal: Dalaran", "Ancient Portal: Dalaran"
}

-- Exhaustive Alliance Spell Registry (WotLK 3.3.5a)
local AllianceTeleports = {
    "Teleport: Stormwind", "Teleport: Ironforge", "Teleport: Darnassus", "Teleport: Exodar",
    "Teleport: Theramore", "Teleport: Shattrath", "Teleport: Dalaran", "Ancient Teleport: Dalaran"
}
local AlliancePortals = {
    "Portal: Stormwind", "Portal: Ironforge", "Portal: Darnassus", "Portal: Exodar",
    "Portal: Theramore", "Portal: Shattrath", "Portal: Dalaran", "Ancient Portal: Dalaran"
}

-- Dynamic runtime tables based on character faction
local Teleports = {}
local Portals = {}

local menuFrame
local buttons = {}
local currentMode = nil 

function MagePortalBar_OnMenuLoad(self)
    menuFrame = self
    
    -- Automatic faction filtering via WotLK API
    local faction = UnitFactionGroup("player")
    if faction == "Alliance" then
        Teleports = AllianceTeleports
        Portals = AlliancePortals
    else
        Teleports = HordeTeleports
        Portals = HordePortals
    end
end

function MagePortalBar_UpdateMenu(clickType)
    if InCombatLockdown() or not menuFrame then return end

    -- Reset previous button states
    for _, btn in ipairs(buttons) do 
        btn:Hide() 
    end

    -- Left-Click handles Teleports, Right-Click handles Portals
    local targetList = Teleports
    local reagentID = 17031 -- Rune of Teleportation
    if clickType == "RightButton" then
        targetList = Portals
        reagentID = 17032 -- Rune of Portals
    end

    -- Query current reagent stack size from bags
    local reagentCount = GetItemCount(reagentID) or 0

    local count = 0
    local btnSize = 32
    local spacing = 4
    local menuPadding = 5

    for _, spellName in ipairs(targetList) do
        -- Strict filter verification against character's learned spells
        local name, _, icon = GetSpellInfo(spellName)
        if name then
            count = count + 1
            local btn = buttons[count]

            if not btn then
                -- Creating with ActionButtonTemplate gives it standard borders and normal layer stacks
                btn = CreateFrame("Button", "MagePortalBarSubBtn"..count, menuFrame, "SecureActionButtonTemplate, ActionButtonTemplate")
                btn:SetSize(btnSize, btnSize)
                
                -- Grab the standard texture and font elements from the template
                btn.icon = getglobal(btn:GetName().."Icon")
                btn.countText = getglobal(btn:GetName().."Count")
                
                if not btn.icon then
                    btn.icon = btn:CreateTexture(nil, "BACKGROUND")
                    btn.icon:SetAllPoints(btn)
                end
                
                if not btn.countText then
                    btn.countText = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
                    btn.countText:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
                end
                
                -- Auto-close the menu frame instantly when a spell is clicked
                btn:SetScript("PostClick", function()
                    if menuFrame then
                        menuFrame:Hide()
                        currentMode = nil
                    end
                end)
                
                buttons[count] = btn
            end

            btn.icon:SetTexture(icon)
            btn:SetAttribute("type", "spell")
            btn:SetAttribute("spell", spellName)
            
            -- Dynamic text coloring based on resource stock
            if reagentCount == 0 then
                btn.countText:SetText("0")
                btn.countText:SetTextColor(1, 0, 0) -- Bright Red for empty
                btn.icon:SetVertexColor(0.4, 0.4, 0.4) -- Darkened icon tint
            else
                btn.countText:SetText(tostring(reagentCount))
                btn.countText:SetTextColor(1, 1, 1) -- Clean White for available
                btn.icon:SetVertexColor(1, 1, 1) -- Full bright icon
            end
            
            -- Re-anchor buttons sequentially upward
            btn:ClearAllPoints()
            btn:SetPoint("BOTTOM", menuFrame, "BOTTOM", 0, menuPadding + ((count - 1) * (btnSize + spacing)))
            btn:Show()
        end
    end

    -- Adapt box background boundaries precisely
    if count > 0 then
        local targetHeight = (count * (btnSize + spacing)) - spacing + (menuPadding * 2)
        menuFrame:SetSize(btnSize + (menuPadding * 2), targetHeight)
    else
        menuFrame:SetSize(btnSize + (menuPadding * 2), btnSize)
    end
end

function MagePortalBar_ToggleMenu(clickType)
    if InCombatLockdown() then return end
    
    if menuFrame:IsShown() and currentMode == clickType then
        menuFrame:Hide()
        currentMode = nil
    else
        currentMode = clickType
        MagePortalBar_UpdateMenu(clickType)
        menuFrame:Show()
    end
end

-- Handles loading the saved position when you log into the game
function MagePortalBar_OnEvent(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "MagePortalBar" then
        if MagePortalBarPos then
            self:ClearAllPoints()
            self:SetPoint(MagePortalBarPos.point, UIParent, MagePortalBarPos.relativePoint, MagePortalBarPos.x, MagePortalBarPos.y)
        end
    end
end

-- Records the screen points when you let go of the mouse button
function MagePortalBar_SavePosition(self)
    local point, _, relativePoint, x, y = self:GetPoint()
    MagePortalBarPos = {
        point = point,
        relativePoint = relativePoint,
        x = x,
        y = y
    }
end

-- Dedicated background frame that natively traps load events
local EventListener = CreateFrame("Frame")
EventListener:RegisterEvent("ADDON_LOADED")
EventListener:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "MagePortalBar" then
        if MagePortalBarPos and MagePortalBarAnchor then
            MagePortalBarAnchor:ClearAllPoints()
            MagePortalBarAnchor:SetPoint(MagePortalBarPos.point, UIParent, MagePortalBarPos.relativePoint, MagePortalBarPos.x, MagePortalBarPos.y)
        end
    end
end)
