-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 Zapgun

--[[
MinBotBar: the bot minibar, a row of small order buttons above the right end of the action bar, opposite the
pet bar on the left. The first three slots are the pet bar's own orders (Attack, Follow, Stay - they are bot orders
too), the middle four are the movement orders bots have beyond a pet (Pull, Pull back, Flee, Fall back) and the last
three are the stances in the pet bar's order (Aggressive, Defensive, Passive), the one last sent lit. Left-click sends
the slot's order, right-click the paired one (Attack also ignores your target, Pull back also sets the rally point,
and so on); every button's tooltip names both.

A LOCAL, UNOFFICIAL addon: it is not part of WoW Forever Bots and deliberately shares no code with it, so a launcher
update that wipe-installs the official addon cannot touch it. Two loose couplings remain, both one-way and optional:
the stance click writes ForeverBotsDB.stance when the official addon is present (its re-send of the stance to joining
bots then follows the bar), and the order words are the server's, the same the official addon sends. What is lost by
the separation: the official window's stance button does not notice a bar click until its own next use, and the Tank
leads button does not show the pause a bar Follow/Stay/Come causes - both cosmetic, both server-side correct.

Every button is a secure macro button running "/party <order>" or "/raid <order>": the player's own chat line, so the
click works in a fight, where nothing an add-on sends itself is let through (the same transport the official addon's
order buttons and order keys use). The channel word is re-stamped out of combat on every group change; a button with
orderTextRight gets the click-1 / click-2 attribute pair (the secure system picks the attribute of the mouse button
pressed).

The bar shows while you are in a group and hides alone (the client cannot tell a bot from a human group member, so a
group of real players shows it too), re-evaluated on group events and at the end of combat. /mbb on|off switches it,
/mbb reset puts it back above the action bar after a drag. The thin grip on its left end drags it (out of combat; the
client keeps secure buttons fixed in a fight).
]]

MinBotBarDB = MinBotBarDB or {}

-- Text table: keyed by the English text, so a missing translation shows English (the ForeverBots pattern; nothing
-- here is translated yet).
local L = setmetatable({}, { __index = function(_, k) return (k:gsub("^short:", "")) end })

local function Print(msg)
    print("|cff66ccffMinBotBar|r: " .. tostring(msg))
end

local SIZE, GAP, GRIP_W = 27, 4, 7   -- button edge, gap between buttons, grip strip
local STANCE_GAP = SIZE * 2 + 10   -- the wide gap before the stances, in button widths so it follows the size
local INSET, BORDER_SCALE = 12, 1.8   -- the pet bar's small inset off the bar edge below it; the border ring drawn larger than the button, the client's own ratio

-- The slots, left to right. order = left-click group order, right = right-click one, stance = the stance key the
-- button lights for (and saves on a click). icons = candidate textures, the first the client data holds wins (a
-- missing file reads back as no texture).
local SLOTS = {
    { order = "attack", right = "ignore target",
      icons = { "Interface\\Icons\\Ability_MeleeDamage", "Interface\\Icons\\INV_Sword_04" },
      name = L["Attack"], tip = L["Bots attack your target."],
      rightName = L["Ignore target"], rightTip = L["Your bots will not attack the mob you have targeted, even if it attacks you or them, until you click this again on it. They fight every other mob as usual."] },
    { order = "follow", right = "come",
      icons = { "Interface\\Icons\\Ability_Tracking", "Interface\\Icons\\Spell_Nature_Swiftness", "Interface\\Icons\\INV_Boots_05" },
      name = L["Follow"], tip = L["Bots follow you and only defend. They do not advance or pull until you say Attack, Pull or Resume."],
      rightName = L["Come"], rightTip = L["Bots teleport to you."] },
    { order = "stay", right = "resume",
      icons = { "Interface\\Icons\\Spell_Nature_TimeStop", "Interface\\Icons\\Spell_Holy_SealOfProtection" },
      name = L["Stay"], tip = L["Bots hold where they stand."],
      rightName = L["Resume"], rightTip = L["Bots go back to acting on their own after a Stay, Follow or Fall back."] },
    { order = "pull", right = "disengage",
      icons = { "Interface\\Icons\\INV_Spear_07", "Interface\\Icons\\INV_Weapon_Bow_05" },
      name = L["Pull"], tip = L["Your tank bots open on your target; the rest join once it is engaged."],
      rightName = L["Stop"], rightTip = L["Bots stop attacking and go back to normal."] },
    { order = "pull back", right = "rally here",
      icons = { "Interface\\Icons\\INV_Misc_Net_01", "Interface\\Icons\\INV_Spear_07" },
      name = L["Pull back"], tip = L["The main tank bot opens on your target from range, runs back to the rally point (or where it stood) and tanks it there, so nothing else aggros."],
      rightName = L["Set rally"], rightTip = L["Sets the rally point to where you stand (used by Fall back and Pull back)."] },
    { order = "flee", right = "release",
      icons = { "Interface\\Icons\\Ability_Rogue_Sprint" },
      name = L["Flee"], tip = L["Bots break off and run to you."],
      rightName = L["Release"], rightTip = L["After a wipe: every dead bot releases, runs back to its corpse and rejoins you. Living bots ignore it."] },
    { order = "fallback", right = "ignore clear",
      icons = { "Interface\\Icons\\INV_Misc_Horn_02", "Interface\\Icons\\INV_Misc_Horn_01" },
      name = L["Fall back"], tip = L["Every bot drops the fight and runs to the rally point, then re-forms there. It fights only what follows until you say Attack, Pull or Resume."],
      rightName = L["Clear ignored"], rightTip = L["Your bots may attack every mob again."] },
    { order = "aggressive", stance = "aggressive",
      icons = { "Interface\\Icons\\Ability_Druid_Maul" },
      name = L["Aggressive"], tip = L["Stance: the bots also attack anything hostile within about 10 yards of you."] },
    { order = "defensive", stance = "defensive",
      icons = { "Interface\\Icons\\Ability_Warrior_DefensiveStance" },
      name = L["Defensive"], tip = L["Stance (the start setting): bots start nothing, fight only what you pull or what attacks the group."] },
    { order = "passive", stance = "nofight",
      icons = { "Interface\\Icons\\Spell_Nature_SpiritWolf", "Interface\\Icons\\Spell_Nature_Regeneration" },
      name = L["Passive"], tip = L["Stance: the bots attack nothing at all, not even to defend; healers still heal and everyone still buffs. For taming a beast or a sheep that must not break."] },
}

-- the pet bar's spacing: small uniform gaps through the orders, one wide gap before the stances.
local GAP_BEFORE = { [8] = true }

------------------------------------------------------------------------------------------------------------- secure orders
-- The fixed group orders go out as secure macro buttons running "/raid <order>" or "/party <order>": the client keeps
-- addon code from sending anything itself during a fight, but a click on a secure button runs the player's own chat
-- command, in combat too, and the server reads that line like typed chat. The channel word in the macro text is set
-- out of combat (a secure attribute cannot change in a fight): on every group change and when combat ends.
local secureOrders = {}

local function OrderChannelWord()
    return (IsInRaid and IsInRaid()) and "/raid " or "/party "
end

local function RefreshOrderMacros()
    if InCombatLockdown and InCombatLockdown() then return end   -- the event list has PLAYER_REGEN_ENABLED, so it is re-run then
    local word = OrderChannelWord()
    for _, b in ipairs(secureOrders) do
        if b.orderTextRight then
            b:SetAttribute("type1", "macro")
            b:SetAttribute("macrotext1", word .. b.orderText)
            b:SetAttribute("type2", "macro")
            b:SetAttribute("macrotext2", word .. b.orderTextRight)
        else
            b:SetAttribute("type", "macro")
            b:SetAttribute("macrotext", word .. b.orderText)
        end
    end
end

------------------------------------------------------------------------------------------------------------- shared state
-- The stance is shared with the official addon when it is there (its ForeverBotsDB.stance drives its re-send to
-- joining bots and its own buttons); alone, the bar keeps its own in MinBotBarDB.
local function StanceStore()
    if type(ForeverBotsDB) == "table" then return ForeverBotsDB end
    return MinBotBarDB
end

local function BarEnabled() return MinBotBarDB.enabled ~= false end

------------------------------------------------------------------------------------------------------------- position
-- The default spot: the bar's right edge over the action bar's right end, just above the highest bottom bar the
-- client shows (the pet bar sits over the left end the same way). Read, not anchored: an anchor into the client's
-- bar chain would follow its protected frames, so the spot is computed once and set as a fixed point on UIParent,
-- in UIParent's own units. A dragged position (MinBotBarDB.pos) wins; /mbb reset drops it and computes again.
local frame, grip
local stanceBtn = {}   -- stance key -> button, for the lit one

local function ComputeSpot()
    local uiScale = UIParent:GetEffectiveScale()
    local top, right = nil, nil
    for _, name in ipairs({ "MultiBar5", "MultiBar6", "MultiBar7", "MultiBarBottomRight", "MultiBarBottomLeft", "MultiBarRight", "MultiBarLeft", "MainActionBar", "MainMenuBar" }) do
        local f = rawget(_G, name)
        if type(f) == "table" and f.GetWidth and f.IsShown and f:IsShown() then
            local w, h = f:GetWidth(), f:GetHeight()
            local t, r = f:GetTop(), f:GetRight()
            if w and h and w >= h and t and r then   -- horizontal bars only: a vertical side bar is not part of the stack
                local scale = f:GetEffectiveScale() / uiScale
                t, r = t * scale, r * scale
                if not top or t > top then top = t end
                if not right or r > right then right = r end   -- the cluster's right end: in edit-mode layouts a moved bar can reach past the main bar
            end
        end
    end
    if not (top and right) then
        return UIParent:GetWidth() / 2 + 240, 116   -- no client bar found: near the default spot of one
    end
    return right - INSET, top + 4
end

local function PlaceBar()
    if not frame then return end
    if InCombatLockdown and InCombatLockdown() then return end
    frame:ClearAllPoints()
    local pos = MinBotBarDB.pos
    if pos then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        local x, y = ComputeSpot()
        frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y)
    end
end

------------------------------------------------------------------------------------------------------------- visibility
-- In a group: shown. Alone: hidden. Re-evaluated on group events, on entering the world and when combat ends (the
-- frame cannot be shown or hidden in a fight, its buttons are secure). No secure visibility driver: the client does
-- not document the [group] conditional, and a driver that misreads it would hold the bar hidden for good.
local function ApplyVisibility()
    if not frame then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local grouped = (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid())
    if BarEnabled() and grouped then frame:Show() else frame:Hide() end
end

------------------------------------------------------------------------------------------------------------- stance light
local function RefreshStanceLight()
    local st = StanceStore().stance or "defensive"
    if st ~= "aggressive" and st ~= "nofight" then st = "defensive" end
    for key, b in pairs(stanceBtn) do
        if key == st then b.litGlow:Show() else b.litGlow:Hide() end
    end
end

------------------------------------------------------------------------------------------------------------- build
local function Tip(b, slot)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(slot.name)
        GameTooltip:AddLine(slot.tip, 1, 1, 1, true)
        if slot.right then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Right-click: %s"]:format(slot.rightName), 0.9, 0.75, 0.25)
            GameTooltip:AddLine(slot.rightTip, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function BuildBar()
    if frame then return end
    frame = CreateFrame("Frame", "MinBotBar", UIParent)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("LOW")
    frame:SetMovable(true)

    -- the grip: a slim strip on the left end, the only spot the small buttons do not cover. Dragged with the left
    -- button (out of combat); the position is saved in MinBotBarDB.pos. Invisible until hovered: a permanent dark
    -- strip next to the first button read as a rendering bug.
    grip = CreateFrame("Frame", nil, frame)
    grip:SetSize(GRIP_W, SIZE)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", GRIP_W, 0)
    local gtex = grip:CreateTexture(nil, "BACKGROUND")
    gtex:SetAllPoints()
    gtex:SetTexture("Interface\\Buttons\\WHITE8X8")
    gtex:SetVertexColor(0, 0, 0, 0)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function()
        if InCombatLockdown and InCombatLockdown() then
            Print(L["the bar cannot be moved in combat."])
            return
        end
        frame:StartMoving()
    end)
    grip:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relPoint, x, y = frame:GetPoint()
        MinBotBarDB.pos = { point, relPoint, x, y }
    end)
    grip:SetScript("OnEnter", function(self)
        gtex:SetVertexColor(0, 0, 0, 0.5)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Bot orders"])
        GameTooltip:AddLine(L["Drag to move the bar. /mbb reset puts it back above the action bar, /mbb off hides it."], 1, 1, 1, true)
        local v = GetAddOnMetadata and GetAddOnMetadata("MinBotBar", "Version") or "1.0.0"
        GameTooltip:AddDoubleLine(" ", "v" .. v, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)   -- double line: the version sits at the right edge
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function()
        gtex:SetVertexColor(0, 0, 0, 0)
        GameTooltip:Hide()
    end)

    -- the ten order buttons, laid out left to right from the grip; the frame's width is their sum, so the right end
    -- of the last button is the frame's right edge (the edge that goes over the action bar's right end).
    local x = GRIP_W
    for i, slot in ipairs(SLOTS) do
        if GAP_BEFORE[i] then x = x + STANCE_GAP - GAP end
        local b = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
        b:SetSize(SIZE, SIZE)
        b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, 0)
        x = x + SIZE + GAP
        local bg = b:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetVertexColor(0, 0, 0, 0.6)
        local tex = b:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        for _, path in ipairs(slot.icons) do
            tex:SetTexture(path)
            if tex:GetTexture() then break end
        end
        if not tex:GetTexture() then tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
        local ring = b:CreateTexture(nil, "OVERLAY")
        ring:SetPoint("CENTER")
        ring:SetSize(SIZE * BORDER_SCALE, SIZE * BORDER_SCALE)
        ring:SetTexture("Interface\\Buttons\\UI-Quickslot2")   -- the action button border ring, drawn larger than the button like the pet bar's own; absent file reads back as no texture, the button then shows borderless
        if not ring:GetTexture() then ring:Hide() end
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b:RegisterForClicks("AnyUp", "AnyDown")
        b.orderText = slot.order
        b.orderTextRight = slot.right
        secureOrders[#secureOrders + 1] = b
        if slot.stance then
            -- the lit stance wears the pet bar's gold glow, a plain texture over the ring: LockHighlight's thin
            -- square is next to invisible on a button this small.
            local lit = b:CreateTexture(nil, "OVERLAY", nil, 2)
            lit:SetPoint("CENTER")
            lit:SetSize(SIZE + 8, SIZE + 8)
            lit:SetTexture("Interface\\Buttons\\CheckButtonHilight")
            lit:SetBlendMode("ADD")
            lit:Hide()
            b.litGlow = lit
            -- the macro carries the order; the hook only keeps the state and the looks.
            b:HookScript("OnClick", function()
                StanceStore().stance = slot.stance
                RefreshStanceLight()
            end)
            stanceBtn[slot.stance] = b
        end
        Tip(b, slot)
    end
    frame:SetSize(x - GAP, SIZE)
    RefreshOrderMacros()
    PlaceBar()
    ApplyVisibility()
    RefreshStanceLight()
end

------------------------------------------------------------------------------------------------------------- events
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
        if not frame then BuildBar() end
        RefreshOrderMacros()
        if event == "PLAYER_ENTERING_WORLD" or event == "EDIT_MODE_LAYOUTS_UPDATED" or event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
            if not MinBotBarDB.pos then PlaceBar() end
        end
        ApplyVisibility()
    end)
    -- the stance light poll: the window's stance button and the keys write the same table, so the light follows
    -- whichever of them was used last; cheap, and skipped while the bar is hidden
    local poll = CreateFrame("Frame")
    poll.acc = 0
    poll:SetScript("OnUpdate", function(self, elapsed)
        self.acc = self.acc + elapsed
        if self.acc < 0.5 then return end
        self.acc = 0
        if frame and frame:IsShown() then RefreshStanceLight() end
    end)
end

------------------------------------------------------------------------------------------------------------- slash
SLASH_MINBOTBAR1 = "/mbb"
SLASH_MINBOTBAR2 = "/minbotbar"
SlashCmdList.MINBOTBAR = function(msg)
    local arg = strlower(strtrim(msg or ""))
    if not frame then BuildBar() end
    if arg == "on" or arg == "off" then
        MinBotBarDB.enabled = (arg == "on")
        ApplyVisibility()
    elseif arg == "reset" then
        MinBotBarDB.pos = nil
        PlaceBar()
    end
    Print(L["bot order bar is %s."]:format(BarEnabled() and L["on"] or L["off"]) .. "  (/mbb on|off|reset)")
end
