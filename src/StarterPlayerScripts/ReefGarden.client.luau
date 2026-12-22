--!nonstrict
-- Effects are local, non-colliding and confined to the two new banks.
local Tags=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local touch=game:GetService("UserInputService").TouchEnabled
local settings=UserSettings():GetService("UserGameSettings")
-- Phones and low graphics get fewer fish, one shaft and slower updates.
local function lite()
	local level=settings.SavedQualityLevel.Value
	return touch or (level>0 and level<=3)
end
local shared=game.ReplicatedStorage:WaitForChild("SeaEgg")
if not shared:GetAttribute("CoralReef09Ready") then return end
local kit=shared:WaitForChild("Reef09Garden")
local tag="SeaEggReef09Nest"
local live={}
local function clear(site)
	local state=live[site]
	if state then state.folder:Destroy() live[site]=nil end
end
local function make(site,origin)
	local folder=Instance.new("Folder")
	folder.Name="Local"..site.Name
	local tide=shared:FindFirstChild("Tidegarden")
	local function get(name,fallback)
		return (tide and tide:FindFirstChild(name)) or fallback
	end
	local state={few=lite(),tide=tide,folder=folder,plants={},school={},origin=origin,shafts={}}
	local cool=site.Name=="MoonBasin"
	local tint=if cool then Color3.fromRGB(133,226,255) else Color3.fromRGB(255,223,148)
	for i=1,12 do
		local marker=origin:FindFirstChild("Garden"..i)
		if not marker or (state.few and i%2==0) then continue end
		if i%3==2 then
			local shelf=(if cool then kit.MoonShelf else get("EmberShelf",kit.EmberShelf)):Clone()
			shelf:ScaleTo(shelf:GetScale()*(if i%2==0 then 1.28 else 0.85))
			local pivot=marker.WorldPosition+Vector3.yAxis*(shelf:GetExtentsSize().Y*0.5-1.15)
			shelf:PivotTo(CFrame.new(pivot)*CFrame.Angles(0,i*0.82,0))
			shelf.Parent=folder
			continue
		end
		local warm=not cool and get("EmberKelp",nil)
		local kelp=(cool or warm) and i%3~=0
		local plant=(if kelp then (warm or kit.RibbonKelp) else kit.FanCoral):Clone()
		plant:ScaleTo(plant:GetScale()*(0.73+0.22*math.sin(i*26))*(if kelp and cool then 1.52 else 1))
		local cf=CFrame.new(marker.WorldPosition-Vector3.yAxis*0.32)*CFrame.Angles(0,i*2.4,0)
		local height=plant:GetExtentsSize().Y*0.5
		plant:PivotTo(cf*CFrame.new(0,height,0))
		plant.Parent=folder
		table.insert(state.plants,{plant,cf,height,i,if kelp then 0.085 else 0.019})
	end
	for i=1,(if state.few then 3 else 7) do
		local fish=get(if cool then "ReefTang" else "SunAngel",kit.SunDart):Clone()
		fish:ScaleTo(fish:GetScale()*(0.8+0.18*math.sin(i*42)))
		fish.PrimaryPart.CastShadow=false
		fish.Parent=folder
		table.insert(state.school,fish)
	end
	for i=1,(if lite() then 1 else 2) do
		local pin=Instance.new("Part")
		pin.Anchored=true
		pin.CanQuery,pin.CanTouch,pin.CanCollide=false,false,false
		pin.Transparency=1
		pin.CFrame=origin.CFrame*CFrame.new(if i==1 then -14 else 14,1,6)
		pin.Parent=folder
		local lo=Instance.new("Attachment",pin)
		local hi=Instance.new("Attachment",pin)
		hi.Position=Vector3.new(12,78,9)
		local beam=Instance.new("Beam")
		beam.FaceCamera=true
		beam.Attachment0,beam.Attachment1=lo,hi
		beam.Width0,beam.Width1=8,2
		beam.LightEmission=1
		beam.Color=ColorSequence.new(tint)
		beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.946),NumberSequenceKeypoint.new(.84,.965),NumberSequenceKeypoint.new(1,1)})
		beam.Parent=pin
		table.insert(state.shafts,hi)
	end
	live[site]=state
	return state
end
Tags:GetInstanceRemovedSignal(tag):Connect(clear)
local scan,draw=0,0
Run.Heartbeat:Connect(function(dt)
	scan+=dt
	draw+=dt
	local camera=workspace.CurrentCamera
	if not camera then return end
	if scan>=.4 then
		scan=0
		for _,site in Tags:GetTagged(tag) do
			local state=live[site]
			if state and (state.few~=lite() or state.tide~=shared:FindFirstChild("Tidegarden")) then clear(site) end
			local origin=site:FindFirstChild("Origin")
			if not origin or not site:IsDescendantOf(workspace) or (camera.CFrame.Position-origin.Position).Magnitude>184 then
				clear(site)
			elseif not live[site] and origin:FindFirstChild("GuardianAnchor") then
				make(site,origin)
			end
		end
	end
	if draw<1/(if lite() then 20 else 30) then return end
	draw=0
	local t=if Gui.ReducedMotionEnabled then 0 else workspace:GetServerTimeNow()% (math.pi*200)
	for site,s in live do
		if not s.origin.Parent then clear(site) continue end
		for _,p in s.plants do
			p[1]:PivotTo(p[2]*CFrame.Angles(0,0,p[5]*math.sin(t*1.21+p[4]))*CFrame.new(0,p[3],0))
		end
		for i,fish in s.school do
			local theta=t*.34-i*.095
			local function point(a)
				return s.origin.Position+Vector3.new(24*math.cos(a)+3*math.sin(i*24),20+2*math.sin(a*2+i),12*math.sin(a)+i*.7)
			end
			fish:PivotTo(CFrame.lookAt(point(theta),point(theta+.04))*CFrame.Angles(0,.14*math.sin(t*7+i),0))
		end
		for i,hi in s.shafts do hi.Position=Vector3.new(12+3*math.sin(.32*t+i),78,9) end
		s.folder.Parent=workspace
	end
end)
