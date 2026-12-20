local _,D=...
local f=CreateFrame("Frame",nil,UIParent,"DisableUntrustedLayoutScriptsTemplate")
f:SetSize(180,42); f:SetPoint("TOP",D.root,"BOTTOM",0,-6); f:Hide()
local c=CreateFrame("AuraContainer",nil,f,"CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
c:SetPoint("TOPLEFT"); c:SetEnabled(false)
c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Vertical)
c:SetFlowLayoutAnchorPoint("TOPLEFT")
c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right,AnchorUtil.FlowDirection.Down)
c:SetFlowLayoutPadding(0,0,0,0)
c:SetUnit("player")
c:AddAuraGroup("nightfall","HELPFUL|PLAYER",{maxFrameCount=1,candidateFilters={includeSpellIDs={[17941]=true}},layout={elementWidth=180,elementHeight=20,elementSpacing=0,groupSpacing=0,layoutIndex=1},initializeFrame=function(b)
 b:SetSize(180,20)
 local icon=b:CreateTexture(nil,"ARTWORK"); icon:SetSize(20,20); icon:SetPoint("LEFT")
 local bar=CreateFrame("StatusBar",nil,b,"DisableUntrustedLayoutScriptsTemplate"); bar:SetPoint("TOPLEFT",20,0); bar:SetPoint("BOTTOMRIGHT"); bar:SetStatusBarTexture(D.Texture("Default")); bar:SetStatusBarColor(.57,.32,.68)
 local label=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); label:SetPoint("LEFT",4,0); label:SetText(GetLocale()=="deDE" and "Einbruch der Nacht" or "Nightfall")
 local time=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); time:SetPoint("RIGHT",-4,0)
 b:SetIcon(icon); b:SetDurationBar(bar,{direction=Enum.StatusBarTimerDirection.RemainingTime}); b:SetDurationText(time)
end})
local gcd=CreateFrame("StatusBar",nil,f,"DisableUntrustedLayoutScriptsTemplate")
gcd:SetSize(180,16); gcd:SetPoint("TOPLEFT",0,-24); gcd:SetStatusBarTexture(D.Texture("Default")); gcd:SetStatusBarColor(.35,.65,.9)
local label=gcd:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); label:SetPoint("CENTER"); label:SetText("GCD")
local function updateGCD()
 if not DoTTrackerDB or not D.Style("gcd",false) then gcd:Hide(); return end
 local ok,d=pcall(C_Spell.GetSpellCooldownDuration,61304)
 if not ok or issecretvalue(d) or not d then gcd:Hide(); return end
 local valid,expired=pcall(function() return d:HasExpired() end)
 if valid and not issecretvalue(expired) and expired then gcd:Hide(); return end
 local success=pcall(function() gcd:SetTimerDuration(d,Enum.StatusBarInterpolation.Immediate,Enum.StatusBarTimerDirection.RemainingTime) end)
 gcd:SetShown(success)
end
function D.RefreshExtras()
 if not DoTTrackerDB or InCombatLockdown() then return end
 local warlock=select(2,UnitClass("player"))=="WARLOCK"
 local nf=warlock and D.Style("nightfall",false)
 c:SetEnabled(nf); c:SetShown(nf)
 f:SetShown(warlock and (nf or D.Style("gcd",false)))
 updateGCD()
end
local ev=CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN"); ev:RegisterEvent("PLAYER_REGEN_ENABLED"); ev:RegisterEvent("SPELL_UPDATE_COOLDOWN")
ev:SetScript("OnEvent",function(_,event)
 if event=="SPELL_UPDATE_COOLDOWN" then updateGCD() else D.RefreshExtras() end
end)
