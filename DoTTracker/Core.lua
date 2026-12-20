local _, D = ...
local event = CreateFrame("Frame")
local slots, order, log = {}, {"target","focus"}, {}
for i=1,5 do table.insert(order,"boss"..i) end
for i=1,40 do table.insert(order,"nameplate"..i) end
local function public(v) return not issecretvalue(v) end
local function note(s)
 if not DoTTrackerDB.debug then return end
 log[#log+1]=s
 if #log>100 then table.remove(log,1) end
 print("DTT: "..s)
end
local function exists(u)
 local v=UnitExists(u)
 if not public(v) or v~=true then return false end
 local attack=UnitCanAttack("player",u)
 return public(attack) and attack==true
end
local function engaged(u)
 local combat=UnitAffectingCombat("player")
 if public(combat) and combat then
  local fighting=UnitAffectingCombat(u)
  local threat=UnitThreatSituation("player",u)
  if public(threat) and threat~=nil then return true end
  if u=="target" or u=="focus" or u:match("^boss%d+$") then
   if public(fighting) and fighting then return true end
  end
 end
 local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,u,1,"HARMFUL|PLAYER")
 return ok and public(a) and a~=nil
end
local function same(a,b)
 if not C_Secrets.CanCompareUnitTokens(a,b) or C_Secrets.ShouldUnitComparisonBeSecret(a,b) then return false end
 local v=UnitIsUnit(a,b)
 return public(v) and v==true
end
local root=CreateFrame("Frame",nil,UIParent)
root:SetSize(300,20)
root:SetPoint("CENTER",UIParent,"CENTER",350,0)
D.root=root
root:SetClampedToScreen(true)
local liveRows,liveAppearance
function D.Layout(preview)
 local width,bh,spacing,gap,fs
 if not preview and liveAppearance then width,bh,spacing,gap,fs=unpack(liveAppearance) else width,bh,spacing,gap,fs=D.Appearance() end
 local header=math.max(bh,fs+5)
 local h=header+gap+(preview and #D.GetRows() or liveRows or #D.GetRows())*(bh+spacing)
 local count=DoTTrackerDB.maxUnits
 local right=count-4
 local secondary=right>0 and 4/right or 1
 local w=right>0 and width+12+width*secondary or width
 local height=4*h-gap
 local scale=math.min(1,math.max(1,UIParent:GetWidth()-40)/w,math.max(1,UIParent:GetHeight()-40)/height)
 return 4,h,w,height,scale,secondary,width,bh,spacing,gap,header
end
function D.Place(host,index,parent,h,secondary,width)
 local scale=index<=4 and 1 or secondary
 local x=index<=4 and 0 or width+12
 local y=index<=4 and (index-1)*h or (index-5)*h*scale
 host:SetScale(scale)
 host:ClearAllPoints()
 host:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",x/scale,y/scale)
end
function D.ApplyLayout(preview)
 if InCombatLockdown() then return end
 local _,_,w,height,scale=D.Layout(preview)
 root:SetSize(w,height); root:SetScale(scale)
 if DoTTrackerDB.position and DoTTrackerDB.position.point=="BOTTOMLEFT" and DoTTrackerDB.position.relPoint=="BOTTOMLEFT" then D.ApplyPosition() end
end
function D.SaveAnchor()
 local x,y=root:GetLeft(),root:GetBottom()
 if not x or not y then return end
 local ratio=root:GetEffectiveScale()/UIParent:GetEffectiveScale()
 DoTTrackerDB.position={point="BOTTOMLEFT",relPoint="BOTTOMLEFT",x=x*ratio,y=y*ratio}
end
function D.ApplyPosition()
 if InCombatLockdown() then return end
 local p=DoTTrackerDB.position
 if p and (p.point~="BOTTOMLEFT" or p.relPoint~="BOTTOMLEFT") then
  root:ClearAllPoints(); root:SetPoint(p.point,UIParent,p.relPoint,p.x,p.y)
  D.SaveAnchor(); p=DoTTrackerDB.position
 end
 p=p or {point="BOTTOMLEFT",relPoint="BOTTOMLEFT",x=UIParent:GetWidth()/2+100,y=math.max(20,UIParent:GetHeight()/2-250)}
 local ratio=root:GetEffectiveScale()/UIParent:GetEffectiveScale()
 root:ClearAllPoints(); root:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",p.x/ratio,p.y/ratio)
end
function D.Font(fs,size)
 local e=EllesmereUI
 local path=STANDARD_TEXT_FONT
 if e and e.GetFontPath then
  local ok,p=pcall(e.GetFontPath,"unitFrames")
  if ok and type(p)=="string" then path=p end
 end
 if not fs:SetFont(path,size,"OUTLINE") then fs:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE") end
end
function D.Texture(name)
 local lsm=LibStub and LibStub("LibSharedMedia-3.0",true)
 return name~="Default" and lsm and lsm:Fetch("statusbar",name,true) or "Interface\\TargetingFrame\\UI-StatusBar"
end
local function build(u)
 local width,bh,spacing,gap,fs,texture=unpack(liveAppearance)
 local header=math.max(bh,fs+5)
 local host=CreateFrame("Frame",nil,root,"DisableUntrustedLayoutScriptsTemplate")
 host:SetSize(width,bh)
 local name=host:CreateFontString(nil,"OVERLAY")
 D.Font(name,fs); name:SetPoint("TOPLEFT")
 local containers={}
 local y=0
 for _,s in ipairs(D.GetRows()) do
  do
   local offset=y
   local spellSet={}
   for _,id in ipairs(s[2]) do spellSet[id]=true end
   local row=CreateFrame("Frame",nil,host,"DisableUntrustedLayoutScriptsTemplate")
   row:SetFrameLevel(host:GetFrameLevel()+1); row:SetSize(width,bh); row:SetPoint("TOPLEFT",host,"TOPLEFT",0,-header-offset)
   local bg=row:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(.12,.12,.12,1)
   local icon=row:CreateTexture(nil,"ARTWORK"); icon:SetSize(bh,bh); icon:SetPoint("LEFT"); icon:SetTexture(s[3]); icon:SetDesaturated(true)
   local label=row:CreateFontString(nil,"OVERLAY"); D.Font(label,fs); label:SetPoint("LEFT",bh+4,0); label:SetText(s.members and (s[1]=="bane" and (GetLocale()=="deDE" and "Omen" or "Bane") or (GetLocale()=="deDE" and "Fluch" or "Curse")) or C_Spell.GetSpellName(s[2][1]) or s[1])
   local unknown=row:CreateFontString(nil,"OVERLAY"); D.Font(unknown,fs); unknown:SetPoint("RIGHT",-4,0); unknown:SetText("—")
   local c=CreateFrame("AuraContainer",nil,host,"CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
   c:SetPoint("TOPLEFT",host,"TOPLEFT",0,-header-offset)
   c:SetFrameLevel(host:GetFrameLevel()+5)
   c:SetEnabled(false)
   c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
   c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Vertical)
   c:SetFlowLayoutAnchorPoint("TOPLEFT")
   c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
   c:SetFlowLayoutPadding(0,0,0,0)
   c:SetUnit(u)
   c:AddAuraGroup(s[1],"HARMFUL|PLAYER",{maxFrameCount=1,candidateFilters={includeSpellIDs=spellSet},layout={elementWidth=width,elementHeight=bh,elementSpacing=0,groupSpacing=0,layoutIndex=1},initializeFrame=function(button)
    button:SetSize(width,bh)
    local art=button:CreateTexture(nil,"ARTWORK"); art:SetSize(bh,bh); art:SetPoint("LEFT")
    local bar=CreateFrame("StatusBar",nil,button,"DisableUntrustedLayoutScriptsTemplate"); bar:SetPoint("TOPLEFT",bh,0); bar:SetPoint("BOTTOMRIGHT"); bar:SetStatusBarTexture(D.Texture(texture)); bar:SetStatusBarColor(unpack(s[4]))
    local text=bar:CreateFontString(nil,"OVERLAY"); D.Font(text,fs); text:SetPoint("RIGHT",-4,0)
    local title=bar:CreateFontString(nil,"OVERLAY"); D.Font(title,fs); title:SetPoint("LEFT",4,0); title:SetText(C_Spell.GetSpellName(s[2][1]) or s[1])
    local count=bar:CreateFontString(nil,"OVERLAY"); D.Font(count,fs); count:SetPoint("RIGHT",text,"LEFT",-8,0)
    if s.members then button:SetSpellName(title) end
    button:SetIcon(art); button:SetDurationBar(bar,{direction=Enum.StatusBarTimerDirection.RemainingTime}); button:SetDurationText(text); button:SetApplicationCount(count)
   end})
   c:SetEnabled(true); containers[#containers+1]=c
   y=y+bh+spacing
  end
 end
 host:SetHeight(header+y); host:Hide()
 return {host=host,name=name,containers=containers,height=header+y}
end
local function refresh()
 if not DoTTrackerDB then return end
 local seen={}
 local per,h,_,_,_,secondary,width=D.Layout()
 for _,u in ipairs(order) do
  local s=slots[u]
  local show=exists(u) and engaged(u) and #seen<DoTTrackerDB.maxUnits
  if show then for _,a in ipairs(seen) do if same(a,u) then show=false; break end end end
  if show and not s and not InCombatLockdown() then
   local ok,result=pcall(build,u)
   if ok then s=result; slots[u]=s else note("build "..u.." failed"); print("DTT build error:",result); return end
  end
  if s then
   if show then
    seen[#seen+1]=u
    D.Place(s.host,#seen,root,h,secondary,width)
    s.name:SetText(UnitName(u)); s.host:Show();
    if not s.visible then for _,c in ipairs(s.containers) do if c.UpdateAllAuras then c:UpdateAllAuras() end end end
    s.visible=true

   else s.host:Hide(); s.visible=false end
  end
 end
end
local queued=false
D.RefreshLayout=function() D.ApplyLayout(); refresh() end
local function queue()
 if queued then return end
 queued=true; C_Timer.After(0,function() queued=false; refresh() end)
end
event:SetScript("OnEvent",function(self,e,arg)
 if e=="ADDON_LOADED" then
  if arg~="DoTTracker" then return end
  DoTTrackerDB=DoTTrackerDB or {}; local db=DoTTrackerDB
  db.spells=db.spells or {}; db.maxUnits=db.maxUnits or 8
  for _,s in ipairs(D.spells) do if db.spells[s[1]]==nil then db.spells[s[1]]=s[5] end end
  if db.maxUnits~=4 and db.maxUnits~=8 and db.maxUnits~=12 and db.maxUnits~=16 then db.maxUnits=8 end
  liveRows=#D.GetRows()
  liveAppearance={D.Appearance()}
  D.ApplyLayout(); D.ApplyPosition()
  self:UnregisterEvent(e)
  if select(2,UnitClass("player"))~="WARLOCK" then return end
  for _,ev in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","INSTANCE_ENCOUNTER_ENGAGE_UNIT","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","UNIT_AURA","UNIT_THREAT_LIST_UPDATE","UNIT_FACTION","UNIT_FLAGS"}) do self:RegisterEvent(ev) end
  -- Preallocate outside combat; never create restricted containers in combat.
  for _,u in ipairs(order) do
   local ok,s=pcall(build,u)
   if not ok then print("DTT initialization failed:",s); break end
   slots[u]=s
  end
 end
 if e=="PLAYER_REGEN_ENABLED" or e=="PLAYER_ENTERING_WORLD" then D.ApplyLayout() end
 queue()
end)
SLASH_DOTTRACKER1="/dtt"
SLASH_DOTTRACKER2="/dottracker"
SlashCmdList["DOTTRACKER"]=function(msg)
 DoTTrackerDB=DoTTrackerDB or {}
 print("DoTTracker 0.2.7-alpha")
 if msg=="debug on" then DoTTrackerDB.debug=true; note("debug enabled")
 elseif msg=="debug off" then DoTTrackerDB.debug=false
 elseif msg=="debug auras" then
  for i=1,40 do
   local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,"target",i,"HARMFUL|PLAYER")
   if not ok then print("DTT aura access error:",public(a) and tostring(a) or "SECRET"); break end
   if not public(a) then print("DTT aura secret"); break end
   if not a then break end
   local id=a.spellId; print("DTT aura",i,public(id) and tostring(id) or "SECRET")
  end
 elseif msg=="debug units" then for _,u in ipairs(order) do local v=UnitExists(u); print(u,public(v) and tostring(v) or "SECRET") end
 elseif msg=="preview" and D.TogglePreview then D.TogglePreview()
 elseif msg=="" and D.OpenSettings then D.OpenSettings()
 else print("DTT: /dtt preview | debug on | debug off | debug units | debug auras") end
end

event:RegisterEvent("ADDON_LOADED")
print("DoTTracker 0.2.7-alpha loaded; /dottracker")
