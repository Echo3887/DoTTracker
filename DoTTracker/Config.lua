local _, D = ...
local de=GetLocale()=="deDE"
local function L(a,b) return de and a or b end
local preview=CreateFrame("Frame",nil,D.root,"DisableUntrustedLayoutScriptsTemplate")
preview:SetPoint("TOPLEFT"); preview:SetSize(300,108); preview:Hide()
local hosts={}
local function updatePreview()
 if InCombatLockdown() then return end
 for _,f in ipairs(hosts) do f:Hide() end
 local _,h,w,height,_,secondary=D.Layout(true)
 D.ApplyLayout(true)
 local effects=D.GetRows()
 for target=1,DoTTrackerDB.maxUnits do
  local host=hosts[target]
  if not host then
   host=CreateFrame("Frame",nil,preview,"DisableUntrustedLayoutScriptsTemplate")
   host:SetSize(300,20); host.rows={}
   host.heading=host:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
   host.heading:SetPoint("TOPLEFT")
   hosts[target]=host
  end
  host:SetHeight(h-5)
  D.Place(host,target,preview,h,secondary)
  host.heading:SetText(L("Beispielgegner ","Example enemy ")..target)
  for _,f in ipairs(host.rows) do f:Hide() end
  for n,effect in ipairs(effects) do
   local s=effect.members and effect.members[(target-1)%#effect.members+1] or effect
   local f=host.rows[n]
   if not f then
    f=CreateFrame("StatusBar",nil,host,"DisableUntrustedLayoutScriptsTemplate")
    f:SetSize(280,20); f:SetPoint("TOPLEFT",host,"TOPLEFT",20,-20-(n-1)*22)
    f:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f:SetMinMaxValues(0,20)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetSize(20,20); f.icon:SetPoint("RIGHT",f,"LEFT")
    f.label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.label:SetPoint("LEFT",4,0)
    f.timer=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.timer:SetPoint("RIGHT",-4,0)
    host.rows[n]=f
   end
   local remaining=2+((target*3+n*2)%17)
   f:SetValue(remaining); f.timer:SetText(string.format("%.1f",remaining))
   f:SetStatusBarColor(unpack(effect[4])); f.icon:SetTexture(s[3]); f.label:SetText(C_Spell.GetSpellName(s[2][1]) or s[1]); f:Show()
  end
  host:Show()
 end
 preview:SetSize(w,height)
end
function D.TogglePreview(force)
 if InCombatLockdown() then print("DTT: "..L("Nicht im Kampf verfügbar","Unavailable in combat")); return end
 local show=force
 if show==nil then show=not preview:IsShown() end
 if show then updatePreview(); preview:Show() else preview:Hide(); D.ApplyLayout() end
end
local function register()
 local e=EllesmereUI
 if not e or not e.RegisterPlugin then return end
 local general=L("Allgemein","General")
 local ok=e.RegisterPlugin("DoTTracker",{label="DoTTracker",modules={{key="General",title="DoTTracker",pages={general},buildPage=function(page,parent,y)
  local W=e.Widgets
  local _,h
  _,h=W:SectionHeader(parent,L("ALLGEMEIN","GENERAL"),y); y=y-h
  _,h=W:DualRow(parent,y,{type="dropdown",text=L("Maximale Gegner","Maximum enemies"),values={["4"]="4",["8"]="8",["12"]="12",["16"]="16"},order={"4","8","12","16"},getValue=function() return tostring(DoTTrackerDB.maxUnits) end,setValue=function(n)
    DoTTrackerDB.maxUnits=tonumber(n); D.RefreshLayout()
    if preview:IsShown() then updatePreview() end
    if e.NotifyElementResized then e.NotifyElementResized("DoTTracker_Main") end
   end},{type="toggle",text=L("Vorschau anzeigen","Show preview"),getValue=function() return preview:IsShown() end,setValue=function(v) D.TogglePreview(v) end}); y=y-h
  _,h=W:SectionHeader(parent,L("ZAUBER – /reload erforderlich","SPELLS – /reload required"),y); y=y-h
  local function spellCfg(s)
   if not s then return e.BlankRowCfg() end
   local key=s[1]
   return {type="toggle",text=(C_Spell.GetSpellName(s[2][1]) or key)..(D.IsLearned(s) and "" or L(" (nicht erlernt)"," (not learned)")),getValue=function() return DoTTrackerDB.spells[key] end,setValue=function(v) DoTTrackerDB.spells[key]=v; if preview:IsShown() then updatePreview() end end}
  end
  for i=1,#D.spells,2 do
   _,h=W:DualRow(parent,y,spellCfg(D.spells[i]),spellCfg(D.spells[i+1])); y=y-h
  end
  return math.abs(y)
 end,onModuleLeave=function() D.TogglePreview(false) end}}})
 if ok and e.MakeUnlockElement and e.RegisterUnlockElements then
  e:RegisterUnlockElements({e.MakeUnlockElement({key="DoTTracker_Main",label="DoTTracker",group="DoTTracker",order=1,getFrame=function() return D.root end,getSize=function() local _,_,w,h,scale=D.Layout(preview:IsShown()); return w*scale,h*scale end,savePos=function(_,point,relPoint,x,y) DoTTrackerDB.position={point=point,relPoint=relPoint,x=x,y=y}; D.ApplyPosition() end,loadPos=function() return DoTTrackerDB.position end,clearPos=function() DoTTrackerDB.position=nil end,applyPos=function() D.ApplyPosition() end,noInitHook=true,noSpecLayout=true,elementOptions={module=e.GetPluginModuleKey("DoTTracker","General"),page=general}})},"DoTTracker")
  if e.RegisterUnlockModeListener then e:RegisterUnlockModeListener("DoTTracker",function(active) D.TogglePreview(active) end) end
 end
end
function D.OpenSettings()
 if InCombatLockdown() then print("DTT: "..L("Nicht im Kampf verfügbar","Unavailable in combat")); return end
 if EllesmereUI and EllesmereUI.OpenPlugin and EllesmereUI.OpenPlugin("DoTTracker") then return end
 print("DTT: /dtt preview | /dtt debug units")
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN"); events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent",function(_,ev) if ev=="PLAYER_LOGIN" then if select(2,UnitClass("player"))=="WARLOCK" then register() end else preview:Hide() end end)
