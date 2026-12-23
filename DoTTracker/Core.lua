local _, D = ...
local event = CreateFrame("Frame")
local slots, order, log = {}, {"target","focus"}, {}
local nativePool={}
local perf={events=0,ignored=0,refreshes=0,anchors=0,auraQueries=0,ms=0,peak=0}
local tracked={}
local measure=false
for i=1,5 do table.insert(order,"boss"..i) end
for i=1,40 do table.insert(order,"nameplate"..i) end
local extra={}
local function add(u,key) order[#order+1]=u; extra[u]=key end
add("pettarget","petTargets")
for i=1,4 do add("party"..i.."target","partyTargets") end
for i=1,40 do add("raid"..i.."target","raidTargets") end
add("mouseover","mouseTarget")
add("targettarget","indirectTargets"); add("focustarget","indirectTargets")
for _,u in ipairs(order) do tracked[u]=true end
local function enabled(u)
 local key=extra[u]
 if not key then return true end
 if not (DoTTrackerDB.sources or {})[key] then return false end
 if key=="raidTargets" then return IsInRaid() end
 if key=="partyTargets" then return IsInGroup() and not IsInRaid() end
 return true
end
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
  if u=="target" or u=="focus" or u=="pettarget" or u:match("^boss%d+$") then
   if public(fighting) and fighting then return true end
  end
 end
 if C_Secrets.ShouldAurasBeSecret() then return false end
 if measure then perf.auraQueries=perf.auraQueries+1 end
 local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,u,1,"HARMFUL|PLAYER")
 return ok and public(a) and a~=nil
end
local function same(a,b)
 if not C_Secrets.CanCompareUnitTokens(a,b) or C_Secrets.ShouldUnitComparisonBeSecret(a,b) then return false end
 local v=UnitIsUnit(a,b)
 return public(v) and v==true
end
local function distinct(a,b)
 if C_Secrets.CanCompareUnitTokens(a,b) and not C_Secrets.ShouldUnitComparisonBeSecret(a,b) then
  local v=UnitIsUnit(a,b)
  if public(v) then return not v end
 end
 if not C_Secrets.ShouldUnitIdentityBeSecret(a) and not C_Secrets.ShouldUnitIdentityBeSecret(b) then
  local x,y=UnitGUID(a),UnitGUID(b)
  if public(x) and public(y) and x and y then return x~=y end
 end
 return false
end
local root=CreateFrame("Frame",nil,UIParent)
root:SetSize(300,20)
root:SetPoint("CENTER",UIParent,"CENTER",350,0)
D.root=root
root:SetClampedToScreen(true)
local liveRows,liveAppearance,liveEffects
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
function D.Style(key,default)
 local v=(DoTTrackerDB.appearance or {})[key]
 if v==nil then return default end
 return v
end
D.warningDefaults={corruption=3,bane=3,siphon=3,immolate=3,brand=2,curse=5}
function D.WarningSeconds(key)
 return (DoTTrackerDB.warningSeconds or {})[key] or D.warningDefaults[key] or 3
end
function D.WarningOptions(key)
 local seconds=D.WarningSeconds(key)
 if not D.Style("warningEnabled",true) or seconds<=0 then return nil end
 if not C_CurveUtil or not C_CurveUtil.CreateColorCurve or not Enum.DurationTextBindingProperty then return nil end
 local curve=C_CurveUtil.CreateColorCurve()
 local warn=CreateColor(unpack(D.Style("warningColor",{1,.27,.27,1})))
 local normal=CreateColor(unpack(D.Style("textColor",{1,1,1,1})))
 curve:AddPoint(0,warn)
 curve:AddPoint(seconds,warn)
 curve:AddPoint(seconds+.01,normal)
 curve:AddPoint(86400,normal)
 return {textColor={curve=curve,property=Enum.DurationTextBindingProperty.RemainingDuration}}
end
function D.Font(fs,size,kind)
 local e=EllesmereUI
 local path=STANDARD_TEXT_FONT
 local choice=D.Style("font","EUI")
 local lsm=LibStub and LibStub("LibSharedMedia-3.0",true)
 if choice=="EUI" and e and e.GetFontPath then
  local ok,p=pcall(e.GetFontPath)
  if ok and type(p)=="string" then path=p end
 elseif choice~="EUI" and choice~="Blizzard" and lsm then path=lsm:Fetch("font",choice,true) or path end
 local flags=D.Style("outline","OUTLINE")
 if flags=="NONE" then flags="" end
 if not fs:SetFont(path,size,flags) then fs:SetFont(STANDARD_TEXT_FONT,size,flags) end
 local shadow=D.Style("shadow",false)
 fs:SetShadowColor(0,0,0,shadow and 1 or 0); fs:SetShadowOffset(1,-1)
 fs:SetTextColor(unpack(D.Style(kind or "textColor",{1,1,1,1})))
end
function D.Decorate(frame,missing)
 if not frame.dttBackground then
  frame.dttBackground=frame:CreateTexture(nil,"BACKGROUND"); frame.dttBackground:SetAllPoints()
  frame.dttEdges={}
  for i=1,4 do frame.dttEdges[i]=frame:CreateTexture(nil,"OVERLAY",nil,7) end
 end
 frame.dttBackground:SetColorTexture(unpack(D.Style(missing and "missingColor" or "backgroundColor",missing and {.12,.12,.12,1} or {.12,.12,.12,1})))
 local t=D.Style("borderSize",1)
 local edges=frame.dttEdges
 for _,edge in ipairs(edges) do edge:ClearAllPoints(); edge:SetColorTexture(unpack(D.Style("borderColor",{0,0,0,1}))); edge:SetShown(t>0) end
 edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(math.max(1,t))
 edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(math.max(1,t))
 edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(math.max(1,t))
 edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(math.max(1,t))
end
function D.Texture(name)
 local lsm=LibStub and LibStub("LibSharedMedia-3.0",true)
 return name~="Default" and lsm and lsm:Fetch("statusbar",name,true) or "Interface\\TargetingFrame\\UI-StatusBar"
end
local styleReloadRequired=false
local function build(u,old)
 local width,bh,spacing,gap,fs,texture=unpack(liveAppearance)
 local header=math.max(bh,fs+5)
 local host=old and old.host or CreateFrame("Frame",nil,root,"DisableUntrustedLayoutScriptsTemplate")
 host:SetSize(width,bh)
 local name=old and old.name or host:CreateFontString(nil,"OVERLAY")
 D.Font(name,fs,"nameColor"); name:SetPoint("TOPLEFT")
 local containers={}
 local pool=old and old.pool or {}
 local rows=old and old.rows or {}
 for _,entry in pairs(pool) do entry.c:SetEnabled(false); entry.c:Hide() end
 for _,row in pairs(rows) do row:Hide() end
 local y=0
 for _,s in ipairs(liveEffects) do
  do
   local offset=y
   local row=rows[s[1]] or CreateFrame("Frame",nil,host,"DisableUntrustedLayoutScriptsTemplate")
   rows[s[1]]=row; row:ClearAllPoints(); row:Show()
   row:SetFrameLevel(host:GetFrameLevel()+1); row:SetSize(width,bh); row:SetPoint("TOPLEFT",host,"TOPLEFT",0,-header-offset)
   D.Decorate(row,true)
   local icon=row.icon or row:CreateTexture(nil,"ARTWORK"); row.icon=icon; icon:SetSize(bh,bh); icon:SetPoint("LEFT"); icon:SetTexture(s[3]); icon:SetDesaturated(D.Style("missingDesaturate",true)); icon:SetAlpha(D.Style("missingIconAlpha",1))
   local label=row.label or row:CreateFontString(nil,"OVERLAY"); row.label=label; label:ClearAllPoints(); D.Font(label,fs,"missingTextColor"); label:SetPoint("LEFT",bh+4,0); label:SetText(s.members and (s[1]=="bane" and (GetLocale()=="deDE" and "Omen" or "Bane") or (GetLocale()=="deDE" and "Fluch" or "Curse")) or C_Spell.GetSpellName(s[2][1]) or s[1])
   local unknown=row.unknown or row:CreateFontString(nil,"OVERLAY"); row.unknown=unknown; D.Font(unknown,fs,"missingTextColor"); unknown:SetPoint("RIGHT",-4,0); unknown:SetText(D.Style("missingMarker",true) and "—" or "")
   for _,member in ipairs(s.members or {s}) do
   local spellSet={}
   for _,id in ipairs(member[2]) do spellSet[id]=true end
   local memberColor=D.MemberColor(member,s)
   local entry=pool[member[1]]
   local c=entry and entry.c or CreateFrame("AuraContainer",nil,host,"CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
   c:ClearAllPoints()
   c:SetPoint("TOPLEFT",host,"TOPLEFT",0,-header-offset)
   c:SetFrameLevel(host:GetFrameLevel()+5)
   c:SetEnabled(false)
   if not entry then
   entry={c=c}; pool[member[1]]=entry
   c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
   c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Vertical)
   c:SetFlowLayoutAnchorPoint("TOPLEFT")
   c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
   c:SetFlowLayoutPadding(0,0,0,0)
   c:SetUnit(u)
   c:AddAuraGroup(member[1],"HARMFUL|PLAYER",{maxFrameCount=1,candidateFilters={includeSpellIDs=spellSet},layout={elementWidth=width,elementHeight=bh,elementSpacing=0,groupSpacing=0,layoutIndex=1},initializeFrame=function(button)
    button:SetSize(width,bh); D.Decorate(button,false)
    local art=button:CreateTexture(nil,"ARTWORK"); art:SetSize(bh,bh); art:SetPoint("LEFT")
    local bar=CreateFrame("StatusBar",nil,button,"DisableUntrustedLayoutScriptsTemplate"); bar:SetPoint("TOPLEFT",bh,0); bar:SetPoint("BOTTOMRIGHT"); bar:SetStatusBarTexture(D.Texture(texture)); bar:SetStatusBarColor(unpack(memberColor))
    local text=bar:CreateFontString(nil,"OVERLAY"); D.Font(text,fs); text:SetPoint("RIGHT",-4,0)
    local title=bar:CreateFontString(nil,"OVERLAY"); D.Font(title,fs); title:SetPoint("LEFT",4,0); title:SetText(C_Spell.GetSpellName(member[2][1]) or member[1])
    local count=bar:CreateFontString(nil,"OVERLAY"); D.Font(count,fs); count:SetPoint("RIGHT",text,"LEFT",-8,0)
    entry.button=button; entry.art=art; entry.bar=bar; entry.text=text; entry.title=title; entry.count=count
    if s.members then button:SetSpellName(title) end
    button:SetIcon(art); button:SetDurationBar(bar,{direction=Enum.StatusBarTimerDirection.RemainingTime}); button:SetDurationText(text,D.WarningOptions(s[1])); button:SetApplicationCount(count)
   end})
   else
    c:SetAuraGroupLayout(member[1],{elementWidth=width,elementHeight=bh,elementSpacing=0,groupSpacing=0,layoutIndex=1})
    local b=entry.button
    if b and not b:IsForbidden() then
     b:SetSize(width,bh); D.Decorate(b,false); entry.art:SetSize(bh,bh)
     entry.bar:ClearAllPoints(); entry.bar:SetPoint("TOPLEFT",bh,0); entry.bar:SetPoint("BOTTOMRIGHT"); entry.bar:SetStatusBarTexture(D.Texture(texture)); entry.bar:SetStatusBarColor(unpack(memberColor))
     D.Font(entry.text,fs); D.Font(entry.title,fs); D.Font(entry.count,fs)
     b:SetDurationText(entry.text,D.WarningOptions(s[1]))
    elseif b then styleReloadRequired=true end
   end
   c:Show(); c:SetEnabled(true); containers[#containers+1]=c
   end
   y=y+bh+spacing
  end
 end
 host:SetHeight(header+y); host:Hide()
 return {host=host,name=name,containers=containers,height=header+y,pool=pool,rows=rows}
end
-- Allocate only outside combat; retain high-water capacity until reload.
local function preparePool()
 if InCombatLockdown() then return false end
 for _,slot in ipairs(nativePool) do
  slot.host:Hide(); slot.visible=false; slot.unit=nil
  for _,c in ipairs(slot.containers) do c:SetUnit("player") end
 end
 wipe(slots)
 styleReloadRequired=false
 for i=1,math.max(#nativePool,DoTTrackerDB.maxUnits) do
  local ok,slot=pcall(build,"player",nativePool[i])
  if not ok then print("DTT pool error:",slot); return false end
  nativePool[i]=slot
 end
 if styleReloadRequired then print("DTT: Some protected aura styles require /reload.") end
 return true
end
local dirty={}
local registry={}
local function guid(u)
 if C_Secrets.ShouldUnitIdentityBeSecret(u) then return nil end
 local ok,g=pcall(UnitGUID,u)
 if ok and public(g) and type(g)=="string" then return g end
end
local casts={}
-- Provisional rank-specific durations; unknown Forever ranks are recorded without a timer.
local durations={[172]=12,[6222]=15,[6223]=18,[7648]=18,[11671]=18,[11672]=18,[25311]=18,
 [980]=24,[1014]=24,[6217]=24,[11711]=24,[11712]=24,[11713]=24,
 [18265]=30,[18879]=30,[18880]=30,[18881]=30,
 [348]=15,[707]=15,[1094]=15,[2941]=15,[11665]=15,[11667]=15,[11668]=15,[25309]=15,
 [603]=60,[1311680]=300}
local spellKeys={}
local timerGroups={agony="bane",doom="bane",havoc="bane",elements="curse",recklessness="curse",weakness="curse",tongues="curse",exhaustion="curse"}
for _,spell in ipairs(D.spells) do
 for _,id in ipairs(spell[2]) do spellKeys[id]=spell[1] end
end
local function castEvent(e,unit,a,b,c)
 if not public(unit) or unit~="player" then return end
 if e=="UNIT_SPELLCAST_SENT" then
  local name,cast,id=a,b,c
  if not public(cast) or type(cast)~="string" or not public(id) or not spellKeys[id] then return end
  if not public(name) or type(name)~="string" or not exists("target") then return end
  local targetName=UnitName("target")
  if not public(targetName) or name~=targetName then return end
  local g=guid("target")
  if not g then return end
  -- Reject ambiguous same-name mouseover/focus targets.
  for _,u in ipairs({"mouseover","focus"}) do
   if exists(u) then
    local n=UnitName(u)
    if not public(n) or (n==name and guid(u)~=g) then return end
   end
  end
  casts[cast]={guid=g,id=id,name=targetName,at=GetTime()}
  return
 end
 local cast,id=a,b
 if not public(cast) or type(cast)~="string" then return end
 local rec=casts[cast]; casts[cast]=nil
 if e~="UNIT_SPELLCAST_SUCCEEDED" or not rec or not public(id) or id~=rec.id or GetTime()-rec.at>30 then return end
 local key=spellKeys[id]
 local entry=registry[rec.guid] or {}; registry[rec.guid]=entry
 entry.name=rec.name
 entry.timers=entry.timers or {}
 local group=timerGroups[key] or key
 entry.timers[group]={id=id,key=key,started=GetTime(),duration=durations[id]}
end
local fallback={}
local function buildFallback()
 local width,bh,spacing,gap,fs,texture=unpack(liveAppearance)
 local header=math.max(bh,fs+5)
 for i=1,16 do
  local slot=fallback[i]
  if not slot then
   local host=CreateFrame("Frame",nil,root,"DisableUntrustedLayoutScriptsTemplate")
   slot={host=host,name=host:CreateFontString(nil,"OVERLAY"),rows={}}
   fallback[i]=slot
  end
  slot.host:Hide(); slot.host:SetSize(width,header+#liveEffects*(bh+spacing))
  D.Font(slot.name,fs,"nameColor"); slot.name:SetPoint("TOPLEFT")
  for _,row in pairs(slot.rows) do row:Hide() end
  for j,effect in ipairs(liveEffects) do
   local key=effect[1]
   local row=slot.rows[key]
   if not row then
    row=CreateFrame("Frame",nil,slot.host,"DisableUntrustedLayoutScriptsTemplate")
    row.icon=row:CreateTexture(nil,"ARTWORK")
    row.bar=CreateFrame("StatusBar",nil,row,"DisableUntrustedLayoutScriptsTemplate")
    row.label=row.bar:CreateFontString(nil,"OVERLAY")
    row.time=row.bar:CreateFontString(nil,"OVERLAY")
    slot.rows[key]=row
   end
   row:ClearAllPoints(); row:SetPoint("TOPLEFT",slot.host,"TOPLEFT",0,-header-(j-1)*(bh+spacing)); row:SetSize(width,bh)
   D.Decorate(row,true)
   row.icon:SetSize(bh,bh); row.icon:SetPoint("LEFT")
   row.bar:ClearAllPoints(); row.bar:SetPoint("TOPLEFT",bh,0); row.bar:SetPoint("BOTTOMRIGHT"); row.bar:SetStatusBarTexture(D.Texture(texture))
   D.Font(row.label,fs); row.label:SetPoint("LEFT",4,0)
   D.Font(row.time,fs); row.time:SetPoint("RIGHT",-4,0); row.time:SetTextColor(1,.62,.21)
  end
 end
end
local nativeCount=0
local function updateFallback()
 if not DoTTrackerDB or not liveEffects then return end
 local now=GetTime()
 local candidates={}
 for g,entry in pairs(registry) do
  local active=false
  for key,t in pairs(entry.timers or {}) do
   if t.duration and now>=t.started+t.duration then entry.timers[key]=nil end
  end
  for _,effect in ipairs(liveEffects) do
   local t=entry.timers and entry.timers[effect[1]]
   if t and t.duration then active=true end
  end
  if not entry.unit and active then candidates[#candidates+1]={g=g,entry=entry} end
  if not entry.unit and entry.timers and not next(entry.timers) then registry[g]=nil end
 end
 table.sort(candidates,function(a,b) return a.g<b.g end)
 local _,h,_,_,_,secondary,width=D.Layout()
 local count=math.min(#candidates,math.max(0,DoTTrackerDB.maxUnits-nativeCount))
 for i,slot in ipairs(fallback) do
  local c=i<=count and candidates[i]
  if not c then slot.host:Hide()
  else
   local index=nativeCount+i
   if slot.index~=index or slot.h~=h or slot.secondary~=secondary or slot.width~=width then
    D.Place(slot.host,index,root,h,secondary,width)
    slot.index=index; slot.h=h; slot.secondary=secondary; slot.width=width
   end
   slot.name:SetText((c.entry.name or c.g).." ~")
   for _,effect in ipairs(liveEffects) do
    local row=slot.rows[effect[1]]
    local t=c.entry.timers[effect[1]]
    local member=effect
    if t and effect.members then
     for _,m in ipairs(effect.members) do if m[1]==t.key then member=m; break end end
    end
    local left=t and t.duration and math.max(0,t.started+t.duration-now)
    row.icon:SetTexture(member[3]); row.icon:SetDesaturated(not left and D.Style("missingDesaturate",true) or false)
    row.icon:SetAlpha(left and 1 or D.Style("missingIconAlpha",1))
    row.label:SetText(C_Spell.GetSpellName(t and t.id or member[2][1]) or member[1])
    row.bar:SetStatusBarColor(unpack(D.MemberColor(member,effect)))
    row.bar:SetMinMaxValues(0,left and t.duration or 1); row.bar:SetValue(left or 0)
    row.time:SetText(left and (left>=60 and string.format("~%d:%02d",math.floor(left/60),math.floor(left%60)) or string.format("~%.1fs",left)) or (D.Style("missingMarker",true) and "—" or ""))
    row:Show()
   end
   slot.host:Show()
  end
 end
end
local selectionReasons={}
local function refresh()
 if not DoTTrackerDB then return end
 local started=measure and debugprofilestop()
 if measure then perf.refreshes=perf.refreshes+1 end
 local combat=UnitAffectingCombat("player")
 if public(combat) and not combat then wipe(registry) end
 for cast,rec in pairs(casts) do if GetTime()-rec.at>30 then casts[cast]=nil end end
 for _,entry in pairs(registry) do entry.unit=nil end
 wipe(selectionReasons)
 local candidates,selected,seen,ids={},{},{},{}
 for _,u in ipairs(order) do
  if enabled(u) and exists(u) then
   local g=guid(u)
   local dead=UnitIsDeadOrGhost(u)
   if public(dead) and dead then
    if g then registry[g]=nil end
   else
    candidates[#candidates+1]={unit=u,guid=g}
    if g and engaged(u) then registry[g]=registry[g] or {} end
    if g and registry[g] then registry[g].unit=u end
   end
  end
 end
 local per,h,_,_,_,secondary,width=D.Layout()
 for _,candidate in ipairs(candidates) do
  local u,g=candidate.unit,candidate.guid
  local entry=g and registry[g]
  local fighting=UnitAffectingCombat(u)
  local show=(entry and (engaged(u) or (public(combat) and combat and public(fighting) and fighting))) or (not g and engaged(u))
  -- Restricted identities: use public combat state for active hostile nameplates.
  if not g and u:match("^nameplate%d+$") and public(combat) and combat and public(fighting) and fighting then show=true end
  local reason=show and "eligible" or "not engaged"
  if show and entry and not entry.unit then entry.unit=u end
  if show and #seen<math.min(DoTTrackerDB.maxUnits,#nativePool) and not (g and ids[g]) then
   for _,other in ipairs(seen) do
    if not (g and other.guid) then
     if same(other.unit,u) then show=false; reason="confirmed duplicate "..other.unit; break end
     -- Preserve conservative handling of ambiguous aliases, but never
     -- reject an active nameplate solely because comparison is restricted.
     if not u:match("^nameplate%d+$") and not distinct(other.unit,u) then
      show=false; reason="ambiguous alias "..other.unit; break
     end
    end
   end
   if show then
    seen[#seen+1]=candidate; selected[u]=candidate
    if g then ids[g]=true end
    reason="selected"
   elseif show then reason="missing slot" end
  elseif show then reason=(g and ids[g]) and "duplicate GUID" or "limit reached" end
  selectionReasons[u]=reason
 end
 -- Hide obsolete or reassigned rows before updating native aura bindings.
 for u,slot in pairs(slots) do
  local c=selected[u]
  if not c or slot.guid~=c.guid or dirty[u] then
   slot.host:Hide(); slot.visible=false
  end
  if not c then slot.unit=nil; slots[u]=nil end
 end
 for i,candidate in ipairs(seen) do
  local u,g=candidate.unit,candidate.guid
  local slot=slots[u]
  if not slot then
   for _,free in ipairs(nativePool) do
    if not free.unit then slot=free; break end
   end
   slot.host:Hide()
   slot.visible=false; slot.unit=u; slots[u]=slot
   for _,c in ipairs(slot.containers) do c:SetUnit(u) end
  end
  if slot.index~=i or slot.layoutH~=h or slot.layoutScale~=secondary or slot.layoutWidth~=width then
   D.Place(slot.host,i,root,h,secondary,width)
   slot.index=i; slot.layoutH=h; slot.layoutScale=secondary; slot.layoutWidth=width
   if measure then perf.anchors=perf.anchors+1 end
  end
  slot.name:SetText(UnitName(u))
  if not slot.visible then
   for _,c in ipairs(slot.containers) do c:UpdateAllAuras() end
   slot.host:Show()
  end
  slot.guid=g; slot.visible=true
 end
 nativeCount=#seen
 updateFallback()
 wipe(dirty)
 if started then local elapsed=debugprofilestop()-started; perf.ms=perf.ms+elapsed; perf.peak=math.max(perf.peak,elapsed) end
end
local queued=false
local pending,scheduled=false,false
local function applySettings()
 if InCombatLockdown() then pending=true; return end
 pending=false
 liveEffects=D.GetRows(); liveRows=#liveEffects; liveAppearance={D.Appearance()}
 if not preparePool() then pending=true; return end
 buildFallback()
 D.ApplyLayout(); refresh()
end
function D.RequestSettings()
 pending=true
 if scheduled or InCombatLockdown() then return end
 scheduled=true; C_Timer.After(.2,function() scheduled=false; if pending then applySettings() end end)
end
D.RefreshLayout=function() if #nativePool<DoTTrackerDB.maxUnits then D.RequestSettings() end; D.ApplyLayout(); refresh() end
local function queue()
 if queued then return end
 queued=true; C_Timer.After(0,function() queued=false; refresh() end)
end
event:SetScript("OnEvent",function(self,e,arg,...)
 if e=="UNIT_SPELLCAST_SENT" or e=="UNIT_SPELLCAST_SUCCEEDED" or e=="UNIT_SPELLCAST_FAILED" or e=="UNIT_SPELLCAST_INTERRUPTED" then castEvent(e,arg,...); queue(); return end
 if measure then perf.events=perf.events+1 end
 if e=="UNIT_AURA" or e=="UNIT_THREAT_LIST_UPDATE" or e=="UNIT_FACTION" or e=="UNIT_FLAGS" then
  if not public(arg) or not tracked[arg] or not enabled(arg) then if measure then perf.ignored=perf.ignored+1 end; return end
  if e=="UNIT_AURA" and slots[arg] and slots[arg].visible then if measure then perf.ignored=perf.ignored+1 end; return end
 end
 if e=="ADDON_LOADED" then
  if arg~="DoTTracker" then return end
  DoTTrackerDB=DoTTrackerDB or {}; local db=DoTTrackerDB
  db.spells=db.spells or {}; db.maxUnits=db.maxUnits or 8
  for _,s in ipairs(D.spells) do if db.spells[s[1]]==nil then db.spells[s[1]]=s[5] end end
  if db.maxUnits~=4 and db.maxUnits~=8 and db.maxUnits~=12 and db.maxUnits~=16 then db.maxUnits=8 end
  liveEffects=D.GetRows(); liveRows=#liveEffects
  liveAppearance={D.Appearance()}
  D.ApplyLayout(); D.ApplyPosition()
  self:UnregisterEvent(e)
  if select(2,UnitClass("player"))~="WARLOCK" then return end
  for _,ev in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","INSTANCE_ENCOUNTER_ENGAGE_UNIT","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","UNIT_AURA","UNIT_THREAT_LIST_UPDATE","UNIT_FACTION","UNIT_FLAGS","SPELLS_CHANGED","UNIT_TARGET","UPDATE_MOUSEOVER_UNIT","GROUP_ROSTER_UPDATE","UNIT_PET","UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED"}) do self:RegisterEvent(ev) end
  buildFallback()
  C_Timer.NewTicker(.2,function() if next(registry) then updateFallback() end end)
  -- Preallocate outside combat; never create restricted containers in combat.
  if not preparePool() then pending=true end
 end
 if e=="UNIT_TARGET" then
  if not public(arg) or type(arg)~="string" then return end
  local u=arg.."target"
  if not extra[u] or not enabled(u) then return end
  dirty[u]=true
 elseif e=="UPDATE_MOUSEOVER_UNIT" then
  if not enabled("mouseover") then return end
  dirty.mouseover=true
 elseif e=="PLAYER_TARGET_CHANGED" then dirty.target=true; dirty.targettarget=true
 elseif e=="PLAYER_FOCUS_CHANGED" then dirty.focus=true; dirty.focustarget=true
 elseif e=="NAME_PLATE_UNIT_ADDED" or e=="NAME_PLATE_UNIT_REMOVED" then
  if public(arg) and type(arg)=="string" then dirty[arg]=true end
 elseif e=="UNIT_PET" then dirty.pettarget=true
 elseif e=="GROUP_ROSTER_UPDATE" then
  for u in pairs(extra) do dirty[u]=true end
 end
 if e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_REGEN_ENABLED" then wipe(registry); wipe(casts) end
 if e=="SPELLS_CHANGED" then D.RequestSettings() end
 if e=="PLAYER_REGEN_ENABLED" and pending then D.RequestSettings() end
 if e=="PLAYER_REGEN_ENABLED" or e=="PLAYER_ENTERING_WORLD" then D.ApplyLayout() end
 queue()
end)
SLASH_DOTTRACKER1="/dtt"
SLASH_DOTTRACKER2="/dottracker"
SlashCmdList["DOTTRACKER"]=function(msg)
 DoTTrackerDB=DoTTrackerDB or {}
 print("DoTTracker 0.3.3.1-alpha")
 if msg=="debug on" then DoTTrackerDB.debug=true; note("debug enabled")
 elseif msg=="debug off" then DoTTrackerDB.debug=false
 elseif msg=="debug all" then
  local n,active,estimated=0,0,0
  for _,slot in ipairs(nativePool) do
   for _ in pairs(slot.pool) do n=n+1 end
   if slot.visible then active=active+1; print("DTT native",slot.unit or "unbound",slot.guid or "unknown",slot.index or 0) end
  end
  for i,slot in ipairs(fallback) do if slot.host:IsShown() then estimated=estimated+1; print("DTT fallback",i,slot.index or 0) end end
  print("DTT maxUnits",DoTTrackerDB.maxUnits,"native",active,"fallback",estimated,"containers",n,"pool",#nativePool)
  for g,entry in pairs(registry) do
   print("DTT registry",g,entry.unit or "unreachable")
   for group,t in pairs(entry.timers or {}) do
    local left=t.duration and math.max(0,t.started+t.duration-GetTime())
    print("DTT timer",g,group,t.id,left and string.format("~%.1fs / %ds",left,t.duration) or "duration unknown")
   end
  end
  for _,u in ipairs(order) do
   if enabled(u) and exists(u) then print("DTT unit",u,guid(u) or "unknown",selectionReasons[u] or "not evaluated") end
  end
  print(string.format("DTT perf: measuring=%s events=%d ignored=%d refreshes=%d anchors=%d auraQueries=%d total=%.2fms peak=%.2fms",tostring(measure),perf.events,perf.ignored,perf.refreshes,perf.anchors,perf.auraQueries,perf.ms,perf.peak))
 elseif msg=="debug performance" then
  local n,active=0,0; for _,slot in ipairs(nativePool) do for _ in pairs(slot.pool) do n=n+1 end; if slot.visible then active=active+1 end end
  print(string.format("DTT perf: events=%d ignored=%d refreshes=%d anchors=%d auraQueries=%d total=%.2fms peak=%.2fms containers=%d visible=%d",perf.events,perf.ignored,perf.refreshes,perf.anchors,perf.auraQueries,perf.ms,perf.peak,n,active))
  measure=true
 elseif msg=="debug performance reset" then
  for k in pairs(perf) do perf[k]=0 end; measure=true; print("DTT performance counters reset")
 elseif msg=="debug performance off" then measure=false; print("DTT performance counters paused")
 elseif msg=="debug auras" then
  for i=1,40 do
   local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,"target",i,"HARMFUL|PLAYER")
   if not ok then print("DTT aura access error:",public(a) and tostring(a) or "SECRET"); break end
   if not public(a) then print("DTT aura secret"); break end
   if not a then break end
   local id=a.spellId; print("DTT aura",i,public(id) and tostring(id) or "SECRET")
  end
 elseif msg=="debug timers" then
  for g,entry in pairs(registry) do
   for group,t in pairs(entry.timers or {}) do
    local left=t.duration and math.max(0,t.started+t.duration-GetTime())
    print("DTT timer",g,group,t.id,left and string.format("~%.1fs / %ds",left,t.duration) or "duration unknown")
   end
  end
 elseif msg=="debug registry" then
  for g,entry in pairs(registry) do print("DTT registry",g,entry.unit or "unreachable") end
 elseif msg=="debug units" then for _,u in ipairs(order) do local v=UnitExists(u); print(u,public(v) and tostring(v) or "SECRET") end
 elseif msg=="preview" and D.TogglePreview then D.TogglePreview()
 elseif msg=="" and D.OpenSettings then D.OpenSettings()
 else print("DTT: /dtt preview | debug on | debug off | debug units | debug auras | debug performance | debug all") end
end

event:RegisterEvent("ADDON_LOADED")
print("DoTTracker 0.3.3.1-alpha loaded; /dottracker")
