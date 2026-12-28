-- Bucksight ESP v3.34 (Rare Mutation Banner Above Name + Smart Field-Journal Rarity + Organs Removed)
local ENV_KEY = "BucksightESP_v2"
local function getEnv()
	if type(getgenv) == "function" then local ok, t = pcall(getgenv); if ok and type(t) == "table" then return t end end
	return shared or _G
end
local ENV = getEnv()
if type(ENV[ENV_KEY]) == "table" and type(ENV[ENV_KEY].Cleanup) == "function" then pcall(ENV[ENV_KEY].Cleanup); ENV[ENV_KEY] = nil end

local Players, RunService, UIS, Workspace, CS, ScriptContext, Lighting =
	game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService"),
	game:GetService("Workspace"), game:GetService("CollectionService"), game:GetService("ScriptContext"),
	game:GetService("Lighting")
local LP = Players.LocalPlayer

do
	local names = { "BucksightESP", "BucksightESP_Toggle", "BucksightESP_Clean" }
	local pg = LP and LP:FindFirstChildOfClass("PlayerGui")
	local cg = select(2, pcall(game.GetService, game, "CoreGui"))
	for _, root in ipairs({ pg, cg }) do
		if root then for _, n in ipairs(names) do local o = root:FindFirstChild(n); if o then pcall(o.Destroy, o) end end end
	end
end

local CFG = { MaxEntities = 240, Batch = 260, RareScore = 165, LegScore = 200 }
local PALETTE = {
	{ "أخضر", Color3.fromRGB(80,220,130) }, { "وردي نادر", Color3.fromRGB(255,95,225) }, { "بنفسجي", Color3.fromRGB(165,105,255) },
	{ "ذهبي", Color3.fromRGB(255,200,60) }, { "سماوي", Color3.fromRGB(70,210,255) }, { "برتقالي", Color3.fromRGB(255,145,45) }, { "أبيض", Color3.fromRGB(240,242,248) },
}
local RARITY_COL = {
	Mythic    = Color3.fromRGB(255, 80, 210),
	Legendary = Color3.fromRGB(255, 195, 50),
	Epic      = Color3.fromRGB(170, 95, 255),
	Rare      = Color3.fromRGB(65, 205, 255),
	Uncommon  = Color3.fromRGB(90, 225, 135),
	Common    = Color3.fromRGB(210, 215, 225),
}
local RARE_MUTATIONS = {
	piebald     = 5,
	leucistic   = 5,
	albino      = 6,
	melanistic  = 6,
	erythristic = 6,
	fabled      = 6,
	great       = 6,
	diamond     = 6,
}
local C = {
	bg=Color3.fromRGB(17,18,23), panel=Color3.fromRGB(27,29,37), row=Color3.fromRGB(35,38,47), input=Color3.fromRGB(22,24,30),
	accent=Color3.fromRGB(70,200,120), rare=Color3.fromRGB(215,95,220), off=Color3.fromRGB(45,48,58), red=Color3.fromRGB(220,80,80),
	txt=Color3.fromRGB(226,229,236), muted=Color3.fromRGB(140,145,155), player=Color3.fromRGB(255,90,90),
	mutBanner=Color3.fromRGB(255, 70, 205),
}
local Settings = {
	NormalEnabled=true, RareEnabled=true, UseRarityColors=true, NormalColorIdx=1, RareColorIdx=2,
	IncludePlayers=true, Fullbright=false, Box=true, Fill=false, Tracer=true, Name=true, Distance=true, Health=true,
	ShowMutationTag=true, MaxDistance=1200,
}
-- جدول مخصص لإضافة أعضاء كل حيوان لاحقاً (مثال: ["whitetail"] = { "neck", "head" })
local SpeciesOrgans = {}

local DefaultWL = { "Deer","Buck","Doe","Stag","Fawn","Rabbit","Bunny","Hare","Boar","Pig","Hog","Bear","Wolf","Fox","Coyote","Duck","Goose","Moose","Elk","Turkey","Pheasant","Quail","Squirrel","Bison","Buffalo","Sheep","Goat","Rooster","Hen","Chicken","Cow","Bull","Raccoon","Opossum","Beaver","Hawk","Eagle","Owl","Antelope","Alligator","Crocodile" }
local NPC_BAD = { "old abe","wes calloway","cole harper","ranger hollis","taxidermist","marlene price","npc" }
local EXCLUDED = { "skin","builtin","supply","hunterslodge","startarea","tree","bush","rock","grass","leaf","branch","log" }
local ANT_KW = { "antler","horn","rack","tine","point","crown","skull","headgear" }
local AGE_KW = { "age","year","old","young","juvenile","adult","mature","growth","stage","weight","score","rating","trophy","kg","mutation","rackstage" }
local RARITY_KW = {
	{6,"Mythic",{"great","fabled","go","albino","mythic","diamond","melanistic","erythristic"}},
	{5,"Legendary",{"legend","legendary","piebald","leucistic"}},
	{4,"Epic",{"epic","gold","golden"}},
	{3,"Rare",{"rare","silver","trophy","shiny","exotic"}},
}

local function mk(cls, props, parent)
	local ok, i = pcall(Instance.new, cls); if not ok or not i then return nil end
	for k, v in pairs(props or {}) do pcall(function() i[k] = v end) end
	if parent then pcall(function() i.Parent = parent end) end
	return i
end
local function corner(i, r) if i then mk("UICorner", { CornerRadius = UDim.new(0, r or 6) }, i) end end
local function copyClip(t)
	local ok = (type(setclipboard)=="function" and pcall(setclipboard,t)) or (type(toclipboard)=="function" and pcall(toclipboard,t)) or false
	pcall(print, t); return ok
end
local function hasKW(s, list) for _, k in ipairs(list) do if s:find(k,1,true) then return true end end; return false end
local function coatKey(v)
	if typeof(v) == "Color3" then return string.format("%.2f,%.2f,%.2f", v.R, v.G, v.B) end
	local r,g,b = tostring(v or ""):match("([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)")
	return (r and g and b) and string.format("%.2f,%.2f,%.2f", tonumber(r) or 0, tonumber(g) or 0, tonumber(b) or 0) or tostring(v or ""):lower()
end
local function matchRarity(txt)
	local l = tostring(txt or ""):lower()
	for _, it in ipairs(RARITY_KW) do
		for _, k in ipairs(it[3]) do
			if l:find(k,1,true) then return it[2], it[1], k end
		end
	end
	return nil, 0, nil
end
local function rankToName(rank)
	if rank >= 6 then return "Mythic"
	elseif rank == 5 then return "Legendary"
	elseif rank == 4 then return "Epic"
	elseif rank == 3 then return "Rare"
	elseif rank == 2 then return "Uncommon"
	else return "Common" end
end

local DrawingLib = (type(Drawing)=="table" and type(Drawing.new)=="function") and Drawing or nil
local ESP = {
	alive=true, conns={}, ents={}, byModel={}, WL=DefaultWL, coatCounts={}, speciesCoatCounts={},
	audit={ attrs={}, vals={}, ant=0, antMax=0, ages={}, tags=0, hps={} },
	scanRunning=false, frames=0, errLog={}, layer=nil, gui=nil, tgui=nil,
	origLight=nil, origAtmo={}, origDof={}, fbConn=nil, fbCC=nil,
}

local function ensureFBColorCorrection()
	if ESP.fbCC and ESP.fbCC.Parent then return ESP.fbCC end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Bucksight_FB_CC"
	cc.Brightness = 0.12; cc.Contrast = 0.18; cc.Saturation = 0.05
	cc.TintColor = Color3.fromRGB(255, 255, 255); cc.Enabled = true; cc.Parent = Lighting
	ESP.fbCC = cc; return cc
end
local function removeFBColorCorrection()
	if ESP.fbCC then pcall(function() ESP.fbCC:Destroy() end); ESP.fbCC = nil end
end
local function captureEffects()
	pcall(function()
		for _, o in ipairs(Lighting:GetDescendants()) do
			if o:IsA("Atmosphere") and not ESP.origAtmo[o] then ESP.origAtmo[o] = { Density = o.Density, Haze = o.Haze, Glare = o.Glare }
			elseif o:IsA("DepthOfFieldEffect") and ESP.origDof[o] == nil then ESP.origDof[o] = o.Enabled end
		end
	end)
end
local function enforceLighting()
	pcall(function()
		Lighting.ClockTime = 14; Lighting.Brightness = 2.6; Lighting.ExposureCompensation = 0.65
		Lighting.GlobalShadows = false; Lighting.Ambient = Color3.fromRGB(180, 180, 185)
		Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 185); Lighting.FogStart = 1e6; Lighting.FogEnd = 1e6
		for _, o in ipairs(Lighting:GetDescendants()) do
			if o:IsA("Atmosphere") then
				if not ESP.origAtmo[o] then ESP.origAtmo[o] = { Density = o.Density, Haze = o.Haze, Glare = o.Glare } end
				if o.Density ~= 0 then o.Density = 0 end; if o.Haze ~= 0 then o.Haze = 0 end; if o.Glare ~= 0 then o.Glare = 0 end
			elseif o:IsA("DepthOfFieldEffect") then
				if ESP.origDof[o] == nil then ESP.origDof[o] = o.Enabled end
				if o.Enabled then o.Enabled = false end
			elseif o:IsA("ColorCorrectionEffect") and o ~= ESP.fbCC and o.Brightness < -0.1 then o.Brightness = 0 end
		end
		local cc = ensureFBColorCorrection(); if cc then cc.Enabled = true end
	end)
end
local function applyFullbright(enabled)
	if enabled then
		if not ESP.origLight then
			ESP.origLight = {
				ClockTime=Lighting.ClockTime, Brightness=Lighting.Brightness, ExposureCompensation=Lighting.ExposureCompensation,
				GlobalShadows=Lighting.GlobalShadows, Ambient=Lighting.Ambient, OutdoorAmbient=Lighting.OutdoorAmbient,
				FogStart=Lighting.FogStart, FogEnd=Lighting.FogEnd, FogColor=Lighting.FogColor,
			}
		end
		captureEffects(); enforceLighting()
		if not ESP.fbConn then
			ESP.fbConn = RunService.RenderStepped:Connect(function()
				if not ESP.alive or not Settings.Fullbright then return end
				enforceLighting()
			end)
		end
	else
		if ESP.fbConn then pcall(function() ESP.fbConn:Disconnect() end); ESP.fbConn = nil end
		removeFBColorCorrection()
		if ESP.origLight then
			local o = ESP.origLight; ESP.origLight = nil
			pcall(function()
				Lighting.ClockTime=o.ClockTime; Lighting.Brightness=o.Brightness; Lighting.ExposureCompensation=o.ExposureCompensation
				Lighting.GlobalShadows=o.GlobalShadows; Lighting.Ambient=o.Ambient; Lighting.OutdoorAmbient=o.OutdoorAmbient
				Lighting.FogStart=o.FogStart; Lighting.FogEnd=o.FogEnd; Lighting.FogColor=o.FogColor
			end)
		end
		for atmo, st in pairs(ESP.origAtmo) do pcall(function() if atmo and atmo.Parent then atmo.Density=st.Density; atmo.Haze=st.Haze; atmo.Glare=st.Glare end end) end
		ESP.origAtmo = {}
		for dof, wasEnabled in pairs(ESP.origDof) do pcall(function() if dof and dof.Parent then dof.Enabled=wasEnabled end end) end
		ESP.origDof = {}
	end
end

local function bind(sig, fn)
	if not sig or not fn then return end
	local ok, c = pcall(function() return sig:Connect(function(...) if ESP.alive then pcall(fn, ...) end end) end)
	if ok and c then table.insert(ESP.conns, c) end
end
local function bindEv(inst, ev, fn) if inst then local ok, s = pcall(function() return inst[ev] end); if ok and s then bind(s, fn) end end end
local function palColor(idx) return PALETTE[math.clamp(tonumber(idx) or 1, 1, #PALETTE)][2] end
local function palName(idx) return PALETTE[math.clamp(tonumber(idx) or 1, 1, #PALETTE)][1] end

local function newPool()
	if DrawingLib then
		local function dn(t, p) local ok, d = pcall(DrawingLib.new, t); if not ok or not d then return nil end; for k,v in pairs(p or {}) do pcall(function() d[k]=v end) end; return d end
		return {
			box=dn("Square",{Filled=false,Thickness=1,Visible=false}), fill=dn("Square",{Filled=true,Transparency=0.82,Visible=false}),
			tracer=dn("Line",{Thickness=1,Visible=false}), hp=dn("Line",{Thickness=2,Visible=false}),
			mut=dn("Text",{Center=true,Outline=true,OutlineColor=Color3.new(),Size=13,Visible=false}),
			name=dn("Text",{Center=true,Outline=true,OutlineColor=Color3.new(),Size=13,Visible=false}),
			dist=dn("Text",{Center=true,Outline=true,OutlineColor=Color3.new(),Size=12,Visible=false}),
		}
	elseif ESP.layer then
		local p = {
			box=mk("Frame",{BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=3},ESP.layer),
			fill=mk("Frame",{BackgroundTransparency=0.85,BorderSizePixel=0,Visible=false,ZIndex=2},ESP.layer),
			mut=mk("TextLabel",{BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,1),Font=Enum.Font.GothamBlack,TextSize=12,TextStrokeTransparency=0.15,Visible=false,ZIndex=5},ESP.layer),
			name=mk("TextLabel",{BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,1),Font=Enum.Font.GothamBold,TextSize=11,TextStrokeTransparency=0.25,Visible=false,ZIndex=4},ESP.layer),
			dist=mk("TextLabel",{BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0),Font=Enum.Font.Gotham,TextSize=10,TextStrokeTransparency=0.25,Visible=false,ZIndex=4},ESP.layer),
			hp=mk("Frame",{BackgroundColor3=C.accent,BorderSizePixel=0,Visible=false,ZIndex=4},ESP.layer),
			tracer=mk("Frame",{BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Visible=false,ZIndex=1},ESP.layer),
		}
		if p.box then p.stroke = mk("UIStroke",{Thickness=1,Color=Color3.new(1,1,1)},p.box) end
		return p
	end
end
local function hidePool(p)
	if not p then return end
	for k, v in pairs(p) do
		if k ~= "stroke" and v then
			pcall(function()
				v.Visible = false
				if typeof(v) ~= "Instance" then
					if v.From ~= nil then v.From = Vector2.new(-9999, -9999); v.To = Vector2.new(-9999, -9999) end
					if v.Position ~= nil and typeof(v.Position) == "Vector2" then v.Position = Vector2.new(-9999, -9999) end
					if v.Size ~= nil and typeof(v.Size) == "Vector2" then v.Size = Vector2.new(0, 0) end
					if v.Radius ~= nil then v.Radius = 0 end
				end
			end)
		end
	end
end
local function delPool(p)
	if not p then return end
	for k, v in pairs(p) do p[k] = nil; if typeof(v)=="Instance" then pcall(v.Destroy,v) elseif v and v.Remove then pcall(v.Remove,v) end end
end

function ESP:HideAll() for _, e in ipairs(self.ents) do hidePool(e.pool) end end
function ESP:ResetAudit() self.coatCounts = {}; self.speciesCoatCounts = {}; self.audit = { attrs={}, vals={}, ant=0, antMax=0, ages={}, tags=0, hps={} } end
function ESP:RemoveModel(m)
	local e = self.byModel[m]; if not e then return end
	self.byModel[m] = nil
	for i=#self.ents,1,-1 do if self.ents[i]==e then table.remove(self.ents,i); break end end
	delPool(e.pool)
end
function ESP:PurgePlayers()
	local g={}; for m,e in pairs(self.byModel) do if e.player then g[#g+1]=m end end
	for _,m in ipairs(g) do self:RemoveModel(m) end
end

function ESP:ClassifyAnimal(model, deep)
	if not self.alive or not model or not model:IsA("Model") or self.byModel[model] or #self.ents>=CFG.MaxEntities then return end
	if Players:GetPlayerFromCharacter(model) or not model.Parent then return end
	local ln = model.Name:lower(); if #ln==0 or hasKW(ln,NPC_BAD) or hasKW(ln,EXCLUDED) then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local wl = false; for _, w in ipairs(self.WL) do if #w>0 and ln:find(w:lower(),1,true) then wl=true; break end end
	if not hum and not wl then return end
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"); if not root then return end

	local extMag = 0; pcall(function() local p=model:GetPivot(); if p and p.Position.Magnitude>0 then extMag=model:GetExtentsSize().Magnitude end end)
	local kl, kr, kwMatch = matchRarity(model.Name)
	local coat, speciesLabel, isBuck, scoreVal, mutStr, kgVal = "", model.Name, false, 0, "normal", 0
	local extraMutLabel = nil

	pcall(function()
		local a = model:GetAttributes()
		if type(a)=="table" then
			if a.Species ~= nil and tostring(a.Species) ~= "" then speciesLabel = tostring(a.Species) end
			if a.Buck == true then isBuck = true end
			if a.Coat~=nil then coat=coatKey(a.Coat) end
			if a.Mutation~=nil then mutStr = tostring(a.Mutation) end
			if a.Kg ~= nil then kgVal = tonumber(a.Kg) or 0 end
			if a.RackLabel ~= nil then
				local rl, rr, rm = matchRarity(a.RackLabel)
				if rr > kr then kl, kr, kwMatch = rl, rr, rm end
			end
			scoreVal = tonumber(a.Score) or 0
			if deep then for k,v in pairs(a) do local ks=tostring(k); self.audit.attrs[ks]=(self.audit.attrs[ks] or 0)+1; if hasKW(ks:lower(),AGE_KW) then local ak=ks.."="..tostring(v); self.audit.ages[ak]=(self.audit.ages[ak] or 0)+1 end end end
		end
	end)
	pcall(function()
		for _, t in ipairs(CS:GetTags(model)) do
			if deep then self.audit.tags+=1 end
			local rl,rr,rm=matchRarity(t); if rl and rr>kr then kl,kr,kwMatch=rl,rr,rm end
		end
	end)
	pcall(function()
		local desc=model:GetDescendants()
		for i=1,math.min(#desc,80) do
			local o=desc[i]; local ol=o.Name:lower()
			if deep and (o:IsA("NumberValue") or o:IsA("IntValue") or o:IsA("StringValue") or o:IsA("BoolValue")) then
				local vk=o.ClassName..":"..o.Name; self.audit.vals[vk]=(self.audit.vals[vk] or 0)+1
				if hasKW(ol,AGE_KW) then local ak=o.Name.."="..tostring(o.Value); self.audit.ages[ak]=(self.audit.ages[ak] or 0)+1 end
			elseif (o:IsA("BasePart") or o:IsA("Model")) and hasKW(ol,ANT_KW) then
				if deep then self.audit.ant+=1; if o:IsA("BasePart") and o.Size.Magnitude>self.audit.antMax then self.audit.antMax=o.Size.Magnitude end end
			end
		end
		if deep and hum then self.audit.hps[tostring(hum.MaxHealth)]=(self.audit.hps[tostring(hum.MaxHealth)] or 0)+1 end
	end)

	local ml = tostring(mutStr or "normal"):lower()
	local rareMutationTag = nil
	if ml ~= "" and ml ~= "none" and ml ~= "base" and ml ~= "normal" and ml ~= "0" then
		rareMutationTag = mutStr:upper()
	elseif kr >= 5 and kwMatch then
		rareMutationTag = kwMatch:upper()
	end

	local spL = speciesLabel:lower()
	local displayName = speciesLabel .. (isBuck and " (Buck)" or "") .. (scoreVal > 0 and (" · "..math.floor(scoreVal)) or "")
	local e = {
		model=model, root=root, hum=hum, name=displayName, species=spL,
		mutation=mutStr, rareMutationTag=rareMutationTag, score=scoreVal, kg=kgVal, kwRank=kr, reason="Common",
		rarity="Common", rank=1, extMag=extMag, coat=coat, player=false, pool=newPool(),
	}
	if #coat > 0 then
		self.coatCounts[coat] = (self.coatCounts[coat] or 0) + 1
		self.speciesCoatCounts[spL] = self.speciesCoatCounts[spL] or {}
		self.speciesCoatCounts[spL][coat] = (self.speciesCoatCounts[spL][coat] or 0) + 1
	end
	self.byModel[model]=e; table.insert(self.ents,e)
end

function ESP:Recompute()
	local spCounts = {}
	for _, e in ipairs(self.ents) do
		if not e.player then spCounts[e.species] = (spCounts[e.species] or 0) + 1 end
	end

	for _, e in ipairs(self.ents) do
		if not e.player then
			local mutL = tostring(e.mutation or "normal"):lower()
			local mutRank = RARE_MUTATIONS[mutL] or 0
			if mutRank == 0 and mutL ~= "" and mutL ~= "none" and mutL ~= "base" and mutL ~= "normal" and mutL ~= "0" then
				mutRank = 5
			end

			local rank, reason = 1, "Normal"
			if mutRank > 0 then
				rank = mutRank
				reason = "Mut:" .. e.mutation
			elseif (e.kwRank or 0) >= 5 then
				rank = e.kwRank
				reason = "Tag/Rack"
			elseif (e.score or 0) >= CFG.LegScore then
				rank = 5
				reason = "Score>=" .. CFG.LegScore
			elseif (e.score or 0) >= CFG.RareScore then
				rank = 3
				reason = "Score>=" .. CFG.RareScore
			else
				local sc = spCounts[e.species] or 0
				local cc = (self.speciesCoatCounts[e.species] and e.coat ~= "" and self.speciesCoatCounts[e.species][e.coat]) or 0
				if sc >= 15 and cc > 0 and cc <= 2 then
					rank = 3
					reason = "CoatOutlier(x" .. cc .. ")"
				end
			end

			e.rank = rank
			e.rarity = rankToName(rank)
			e.reason = reason
		end
	end
end

function ESP:ClassifyPlayer(p, ch)
	if not self.alive or not p or not ch or p==LP or not ch:IsA("Model") or not Settings.IncludePlayers or self.byModel[ch] or #self.ents>=CFG.MaxEntities then return end
	local root=ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart or ch:FindFirstChildWhichIsA("BasePart"); if not root then return end
	local dn=p.DisplayName; local e={model=ch,root=root,hum=ch:FindFirstChildOfClass("Humanoid"),name=#dn>0 and dn or p.Name,rarity="Player",rank=0,coat="",player=true,pool=newPool()}
	self.byModel[ch]=e; table.insert(self.ents,e)
end

function ESP:RunScan(deep)
	local gone={}; for m,e in pairs(self.byModel) do if not e.player then gone[#gone+1]=m end end
	for _,m in ipairs(gone) do self:RemoveModel(m) end
	self:ResetAudit()
	local ok, desc=pcall(Workspace.GetDescendants,Workspace)
	if ok and desc then for i=1,#desc do if desc[i]:IsA("Model") then self:ClassifyAnimal(desc[i],deep) end; if deep and i%CFG.Batch==0 then task.wait() end end end
	self:Recompute()
	if Settings.IncludePlayers then for _,p in ipairs(Players:GetPlayers()) do if p~=LP and p.Character then self:ClassifyPlayer(p,p.Character) end end else self:PurgePlayers() end
end

function ESP:BuildAuditText()
	local l={"=== Bucksight ESP v3.34 Smart Rarity Audit ==="}
	local rareList = {}
	for _, e in ipairs(self.ents) do
		if not e.player and e.rank >= 3 then
			local mtag = e.rareMutationTag and (" mut="..e.rareMutationTag) or ""
			table.insert(rareList, string.format("[%s] %s score=%.0f kg=%.0f%s (%s)", e.rarity, e.species, e.score or 0, e.kg or 0, mtag, e.reason or ""))
		end
	end
	l[#l+1] = string.format("[RareCandidates] count=%d", #rareList)
	for i = 1, math.min(#rareList, 20) do l[#l+1] = "  #" .. i .. " " .. rareList[i] end
	for k,c in pairs(self.audit.attrs) do l[#l+1]="[Attr] "..k.." x"..c end
	for k,c in pairs(self.coatCounts) do l[#l+1]="[Coat] "..k.." x"..c end
	return table.concat(l,"\n")
end

function ESP:Render()
	self.frames+=1
	local cam, char = Workspace.CurrentCamera, LP and LP.Character
	if not cam or not char or (not Settings.NormalEnabled and not Settings.RareEnabled) then self:HideAll(); return end
	local camPos, vp, now = cam.CFrame.Position, cam.ViewportSize, os.clock()
	local nCol, rCol = palColor(Settings.NormalColorIdx), palColor(Settings.RareColorIdx)
	local toRem = {}
	for _, e in ipairs(self.ents) do
		local root = e.root
		if not root or not e.model.Parent or not root:IsDescendantOf(e.model) then root=e.model:FindFirstChild("HumanoidRootPart") or e.model.PrimaryPart or e.model:FindFirstChildWhichIsA("BasePart"); e.root=root end
		if not root then toRem[#toRem+1]=e.model
		else
			local isRare = (not e.player) and (e.rank >= 3)
			local show = e.player and Settings.IncludePlayers or (isRare and Settings.RareEnabled or (not isRare and Settings.NormalEnabled))
			local dist = (root.Position-camPos).Magnitude
			if not show or dist>Settings.MaxDistance then hidePool(e.pool)
			else
				if not e.ext or now-e.extT>0.5 then local ok,sz=pcall(e.model.GetExtentsSize,e.model); e.ext=(ok and typeof(sz)=="Vector3" and sz.Magnitude>0.01 and sz.Magnitude<=400) and sz or Vector3.new(math.max(root.Size.X,2),math.max(root.Size.Y,2),math.max(root.Size.Z,2)); e.extT=now end
				local hh=math.max(e.ext.Y*0.52,1)
				local ok1,topP,onT=pcall(cam.WorldToViewportPoint,cam,root.Position+Vector3.new(0,hh,0))
				local ok2,botP,onB=pcall(cam.WorldToViewportPoint,cam,root.Position-Vector3.new(0,hh*1.06,0))
				if not ok1 or not ok2 or topP.Z<=0 or (not onT and not onB) then hidePool(e.pool)
				else
					local h=math.max(botP.Y-topP.Y,1); local w=math.max(h*(math.max(e.ext.X,e.ext.Z)/math.max(e.ext.Y,0.5))*0.85,8)
					local sx,sy=topP.X-w*0.5,topP.Y
					local col = e.player and C.player or (Settings.UseRarityColors and RARITY_COL[e.rarity] or (isRare and rCol or nCol))
					local lbl = e.player and e.name or (e.name.." ["..e.rarity.."]")
					local hasMut = (not e.player) and Settings.ShowMutationTag and (e.rareMutationTag ~= nil)
					local mutTxt = hasMut and ("★ " .. e.rareMutationTag .. " ★") or ""
					local dtxt = math.floor(dist+0.5).."m"
					local hpFrac,hasHp=1,false; if e.hum then local okH,hp,mx=pcall(function() return e.hum.Health,e.hum.MaxHealth end); if okH and mx>0 then hpFrac=math.clamp(hp/mx,0,1); hasHp=true end end
					local p=e.pool or newPool(); e.pool=p
					if p and DrawingLib then
						if p.box then p.box.Visible=Settings.Box; p.box.Color=col; p.box.Position=Vector2.new(sx,sy); p.box.Size=Vector2.new(w,h) end
						if p.fill then p.fill.Visible=Settings.Box and Settings.Fill; p.fill.Color=col; p.fill.Position=Vector2.new(sx,sy); p.fill.Size=Vector2.new(w,h) end
						if p.mut then p.mut.Visible=hasMut; p.mut.Text=mutTxt; p.mut.Color=C.mutBanner; p.mut.Position=Vector2.new(sx+w*0.5,sy-31) end
						if p.name then p.name.Visible=Settings.Name; p.name.Text=lbl; p.name.Color=col; p.name.Position=Vector2.new(sx+w*0.5,sy-15) end
						if p.hp then p.hp.Visible=Settings.Health and hasHp; p.hp.Color=C.accent; p.hp.From=Vector2.new(sx,sy+h+4); p.hp.To=Vector2.new(sx+w*hpFrac,sy+h+4) end
						if p.dist then p.dist.Visible=Settings.Distance; p.dist.Text=dtxt; p.dist.Color=col; p.dist.Position=Vector2.new(sx+w*0.5,sy+h+(Settings.Health and hasHp and 24 or 4)) end
						if p.tracer then p.tracer.Visible=Settings.Tracer; p.tracer.Color=col; p.tracer.From=Vector2.new(sx+w*0.5,sy+h); p.tracer.To=Vector2.new(vp.X*0.5,vp.Y) end
					elseif p then
						if p.box then p.box.Visible=Settings.Box; p.box.Position=UDim2.fromOffset(sx,sy); p.box.Size=UDim2.fromOffset(w,h); if p.stroke then p.stroke.Color=col end end
						if p.fill then p.fill.Visible=Settings.Box and Settings.Fill; p.fill.Position=UDim2.fromOffset(sx,sy); p.fill.Size=UDim2.fromOffset(w,h); p.fill.BackgroundColor3=col end
						if p.mut then p.mut.Visible=hasMut; p.mut.Text=mutTxt; p.mut.TextColor3=C.mutBanner; p.mut.Position=UDim2.fromOffset(sx+w*0.5,sy-19); p.mut.Size=UDim2.fromOffset(math.max(w*2.4,130),16) end
						if p.name then p.name.Visible=Settings.Name; p.name.Text=lbl; p.name.TextColor3=col; p.name.Position=UDim2.fromOffset(sx+w*0.5,sy-3); p.name.Size=UDim2.fromOffset(math.max(w*2,110),16) end
						if p.hp then p.hp.Visible=Settings.Health and hasHp; p.hp.Position=UDim2.fromOffset(sx,sy+h+3); p.hp.Size=UDim2.fromOffset(math.floor(w*hpFrac+0.5),2) end
						if p.dist then p.dist.Visible=Settings.Distance; p.dist.Text=dtxt; p.dist.TextColor3=col; p.dist.Position=UDim2.fromOffset(sx+w*0.5,sy+h+(Settings.Health and hasHp and 7 or 4)); p.dist.Size=UDim2.fromOffset(math.max(w*2,64),14) end
						if p.tracer then local tx,ty=sx+w*0.5,sy+h; local dx,dy=vp.X*0.5-tx,vp.Y-ty; local len=math.sqrt(dx*dx+dy*dy); p.tracer.Visible=Settings.Tracer and len>4; if p.tracer.Visible then p.tracer.BackgroundColor3=col; p.tracer.Rotation=math.deg(math.atan2(dy,dx)); p.tracer.Size=UDim2.fromOffset(math.floor(len+0.5),1.5); p.tracer.Position=UDim2.fromOffset(tx+dx*0.5,ty+dy*0.5) end end
					end
				end
			end
		end
	end
	for _,m in ipairs(toRem) do self:RemoveModel(m) end
end

local function drag(frame, handle, w, bh, onTap)
	local inp, touch, last, moved
	bindEv(handle,"InputBegan",function(i) if not inp and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then inp,touch,last,moved=i,i.UserInputType==Enum.UserInputType.Touch,Vector2.new(i.Position.X,i.Position.Y),0 end end)
	bind(UIS.InputChanged,function(i) if inp and last and frame.Parent and ((touch and i==inp) or (not touch and i.UserInputType==Enum.UserInputType.MouseMovement)) then
		local cur=Vector2.new(i.Position.X,i.Position.Y); local d=cur-last; last=cur; if d.Magnitude>280 then return end; moved+=d.Magnitude
		local cam=Workspace.CurrentCamera; local vs=cam and cam.ViewportSize or Vector2.new(1280,720)
		frame.Position=UDim2.fromOffset(math.clamp(frame.Position.X.Offset+d.X,-(w-56),math.max(8,vs.X-56)),math.clamp(frame.Position.Y.Offset+d.Y,4,math.max(4,vs.Y-bh-4)))
	end end)
	bind(UIS.InputEnded,function(i) if inp and (i==inp or (not touch and i.UserInputType==Enum.UserInputType.MouseButton1)) then local tap=moved<8; inp,last,moved=nil,nil,0; if tap and onTap then pcall(onTap) end end end)
end

local function slider(track, fill, knob, minV, maxV, step, onVal)
	local dr=false
	local function setV(v) v=math.clamp(math.floor((v/step)+0.5)*step,minV,maxV); Settings.MaxDistance=v; local a=(v-minV)/math.max(maxV-minV,1); fill.Size=UDim2.new(a,0,1,0); knob.Position=UDim2.new(a,0,0.5,0); if onVal then onVal(v) end end
	local function fromX(x) if track.Parent then setV(minV+math.clamp((x-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1)*(maxV-minV)) end end
	for _,h in ipairs({track,knob}) do bindEv(h,"InputBegan",function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dr=true; fromX(i.Position.X) end end) end
	bind(UIS.InputChanged,function(i) if dr and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then fromX(i.Position.X) end end)
	bind(UIS.InputEnded,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dr=false end end)
	return setV
end

local function getGuiHolder()
	local cg = select(2, pcall(game.GetService, game, "CoreGui"))
	if cg and pcall(function() local f = Instance.new("Frame"); f.Parent = cg; f:Destroy() end) then return cg end
	return LP and LP:WaitForChild("PlayerGui", 3)
end

function ESP:BuildUI()
	local holder = getGuiHolder(); if not holder then return end
	local gui = mk("ScreenGui",{Name="BucksightESP",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=999999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},holder)
	local tgui = mk("ScreenGui",{Name="BucksightESP_Toggle",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=1000000,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},holder)
	self.gui, self.tgui = gui, tgui
	if not DrawingLib then self.layer = mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},gui) end
	local cam=Workspace.CurrentCamera; local ph=math.clamp((cam and cam.ViewportSize.Y or 720)-40,220,390)
	local main=mk("Frame",{Size=UDim2.fromOffset(290,ph),Position=UDim2.fromOffset(76,54),BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true,ZIndex=10,Visible=true},gui); corner(main,8)
	local mini=mk("TextButton",{Size=UDim2.fromOffset(50,50),Position=UDim2.fromOffset(16,54),BackgroundColor3=C.panel,TextColor3=C.accent,Text="ESP",Font=Enum.Font.GothamBold,TextSize=14,AutoButtonColor=true,ZIndex=50,Visible=true},tgui); corner(mini,10); mk("UIStroke",{Thickness=2,Color=C.accent},mini)
	local top=mk("Frame",{Size=UDim2.new(1,0,0,36),BackgroundColor3=C.panel,BorderSizePixel=0},main)
	mk("TextLabel",{Size=UDim2.new(1,-90,1,0),BackgroundTransparency=1,Text="  BUCKSIGHT ESP v3.34",TextColor3=C.txt,Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},top)
	local minB=mk("TextButton",{Size=UDim2.fromOffset(26,22),Position=UDim2.new(1,-58,0,7),BackgroundColor3=C.row,TextColor3=C.muted,Text="–",Font=Enum.Font.GothamBold,TextSize=14},top); corner(minB,5)
	local clsB=mk("TextButton",{Size=UDim2.fromOffset(26,22),Position=UDim2.new(1,-28,0,7),BackgroundColor3=C.red,TextColor3=C.txt,Text="✕",Font=Enum.Font.GothamBold,TextSize=13},top); corner(clsB,5)
	bindEv(minB,"MouseButton1Click",function() main.Visible=false end); bindEv(clsB,"MouseButton1Click",function() self:Cleanup() end)
	drag(main,top,290,36); drag(mini,mini,50,50,function() main.Visible=not main.Visible end)

	local tabBar=mk("Frame",{Size=UDim2.new(1,-10,0,28),Position=UDim2.fromOffset(5,40),BackgroundColor3=C.panel,BorderSizePixel=0},main); corner(tabBar,6)
	local area=mk("Frame",{Size=UDim2.new(1,-10,1,-102),Position=UDim2.fromOffset(5,72),BackgroundTransparency=1,ClipsDescendants=true},main)
	local tNames,tBtns,pages={"الـ ESP","الفحص"},{},{}
	for i,n in ipairs(tNames) do
		local b=mk("TextButton",{Size=UDim2.new(0.5,-4,1,-4),Position=UDim2.new((i-1)*0.5,2,0,2),BackgroundColor3=C.row,TextColor3=C.muted,Text=n,Font=Enum.Font.GothamBold,TextSize=11,AutoButtonColor=false},tabBar); corner(b,5)
		local p=mk("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=C.accent,Visible=false},area)
		tBtns[i],pages[i]=b,p; bindEv(b,"MouseButton1Click",function() for j,pg in ipairs(pages) do pg.Visible=(j==i); tBtns[j].BackgroundColor3=(j==i) and C.accent or C.row; tBtns[j].TextColor3=(j==i) and C.bg or C.muted end end)
	end
	pages[1].Visible=true; tBtns[1].BackgroundColor3=C.accent; tBtns[1].TextColor3=C.bg

	local function secHdr(p,y,txt)
		local l=mk("TextLabel",{Size=UDim2.new(1,-6,0,18),Position=UDim2.fromOffset(2,y),BackgroundTransparency=1,Text=txt,TextColor3=C.accent,Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left},p)
		return y+20
	end
	local function tog(p,y,txt,key,col,cb)
		local r=mk("Frame",{Size=UDim2.new(1,-6,0,24),Position=UDim2.fromOffset(0,y),BackgroundColor3=C.row,BorderSizePixel=0},p); corner(r,5)
		mk("TextLabel",{Size=UDim2.new(1,-56,1,0),Position=UDim2.fromOffset(8,0),BackgroundTransparency=1,Text=txt,TextColor3=C.txt,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},r)
		local b=mk("TextButton",{Size=UDim2.fromOffset(44,18),Position=UDim2.new(1,-50,0.5,-9),Font=Enum.Font.GothamBold,TextSize=10,AutoButtonColor=false},r); corner(b,4)
		local function paint() b.BackgroundColor3=Settings[key] and (col or C.accent) or C.off; b.TextColor3=Settings[key] and C.bg or C.muted; b.Text=Settings[key] and "ON" or "OFF" end
		paint(); bindEv(b,"MouseButton1Click",function() Settings[key]=not Settings[key]; paint(); if not Settings.NormalEnabled and not Settings.RareEnabled then self:HideAll() end; if cb then pcall(cb,Settings[key]) end end)
		return paint,y+28
	end

	local p1,y=pages[1],0
	y=secHdr(p1,y,"الأهداف والتفعيل")
	self.refN,y=tog(p1,y,"ESP العادي","NormalEnabled",C.accent)
	self.refR,y=tog(p1,y,"ESP Rare","RareEnabled",C.rare)
	_,y=tog(p1,y,"تضمين اللاعبين","IncludePlayers",C.accent,function(v) if v then for _,p in ipairs(Players:GetPlayers()) do if p~=LP and p.Character then self:ClassifyPlayer(p,p.Character) end end else self:PurgePlayers() end end)

	y=secHdr(p1,y+4,"الألوان")
	for _,cp in ipairs({{"لون ESP العادي","NormalColorIdx"},{"لون ESP Rare","RareColorIdx"}}) do
		local r=mk("Frame",{Size=UDim2.new(1,-6,0,26),Position=UDim2.fromOffset(0,y),BackgroundColor3=C.row,BorderSizePixel=0},p1); corner(r,5)
		mk("TextLabel",{Size=UDim2.new(0,96,1,0),Position=UDim2.fromOffset(8,0),BackgroundTransparency=1,Text=cp[1],TextColor3=C.txt,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},r)
		local sw=mk("Frame",{Size=UDim2.fromOffset(16,16),Position=UDim2.new(1,-116,0.5,-8),BackgroundColor3=palColor(Settings[cp[2]]),BorderSizePixel=0},r); corner(sw,4)
		local b=mk("TextButton",{Size=UDim2.fromOffset(92,20),Position=UDim2.new(1,-96,0.5,-10),BackgroundColor3=C.off,TextColor3=C.txt,Text=palName(Settings[cp[2]]).." ↻",Font=Enum.Font.GothamBold,TextSize=10},r); corner(b,4)
		bindEv(b,"MouseButton1Click",function() Settings[cp[2]]=(Settings[cp[2]]%#PALETTE)+1; sw.BackgroundColor3=palColor(Settings[cp[2]]); b.Text=palName(Settings[cp[2]]).." ↻" end); y+=30
	end
	_,y=tog(p1,y,"ألوان حسب الندرة","UseRarityColors",C.rare)

	y=secHdr(p1,y+4,"عناصر العرض والتتبع")
	_,y=tog(p1,y,"Fullbright نهار","Fullbright",C.accent,applyFullbright)
	for _,td in ipairs({{"صندوق Box","Box"},{"تعبئة Fill","Fill"},{"خط تتبع Tracer","Tracer"},{"الاسم","Name"},{"شعار الطفرة فوق الاسم","ShowMutationTag"},{"المسافة Distance","Distance"},{"الصحة Health","Health"}}) do
		_,y=tog(p1,y,td[1],td[2],td[3])
	end

	y=secHdr(p1,y+4,"المسافة")
	local dr=mk("Frame",{Size=UDim2.new(1,-6,0,52),Position=UDim2.fromOffset(0,y),BackgroundColor3=C.row,BorderSizePixel=0},p1); corner(dr,5)
	mk("TextLabel",{Size=UDim2.new(0,82,0,22),Position=UDim2.fromOffset(8,2),BackgroundTransparency=1,Text="أقصى مسافة",TextColor3=C.txt,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},dr)
	local vl=mk("TextLabel",{Size=UDim2.new(0,56,0,22),Position=UDim2.new(1,-142,0,2),BackgroundTransparency=1,Text="",TextColor3=C.accent,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right},dr)
	local mn,pl=mk("TextButton",{Size=UDim2.fromOffset(36,20),Position=UDim2.new(1,-80,0,3),BackgroundColor3=C.off,TextColor3=C.txt,Text="−",Font=Enum.Font.GothamBold,TextSize=13},dr),mk("TextButton",{Size=UDim2.fromOffset(36,20),Position=UDim2.new(1,-40,0,3),BackgroundColor3=C.off,TextColor3=C.txt,Text="+",Font=Enum.Font.GothamBold,TextSize=13},dr); corner(mn,4); corner(pl,4)
	local tr=mk("TextButton",{Size=UDim2.new(1,-18,0,12),Position=UDim2.fromOffset(9,31),BackgroundColor3=C.input,Text="",BorderSizePixel=0},dr); corner(tr,6)
	local fl=mk("Frame",{Size=UDim2.new(0.2,0,1,0),BackgroundColor3=C.accent,BorderSizePixel=0},tr); corner(fl,6)
	local kn=mk("TextButton",{Size=UDim2.fromOffset(18,18),Position=UDim2.new(0.2,0,0.5,0),AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=C.txt,Text="",BorderSizePixel=0},tr); corner(kn,9)
	local setD=slider(tr,fl,kn,100,8000,50,function(v) vl.Text=v.." م" end); setD(Settings.MaxDistance)
	bindEv(mn,"MouseButton1Click",function() setD(Settings.MaxDistance-100) end); bindEv(pl,"MouseButton1Click",function() setD(Settings.MaxDistance+100) end)
	p1.CanvasSize=UDim2.new(0,0,0,y+64)

	local p2=pages[2]
	local sb=mk("TextButton",{Size=UDim2.new(1,-6,0,34),BackgroundColor3=C.accent,TextColor3=C.bg,Text="فحص ذكي للنوادر + نسخ للحافظة",Font=Enum.Font.GothamBold,TextSize=11},p2); corner(sb,6)
	local cb=mk("TextButton",{Size=UDim2.new(1,-6,0,30),Position=UDim2.fromOffset(0,40),BackgroundColor3=C.row,TextColor3=C.txt,Text="إعادة نسخ التقرير الحالي فقط",Font=Enum.Font.GothamBold,TextSize=11},p2); corner(cb,6)
	local sl=mk("TextLabel",{Size=UDim2.new(1,-6,0,44),Position=UDim2.fromOffset(0,76),BackgroundColor3=C.input,Text="الفحص: جاهز (بدون تكرار)",TextColor3=C.txt,Font=Enum.Font.Gotham,TextSize=10,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},p2); corner(sl,5)
	local cl=mk("TextLabel",{Size=UDim2.new(1,-6,0,28),Position=UDim2.fromOffset(0,124),BackgroundTransparency=1,Text="",TextColor3=C.accent,Font=Enum.Font.Gotham,TextSize=10,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},p2)
	self.scanLbl=sl
	bindEv(sb,"MouseButton1Click",function()
		if self.scanRunning then return end; self.scanRunning=true; sb.Text="جاري الفحص..."
		task.spawn(function()
			local ok,err=pcall(self.RunScan,self,true); local copied=ok and copyClip(self:BuildAuditText())
			self.scanRunning=false; sb.Text="فحص ذكي للنوادر + نسخ للحافظة"; cl.Text=ok and (copied and "تم النسخ للحافظة." or "تمت الطباعة.") or ("خطأ: "..tostring(err))
			local rc=0; for _,e in ipairs(self.ents) do if not e.player and e.rank>=3 then rc+=1 end end
			sl.Text="حيوانات: "..#self.ents.." · نادر: "..rc.." · قرون: "..self.audit.ant
		end)
	end)
	bindEv(cb,"MouseButton1Click",function() cl.Text=copyClip(self:BuildAuditText()) and "تم نسخ التقرير." or "تمت الطباعة." end)
	p2.CanvasSize=UDim2.new(0,0,0,164)

	self.statsLbl=mk("TextLabel",{Size=UDim2.new(1,-12,0,16),Position=UDim2.new(0,6,1,-20),BackgroundTransparency=1,Text="…",TextColor3=C.muted,Font=Enum.Font.Gotham,TextSize=10,TextXAlignment=Enum.TextXAlignment.Right},main)
end

function ESP:Init()
	self.WL = DefaultWL; self:BuildUI()
	bindEv(Workspace,"DescendantAdded",function(o) if o and o:IsA("Model") then task.delay(0.15,function() if self.alive then self:ClassifyAnimal(o,false); self:Recompute() end end) end end)
	bindEv(Workspace,"DescendantRemoving",function(o) if o and self.byModel[o] then self:RemoveModel(o); self:Recompute() end end)
	bind(Players.PlayerAdded,function(p) if p~=LP then bind(p.CharacterAdded,function(c) self:ClassifyPlayer(p,c) end); if p.Character then self:ClassifyPlayer(p,p.Character) end end end)
	bind(Players.PlayerRemoving,function(p) if p.Character then self:RemoveModel(p.Character) end end)
	bind(RunService.Heartbeat,function() self:Render() end)
	bind(ScriptContext.Error,function(m,t) table.insert(self.errLog,tostring(m).." | "..tostring(t)) end)
	bind(UIS.InputBegan,function(i,proc) if not proc and i.UserInputType==Enum.UserInputType.Keyboard and i.KeyCode==Enum.KeyCode.F2 then Settings.NormalEnabled=not Settings.NormalEnabled; if self.refN then self.refN() end; if not Settings.NormalEnabled and not Settings.RareEnabled then self:HideAll() end end end)
	task.spawn(function() task.wait(0.1); if self.alive then self:RunScan(false) end end)
	task.spawn(function()
		local last=os.clock()
		while self.alive do task.wait(0.5); if not self.alive then break end; local now=os.clock(); local fps=self.frames/math.max(now-last,1e-4); self.frames=0; last=now
			if self.statsLbl and self.statsLbl.Parent then self.statsLbl.Text=(Settings.NormalEnabled and "N:ON" or "N:OFF").." · "..(Settings.RareEnabled and "R:ON" or "R:OFF").." · "..#self.ents.." · "..math.floor(fps+0.5).." FPS" end
		end
	end)
	print("[BucksightESP] v3.34 جاهز")
end

function ESP:Cleanup()
	if not self.alive then return end; self.alive=false; self.scanRunning=false
	Settings.Fullbright=false; applyFullbright(false); self:HideAll()
	if type(cleardrawcache) == "function" then pcall(cleardrawcache) end
	for _,c in ipairs(self.conns) do pcall(c.Disconnect,c) end; self.conns={}
	for _,e in ipairs(self.ents) do delPool(e.pool) end
	self.ents,self.byModel={},{}
	if self.gui then pcall(self.gui.Destroy,self.gui) end; if self.tgui then pcall(self.tgui.Destroy,self.tgui) end
	if ENV[ENV_KEY]==self then ENV[ENV_KEY]=nil end
end

ENV[ENV_KEY]=ESP
local ok,err=pcall(ESP.Init,ESP)
if not ok then warn("[BucksightESP] "..tostring(err)); pcall(ESP.Cleanup,ESP) end
