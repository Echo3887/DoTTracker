local _, D = ...
D.spells = {
{"corruption",{172,6222,6223,7648,11671,11672,25311},136118,{.57,.32,.68},true},
{"agony",{980,1014,6217,11711,11712,11713},136139,{.66,.28,.32},true},
{"siphon",{18265,18879,18880,18881},136188,{.32,.66,.44},true},
{"immolate",{348,707,1094,2941,11665,11667,11668,25309},135817,{.88,.41,.17},false},
{"doom",{603},136122,{.62,.42,.72},false},
{"brand",{1293696},4226151,{.75,.32,.27},false},
{"havoc",{1225228,1324473},460695,{.51,.48,.77},false},
{"elements",{440892,1311676,1311677,1311680},615099,{.36,.57,.77},true},
{"recklessness",{704,7658,7659,11717},136225,{.7,.39,.29},false},
{"weakness",{702,1108,6205,7646,11707,11708},136138,{.55,.38,.65},false},
{"tongues",{1714,11719},136140,{.56,.39,.67},false},
{"exhaustion",{18223},136162,{.63,.5,.28},false},
}

local groups={elements="curse",recklessness="curse",weakness="curse",tongues="curse",exhaustion="curse",agony="bane",doom="bane",havoc="bane"}
local colors={curse={.36,.57,.77},bane={.66,.28,.32}}
function D.IsLearned(s)
 local check=C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook
 if not check then return true end
 for _,id in ipairs(s[2]) do
  local ok,known=pcall(check,id,Enum.SpellBookSpellBank.Player,true)
  if not ok or issecretvalue(known) then return true end
  if known then return true end
 end
 return false
end
function D.GetRows()
 local rows,merged={},{}
 for _,s in ipairs(D.spells) do
  if DoTTrackerDB.spells[s[1]] and D.IsLearned(s) then
   local key=groups[s[1]]
   if key then
    local group=merged[key]
    if not group then
     group={key,{},s[3],colors[key],true,members={}}
     merged[key]=group
     rows[#rows+1]=group
    end
    group.members[#group.members+1]=s
    for _,id in ipairs(s[2]) do group[2][#group[2]+1]=id end
   else rows[#rows+1]=s end
  end
 end
 return rows
end
