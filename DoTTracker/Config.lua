local _, D = ...
local de=GetLocale()=="deDE"
local function L(a,b) return de and a or b end
local preview=CreateFrame("Frame",nil,D.root,"DisableUntrustedLayoutScriptsTemplate")
preview:SetPoint("BOTTOMLEFT"); preview:SetSize(300,108); preview:Hide()
local hosts={}
local function updatePreview()
 if InCombatLockdown() then return end
 for _,f in ipairs(hosts) do f:Hide() end
 local _,h,w,height,_,secondary,width,bh,spacing,gap,header=D.Layout(true)
 local _,_,_,_,fs,texture=D.Appearance()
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
  host:SetSize(width,h-gap)
  D.Font(host.heading,fs,"nameColor")
  D.Place(host,target,preview,h,secondary,width)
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
   f:SetSize(width-bh,bh); f:ClearAllPoints(); f:SetPoint("TOPLEFT",host,"TOPLEFT",bh,-header-(n-1)*(bh+spacing)); f.icon:SetSize(bh,bh); D.Font(f.label,fs); D.Font(f.timer,fs); f:SetStatusBarTexture(D.Texture(texture))
   local remaining=2+((target*3+n*2)%17)
   local missing=(target+n)%5==0
   D.Decorate(f,missing)
   f:SetValue(missing and 0 or remaining); f.timer:SetText(missing and (D.Style("missingMarker",true) and "—" or "") or string.format("%.1f",remaining))
   f.icon:SetDesaturated(missing and D.Style("missingDesaturate",true)); f.icon:SetAlpha(missing and D.Style("missingIconAlpha",1) or 1)
   if missing then D.Font(f.label,fs,"missingTextColor"); D.Font(f.timer,fs,"missingTextColor") elseif D.Style("warningEnabled",true) and remaining<=D.WarningSeconds(effect[1]) then f.timer:SetTextColor(unpack(D.Style("warningColor",{1,.27,.27,1}))) end
   f:SetStatusBarColor(unpack(D.MemberColor(s,effect))); f.icon:SetTexture(s[3]); f.label:SetText(C_Spell.GetSpellName(s[2][1]) or s[1]); f:Show()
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
  _,h=W:SectionHeader(parent,L("DARSTELLUNG","APPEARANCE"),y); y=y-h
  local function changed()
   D.RequestSettings()
   if preview:IsShown() then updatePreview() end
   if e.NotifyElementResized then e.NotifyElementResized("DoTTracker_Main") end
  end
  local function slider(key,label,min,max,default)
   return {type="slider",text=label,min=min,max=max,step=1,getValue=function() return (DoTTrackerDB.appearance or {})[key] or default end,setValue=function(v) DoTTrackerDB.appearance=DoTTrackerDB.appearance or {}; DoTTrackerDB.appearance[key]=v; changed() end}
  end
  _,h=W:DualRow(parent,y,slider("width",L("Balkenbreite","Bar width"),150,500,300),slider("height",L("Balkenhöhe","Bar height"),12,40,20)); y=y-h
  _,h=W:DualRow(parent,y,slider("spacing",L("Balkenabstand","Bar spacing"),0,10,2),slider("groupGap",L("Gegnerabstand","Enemy spacing"),0,25,5)); y=y-h
  local values,order={Default=L("Standard","Default")},{"Default"}
  local lsm=LibStub and LibStub("LibSharedMedia-3.0",true)
  if lsm then for _,name in ipairs(lsm:List("statusbar")) do if not values[name] then values[name]=name; order[#order+1]=name end end end
  _,h=W:DualRow(parent,y,slider("fontSize",L("Schriftgröße","Font size"),8,20,11),{type="dropdown",text=L("Balkentextur","Bar texture"),values=values,order=order,getValue=function() return (DoTTrackerDB.appearance or {}).texture or "Default" end,setValue=function(v) DoTTrackerDB.appearance=DoTTrackerDB.appearance or {}; DoTTrackerDB.appearance.texture=v; changed() end}); y=y-h
  local labels={corruption=L("Verderbnis","Corruption"),bane=L("Omen","Banes"),siphon=L("Lebensentzug","Siphon Life"),immolate=L("Feuerbrand","Immolate"),brand="Demonic Brand",curse=L("Flüche","Curses")}
  local items={}
  for _,key in ipairs(D.defaultOrder) do items[#items+1]={key=key,label=labels[key]} end
  _,h=W:DualRow(parent,y,{type="reorderCheck",text=L("Balkenreihenfolge","Bar order"),items=items,grip=true,getValue=function() return true end,setValue=function() end,openOrder=function() return DoTTrackerDB.rowOrder or D.defaultOrder end,setOrder=function(keys) DoTTrackerDB.rowOrder={unpack(keys)}; changed() end},e.BlankRowCfg()); y=y-h
  local function styleSet(key,v)
   DoTTrackerDB.appearance=DoTTrackerDB.appearance or {}; DoTTrackerDB.appearance[key]=v; changed()
  end
  local function dropdown(key,label,values,order,default)
   return {type="dropdown",text=label,values=values,order=order,getValue=function() return D.Style(key,default) end,setValue=function(v) styleSet(key,v) end}
  end
  local function toggleStyle(key,label,default)
   return {type="toggle",text=label,getValue=function() return D.Style(key,default) end,setValue=function(v) styleSet(key,v) end}
  end
  local function color(key,label,default,spell)
   return {type="colorpicker",text=label,hasAlpha=true,getValue=function()
    if spell then local c=(DoTTrackerDB.colors or {})[key] or default; return c[1],c[2],c[3],c[4] or 1 end
    return unpack(D.Style(key,default))
   end,setValue=function(r,g,b,a)
    if spell then DoTTrackerDB.colors=DoTTrackerDB.colors or {}; DoTTrackerDB.colors[key]={r,g,b,a or 1}; changed()
    else styleSet(key,{r,g,b,a or 1}) end
   end}
  end
  _,h=W:SectionHeader(parent,L("SCHRIFT","FONT"),y); y=y-h
  local fonts,fontOrder={EUI="EllesmereUI",Blizzard="Blizzard"},{"EUI","Blizzard"}
  if lsm then for _,name in ipairs(lsm:List("font")) do if not fonts[name] then fonts[name]=name; fontOrder[#fontOrder+1]=name end end end
  _,h=W:DualRow(parent,y,dropdown("font",L("Schriftart","Font"),fonts,fontOrder,"EUI"),dropdown("outline",L("Schriftkontur","Outline"),{NONE=L("Keine","None"),OUTLINE=L("Dünn","Thin"),THICKOUTLINE=L("Dick","Thick")},{"NONE","OUTLINE","THICKOUTLINE"},"OUTLINE")); y=y-h
  _,h=W:DualRow(parent,y,toggleStyle("shadow",L("Schriftschatten","Shadow"),false),color("textColor",L("Zaubertext","Spell text"),{1,1,1,1})); y=y-h
  _,h=W:DualRow(parent,y,color("nameColor",L("Gegnername","Enemy name"),{1,1,1,1}),e.BlankRowCfg()); y=y-h
  _,h=W:SectionHeader(parent,L("FARBEN UND RAHMEN","COLORS AND BORDERS"),y); y=y-h
  for i=1,#D.spells,2 do
   local function spellColor(s)
    if not s then return e.BlankRowCfg() end
    local key=s[1]
    local group=({agony="bane",doom="bane",havoc="bane",elements="curse",recklessness="curse",weakness="curse",tongues="curse",exhaustion="curse"})[key]
    local fallback=(DoTTrackerDB.colors or {})[group or key] or s[4]
    return color(key,C_Spell.GetSpellName(s[2][1]) or key,fallback,true)
   end
   _,h=W:DualRow(parent,y,spellColor(D.spells[i]),spellColor(D.spells[i+1])); y=y-h
  end
  _,h=W:DualRow(parent,y,{type="button",text=L("Farben zurücksetzen","Reset colors"),onClick=function()
   DoTTrackerDB.colors=nil
   local a=DoTTrackerDB.appearance or {}
   for _,key in ipairs({"textColor","nameColor","backgroundColor","borderColor","missingColor","missingTextColor","warningColor"}) do a[key]=nil end
   changed()
   if e.RefreshPage then e:RefreshPage(true) end
  end},e.BlankRowCfg()); y=y-h
  _,h=W:DualRow(parent,y,color("backgroundColor",L("Balkenhintergrund","Bar background"),{.12,.12,.12,1}),color("borderColor",L("Rahmenfarbe","Border color"),{0,0,0,1})); y=y-h
  _,h=W:DualRow(parent,y,slider("borderSize",L("Rahmenstärke","Border thickness"),0,4,1),e.BlankRowCfg()); y=y-h
  _,h=W:SectionHeader(parent,L("FEHLENDE DOTS","MISSING DOTS"),y); y=y-h
  _,h=W:DualRow(parent,y,color("missingColor",L("Hintergrund","Background"),{.12,.12,.12,1}),color("missingTextColor",L("Textfarbe","Text color"),{1,1,1,1})); y=y-h
  _,h=W:DualRow(parent,y,toggleStyle("missingDesaturate",L("Symbol entsättigen","Desaturate icon"),true),toggleStyle("missingMarker",L("Strich anzeigen","Show dash"),true)); y=y-h
  _,h=W:DualRow(parent,y,{type="slider",text=L("Symboltransparenz","Icon opacity"),min=0,max=100,step=5,getValue=function() return D.Style("missingIconAlpha",1)*100 end,setValue=function(v) styleSet("missingIconAlpha",v/100) end},e.BlankRowCfg()); y=y-h
  _,h=W:SectionHeader(parent,L("RESTLAUFZEITWARNUNG","DURATION WARNING"),y); y=y-h
  _,h=W:DualRow(parent,y,toggleStyle("warningEnabled",L("Warnung aktivieren","Enable warning"),true),color("warningColor",L("Warnfarbe","Warning color"),{1,.27,.27,1})); y=y-h
  local function warningSlider(key)
   return {type="slider",text=labels[key].." (s)",min=0,max=30,step=1,getValue=function() return D.WarningSeconds(key) end,setValue=function(v)
    DoTTrackerDB.warningSeconds=DoTTrackerDB.warningSeconds or {}; DoTTrackerDB.warningSeconds[key]=v; changed()
   end}
  end
  for i=1,#D.defaultOrder,2 do
   _,h=W:DualRow(parent,y,warningSlider(D.defaultOrder[i]),warningSlider(D.defaultOrder[i+1])); y=y-h
  end
  _,h=W:SectionHeader(parent,L("ZAUBER","SPELLS"),y); y=y-h
  local function spellCfg(s)
   if not s then return e.BlankRowCfg() end
   local key=s[1]
   return {type="toggle",text=(C_Spell.GetSpellName(s[2][1]) or key)..(D.IsLearned(s) and "" or L(" (nicht erlernt)"," (not learned)")),getValue=function() return DoTTrackerDB.spells[key] end,setValue=function(v) DoTTrackerDB.spells[key]=v; changed() end}
  end
  for i=1,#D.spells,2 do
   _,h=W:DualRow(parent,y,spellCfg(D.spells[i]),spellCfg(D.spells[i+1])); y=y-h
  end
  _,h=W:SectionHeader(parent,L("ZUSÄTZLICHE GEGNERQUELLEN","ADDITIONAL ENEMY SOURCES"),y); y=y-h
  local function source(key,label)
   return {type="toggle",text=label,getValue=function() return (DoTTrackerDB.sources or {})[key] or false end,setValue=function(v)
    DoTTrackerDB.sources=DoTTrackerDB.sources or {}; DoTTrackerDB.sources[key]=v; changed()
   end}
  end
  _,h=W:DualRow(parent,y,source("petTargets",L("Begleiterziel","Pet target")),source("partyTargets",L("Gruppenziele","Party targets"))); y=y-h
  _,h=W:DualRow(parent,y,source("raidTargets",L("Raidziele","Raid targets")),source("mouseTarget","Mouseover")); y=y-h
  _,h=W:DualRow(parent,y,source("indirectTargets",L("Ziel des Ziels / Fokusziels","Target of target / focus")),e.BlankRowCfg()); y=y-h
  return math.abs(y)
 end,onModuleLeave=function() D.TogglePreview(false) end}}})
 if ok and e.MakeUnlockElement and e.RegisterUnlockElements then
  e:RegisterUnlockElements({e.MakeUnlockElement({key="DoTTracker_Main",label="DoTTracker",group="DoTTracker",order=1,getFrame=function() return D.root end,getSize=function() local _,_,w,h,scale=D.Layout(preview:IsShown()); return w*scale,h*scale end,savePos=function(_,point,relPoint,x,y) D.root:ClearAllPoints(); D.root:SetPoint(point,UIParent,relPoint,x,y); D.SaveAnchor(); D.ApplyPosition() end,loadPos=function() return DoTTrackerDB.position end,clearPos=function() DoTTrackerDB.position=nil end,applyPos=function() D.ApplyPosition() end,noInitHook=true,noSpecLayout=true,elementOptions={module=e.GetPluginModuleKey("DoTTracker","General"),page=general}})},"DoTTracker")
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
