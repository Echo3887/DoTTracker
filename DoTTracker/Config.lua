local _, D = ...
local de=GetLocale()=="deDE"
local function L(a,b) return de and a or b end
local preview=CreateFrame("Frame",nil,D.root,"DisableUntrustedLayoutScriptsTemplate")
preview:SetPoint("TOPLEFT"); preview:SetSize(300,108); preview:Hide()
local rows,headings={},{}
local function updatePreview()
 if InCombatLockdown() then return end
 for _,f in ipairs(rows) do f:Hide() end
 for _,f in ipairs(headings) do f:Hide() end
 local n,y=0,0
 local per,h,w,height=D.Layout()
 local x=0
 local effects=D.GetRows()
 for target=1,DoTTrackerDB.maxUnits do
  x=math.floor((target-1)/per)*310; y=((target-1)%per)*h
  local heading=headings[target]
  if not heading then
   heading=preview:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
   headings[target]=heading
  end
  heading:ClearAllPoints(); heading:SetPoint("TOPLEFT",preview,"TOPLEFT",x,-y)
  heading:SetText(L("Beispielgegner ","Example enemy ")..target); heading:Show()
  y=y+20
  for _,effect in ipairs(effects) do
   local s=effect.members and effect.members[(target-1)%#effect.members+1] or effect
   n=n+1
   local f=rows[n]
   if not f then
    f=CreateFrame("StatusBar",nil,preview)
    f:SetSize(280,20)
    f:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f:SetMinMaxValues(0,20)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetSize(20,20); f.icon:SetPoint("RIGHT",f,"LEFT")
    f.label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.label:SetPoint("LEFT",4,0)
    f.timer=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); f.timer:SetPoint("RIGHT",-4,0)
    rows[n]=f
   end
   f:ClearAllPoints(); f:SetPoint("TOPLEFT",preview,"TOPLEFT",x+20,-y)
   local remaining=2+((target*3+n*2)%17)
   f:SetValue(remaining); f.timer:SetText(string.format("%.1f",remaining))
   f:SetStatusBarColor(unpack(effect[4])); f.icon:SetTexture(s[3]); f.label:SetText(C_Spell.GetSpellName(s[2][1]) or s[1]); f:Show()
   y=y+22
  end
  y=y+5
 end
 preview:SetSize(w,height)
end
function D.TogglePreview(force)
 if InCombatLockdown() then print("DTT: "..L("Nicht im Kampf verfügbar","Unavailable in combat")); return end
 local show=force
 if show==nil then show=not preview:IsShown() end
 if show then updatePreview(); preview:Show() else preview:Hide() end
end
local function register()
 local e=EllesmereUI
 if not e or not e.RegisterPlugin then return end
 local display=L("Darstellung","Display")
 local spells=L("Zauber","Spells")
 local general=L("Allgemein","General")
 local ok=e.RegisterPlugin("DoTTracker",{label="DoTTracker",modules={{key="General",title="DoTTracker",pages={general,display,spells},buildPage=function(page,parent,y)
  local W=e.Widgets
  local _,h
  local function header(t) _,h=W:SectionHeader(parent,t,y); y=y-h end
  local function toggle(t,get,set) _,h=W:Toggle(parent,t,y,get,set); y=y-h end
  if page==spells then
   header(L("ZAUBER – /reload erforderlich","SPELLS – /reload required"))
   for _,s in ipairs(D.spells) do
    local key=s[1]
    toggle((C_Spell.GetSpellName(s[2][1]) or key)..(D.IsLearned(s) and "" or L(" (nicht erlernt)"," (not learned)")),function() return DoTTrackerDB.spells[key] end,function(v) DoTTrackerDB.spells[key]=v; if preview:IsShown() then updatePreview() end end)
   end
  elseif page==display then
   header(L("VORSCHAU","PREVIEW"))
   toggle(L("Vorschau anzeigen","Show preview"),function() return preview:IsShown() end,function(v) D.TogglePreview(v) end)
  else
   header(L("GEGNERANZAHL","ENEMY LIMIT"))
   _,h=W:DualRow(parent,y,{type="dropdown",text=L("Maximale Gegner","Maximum enemies"),values={[4]="4",[8]="8",[12]="12",[16]="16"},order={4,8,12,16},getValue=function() return DoTTrackerDB.maxUnits end,setValue=function(n)
    DoTTrackerDB.maxUnits=tonumber(n); D.RefreshLayout()
    if preview:IsShown() then updatePreview() end
    if e.NotifyElementResized then e.NotifyElementResized("DoTTracker_Main") end
   end},e.BlankRowCfg()); y=y-h
  end
  return math.abs(y)
 end,onModuleLeave=function() D.TogglePreview(false) end}}})
 if ok and e.MakeUnlockElement and e.RegisterUnlockElements then
  e:RegisterUnlockElements({e.MakeUnlockElement({key="DoTTracker_Main",label="DoTTracker",group="DoTTracker",order=1,getFrame=function() return D.root end,getSize=function() local _,_,w,h,scale=D.Layout(); return w*scale,h*scale end,savePos=function(_,point,relPoint,x,y) DoTTrackerDB.position={point=point,relPoint=relPoint,x=x,y=y}; D.ApplyPosition() end,loadPos=function() return DoTTrackerDB.position end,clearPos=function() DoTTrackerDB.position=nil end,applyPos=function() D.ApplyPosition() end,noInitHook=true,noSpecLayout=true,elementOptions={module=e.GetPluginModuleKey("DoTTracker","General"),page=display}})},"DoTTracker")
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
