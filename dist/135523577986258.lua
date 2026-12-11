-- Sora presentation adapted for Roll a Plant reward automation.
-- Uses only the supplied UI shell, excluding Anime Adventures controllers.
if not game:IsLoaded() then game.Loaded:Wait() end
assert(game.PlaceId==135523577986258, "This version is for Roll a Plant")
assert(type(getgenv)=="function", "Client environment unavailable")

local PreviousSoraState={toggles={},Rarity={},Mutation={},EggPlacement={},SellRarity={},SellMutation={}}
do local old=getgenv().FyrelithSoraHub
if old and old.Alive then for _,item in ipairs(old.Items) do
 if item.Kind=='Toggle' and item.GetValue and (item.Id:match('^farm_') or item.Id:match('^pets_') or item.Id:match('^reward_toggle_') or item.Id=='roll_filter_on' or item.Id=='market_egg_auto' or item.Id=='market_sell_auto') then
  PreviousSoraState.toggles[item.Id]=item.GetValue()
 elseif item.Id=='market_sell_type' then PreviousSoraState.SellType=item.GetValue()
 elseif item.Id=='market_sell_rarity' or item.Id=='market_sell_mutation' then
  local target=item.Id=='market_sell_rarity' and PreviousSoraState.SellRarity or PreviousSoraState.SellMutation
  for _,entry in ipairs(item.Options()) do if entry.value then table.insert(target,entry.id) end end
 elseif item.Id=='pets_selected_eggs' then for _,entry in ipairs(item.Options()) do if entry.value then table.insert(PreviousSoraState.EggPlacement,entry.id) end end
 elseif item.Id=='market_egg' then PreviousSoraState.Egg=item.GetValue()
 elseif item.Id=='roll_filter_rarity' or item.Id=='roll_filter_mutation' then
  local target=item.Id=='roll_filter_rarity' and PreviousSoraState.Rarity or PreviousSoraState.Mutation
  for _,entry in ipairs(item.Options()) do if entry.value then table.insert(target,entry.id) end end
 end
end end end
local Hub=(function()
-- Sora Hub presentation for the Fyrelith Roll a Plant controllers.
-- Implements the Hub API consumed by the Fyrelith Bridge (AddTool, RefreshTools,
-- Notify, SetHealth, SetVisible, OpenChoices, ShowSummonDrop, OnCleanup ...).
local Players=game:GetService('Players')
local TS=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local Run=game:GetService('RunService')
local TextService=game:GetService('TextService')
local GuiService=game:GetService('GuiService')
local player=Players.LocalPlayer
assert(player,'Sora Hub must run on the client')
local playerGui=player:WaitForChild('PlayerGui')
local ENV=getgenv()

for _,name in ipairs({'ModernScriptHub','ModernScriptHubBackdrop'})do local old=playerGui:FindFirstChild(name) if old then old:Destroy() end end
if type(ENV.FyrelithSoraHubStop)=='function' then pcall(ENV.FyrelithSoraHubStop) end

local Hub={Items={},Alive=true,ConnectionState='connecting',CollapsedGroups={}}
local connections,cleanupTasks={},{}
local function connect(signal,callback) local c=signal:Connect(callback) connections[#connections+1]=c return c end
function Hub:OnCleanup(callback) cleanupTasks[#cleanupTasks+1]=callback end
local function alive() return Hub.Alive end
local function onFrame(callback) return connect(Run.RenderStepped,callback) end
local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled

-- ───────────── theme (Sora: charcoal and violet) ─────────────
local C={
 bg=Color3.fromRGB(19,19,19),panel=Color3.fromRGB(13,13,13),card=Color3.fromRGB(13,13,13),
 field=Color3.fromRGB(27,27,27),hover=Color3.fromRGB(38,38,38),border=Color3.fromRGB(56,56,56),
 accent=Color3.fromRGB(242,242,242),onAccent=Color3.fromRGB(27,27,27),
 green=Color3.fromRGB(74,222,128),amber=Color3.fromRGB(250,204,21),red=Color3.fromRGB(248,113,113),
 text=Color3.fromRGB(242,242,242),sub=Color3.fromRGB(193,193,193),muted=Color3.fromRGB(133,133,133),
 white=Color3.new(1,1,1),violet=Color3.fromRGB(145,101,215),themeGlow=Color3.fromRGB(196,151,255),
}
local FONT=Enum.Font.FredokaOne
local CONFIG={ToggleKey=Enum.KeyCode.RightShift,Title='Sora Hub'}

local function tw(o,t,p,s,d)
 local x=TS:Create(o,TweenInfo.new(t,s or Enum.EasingStyle.Quint,d or Enum.EasingDirection.Out),p) x:Play() return x
end
local function new(class,props,kids)
 local o=Instance.new(class) local par
 for k,v in pairs(props or{})do if k=='Parent' then par=v else o[k]=v end end
 if o:IsA('TextLabel') or o:IsA('TextButton') or o:IsA('TextBox') then o.FontFace=Font.fromEnum(FONT) end
 for _,c in ipairs(kids or{})do c.Parent=o end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 if par then o.Parent=par end
 return o
end
-- Fyrelith-style constructor used by the preserved system preference code.
local function make(class,parent,props)
 local o=Instance.new(class) for k,v in pairs(props or{})do o[k]=v end o.Parent=parent return o
end
local function round(r) return new('UICorner',{CornerRadius=UDim.new(0,r or 8)}) end
local function pad(l,t,r,b) return new('UIPadding',{PaddingLeft=UDim.new(0,l),PaddingTop=UDim.new(0,t or l),PaddingRight=UDim.new(0,r or l),PaddingBottom=UDim.new(0,b or t or l)}) end
local function vlist(g) return new('UIListLayout',{Padding=UDim.new(0,g or 8),SortOrder=Enum.SortOrder.LayoutOrder}) end
local function hlist(g) return new('UIListLayout',{Padding=UDim.new(0,g or 8),FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder}) end
local function label(p)
 p.BackgroundTransparency=1 p.TextColor3=p.TextColor3 or C.text p.TextSize=p.TextSize or 14
 p.TextXAlignment=p.TextXAlignment or Enum.TextXAlignment.Left
 return new('TextLabel',p)
end
local ICONS={portal=10723434830,search=10734943674,crosshair=10709818534,eye=10723346959,gamepad=10723395215,record=10709782230,
 sliders=10734963191,home=10723407389,play=10734923549,swords=10734975692,gift=10723396402,star=10734966248,settings=10734950309,
 gem=10723396000,coins=10709811110,check=10709790644,x=10747384394,alert=10709753149,info=10723415903,refresh=10734933222,
 ['repeat']=10734933966,skip=10734961809,arrow=10709768347,login=10723434830,calendar=10709789505,crown=10709818626,list=10734884548,
 ticket=10734983868,keyboard=10723416765,power=10734930466,chevron=10709790948,map=10734886202,flag=10723375890,trophy=10747363809,
 wand=10747376565,dice=10723343321,user=10747373176,target=10734977012,timer=10734984606,message=10734888000,copy=10709812159,
 users=10747373426,link=10723426722,bell=10709775704,external=10723346684,layers=10734884548,sun=10709789505}
local function icon(parent,name,col,size,pos,anchor)
 local id=ICONS[name]
 return new('ImageLabel',{Parent=parent,BackgroundTransparency=1,Image=id and('rbxassetid://'..id)or'',ImageColor3=col or C.text,
  Size=UDim2.fromOffset(size,size),Position=pos or UDim2.fromScale(.5,.5),AnchorPoint=anchor or Vector2.new(.5,.5),ScaleType=Enum.ScaleType.Fit})
end
local function materialSurface(frame,top,bottom,radius)
 frame.BackgroundColor3=Color3.new(1,1,1) frame.BackgroundTransparency=0
 local surface=frame
 if frame:IsA('CanvasGroup') then
  frame.BackgroundTransparency=1
  surface=new('Frame',{Name='MaterialBackground',Parent=frame,BackgroundColor3=Color3.new(1,1,1),Size=UDim2.fromScale(1,1),ZIndex=0},{round(radius or 12)})
 end
 new('UIGradient',{Name='MaterialFill',Parent=surface,Color=ColorSequence.new(top,bottom),Rotation=115})
end
-- Pointer positions in the same space as GuiObject.AbsolutePosition (below the top-bar inset).
-- GetMouseLocation includes the inset, so subtract it; touch/input Position is already inset-relative.
local function mouseNow() return UIS:GetMouseLocation()-GuiService:GetGuiInset() end
local function pointer(input)
 if input.UserInputType==Enum.UserInputType.Touch then return Vector2.new(input.Position.X,input.Position.Y) end
 return mouseNow()
end
local function inside(object,point)
 local p,s=object.AbsolutePosition,object.AbsoluteSize
 return point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y
end
local function tidyText(text) text=tostring(text or '') return (text:gsub('â€¢','·'):gsub('Â·','·'):gsub('â€¦','…'):gsub('â€”','—'):gsub('â€“','–')) end
local function caption(entry) if type(entry)~='table' then return tidyText(entry) end return tidyText(entry.name or entry.Name or entry.id or '?') end

-- ───────────── root ─────────────
local host
pcall(function() host=gethui and gethui() end)
if not host then local ok,core=pcall(function() return game:GetService('CoreGui') end) host=ok and core or playerGui end
for _,parent in ipairs({host,playerGui})do local old=parent:FindFirstChild('FyrelithSora') if old then old:Destroy() end end
local gui=new('ScreenGui',{Name='FyrelithSora',ResetOnSpawn=false,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=50})
if not pcall(function() gui.Parent=host end) or not gui.Parent then gui.Parent=playerGui end
pcall(function() gui.ScreenInsets=Enum.ScreenInsets.None end)

-- ───────────── toasts ─────────────
local function installHotToast(gui)
 local function mk(class,props,parent)
  local object=Instance.new(class) for key,value in pairs(props)do object[key]=value end
  if object:IsA('TextLabel') then object.FontFace=Font.fromEnum(FONT) end
  if object:IsA('GuiObject') then object.BorderSizePixel=0 end
  object.Parent=parent return object
 end
 local root=mk('Frame',{Name='HotToasts',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,16),Size=UDim2.new(1,-32,1,-32),ZIndex=220},gui)
 local entries,pending={},{} local showNow
 local function layout() local y=0 for _,entry in ipairs(entries)do if not entry.closed then entry.targetY=y end y+=entry.h+8 end end
 local function close(entry) if entry.closed then return end entry.closed=true entry.exitAge=0 entry.exitAlpha=entry.view.GroupTransparency entry.targetY=entry.y-10 end
 onFrame(function(dt)
  if not root.Parent then return end
  local changed=false local now=os.clock()
  for index=#entries,1,-1 do
   local entry=entries[index]
   if not entry.slot.Parent then table.remove(entries,index) changed=true
   else
    entry.age+=dt
    if not entry.closed and now>=entry.expires then close(entry) end
    local omega=21 local offset=entry.y-entry.targetY local impulse=entry.velocity+omega*offset local decay=math.exp(-omega*dt)
    entry.y=entry.targetY+(offset+impulse*dt)*decay entry.velocity=(entry.velocity-omega*impulse*dt)*decay
    if math.abs(entry.y-entry.targetY)<.06 and math.abs(entry.velocity)<.35 then entry.y=entry.targetY entry.velocity=0 end
    if entry.closed then
     entry.exitAge+=dt
     local progress=math.clamp(entry.exitAge/.24,0,1) local eased=progress*progress*(3-2*progress)
     entry.view.GroupTransparency=entry.exitAlpha+(1-entry.exitAlpha)*eased
     if progress>=1 then entry.slot:Destroy() table.remove(entries,index) changed=true end
    else
     local progress=math.clamp(entry.age/.36,0,1)
     entry.view.GroupTransparency=1-(1-(1-progress)^4)
     entry.glyph.ImageTransparency=1-math.clamp((entry.age-.04)/.2,0,1)
    end
    if entry.slot.Parent then entry.slot.Position=UDim2.new(.5,0,0,entry.y) end
   end
  end
  if changed then layout() end
  if #entries<3 and #pending>0 then
   local settled=true
   for _,entry in ipairs(entries)do if entry.closed or math.abs(entry.y-entry.targetY)>.15 or math.abs(entry.velocity)>1 then settled=false break end end
   if settled then local m=table.remove(pending,1) showNow(m.text,m.kind) end
  end
 end)
 showNow=function(message,kind)
  local maxWidth=math.min(380,math.max(180,root.AbsoluteSize.X))
  local bounds=TextService:GetTextSize(message,16,FONT,Vector2.new(maxWidth-60,1000))
  local width=math.clamp(bounds.X+60,100,maxWidth) local height=math.max(46,bounds.Y+24)
  local slot=mk('Frame',{Name='ToastSlot',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,-14),Size=UDim2.fromOffset(width,height),ZIndex=221},root)
  local view=mk('CanvasGroup',{Name='Toast',BackgroundColor3=Color3.fromRGB(25,25,25),Size=UDim2.fromOffset(width,height),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,0),GroupTransparency=1,ZIndex=222},slot)
  mk('UICorner',{CornerRadius=UDim.new(0,10)},view)
  local colors={success=Color3.fromRGB(97,211,69),error=Color3.fromRGB(255,75,75),warn=Color3.fromRGB(250,204,21),info=Color3.fromRGB(164,164,164)}
  local badge=mk('Frame',{BackgroundColor3=colors[kind]or colors.info,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(20,height/2),Size=UDim2.fromOffset(20,20),ZIndex=223},view)
  mk('UICorner',{CornerRadius=UDim.new(1,0)},badge)
  local ids={success=10709790644,error=10747384394,warn=10709753149,info=10723415903}
  local glyph=mk('ImageLabel',{BackgroundTransparency=1,Image='rbxassetid://'..(ids[kind]or ids.info),ImageColor3=Color3.new(1,1,1),ImageTransparency=1,Size=UDim2.fromOffset(14,14),Position=UDim2.fromOffset(3,3),ZIndex=224},badge)
  mk('TextLabel',{BackgroundTransparency=1,Text=message,TextSize=16,TextColor3=Color3.fromRGB(244,244,244),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-50,1,-16),Position=UDim2.fromOffset(40,8),ZIndex=223},view)
  local targetY=0 for _,entry in ipairs(entries)do targetY+=entry.h+8 end
  slot.Position=UDim2.new(.5,0,0,targetY-14)
  table.insert(entries,{y=targetY-14,velocity=0,targetY=targetY,age=0,slot=slot,view=view,glyph=glyph,h=height,message=message,kind=kind,expires=os.clock()+3.5})
  layout()
 end
 return function(title,desc,kind)
  if not root.Parent then return end
  local message=tostring(title)
  if desc and desc~='' then
   if desc=='Enabled' or desc=='Disabled' then message=message..' '..desc:lower() else message=message..': '..tostring(desc) end
  end
  for _,entry in ipairs(entries)do if not entry.closed and entry.message==message and entry.kind==kind then entry.expires=os.clock()+3.5 return end end
  for _,queued in ipairs(pending)do if queued.text==message and queued.kind==kind then return end end
  if #pending>=24 then table.remove(pending,1) end
  pending[#pending+1]={text=message,kind=kind}
 end
end
local toast=installHotToast(gui)
local function notify(text,kind)
 text=tostring(text or '')
 if not kind then
  local lower=text:lower()
  kind=(lower:find('fail') or lower:find('error') or lower:find('could not') or lower:find('invalid')) and 'error'
   or (lower:find('saved') or lower:find('connected') or lower:find('ready') or lower:find('copied')) and 'success' or 'info'
 end
 toast(text,nil,kind)
end
function Hub:Notify(text) notify(text) end

-- ───────────── window ─────────────
local W,H=960,640
local main=new('CanvasGroup',{Name='Window',Parent=gui,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(W,H),
 BackgroundColor3=C.bg,GroupTransparency=1,Visible=false,ZIndex=1},{round(16)})
materialSurface(main,Color3.fromRGB(19,19,19),Color3.fromRGB(19,19,19),16)
do
 local asset=''
 pcall(function()
  local encoded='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'
  local alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  local values={} for i=1,#alphabet do values[alphabet:sub(i,i)]=i-1 end
  local bytes={} local buffer,bits=0,0
  for i=1,#encoded do
   local v=values[encoded:sub(i,i)]
   if v then buffer=buffer*64+v bits+=6 if bits>=8 then bits-=8 bytes[#bytes+1]=string.char(math.floor(buffer/2^bits)%256) buffer=buffer%2^bits end end
  end
  if makefolder and not(isfolder and isfolder('FyrelithSora')) then makefolder('FyrelithSora') end
  local path='FyrelithSora/white-light-dither-v1.png'
  if not(isfile and isfile(path)) then writefile(path,table.concat(bytes)) end
  asset=getcustomasset(path)
 end)
 if asset~='' then new('ImageLabel',{Name='WhiteBackgroundLight',Parent=main,BackgroundTransparency=1,Image=asset,Size=UDim2.fromScale(1,1),ZIndex=1,Active=false},{round(16)}) end
end
main.Active=true
new('TextButton',{Name='InputShield',Parent=main,Text='',BackgroundTransparency=1,AutoButtonColor=false,Active=true,Modal=true,Size=UDim2.fromScale(1,1),ZIndex=0})
local scale=new('UIScale',{Parent=main,Scale=1})
local userScale=1
local function fitScale()
 local camera=workspace.CurrentCamera if not camera then return end
 local viewport=camera.ViewportSize
 local fit=math.min(1,(viewport.X-16)/main.Size.X.Offset,(viewport.Y-16)/main.Size.Y.Offset)
 scale.Scale=math.clamp(fit*userScale,.3,1.4)
end
function Hub:SetScale(value) userScale=math.clamp(tonumber(value)or 1,.6,1.3) fitScale() end
fitScale()
local function watchCamera()
 local camera=workspace.CurrentCamera
 if camera then connect(camera:GetPropertyChangedSignal('ViewportSize'),fitScale) end
end
watchCamera() connect(workspace:GetPropertyChangedSignal('CurrentCamera'),function() watchCamera() fitScale() end)

local function installParticles(window)
 local asset=''
 pcall(function()
  local encoded='iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAFCSURBVHhe7ZBLDoUwDAO5/6V5elsPJf3Q0pBYms0IUcfHeZ5HZCCiARENiGhARAMiGhALsKLfTwViAqPR/z0KxEPMir4zDMQgq6LvdgMxwOro+11AdPB2tE8TEI3sEu1VDUQDu0X7VQFRya7RniYQFewe7XsLhIGXaO8iEAZeor2LQNzgLdr/EogCXqN3AIgCXqN3AIgLvEfvyQFygIYBvhK9KwfIAXIAe4CvRe/LAXKAHCAHyAEgcoAc4JMj6F05QA6QA9QN8IUR9J4cIAdoHOCP1+gdAKKA1+gdAOIGb9H+l0AYeIn2LgJh4CXauwhEBbtH+94CUcmu0Z4mEA3sFu1XBUQju0R7VQPRwdvRPk1ADLA6+n4XEIOsir7bDcRDzIq+MwzEBEaj/3sUiAVY0e+nAhENiGhARAMiGhDRgIjGD0kGAxHLG3eEAAAAAElFTkSuQmCC'
  local alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  local values={} for i=1,#alphabet do values[alphabet:sub(i,i)]=i-1 end
  local bytes={} local buffer,bits=0,0
  for i=1,#encoded do local v=values[encoded:sub(i,i)] if v then buffer=buffer*64+v bits+=6 if bits>=8 then bits-=8 bytes[#bytes+1]=string.char(math.floor(buffer/2^bits)%256) buffer=buffer%2^bits end end end
  if not isfolder('FyrelithSora') then makefolder('FyrelithSora') end
  local path='FyrelithSora/particle-circle-v1.png'
  if not isfile(path) then writefile(path,table.concat(bytes)) end
  asset=getcustomasset(path)
 end)
 local layer=new('Frame',{Name='BackgroundParticles',Parent=window,BackgroundTransparency=1,Position=UDim2.fromOffset(16,16),Size=UDim2.new(1,-32,1,-32),ClipsDescendants=true,ZIndex=1})
 local rng=Random.new() local particles={}
 for i=1,(touch and 20 or 48) do
  local depthLevel=i<=32 and 1 or(i<=43 and 2 or 3)
  local opacity=depthLevel==1 and rng:NextNumber(.35,.58) or(depthLevel==2 and .25 or .15)
  local dot=Instance.new(asset~='' and 'ImageLabel' or 'Frame') dot.Name='Particle' dot.BorderSizePixel=0 dot.BackgroundTransparency=1
  if asset~='' then dot.Image=asset dot.ImageColor3=Color3.new(1,1,1) dot.ImageTransparency=1 else dot.BackgroundColor3=Color3.new(1,1,1) round(99).Parent=dot end
  dot.Size=UDim2.fromOffset(depthLevel+1,depthLevel+1) dot.AnchorPoint=Vector2.new(.5,.5) dot.ZIndex=1 dot.Parent=layer
  local blend=dot:Clone() blend.Name='ParticleBlend' blend.Parent=layer
  particles[i]={a=dot,b=blend,x=rng:NextNumber(),y=rng:NextNumber(),vy=({40,20,13.333})[depthLevel],alpha=1-opacity}
 end
 onFrame(function(dt)
  if not layer.Parent or not window.Visible then return end
  local size=layer.AbsoluteSize/scale.Scale if size.X<=0 or size.Y<=0 then return end
  for _,p in ipairs(particles)do
   p.y=(p.y-p.vy*dt/size.Y)%1
   local fade=math.clamp(math.min(p.x,1-p.x,p.y,1-p.y)/.025,0,1)
   local y=p.y*size.Y local iy=math.floor(y) local fy=y-iy local x=p.x*size.X
   p.a.Position=UDim2.fromOffset(x,iy) p.b.Position=UDim2.fromOffset(x,iy+1)
   if asset~='' then p.a.ImageTransparency=1-p.alpha*fade*(1-fy) p.b.ImageTransparency=1-p.alpha*fade*fy
   else p.a.BackgroundTransparency=1-p.alpha*fade*(1-fy) p.b.BackgroundTransparency=1-p.alpha*fade*fy end
  end
 end)
end
installParticles(main)
local function installBorderLight(window)
 local lighting=new('Frame',{Name='BorderLight',Parent=window.Parent,BackgroundTransparency=1,Active=false,ZIndex=30,AnchorPoint=window.AnchorPoint,Position=window.Position,Size=window.Size,Visible=window.Visible})
 local lightScale=new('UIScale',{Parent=lighting,Scale=scale.Scale})
 local gradients={}
 for i,width in ipairs({10,5,2})do
  local ring=new('Frame',{Name='GlowLayer'..i,Parent=lighting,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Active=false,ZIndex=30},{round(16)})
  local edge=new('UIStroke',{Parent=ring,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.new(1,1,1),Transparency=({.96,.86,0})[i],Thickness=width})
  local gradient=new('UIGradient',{Parent=edge,Rotation=0,Color=ColorSequence.new(C.themeGlow),
   Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.28,1),NumberSequenceKeypoint.new(.38,.5),NumberSequenceKeypoint.new(.44,.06),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(.56,.06),NumberSequenceKeypoint.new(.62,.5),NumberSequenceKeypoint.new(.72,1),NumberSequenceKeypoint.new(1,1)})})
  gradients[i]=gradient
 end
 local elapsed=0
 onFrame(function(dt)
  if not lighting.Parent then return end
  lightScale.Scale=scale.Scale
  lighting.Position=window.Position lighting.Size=window.Size lighting.Visible=window.Visible and window.GroupTransparency<.95
  if not window.Visible then return end
  elapsed+=dt
  for _,gradient in ipairs(gradients)do gradient.Rotation=(elapsed*50.3125)%360 end
 end)
end
installBorderLight(main)

-- ───────────── sidebar ─────────────
local side=new('Frame',{Name='FloatingSidebar',Parent=main,BackgroundColor3=C.panel,Position=UDim2.fromOffset(12,12),Size=UDim2.new(0,196,1,-24),ZIndex=2},{round(12)})
materialSurface(side,Color3.fromRGB(19,19,19),Color3.fromRGB(19,19,19),12)
side.BackgroundTransparency=.28
local logo=new('Frame',{Parent=side,BackgroundTransparency=1,Size=UDim2.fromOffset(64,64),Position=UDim2.fromOffset(-7,6),ZIndex=3})
new('ImageLabel',{Name='SoraLogo',Parent=logo,BackgroundTransparency=1,Image='rbxassetid://122581593468926',ScaleType=Enum.ScaleType.Fit,Size=UDim2.fromScale(1,1),ZIndex=4})
label({Parent=side,Text='Sora Hub',TextSize=17,Size=UDim2.fromOffset(130,18),Position=UDim2.fromOffset(49,18),ZIndex=3})
label({Parent=side,Text='Roll a Plant',TextSize=12,TextColor3=C.sub,Size=UDim2.fromOffset(130,14),Position=UDim2.fromOffset(49,35),ZIndex=3})
local nav=new('ScrollingFrame',{Name='SidebarNavigation',ScrollBarThickness=2,ScrollBarImageColor3=C.muted,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
 ClipsDescendants=true,Parent=side,BackgroundTransparency=1,Position=UDim2.fromOffset(10,70),Size=UDim2.new(1,-20,1,-144),ZIndex=3},{vlist(1)})
local navSel=new('Frame',{Parent=side,BackgroundColor3=Color3.fromRGB(33,33,33),Size=UDim2.new(1,-20,0,28),Position=UDim2.fromOffset(10,92),ZIndex=2},{round(8)})
local navGlow=new('CanvasGroup',{Name='SelectionGlow',Parent=navSel,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),GroupTransparency=.22,ZIndex=3})
new('UIGradient',{Parent=navGlow,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(.65,.83),NumberSequenceKeypoint.new(1,1)})})
local navBeam=new('Frame',{Parent=navGlow,BackgroundColor3=C.themeGlow,BackgroundTransparency=.65,Size=UDim2.fromScale(1,1),ZIndex=3})
new('UIGradient',{Parent=navBeam,Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})})
local navCap=new('Frame',{Name='SelectionLight',Parent=navSel,BackgroundColor3=Color3.fromRGB(222,198,255),BackgroundTransparency=.2,Size=UDim2.fromOffset(2,14),Position=UDim2.fromOffset(1,7),ZIndex=4},{round(1)})
new('UIGradient',{Parent=navCap,Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,.1),NumberSequenceKeypoint.new(.75,.1),NumberSequenceKeypoint.new(1,1)})})

-- profile row
local prof=new('TextButton',{Name='Profile',Parent=side,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.18,Position=UDim2.new(0,10,1,-72),Size=UDim2.new(1,-20,0,60),ZIndex=3},{round(30)})
do -- profile row visuals
local profileSurface=new('UIGradient',{Parent=prof,Rotation=30,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(20,20,20)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(16,16,16)),ColorSequenceKeypoint.new(1,Color3.fromRGB(12,12,12))})})
local avatar=new('ImageLabel',{Parent=prof,BackgroundColor3=C.field,Size=UDim2.fromOffset(38,38),Position=UDim2.fromOffset(8,11),ZIndex=4,Image='rbxthumb://type=AvatarHeadShot&id='..player.UserId..'&w=150&h=150'},{round(19)})
label({Name='ProfileName',Parent=prof,Text=player.DisplayName,TextSize=16,Size=UDim2.new(1,-80,0,18),Position=UDim2.fromOffset(54,12),ZIndex=4,TextTruncate=Enum.TextTruncate.AtEnd})
local premiumGold=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(160,168,180)),ColorSequenceKeypoint.new(.32,Color3.fromRGB(211,218,228)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(250,252,255)),ColorSequenceKeypoint.new(.68,Color3.fromRGB(211,218,228)),ColorSequenceKeypoint.new(1,Color3.fromRGB(160,168,180))})
local crown=icon(prof,'crown',Color3.new(1,1,1),12,UDim2.fromOffset(60,40)) crown.ZIndex=4
local premium=label({Name='PremiumLabel',Parent=prof,Text='Free',TextSize=12,TextColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(70,32),Size=UDim2.new(1,-91,0,16),ZIndex=4})
local crownGold=new('UIGradient',{Parent=crown,Color=premiumGold,Rotation=25})
local labelGold=new('UIGradient',{Parent=premium,Color=premiumGold})
do
 local chevron=icon(prof,'chevron',C.muted,14,UDim2.new(1,-16,.5,0)) chevron.Name='ProfileChevron' chevron.Rotation=-90 chevron.ZIndex=5
 local t=0
 onFrame(function(dt)
  if not main.Visible then return end
  t+=dt local phase=(t%6)/6 local sweep=-1+2*math.clamp(phase/.65,0,1)
  crownGold.Offset=Vector2.new(sweep*.65,0) labelGold.Offset=Vector2.new(sweep*.65,0)
 end)
 prof.MouseEnter:Connect(function() tw(profileSurface,.4,{Rotation=65},Enum.EasingStyle.Sine) tw(prof,.28,{BackgroundTransparency=0}) tw(chevron,.3,{ImageColor3=C.white}) end)
 prof.MouseLeave:Connect(function() tw(profileSurface,.5,{Rotation=30},Enum.EasingStyle.Sine) tw(prof,.3,{BackgroundTransparency=.18}) tw(chevron,.3,{ImageColor3=C.muted}) end)
end
end

-- ───────────── content / header ─────────────
local content=new('Frame',{Parent=main,BackgroundTransparency=1,Position=UDim2.fromOffset(208,0),Size=UDim2.new(1,-208,1,0),ZIndex=2})
local crumb,pageSub
do
local headerBrand=label({Parent=content,Text='Sora Hub  <font color="#3F3F46">/</font>',RichText=true,TextSize=14,TextColor3=C.sub,Position=UDim2.fromOffset(26,18),Size=UDim2.fromOffset(108,22),ZIndex=3})
local categorySlot=new('Frame',{Parent=content,BackgroundTransparency=1,ClipsDescendants=true,Position=UDim2.fromOffset(104,18),Size=UDim2.new(1,-390,0,24),ZIndex=3})
crumb=label({Parent=categorySlot,Text='',TextSize=14,TextColor3=C.text,Size=UDim2.fromScale(1,1),ZIndex=3})
local function alignHeaderCategory() local width=headerBrand.TextBounds.X if width>0 then categorySlot.Position=UDim2.fromOffset(26+math.ceil(width)+8,18) end end
headerBrand:GetPropertyChangedSignal('TextBounds'):Connect(alignHeaderCategory) task.defer(alignHeaderCategory)
local detailSlot=new('Frame',{Parent=content,BackgroundTransparency=1,ClipsDescendants=true,Position=UDim2.fromOffset(26,45),Size=UDim2.new(1,-100,0,18),ZIndex=3})
pageSub=label({Parent=detailSlot,Text='',TextSize=13,TextColor3=C.sub,Size=UDim2.fromScale(1,1),ZIndex=3})
end

local function windowControl(name,x)
 local b=new('TextButton',{Name=name,Parent=content,Text='',AutoButtonColor=false,BackgroundColor3=C.field,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,x,0,18),Size=UDim2.fromOffset(30,30),ZIndex=4,ClipsDescendants=true},{round(8)})
 return b
end
local closeBtn=windowControl('CloseWindow',-18)
local closeIco=icon(closeBtn,'x',C.sub,16) closeIco.ZIndex=8
local maximizeBtn=windowControl('MaximizeWindow',-52)
local expandGlyph=new('Frame',{Name='ExpandGlyph',Parent=maximizeBtn,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(12,12),ZIndex=8})
for _,corner in ipairs({{0,0},{1,0},{0,1},{1,1}})do
 local x,y=corner[1],corner[2]
 new('Frame',{Parent=expandGlyph,BackgroundColor3=C.sub,AnchorPoint=Vector2.new(x,y),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(5,1),ZIndex=8})
 new('Frame',{Parent=expandGlyph,BackgroundColor3=C.sub,AnchorPoint=Vector2.new(x,y),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(1,5),ZIndex=8})
end
local minimizeBtn=windowControl('MinimizeWindow',-86)
local minGlyph=new('Frame',{Parent=minimizeBtn,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(12,12),ZIndex=8})
new('Frame',{Parent=minGlyph,BackgroundColor3=C.sub,Position=UDim2.fromOffset(1,6),Size=UDim2.fromOffset(10,1),ZIndex=8})
local function animateWindowControl(button,visual,spin)
 local hover=false
 local motion=new('UIScale',{Parent=visual,Scale=1})
 local glow=new('Frame',{Parent=button,BackgroundColor3=C.themeGlow,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=5},{round(8)})
 new('UIGradient',{Parent=glow,Rotation=55,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.5,.7),NumberSequenceKeypoint.new(1,1)})})
 local sweep=new('Frame',{Parent=button,BackgroundColor3=Color3.fromRGB(226,206,255),BackgroundTransparency=1,Rotation=22,Size=UDim2.new(0,16,2,0),Position=UDim2.new(-1,0,-.5,0),ZIndex=6})
 new('UIGradient',{Parent=sweep,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.4),NumberSequenceKeypoint.new(1,1)})})
 button.MouseEnter:Connect(function()
  hover=true
  tw(glow,.25,{BackgroundTransparency=.65},Enum.EasingStyle.Sine) tw(motion,.35,{Scale=1.15}) tw(visual,.4,{Rotation=spin or 0})
  sweep.Position=UDim2.new(-1,0,-.5,0) sweep.BackgroundTransparency=.55
  tw(sweep,.55,{Position=UDim2.new(1.5,0,-.5,0),BackgroundTransparency=1},Enum.EasingStyle.Quart)
 end)
 button.MouseLeave:Connect(function() hover=false tw(glow,.35,{BackgroundTransparency=1},Enum.EasingStyle.Sine) tw(motion,.35,{Scale=1}) tw(visual,.4,{Rotation=0}) end)
 button.MouseButton1Down:Connect(function() tw(motion,.1,{Scale=.8},Enum.EasingStyle.Quad) tw(glow,.1,{BackgroundTransparency=.25}) end)
 button.MouseButton1Up:Connect(function()
  tw(motion,.4,{Scale=hover and 1.15 or 1},Enum.EasingStyle.Back) tw(glow,.35,{BackgroundTransparency=hover and .65 or 1})
  local pulse=new('Frame',{Parent=button,BackgroundColor3=Color3.fromRGB(216,185,255),BackgroundTransparency=.55,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(4,4),ZIndex=7},{round(30)})
  tw(pulse,.45,{Size=UDim2.fromOffset(56,56),BackgroundTransparency=1},Enum.EasingStyle.Quart)
  task.delay(.5,function() pulse:Destroy() end)
 end)
end
animateWindowControl(closeBtn,closeIco,90)
animateWindowControl(maximizeBtn,expandGlyph,90)
animateWindowControl(minimizeBtn,minGlyph,-8)

-- status badge
local statusBadge=new('Frame',{Name='ActivityStatus',Parent=content,BackgroundColor3=Color3.fromRGB(24,24,24),BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-160,0,19),Size=UDim2.fromOffset(110,28),ClipsDescendants=true,ZIndex=3},{round(9)})
local statusDot=new('Frame',{Parent=statusBadge,BackgroundColor3=C.amber,Position=UDim2.fromOffset(12,11),Size=UDim2.fromOffset(6,6),ZIndex=6},{round(3)})
local statusLbl=label({Parent=statusBadge,Text='Connecting',TextSize=16,TextColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(25,0),Size=UDim2.new(1,-32,1,0),ZIndex=6})
do -- status badge motion (scoped to keep the main function under 200 locals)
local statusOrbit={}
for i=1,3 do statusOrbit[i]=new('Frame',{Parent=statusBadge,BackgroundColor3=C.green,BackgroundTransparency=.25,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(2,2),ZIndex=6},{round(2)}) end
local statusTextLight=new('UIGradient',{Parent=statusLbl,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(230,230,235)),ColorSequenceKeypoint.new(.35,Color3.fromRGB(244,237,255)),ColorSequenceKeypoint.new(.5,Color3.new(1,1,1)),ColorSequenceKeypoint.new(.65,Color3.fromRGB(244,237,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(230,230,235))}),Offset=Vector2.new(-1,0)})
do
 local clock=0
 onFrame(function(dt)
  if not main.Visible then return end
  clock+=dt
  local cycle=(clock%4.5)/4.5
  statusTextLight.Offset=Vector2.new(-1+2*math.min(cycle/.55,1),0)
  for i,dot in ipairs(statusOrbit)do
   local angle=clock*1.8+(i-1)*math.pi*2/3
   dot.Position=UDim2.fromOffset(15+math.cos(angle)*8,14+math.sin(angle)*8)
   dot.BackgroundTransparency=.3+.45*(.5+.5*math.sin(angle))
   dot.BackgroundColor3=statusDot.BackgroundColor3
  end
  statusDot.BackgroundTransparency=.08+.22*(.5+.5*math.sin(clock*2.5))
 end)
end
end
local searchButton=new('TextButton',{Name='FunctionSearchButton',Parent=content,Text='',AutoButtonColor=false,BackgroundColor3=C.field,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-120,0,18),Size=UDim2.fromOffset(30,30),ZIndex=190},{round(8)})
local searchIcon=icon(searchButton,'search',C.sub,18) searchIcon.ZIndex=191

local pagesHolder=new('Frame',{Parent=content,BackgroundTransparency=1,Position=UDim2.fromOffset(0,74),Size=UDim2.new(1,0,1,-74),ClipsDescendants=true,ZIndex=2})
new('Frame',{Parent=content,BackgroundColor3=C.border,Position=UDim2.fromOffset(26,73),Size=UDim2.new(1,-52,0,1),ZIndex=3})
local page=new('ScrollingFrame',{Name='Page',Parent=pagesHolder,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ScrollBarThickness=3,ScrollBarImageColor3=C.border,
 AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=2},{pad(26,16,26,20),vlist(12)})

-- ───────────── tool runtime ─────────────
local updateStatus
local function runItem(item,value,onComplete,context)
 if item.Busy or not Hub.Alive then return end
 item.Busy=true
 if updateStatus then updateStatus() end
 task.spawn(function()
  local ok,message=xpcall(function() if item.Callback then item.Callback(value,context or Hub) end end,debug.traceback)
  if not Hub.Alive then return end
  item.Busy=false
  item.LastError=not ok and tostring(message) or nil
  if not ok then
   warn('[Sora Hub] '..tostring(item.Name)..': '..tostring(message))
   local short=tostring(message):match('^[^\n]+') or ''
   short=short:gsub('^.-:%d+: ','')
   toast(tostring(item.Name),short~='' and short or 'Failed','error')
  end
  if item.UpdateView then pcall(item.UpdateView) end
  if onComplete then onComplete(ok) end
  if updateStatus then updateStatus() end
 end)
end
local function refreshValue(item)
 if item.GetValue then local ok,value=pcall(item.GetValue) if ok then item.Value=value end end
end

-- slider drag (one shared listener)
local sliderDrag
connect(UIS.InputChanged,function(input)
 if sliderDrag and(input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then sliderDrag.move(pointer(input).X) end
end)
connect(UIS.InputEnded,function(input)
 if sliderDrag and(input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then local d=sliderDrag sliderDrag=nil d.finish() end
end)
local function sliderWidget(parent,y,minimum,maximum,step,value,onMove,onDone)
 local track=new('Frame',{Name='SliderTrack',Parent=parent,BackgroundColor3=C.field,Position=UDim2.new(0,8,0,y),Size=UDim2.new(1,-16,0,6),ZIndex=3},{round(3)})
 local fill=new('Frame',{Parent=track,BackgroundColor3=C.violet,Size=UDim2.fromScale(0,1),ZIndex=3},{round(3)})
 local knob=new('Frame',{Parent=track,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.fromOffset(16,16),BackgroundColor3=C.white,ZIndex=4},{round(8)})
 local hit=new('TextButton',{Parent=track,Text='',BackgroundTransparency=1,AutoButtonColor=false,AnchorPoint=Vector2.new(0,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.new(1,0,0,30),ZIndex=5})
 local function display(n,animated)
  local ratio=maximum>minimum and math.clamp(((tonumber(n)or minimum)-minimum)/(maximum-minimum),0,1) or 0
  tw(fill,animated and .08 or 0,{Size=UDim2.fromScale(ratio,1)}) tw(knob,animated and .08 or 0,{Position=UDim2.fromScale(ratio,.5)})
 end
 display(value)
 local function move(x)
  if not track.Parent or track.AbsoluteSize.X<=0 then return end
  local ratio=math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
  local n=math.clamp(minimum+math.floor(ratio*(maximum-minimum)/step+.5)*step,minimum,maximum)
  n=tonumber(string.format('%.4f',n))
  display(n,true) onMove(n)
 end
 hit.InputBegan:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  page.ScrollingEnabled=false tw(knob,.12,{Size=UDim2.fromOffset(20,20)})
  sliderDrag={move=move,finish=function() page.ScrollingEnabled=true tw(knob,.18,{Size=UDim2.fromOffset(16,16)}) if onDone then onDone() end end}
  move(pointer(input).X)
 end)
 return display
end

-- thumbnails for units / items supplied by the bridge
local function thumbnail(parent,source,position,size,z)
 local well=new('Frame',{Name='Thumbnail',Parent=parent,Position=position,Size=size,BackgroundColor3=Color3.fromRGB(10,10,10),ZIndex=z},{round(8)})
 if source and source.Parent then
  local ok,visual=pcall(function() return source:Clone() end)
  if ok and visual then
   visual.Name='Visual' visual.Parent=well visual.AnchorPoint=Vector2.zero visual.Position=UDim2.fromScale(0,0) visual.Size=UDim2.fromScale(1,1)
   visual.BackgroundTransparency=1 visual.Visible=true visual.ZIndex=z+1
   for _,s in ipairs(visual:QueryDescendants('LocalScript, Script, ModuleScript'))do s:Destroy() end
   if visual:IsA('ViewportFrame') and source.CurrentCamera then local camera=source.CurrentCamera:Clone() camera.Parent=visual visual.CurrentCamera=camera
   elseif visual:IsA('ImageLabel') then visual.ScaleType=Enum.ScaleType.Fit end
   return well
  end
 end
 icon(well,'user',C.muted,math.floor(math.min(size.X.Offset>0 and size.X.Offset or 40,40)*.5)).ZIndex=z+1
 return well
end

-- ───────────── neumorph button ─────────────
local function styleNeumorph(b,shadow)
 local base=Color3.fromRGB(30,30,30)
 b.BackgroundColor3=base b.TextColor3=Color3.fromRGB(244,244,244) b.AutoButtonColor=false
 shadow.BackgroundColor3=Color3.fromRGB(8,8,8) shadow.BackgroundTransparency=.25
 local function animate(y,col,alpha)
  TS:Create(b,TweenInfo.new(.14),{BackgroundColor3=col,Position=UDim2.fromOffset(0,y)}):Play()
  TS:Create(shadow,TweenInfo.new(.14),{BackgroundTransparency=alpha}):Play()
 end
 b.MouseEnter:Connect(function() animate(0,Color3.fromRGB(39,39,39),.15) end)
 b.MouseLeave:Connect(function() animate(0,base,.25) end)
 b.MouseButton1Down:Connect(function() animate(2,Color3.fromRGB(23,23,23),.65) end)
 b.MouseButton1Up:Connect(function() animate(0,Color3.fromRGB(39,39,39),.15) end)
end
local function glyphFor(text)
 local name=tostring(text):lower()
 return name:find('delete')and'x' or name:find('remove')and'x' or name:find('cancel')and'x' or name:find('stop')and'power' or name:find('record')and'record'
  or name:find('import')and'login' or name:find('export')and'external' or name:find('refresh')and'refresh' or name:find('save')and'check'
  or name:find('load')and'list' or name:find('circle')and'crosshair' or name:find('join')and'login' or name:find('claim')and'gift'
  or name:find('reset')and'refresh' or name:find('copy')and'copy' or name:find('shut')and'power' or name:find('summon')and'star'
  or name:find('test')and'bell' or name:find('guide')and'layers' or name:find('buy')and'coins' or 'arrow'
end
local function sbutton(parent,text,onClick,order,height)
 height=height or 38
 local hold=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,height+4),LayoutOrder=order or 0})
 local shadow=new('Frame',{Parent=hold,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.55,Position=UDim2.fromOffset(0,3),Size=UDim2.new(1,0,0,height),ZIndex=3},{round(12)})
 local b=new('TextButton',{Parent=hold,Text='',TextSize=16,AutoButtonColor=false,Size=UDim2.new(1,0,0,height),ZIndex=4},{round(12)})
 styleNeumorph(b,shadow)
 local caption=label({Name='Caption',Parent=b,Text=text,TextSize=16,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=5,TextTruncate=Enum.TextTruncate.AtEnd})
 local glyph=icon(b,glyphFor(text),C.text,16,UDim2.new(.5,0,.5,0)) glyph.Name='ActionIcon' glyph.ZIndex=5
 local function align()
  local width=TextService:GetTextSize(caption.Text,16,FONT,Vector2.new(1000,100)).X
  glyph.Position=UDim2.new(.5,-width/2-14,.5,0) caption.Position=UDim2.fromOffset(10,0)
 end
 caption:GetPropertyChangedSignal('Text'):Connect(align) align()
 b.MouseEnter:Connect(function() tw(glyph,.2,{ImageColor3=C.themeGlow}) end)
 b.MouseLeave:Connect(function() tw(glyph,.25,{ImageColor3=C.text,Rotation=0}) end)
 b.MouseButton1Down:Connect(function() tw(glyph,.12,{Rotation=-10}) end)
 b.MouseButton1Up:Connect(function() tw(glyph,.24,{Rotation=0}) end)
 b.MouseButton1Click:Connect(function() if onClick then onClick(caption) end end)
 return b,caption,hold
end

-- ───────────── modal choices (Sora dialog) ─────────────
local modal
local function closeModal(runDismiss)
 local m=modal if not m then return end modal=nil
 if runDismiss~=false and m.dismiss then pcall(m.dismiss) end
 tw(m.shade,.2,{BackgroundTransparency=1}) tw(m.dialog,.2,{GroupTransparency=1,Position=UDim2.fromScale(.5,.53)})
 task.delay(.21,function() m.shade:Destroy() m.dialog:Destroy() end)
end
local function modalShell(title,width,height)
 closeModal()
 local mw,mh=main.Size.X.Offset,main.Size.Y.Offset
 width=math.min(width or 520,mw-40) height=math.min(height or 520,mh-40)
 local shade=new('TextButton',{Name='ModalShade',Parent=main,Text='',AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=80})
 local dialog=new('CanvasGroup',{Name='ModalDialog',Parent=main,BackgroundColor3=C.panel,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.53),Size=UDim2.fromOffset(width,height),ZIndex=81,GroupTransparency=1},{round(14)})
 materialSurface(dialog,Color3.fromRGB(17,17,19),Color3.fromRGB(12,12,13),14)
 label({Parent=dialog,Text=tostring(title),TextSize=18,Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-70,0,26),ZIndex=82,TextTruncate=Enum.TextTruncate.AtEnd})
 local x=new('TextButton',{Parent=dialog,Text='',AutoButtonColor=false,BackgroundColor3=C.field,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,12),Size=UDim2.fromOffset(30,30),ZIndex=83},{round(8)})
 local xi=icon(x,'x',C.sub,16) xi.ZIndex=84
 x.MouseEnter:Connect(function() tw(x,.15,{BackgroundTransparency=0}) tw(xi,.3,{Rotation=90,ImageColor3=C.text}) end)
 x.MouseLeave:Connect(function() tw(x,.15,{BackgroundTransparency=1}) tw(xi,.3,{Rotation=0,ImageColor3=C.sub}) end)
 local list=new('ScrollingFrame',{Parent=dialog,BackgroundTransparency=1,Position=UDim2.fromOffset(14,52),Size=UDim2.new(1,-28,1,-64),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=C.border,ZIndex=82},{vlist(6),pad(2,2,8,6)})
 local m={shade=shade,dialog=dialog,list=list}
 modal=m
 x.MouseButton1Click:Connect(function() if modal==m then closeModal() end end)
 shade.MouseButton1Click:Connect(function() if modal==m then closeModal() end end)
 tw(shade,.25,{BackgroundTransparency=.45}) tw(dialog,.3,{GroupTransparency=0,Position=UDim2.fromScale(.5,.5)})
 return m
end
local function fieldBox(parent,placeholder,position,size,z)
 return new('TextBox',{Parent=parent,Text='',PlaceholderText=placeholder or '',PlaceholderColor3=C.muted,TextColor3=C.text,TextSize=15,ClearTextOnFocus=false,
  BackgroundColor3=C.field,Position=position,Size=size,ZIndex=z or 3,TextXAlignment=Enum.TextXAlignment.Left},{round(8),pad(10,0,10,0)})
end
local function miniSwitch(parent,value,position,z)
 local track=new('TextButton',{Parent=parent,Text='',AutoButtonColor=false,AnchorPoint=Vector2.new(1,.5),Position=position,Size=UDim2.fromOffset(38,22),BackgroundColor3=value and C.violet or Color3.fromRGB(8,8,8),ZIndex=z},{round(11)})
 new('Frame',{Parent=track,BackgroundColor3=value and C.white or Color3.fromRGB(155,155,155),Size=UDim2.fromOffset(16,16),Position=value and UDim2.fromOffset(19,3) or UDim2.fromOffset(3,3),ZIndex=z+1},{round(8)})
 return track
end
function Hub:CloseGameChoices() closeModal() if Hub.CloseInlineChoices then Hub:CloseInlineChoices(true) end end
function Hub:OpenChoices(title,entries,onSelect,keepOpen,onDismiss)
 if Hub.CloseInlineChoices then Hub:CloseInlineChoices(true) end
 local hasSlider=false for _,e in ipairs(entries or{})do if type(e)=='table' and e.kind=='Slider' then hasSlider=true break end end
 local m=modalShell(title,hasSlider and 430 or 540,hasSlider and 470 or 540)
 m.dismiss=onDismiss
 local list=m.list
 local render
 local pending=false
 local function choose(entry,value)
  if pending then return end pending=true
  task.spawn(function()
   local ok,result=xpcall(function() return onSelect(entry,value) end,debug.traceback)
   if not Hub.Alive or modal~=m then return end
   pending=false
   if not ok then local short=(tostring(result):match('^[^\n]+') or 'Action failed'):gsub('^.-:%d+: ','') toast(short,nil,'error') warn('[Sora Hub] '..tostring(result)) return end
   if keepOpen and type(result)=='table' and #result>0 then render(result) else closeModal() end
   Hub:RefreshTools()
  end)
 end
 render=function(values)
  for _,child in ipairs(list:GetChildren())do if child:IsA('GuiObject') then child:Destroy() end end
  if #values==0 then label({Parent=list,Text='No options available',TextSize=15,TextColor3=C.muted,Size=UDim2.new(1,0,0,44),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=83}) return end
  for index,entry in ipairs(values)do
   local text=caption(entry)
   local kind=type(entry)=='table' and entry.kind or nil
   if kind=='Transfer' then
    local field=new('Frame',{Parent=list,LayoutOrder=index,BackgroundTransparency=1,Size=UDim2.new(1,0,0,268),ZIndex=83})
    label({Parent=field,Text=entry.readonly and(entry.path and 'Saved as a separate .json file. Send it to a friend.' or 'File saving unavailable. Copy the macro text instead.') or 'Put shared files in FYRELITH-Macros, then select below or paste JSON.',TextSize=14,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,36),ZIndex=84})
    local input=fieldBox(field,'Paste macro JSON here',UDim2.fromOffset(0,42),UDim2.new(1,0,0,150),84)
    input.Text=tostring(entry.value or '') input.MultiLine=true input.TextWrapped=true input.TextYAlignment=Enum.TextYAlignment.Top input.TextSize=13
    local hold=new('Frame',{Parent=field,BackgroundTransparency=1,Position=UDim2.fromOffset(0,202),Size=UDim2.new(1,0,0,42),ZIndex=84})
    sbutton(hold,entry.readonly and 'Copy macro' or 'Import & save',function()
     if entry.readonly then
      local copy=setclipboard or toclipboard
      if type(copy)=='function' and pcall(copy,input.Text) then toast('Macro copied',nil,'success') else input:CaptureFocus() toast('Select and copy the macro text',nil,'info') end
     else choose(entry,input.Text) end
    end)
    if entry.path then label({Parent=field,Text=entry.path,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(0,248),Size=UDim2.new(1,0,0,18),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=84}) end
   elseif kind=='Slider' then
    local field=new('Frame',{Parent=list,LayoutOrder=index,BackgroundColor3=C.field,Size=UDim2.new(1,0,0,74),ZIndex=83},{round(10)})
    label({Parent=field,Text=text,TextSize=15,TextColor3=C.sub,Position=UDim2.fromOffset(12,4),Size=UDim2.new(1,-90,0,30),TextWrapped=true,ZIndex=84})
    local value=tonumber(entry.value) or entry.min or 0
    local number=fieldBox(field,'',UDim2.new(1,-74,0,6),UDim2.fromOffset(62,26),84) number.Text=tostring(value) number.TextXAlignment=Enum.TextXAlignment.Right number.BackgroundColor3=Color3.fromRGB(18,18,18)
    local display
    if (entry.max or 0)>(entry.min or 0) then display=sliderWidget(field,50,entry.min,entry.max,1,value,function(v) value=v number.Text=tostring(v) end,function() choose(entry,value) end) end
    number.FocusLost:Connect(function()
     local n=tonumber(number.Text) if not n then number.Text=tostring(value) return end
     value=math.clamp(math.floor(n+.5),entry.min or n,entry.max or n) number.Text=tostring(value) if display then display(value,true) end choose(entry,value)
    end)
   elseif kind=='Toggle' then
    local field=new('TextButton',{Parent=list,Text='',AutoButtonColor=false,LayoutOrder=index,BackgroundColor3=C.field,Size=UDim2.new(1,0,0,46),ZIndex=83},{round(10)})
    label({Parent=field,Text=text,TextSize=15,TextColor3=C.sub,Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-70,1,0),TextWrapped=true,ZIndex=84})
    local sw=miniSwitch(field,entry.value==true,UDim2.new(1,-10,.5,0),84)
    field.MouseButton1Click:Connect(function() choose(entry,not entry.value) end)
    sw.MouseButton1Click:Connect(function() choose(entry,not entry.value) end)
   elseif kind=='Input' then
    local field=new('Frame',{Parent=list,LayoutOrder=index,BackgroundColor3=C.field,Size=UDim2.new(1,0,0,48),ZIndex=83},{round(10)})
    label({Parent=field,Text=text,TextSize=15,TextColor3=C.sub,Position=UDim2.fromOffset(12,0),Size=UDim2.new(.5,-12,1,0),TextWrapped=true,ZIndex=84})
    local input=fieldBox(field,'Value',UDim2.new(.5,0,0,8),UDim2.new(.5,-8,0,32),84) input.Text=tostring(entry.value or '') input.BackgroundColor3=Color3.fromRGB(18,18,18)
    input.FocusLost:Connect(function() choose(entry,input.Text) end)
   elseif kind=='Priority' then
    local cardFrame=new('Frame',{Parent=list,LayoutOrder=index,BackgroundColor3=C.field,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=83},{round(10),pad(10,10,10,10),vlist(6)})
    local top=new('Frame',{Parent=cardFrame,BackgroundTransparency=1,Size=UDim2.new(1,0,0,52),LayoutOrder=1,ZIndex=84})
    thumbnail(top,entry.visual,UDim2.fromOffset(0,0),UDim2.fromOffset(52,52),84)
    label({Parent=top,Text='#'..tostring(entry.rank or index)..'  '..text,TextSize=15,Position=UDim2.fromOffset(62,2),Size=UDim2.new(1,-62,0,22),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=85})
    label({Parent=top,Text=tostring(entry.price or '')..(entry.tier and('  ·  Tier '..tostring(entry.tier)) or ''),TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(62,26),Size=UDim2.new(1,-62,0,18),ZIndex=85})
    if entry.description and entry.description~='' then label({Parent=cardFrame,LayoutOrder=2,Text=tostring(entry.description),TextSize=13,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=84}) end
    local actions=new('Frame',{Parent=cardFrame,LayoutOrder=3,BackgroundTransparency=1,Size=UDim2.new(1,0,0,30),ZIndex=84},{hlist(6)})
    for _,key in ipairs({'Up','Down','Remove'})do
     local enabled=entry.actions and entry.actions[key]
     local b=new('TextButton',{Parent=actions,Text=key,TextSize=14,TextColor3=enabled and C.text or C.muted,AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(18,18,18),Size=UDim2.new(1/3,-4,1,0),ZIndex=85},{round(8)})
     if enabled then b.MouseButton1Click:Connect(function() choose(entry,key) end) end
    end
   else
    local hasVisual=type(entry)=='table' and entry.visual~=nil
    local description=type(entry)=='table' and(entry.description or entry.detail) or nil
    local tall=hasVisual or(description and description~='')
    local option=new('TextButton',{Parent=list,Text='',AutoButtonColor=false,LayoutOrder=index,BackgroundColor3=C.hover,BackgroundTransparency=(type(entry)=='table' and entry.selected) and 0 or .65,Size=UDim2.new(1,0,0,tall and 66 or 38),ZIndex=83},{round(9)})
    local x=12
    if hasVisual then thumbnail(option,entry.visual,UDim2.fromOffset(8,7),UDim2.fromOffset(52,52),84) x=70 end
    label({Parent=option,Text=text,TextSize=15,TextColor3=(type(entry)=='table' and entry.selected) and C.white or C.sub,Position=UDim2.fromOffset(x,tall and 6 or 0),Size=UDim2.new(1,-x-34,0,tall and 24 or 38),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=85})
    if tall and description and description~='' then
     local meta=tostring(description) if entry.price and entry.price~='' then meta=tostring(entry.price)..'  ·  '..meta end
     label({Parent=option,Text=meta,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(x,30),Size=UDim2.new(1,-x-34,0,32),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=85})
    end
    if type(entry)=='table' and entry.selected then icon(option,'check',C.text,15,UDim2.new(1,-17,.5,0)).ZIndex=85 end
    option.MouseEnter:Connect(function() tw(option,.15,{BackgroundTransparency=0}) end)
    option.MouseLeave:Connect(function() tw(option,.2,{BackgroundTransparency=(type(entry)=='table' and entry.selected) and 0 or .65}) end)
    option.MouseButton1Click:Connect(function() choose(entry) end)
   end
  end
 end
 render(entries or{})
end
function Hub:OpenMacroTransfer(importing)
 local macro=assert(ENV.FyrelithMacro,'Macro controller is not ready')
 local text,path
 if not importing then text,path=macro.ExportShare() end
 local entries={{kind='Transfer',value=text,readonly=not importing,path=path}}
 if importing then for _,filename in ipairs(macro.ListShareFiles())do entries[#entries+1]={name=filename,file=filename} end end
 Hub:OpenChoices(importing and 'Import shared macro' or 'Export shared macro',entries,function(entry,value)
  local name=macro.ImportShare(entry.file or value) toast('Saved macro',name,'success')
 end)
end
local function confirm(title,desc,okText,onOk)
 local m=modalShell(title,360,190)
 m.list.Visible=false
 label({Parent=m.dialog,Text=desc,TextSize=14,TextColor3=C.sub,TextWrapped=true,Position=UDim2.fromOffset(20,52),Size=UDim2.new(1,-40,0,54),ZIndex=82})
 local cancel=new('TextButton',{Parent=m.dialog,Text='Cancel',TextSize=16,TextColor3=C.text,AutoButtonColor=false,BackgroundColor3=C.field,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-118,1,-18),Size=UDim2.fromOffset(86,34),ZIndex=82},{round(8)})
 local ok=new('TextButton',{Parent=m.dialog,Text=okText,TextSize=16,TextColor3=C.onAccent,AutoButtonColor=false,BackgroundColor3=C.accent,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-22,1,-18),Size=UDim2.fromOffset(88,34),ZIndex=82},{round(8)})
 cancel.MouseButton1Click:Connect(function() closeModal() end)
 ok.MouseButton1Click:Connect(function() closeModal() onOk() end)
end

-- ───────────── summon drop card ─────────────
function Hub:ShowSummonDrop(entry)
 if not self.Alive then return end
 self.SummonDropToken=(self.SummonDropToken or 0)+1
 local token=self.SummonDropToken
 if self.SummonDropToast then self.SummonDropToast:Destroy() end
 local record=entry.record or{}
 local cardFrame=new('CanvasGroup',{Name='SummonDropToast',Parent=gui,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.fromOffset(316,92),BackgroundColor3=Color3.fromRGB(23,21,30),GroupTransparency=1,ZIndex=200},{round(14)})
 self.SummonDropToast=cardFrame
 thumbnail(cardFrame,entry.visual,UDim2.fromOffset(9,9),UDim2.fromOffset(74,74),201)
 local rarityColor=record.Rarity=='Secret' and Color3.fromRGB(246,167,205) or C.themeGlow
 label({Parent=cardFrame,Text=tostring(record.Rarity or ''):upper()..(record.Shiny and '  ·  SHINY' or ''),TextSize=13,TextColor3=rarityColor,Position=UDim2.fromOffset(96,10),Size=UDim2.fromOffset(206,20),ZIndex=202})
 label({Parent=cardFrame,Text=tostring(record.Name or entry.name or ''),TextSize=18,Position=UDim2.fromOffset(96,32),Size=UDim2.fromOffset(206,26),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=202})
 label({Parent=cardFrame,Text=(tonumber(record.Count)or 1)>1 and('Obtained  ·  Total '..record.Count) or 'Obtained',TextSize=14,TextColor3=C.sub,Position=UDim2.fromOffset(96,62),Size=UDim2.fromOffset(206,20),ZIndex=202})
 tw(cardFrame,.32,{Position=UDim2.new(.5,0,0,82),GroupTransparency=0})
 task.delay(4,function()
  if not self.Alive or token~=self.SummonDropToken or not cardFrame.Parent then return end
  tw(cardFrame,.22,{GroupTransparency=1,Position=UDim2.new(.5,0,0,76)})
  task.delay(.24,function() if cardFrame.Parent then cardFrame:Destroy() end if self.SummonDropToast==cardFrame then self.SummonDropToast=nil end end)
 end)
end

-- ───────────── system preferences (preserved Fyrelith behaviour) ─────────────
local keyHint={Text=''}
local preferences,preferencePath,HttpService,persistInterface,applyMatchLite,applyBoostFPS,applyPrivacy,applyRendering,applyFPS
do
local function createMatchLite(deps)
 deps=deps or{}
 local world=deps.World or workspace
 local players=deps.Players or game:GetService('Players')
 local run=deps.RunService or game:GetService('RunService')
 local getMatch=deps.GetMatch or function()
  local ready=getgenv().FyrelithGameReady
  return ready and ready.Loader and ready.Loader.IsLobby==false
 end
 local C={Version=2,Alive=true,Enabled=false,BoostFPS=false,Active=false,Changed=0,Errors=0}
 local saved=setmetatable({},{__mode='k'})
 local detached={}
 local tracks=setmetatable({},{__mode='k'})
 local animators={}
 local queue={};local queued=setmetatable({},{__mode='k'});local head=1
 local connections={};local elapsed=0
 local function enqueue(node)
  if node and not queued[node]then queued[node]=true;queue[#queue+1]=node end
 end
 local function classify(node)
  local cursor=node
  local effect=false
  while cursor and cursor~=world do
   local name=cursor.Name
   local lowered=string.lower(name)
   if lowered=='effects'or lowered=='effect'or lowered=='vfx'or lowered=='fx'or lowered=='_effects'or lowered=='_fx'or lowered=='projectiles'then effect=true end
   if name=='_UNITS'or name=='_ENEMIES'or name=='_DEAD_UNITS'or name=='_PETS'then return effect and'fx'or'actor'end
   if name=='FyrelithSmartArea'or name=='FyrelithCircleImpact'then return 'overlay'end
   if cursor:IsA('Model')and players:GetPlayerFromCharacter(cursor)then return 'character'end
   cursor=cursor.Parent
  end
  return 'map'
 end
 local function write(node,key,value)
  local ok,current=pcall(function()return node[key]end)
  if not ok then return end
  local state=saved[node]
  if not state then state={};saved[node]=state end
  if state[key]==nil then state[key]={Value=current}end
  if current~=value then local success=pcall(function()node[key]=value end);if success then C.Changed+=1 else C.Errors+=1 end end
 end
 local function restore(node)
  local state=saved[node]
  if not state then return end
  for key,value in pairs(state)do pcall(function()node[key]=value.Value end)end
  saved[node]=nil
 end
 local function freeze(track)
  if not C.Active then return end
  pcall(function()
   if not tracks[track]then tracks[track]={Speed=track.Speed}end
   track:AdjustSpeed(0)
  end)
 end
 local function watchAnimator(node)
  if animators[node]then return end
  local entry={}
  entry.Played=node.AnimationPlayed:Connect(freeze)
  entry.Destroyed=node.Destroying:Once(function()
   if entry.Played then entry.Played:Disconnect()end
   animators[node]=nil
  end)
  animators[node]=entry
  local ok,playing=pcall(node.GetPlayingAnimationTracks,node)
  if ok then for _,track in ipairs(playing)do freeze(track)end end
 end
 local function restoreAnimations()
  for node,entry in pairs(animators)do entry.Played:Disconnect();entry.Destroyed:Disconnect();animators[node]=nil end
  for track,state in pairs(tracks)do pcall(function()if track.IsPlaying then track:AdjustSpeed(state.Speed)end end)end
  table.clear(tracks)
 end
 local invisible=NumberSequence.new(1)
 local function apply(node)
  if detached[node]then
   if C.BoostFPS then return end
   local parent=detached[node];detached[node]=nil
   if parent.Parent then pcall(function()node.Parent=parent end)end
  end
  if not node.Parent then saved[node]=nil;return end
  if not C.Active and not C.BoostFPS then restore(node);return end
  local kind=classify(node)
  if kind=='overlay'then restore(node);return end
  if node:IsA('Animator')then
   if C.Active and kind=='actor'then watchAnimator(node)end
   return
  end
  local wanted={}
  local function set(key,value)wanted[key]=true;write(node,key,value)end
  if C.BoostFPS then
   if node:IsA('BasePart')and not node:IsA('Terrain')then
    set('Material',Enum.Material.SmoothPlastic);set('MaterialVariant','');set('Reflectance',0);set('CastShadow',false)
    if node:IsA('MeshPart')then set('TextureID','')end
   elseif node:IsA('SpecialMesh')then set('TextureId','')
   elseif node:IsA('Decal')or node:IsA('Texture')then set('Transparency',1)
   elseif node:IsA('Shirt')then set('ShirtTemplate','')
   elseif node:IsA('Pants')then set('PantsTemplate','')
   elseif node:IsA('ShirtGraphic')then set('Graphic','')
   elseif node:IsA('SurfaceAppearance')then
    detached[node]=node.Parent;node.Parent=nil;return
   end
  end
  if C.Active then
   if node:IsA('ParticleEmitter')then
    set('Enabled',false);set('Transparency',invisible);pcall(node.Clear,node)
   elseif node:IsA('Beam')or node:IsA('Trail')then
    set('Enabled',false);set('Transparency',invisible)
   elseif node:IsA('Fire')or node:IsA('Smoke')or node:IsA('Sparkles')or node:IsA('Light')or node:IsA('Highlight')then
    set('Enabled',false)
   elseif kind=='map'or kind=='fx'then
   if node:IsA('BasePart')then
    -- Retain collision, navigation and placement surfaces. Never destroy or anchor actors.
    set('LocalTransparencyModifier',1)
    set('CastShadow',false)
    if node:IsA('Terrain')then set('WaterTransparency',1);set('Decoration',false)end
   elseif node:IsA('Decal')or node:IsA('Texture')then set('Transparency',1)
   elseif node:IsA('SurfaceGui')or node:IsA('BillboardGui')then set('Enabled',false)
   elseif node:IsA('HandleAdornment')then set('Transparency',1)end
   end
  end
  local state=saved[node]
  if state then
   for key,original in pairs(state)do if not wanted[key]then pcall(function()node[key]=original.Value end);state[key]=nil end end
   if not next(state)then saved[node]=nil end
  end
 end
 local selector='BasePart, Decal, Texture, SpecialMesh, SurfaceAppearance, Shirt, Pants, ShirtGraphic, ParticleEmitter, Trail, Beam, Fire, Smoke, Sparkles, Light, Highlight, SurfaceGui, BillboardGui, HandleAdornment, Animator'
 local function scan()
  for _,node in ipairs(world:QueryDescendants(selector))do enqueue(node)end
 end
 local function transition(active)
  if C.Active==active then return end
  C.Active=active
  if active then scan()else
   restoreAnimations()
   for node in pairs(saved)do apply(node)end
  end
 end
 function C.SetEnabled(value)
  C.Enabled=value==true
  if not C.Active and C.RepairOrphanVisibility then C.RepairOrphanVisibility()end
  transition(C.Enabled and getMatch()==true)
  if not C.Enabled and C.RepairOrphanVisibility then C.RepairOrphanVisibility()end
  return true
 end
 function C.SetBoostFPS(value)
  C.BoostFPS=value==true
  for node in pairs(saved)do apply(node)end
  if C.BoostFPS then scan()else for node in pairs(detached)do apply(node)end end
  return true
 end
 function C.RepairLegacyMap()
  -- One-time migration for scenery captured while an older hidden scene was loaded.
  for _,name in ipairs({'_map','_terrain','_road','_water_blocks','Terrain'})do
   local root=world:FindFirstChild(name)
   if root then
    if root:IsA('BasePart')then pcall(function()root.LocalTransparencyModifier=0 end)end
    for _,part in ipairs(root:QueryDescendants('BasePart'))do pcall(function()part.LocalTransparencyModifier=0 end)end
   end
  end
 end
 function C.RepairOrphanVisibility()
  local root=world:FindFirstChild('_map');if not root then return end
  local hidden=false
  for _,part in ipairs(root:QueryDescendants('BasePart'))do
   if part.Transparency<1 then
    if part.LocalTransparencyModifier<.99 then return end
    hidden=true
   end
  end
  if hidden then C.RepairLegacyMap()end
 end
 function C.Step(dt)
  if not C.Alive then return end
  transition(C.Enabled and getMatch()==true)
  -- Limit work per frame so large maps do not stall the UI when switching modes.
  local limit=math.min(#queue,head+191)
  while head<=limit do local node=queue[head];head+=1;queued[node]=nil;apply(node)end
  if head>#queue then table.clear(queue);head=1 end
  elapsed+=dt
  if elapsed>=.5 then
   elapsed=0
   if C.Active or C.BoostFPS then
    for node in pairs(saved)do
     local kind=node.Parent and classify(node)
     if node.Parent and(kind=='actor'or kind=='character'or node:IsA('ParticleEmitter')or node:IsA('Beam')or node:IsA('Trail'))then enqueue(node)end
    end
    for node in pairs(animators)do
     if node.Parent and classify(node)=='actor'then
      local ok,playing=pcall(node.GetPlayingAnimationTracks,node);if ok then for _,track in ipairs(playing)do freeze(track)end end
     end
    end
   end
  end
 end
 function C.Stop()
  if not C.Alive then return end
  C.Alive=false;C.Active=false;C.BoostFPS=false
  for _,connection in ipairs(connections)do connection:Disconnect()end
  restoreAnimations()
  for node in pairs(saved)do restore(node)end
  for node,parent in pairs(detached)do if parent.Parent then pcall(function()node.Parent=parent end)end;detached[node]=nil end
  table.clear(queue);table.clear(queued)
 end
 connections[#connections+1]=world.DescendantAdded:Connect(function(node)if C.Active or C.BoostFPS then enqueue(node)end end)
 connections[#connections+1]=run.Heartbeat:Connect(C.Step)
 return C
end

preferences={FPSLimit=60,Disable3D=false,MatchLite=false,BoostFPS=false,HideUser=true,Scale=1,ToggleKey='RightShift',ShowIcon=true,PrivacyName='Fyrelith'}
preferencePath='.SoraRollAPlant/Interface.json'
HttpService=game:GetService('HttpService')
if type(readfile)=='function' then
    local ok,data=pcall(function()return HttpService:JSONDecode(readfile(preferencePath))end)
    if ok and type(data)=='table'then
        if type(data.FPSLimit)=='number'then preferences.FPSLimit=math.clamp(math.floor(data.FPSLimit),10,240)end
        if type(data.Scale)=='number'then preferences.Scale=math.clamp(data.Scale,.75,1.3)end
        if type(data.Disable3D)=='boolean'then preferences.Disable3D=data.Disable3D end
        if type(data.MatchLite)=='boolean'then preferences.MatchLite=data.MatchLite end
        if type(data.BoostFPS)=='boolean'then preferences.BoostFPS=data.BoostFPS end
        if type(data.HideUser)=='boolean'then preferences.HideUser=data.HideUser end
        if type(data.ShowIcon)=='boolean'then preferences.ShowIcon=data.ShowIcon end
        if type(data.ToggleKey)=='string'then local valid,key=pcall(function()return Enum.KeyCode[data.ToggleKey]end);if valid and key and key~=Enum.KeyCode.Unknown and key~=Enum.KeyCode.Escape then preferences.ToggleKey=data.ToggleKey end end
        if type(data.PrivacyName)=='string'and data.PrivacyName~=''and not data.PrivacyName:find('[%c]')and(utf8.len(data.PrivacyName)or math.huge)<=32 then preferences.PrivacyName=data.PrivacyName end
    end
end
preferences.PrivacyName=preferences.PrivacyName:match('^%s*(.-)%s*$')
if preferences.PrivacyName==''then preferences.PrivacyName='Fyrelith'end
CONFIG.ToggleKey=Enum.KeyCode[preferences.ToggleKey]
keyHint.Text=CONFIG.ToggleKey.Name..' to toggle'
Hub.IconVisible=preferences.ShowIcon
Hub.InterfacePreferences=preferences
persistInterface=function()
    if type(writefile)~='function'then return false end
    if type(makefolder)=='function'then pcall(makefolder,'.SoraRollAPlant')end
    return pcall(writefile,preferencePath,HttpService:JSONEncode(preferences))
end
local rendering=game:GetService('RunService')
local previousMatchLite=getgenv().FyrelithMatchLite
if previousMatchLite and previousMatchLite.Stop then previousMatchLite.Stop()end
local matchLite=createMatchLite()
if previousMatchLite and previousMatchLite.Version~=2 then matchLite.RepairLegacyMap()end
Hub.MatchLite=matchLite
getgenv().FyrelithMatchLite=matchLite
Hub:OnCleanup(matchLite.Stop)
applyMatchLite=function(value)
    preferences.MatchLite=value==true
    matchLite.SetEnabled(preferences.MatchLite)
    persistInterface()
    return true
end
applyBoostFPS=function(value)
    preferences.BoostFPS=value==true
    matchLite.SetBoostFPS(preferences.BoostFPS)
    persistInterface()
    return true
end
local coreGui=game:GetService('CoreGui')
local blackScreen=make('ScreenGui',playerGui,{Name='FyrelithBlackScreen',IgnoreGuiInset=true,DisplayOrder=90,ResetOnSpawn=false,Enabled=false})
pcall(function()blackScreen.ScreenInsets=Enum.ScreenInsets.None end)
make('Frame',blackScreen,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0})
-- Keep the game's result and item-reward interfaces above the black 3D backdrop.
local rewardOrders=setmetatable({},{__mode='k'})
local rewardNames={ResultsUI=true,ItemRewardUI=true,ItemReceivedUI=true,RewardsUI=true,TournamentResultsUI=true}
local function rewardLayer(node)
    if not node:IsA('ScreenGui')or not rewardNames[node.Name]then return end
    if preferences.Disable3D then
        if rewardOrders[node]==nil then rewardOrders[node]=node.DisplayOrder end
        node.DisplayOrder=math.max(node.DisplayOrder,blackScreen.DisplayOrder+1)
    elseif rewardOrders[node]~=nil then node.DisplayOrder=rewardOrders[node];rewardOrders[node]=nil end
end
connect(playerGui.ChildAdded,function(node)rewardLayer(node)end)
local originalText=setmetatable({},{__mode='k'})
local maskedText=setmetatable({},{__mode='k'})
local originalHumanoids=setmetatable({},{__mode='k'})
local watching=setmetatable({},{__mode='k'})
local updating=false
local function anonymize(text)
    local result=tostring(text)
    for _,name in ipairs({player.DisplayName,player.Name})do
        if #name>0 then result=result:gsub(name:gsub('([^%w])','%%%1'),function()return preferences.PrivacyName end)end
    end
    return result
end
local function watchIdentity(node)
    if watching[node]then watching[node]();return end
    if node:IsA('Humanoid')then
        if node.Parent~=player.Character then return end
        originalHumanoids[node]={Name=node.DisplayName,Distance=node.DisplayDistanceType}
        local function paintHumanoid()
            if updating or not preferences.HideUser then return end
            updating=true;node.DisplayName=preferences.PrivacyName;node.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;updating=false
        end
        local a=node:GetPropertyChangedSignal('DisplayName'):Connect(paintHumanoid)
        watching[node]=paintHumanoid
        local b=node:GetPropertyChangedSignal('DisplayDistanceType'):Connect(paintHumanoid)
        table.insert(cleanupTasks,function()a:Disconnect();b:Disconnect()end)
        paintHumanoid();return
    end
    if not(node:IsA('TextLabel')or node:IsA('TextButton'))then return end
    local function paint()
        if updating then return end
        local value=node.Text
        if preferences.HideUser then
            local source=originalText[node]and value==maskedText[node]and originalText[node]or value
            local masked=anonymize(source)
            if masked~=source then
                originalText[node]=source;maskedText[node]=masked
                if masked~=value then updating=true;node.Text=masked;updating=false end
            else
                originalText[node]=nil;maskedText[node]=nil
            end
        end
    end
    local watch=node:GetPropertyChangedSignal('Text'):Connect(paint)
    watching[node]=paint
    node.Destroying:Once(function()watch:Disconnect()end)
    table.insert(cleanupTasks,function()watch:Disconnect()end)
    paint()
end
applyPrivacy=function()
    if preferences.HideUser then
        for _,node in ipairs(playerGui:QueryDescendants('TextLabel, TextButton'))do watchIdentity(node)end
        local playerList=coreGui:FindFirstChild('PlayerList')
        if playerList then for _,node in ipairs(playerList:QueryDescendants('TextLabel, TextButton'))do watchIdentity(node)end end
        if player.Character then for _,node in ipairs(player.Character:QueryDescendants('TextLabel, TextButton, Humanoid'))do watchIdentity(node)end end
    else
        updating=true
        for node,text in pairs(originalText)do if node.Parent then node.Text=text end end
        for node,data in pairs(originalHumanoids)do if node.Parent then node.DisplayName=data.Name;node.DisplayDistanceType=data.Distance end end
        table.clear(originalText);table.clear(maskedText);updating=false
    end
end
function Hub:SetPrivacyName(value)
    value=tostring(value or''):match('^%s*(.-)%s*$')
    if value==''then value='Fyrelith'end
    assert(not value:find('[%c]')and(utf8.len(value)or math.huge)<=32,'Use a display name of up to 32 characters')
    preferences.PrivacyName=value;applyPrivacy();persistInterface()
    return value
end
function Hub:SetToggleKey(key)
    assert(typeof(key)=='EnumItem'and key.EnumType==Enum.KeyCode and key~=Enum.KeyCode.Unknown and key~=Enum.KeyCode.Escape,'Choose a keyboard key')
    CONFIG.ToggleKey=key;preferences.ToggleKey=key.Name;keyHint.Text=key.Name..' to toggle';persistInterface()
end
function Hub:AcceptToggleKeyInput(input)
    if not Hub.CapturingToggleKey then return end
    if input.UserInputType~=Enum.UserInputType.Keyboard then return end
    Hub.IgnoreToggleInput=input
    -- Roblox can reuse the same InputObject for later presses of this key.
    task.defer(function()if Hub.IgnoreToggleInput==input then Hub.IgnoreToggleInput=nil end end)
    local target=Hub.CapturingToggleKey;Hub.CapturingToggleKey=nil
    if input.KeyCode~=Enum.KeyCode.Escape and input.KeyCode~=Enum.KeyCode.Unknown then Hub:SetToggleKey(input.KeyCode)end
    if target.Parent then target.Text=CONFIG.ToggleKey.Name end
    return true
end
connect(UIS.InputBegan,function(input)Hub:AcceptToggleKeyInput(input)end)
connect(UIS.InputEnded,function(input)if Hub.IgnoreToggleInput==input then Hub.IgnoreToggleInput=nil end end)
local function watchCharacter(character)
    connect(character.DescendantAdded,function(node)
        if preferences.HideUser then task.defer(function()if Hub.Alive and node.Parent then watchIdentity(node)end end)end
    end)
    if preferences.HideUser then for _,node in ipairs(character:QueryDescendants('TextLabel, TextButton, Humanoid'))do watchIdentity(node)end end
end
connect(player.CharacterAdded,watchCharacter)
if player.Character then watchCharacter(player.Character)end
connect(playerGui.DescendantAdded,function(node)
    if preferences.HideUser then task.defer(function()if Hub.Alive and node.Parent then watchIdentity(node)end end)end
end)
connect(coreGui.DescendantAdded,function(node)
    if not preferences.HideUser or not(node:IsA('TextLabel')or node:IsA('TextButton'))then return end
    local playerList=coreGui:FindFirstChild('PlayerList')
    if playerList and node:IsDescendantOf(playerList)then
        task.defer(function()if Hub.Alive and node.Parent then watchIdentity(node)end end)
    end
end)
applyRendering=function(value)
    local ok,err=pcall(function()rendering:Set3dRenderingEnabled(not value)end)
    if not ok then return false,tostring(err)end
    preferences.Disable3D=value;blackScreen.Enabled=value
    for _,node in ipairs(playerGui:GetChildren())do rewardLayer(node)end
    return true
end
applyFPS=function(value)
    if type(setfpscap)~='function'then return false,'FPS limit is unavailable in this environment'end
    local ok,err=pcall(setfpscap,value)
    if ok then preferences.FPSLimit=value end
    return ok,err
end
Hub:OnCleanup(function()
    for node,order in pairs(rewardOrders)do if node.Parent then node.DisplayOrder=order end end
    pcall(function()rendering:Set3dRenderingEnabled(true)end)
    blackScreen:Destroy()
    preferences.HideUser=false;applyPrivacy()
end)
task.defer(function()
    if not Hub.Alive then return end
    Hub:SetScale(preferences.Scale)
    applyFPS(preferences.FPSLimit)
    applyRendering(preferences.Disable3D)
    matchLite.SetEnabled(preferences.MatchLite)
    matchLite.SetBoostFPS(preferences.BoostFPS)
    applyPrivacy()
    if Hub.SetIconVisible then Hub:SetIconVisible(preferences.ShowIcon)end
end)
end

-- ───────────── navigation model ─────────────
-- Categories come from the Fyrelith bridge; some bridge groups move to their own page.
local NAV={
 {key='Home',name='Home',icon='home',fixed=true},
 {section='Farm Options'},
 {key='Farm',name='Farm',icon='gamepad'},
 {key='Market',name='Market',icon='coins',fixed=true},
 {key='Pets',name='Pets',icon='users',fixed=true},
 {key='Auto Join',name='Join & Match',icon='play'},
 {key='Challenge',name='Challenge',icon='trophy'},
 {key='Dungeon',name='Dungeon',icon='swords'},
 {key='Event',name='Event',icon='sun'},
 {section='Summon & More'},
 {key='Summon',name='Summon',icon='star'},
 {key='Shop',name='Shop & Traits',icon='coins'},
 {key='Party',name='Party',icon='users'},
 {section='Macro'},
 {key='Auto Play',name='Auto Play',icon='gamepad'},
 {key='Macro',name='Macro',icon='record'},
 {section='Setting'},
 {key='Misc',name='Rewards',icon='gift'},
 {key='Webhook',name='Webhook',icon='bell'},
 {key='Settings',name='Settings',icon='settings',fixed=true},
}
local NAV_BY_KEY={} for _,n in ipairs(NAV)do if n.key then NAV_BY_KEY[n.key]=n end end
-- Bridge groups that belong on another page (matched case-insensitively on the group title).
local GROUP_RULES={
 {'auto challenge','Challenge'},
 {'gold shop','Shop'},{'merchant','Shop'},{'trait','Shop'},{'void','Shop'},{'summer shop','Shop'},
}
local groupKey
local pageCache=setmetatable({},{__mode='k'})
local function pageOf(item)
 local cached=pageCache[item]
 if cached and cached.c==item.Category and cached.g==item.Group then return cached.p end
 local result
 local group=groupKey(item):lower()
 for _,rule in ipairs(GROUP_RULES)do
  if group:find(rule[1],1,true) and not(rule[2]=='Challenge' and item.Category=='Dungeon') then result=rule[2] break end
 end
 if not result then result=NAV_BY_KEY[item.Category] and item.Category or 'Misc' end
 pageCache[item]={c=item.Category,g=item.Group,p=result}
 return result
end
-- Repairs double-encoded punctuation from the original text and softens ALL-CAPS titles.
local tidy=tidyText
local function titleCase(text)
 text=tidy(text)
 if text:find('%l') then return text end
 return (text:lower():gsub("(%a)([%w']*)",function(a,b) return a:upper()..b end))
end
-- Same-named groups that differ only in case share one card; unit buff loops get their own card.
groupKey=function(item)
 local name=tostring(item.Name):lower()
 if item.Category=='Auto Play' and(name:find('^auto buff') or name:find('loop status$')) then return 'Buff Loops' end
 return titleCase(item.Group or item.Category or 'Tools')
end
Hub.PageOf=pageOf
local function itemAvailable(item)
 if not item.Available then return true end
 local ok,value=pcall(item.Available) return ok and value==true
end
local function pageItems(key)
 local out={}
 for _,item in ipairs(Hub.Items)do if pageOf(item)==key and itemAvailable(item) then out[#out+1]=item end end
 return out
end

local current='Home'
local navItems={}
local renderPage
local navOrder=0
local function navSection(text)
 navOrder+=1
 local f=new('Frame',{Name='Section_'..text,Parent=nav,BackgroundTransparency=1,Size=UDim2.new(1,0,0,22),LayoutOrder=navOrder,ZIndex=3})
 label({Parent=f,Text=text,TextSize=12,TextColor3=C.muted,Size=UDim2.new(1,-10,0,14),Position=UDim2.fromOffset(10,5),ZIndex=3})
 return f
end
local function animateNavigation(key)
 local item=navItems[key] if not item then return end
 local motion=item.image:FindFirstChildWhichIsA('UIScale') or new('UIScale',{Parent=item.image})
 local serial=(navSel:GetAttribute('BubbleClick') or 0)+1
 navSel:SetAttribute('BubbleClick',serial)
 task.spawn(function()
  local elapsed=0
  while alive() and navSel.Parent and navSel:GetAttribute('BubbleClick')==serial do
   local wave=math.exp(-4.7*elapsed)*math.sin(17*elapsed)
   navSel.Size=UDim2.new(1,-20+10*wave,0,28-8*wave)
   motion.Scale=1-.38*wave item.image.Rotation=-22*wave
   if elapsed>=1.15 then break end
   elapsed+=Run.RenderStepped:Wait()
  end
  if navSel:GetAttribute('BubbleClick')==serial then navSel.Size=UDim2.new(1,-20,0,28) end
  motion.Scale=1 item.image.Rotation=0
 end)
 navGlow.GroupTransparency=0 tw(navGlow,.65,{GroupTransparency=.28},Enum.EasingStyle.Sine)
 navCap.BackgroundTransparency=0 tw(navCap,.55,{BackgroundTransparency=.22})
end
local function placeNavSelection(instant)
 local item=navItems[current]
 if not item or not item.btn.Visible then navSel.Visible=false return end
 local top=item.btn.AbsolutePosition.Y
 navSel.Visible=top>=nav.AbsolutePosition.Y-1 and top+item.btn.AbsoluteSize.Y<=nav.AbsolutePosition.Y+nav.AbsoluteSize.Y+1
 local y=(top-side.AbsolutePosition.Y)/scale.Scale
 if instant then navSel.Position=UDim2.fromOffset(10,y) else tw(navSel,.32,{Position=UDim2.fromOffset(10,y)}) end
end
nav:GetPropertyChangedSignal('CanvasPosition'):Connect(function() task.defer(placeNavSelection,true) end)

local headerSerial=0
local function subtitleFor(key)
 if key=='Home' then return 'Roll a Plant  ·  '..(Hub.ConnectionState=='ready' and 'Controllers connected' or Hub.ConnectionState=='stopped' and 'Controllers offline' or 'Connecting controllers') end
 if key=='Settings' then return 'Interface, performance and privacy' end
 local items=pageItems(key) local enabled=0
 for _,item in ipairs(items)do if item.Kind=='Toggle' and item.Value==true then enabled+=1 end end
 return #items..' functions  ·  '..enabled..' enabled'
end
local function setHeader(key,instant)
 headerSerial+=1 local serial=headerSerial
 local info=NAV_BY_KEY[key]
 local function apply()
  if serial~=headerSerial then return end
  crumb.Text=info and info.name or key pageSub.Text=subtitleFor(key)
  if instant then crumb.Position=UDim2.new() pageSub.Position=UDim2.new() crumb.TextTransparency=0 pageSub.TextTransparency=0 return end
  crumb.TextTransparency=1 pageSub.TextTransparency=1 crumb.Position=UDim2.fromOffset(0,12) pageSub.Position=UDim2.fromOffset(0,9)
  tw(crumb,.36,{TextTransparency=0,Position=UDim2.new()}) tw(pageSub,.44,{TextTransparency=0,Position=UDim2.new()})
 end
 if instant then apply() else
  tw(crumb,.12,{TextTransparency=1,Position=UDim2.fromOffset(0,-10)},Enum.EasingStyle.Quad)
  tw(pageSub,.12,{TextTransparency=1,Position=UDim2.fromOffset(0,-7)},Enum.EasingStyle.Quad)
  task.delay(.14,apply)
 end
end
local function showPage(key,instant)
 if not navItems[key] then key='Home' end
 animateNavigation(key)
 if Hub.CloseInlineChoices then Hub:CloseInlineChoices(true) end
 local changed=current~=key
 current=key
 for k,x in pairs(navItems)do
  tw(x.lbl,.2,{TextColor3=k==key and C.text or C.sub}) tw(x.image,.2,{ImageColor3=k==key and C.text or C.sub})
 end
 task.defer(placeNavSelection,instant)
 setHeader(key,instant)
 if changed or instant then renderPage(not instant,true) end
end
Hub.ShowPage=showPage
for _,info in ipairs(NAV)do
 if info.section then info.frame=navSection(info.section)
 else
  navOrder+=1
  local key=info.key
  local b=new('TextButton',{Name='Nav_'..key,Parent=nav,Text='',AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.new(1,0,0,28),LayoutOrder=navOrder,ZIndex=4})
  local image=icon(b,info.icon,C.sub,16,UDim2.fromOffset(21,14)) image.ZIndex=6
  local l=label({Parent=b,Text=info.name,TextSize=16,TextColor3=C.sub,Size=UDim2.new(1,-50,1,0),Position=UDim2.fromOffset(44,0),ZIndex=5})
  b.MouseEnter:Connect(function() if current~=key then tw(l,.15,{TextColor3=C.text}) end end)
  b.MouseLeave:Connect(function() if current~=key then tw(l,.15,{TextColor3=C.sub}) end end)
  b.MouseButton1Click:Connect(function() showPage(key) end)
  navItems[key]={btn=b,lbl=l,image=image,info=info}
 end
end
-- Hide categories with no functions; a section disappears with its last page.
local function updateNavVisibility()
 local ready=#Hub.Items>0
 local counts={}
 for _,item in ipairs(Hub.Items)do if itemAvailable(item) then local k=pageOf(item) counts[k]=(counts[k] or 0)+1 end end
 local sectionFrame,sectionHas
 local function closeSection() if sectionFrame then sectionFrame.Visible=sectionHas end end
 for _,info in ipairs(NAV)do
  if info.section then closeSection() sectionFrame=info.frame sectionHas=false
  else
   local visible=info.fixed or not ready or (counts[info.key] or 0)>0
   if not ready and not info.fixed then visible=false end
   navItems[info.key].btn.Visible=visible
   if visible and sectionFrame then sectionHas=true end
  end
 end
 closeSection()
 if not navItems[current].btn.Visible then showPage('Home',true) end
 task.defer(placeNavSelection,true)
end

-- ───────────── page building ─────────────
local ord=0
local function nextOrd() ord+=1 return ord end
local revealCards={}
local function card(parent,title,stateKey,glyph)
 local holder=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=nextOrd()})
 local c=new(touch and 'Frame' or 'CanvasGroup',{Parent=holder,Name='inner',BackgroundColor3=C.card,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=2},{round(12),pad(16,14,16,16),vlist(8)})
 -- Auto-sized cards must not contain a full-size background layout item (Sora rule).
 c.BackgroundColor3=Color3.fromRGB(15,15,15) c.BackgroundTransparency=.28
 revealCards[#revealCards+1]=c
 local body=new(touch and 'Frame' or 'CanvasGroup',{Name='Body',Parent=c,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=1},{vlist(4)})
 if title then
  local header=new('Frame',{Name='Header',Parent=c,BackgroundTransparency=1,Size=UDim2.new(1,0,0,22),LayoutOrder=0})
  local x=0
  if glyph then icon(header,glyph,C.themeGlow,16,UDim2.fromOffset(8,11)).ZIndex=3 x=24 end
  label({Parent=header,Text=title,TextSize=16,Position=UDim2.fromOffset(x,0),Size=UDim2.new(1,-x-26,0,22),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
  if stateKey then
   local hit=new('TextButton',{Name='CollapseCard',Parent=header,Text='',AutoButtonColor=false,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(26,22),ZIndex=8})
   local arrow=icon(hit,'chevron',C.sub,14) arrow.ZIndex=9
   -- Sora collapse: pin card and slot heights, tween both together (so the column below flows
   -- smoothly), fade the content, then hand control back to auto-size.
   local serial=0
   local function paint(animated)
    local collapsed=Hub.CollapsedGroups[stateKey]==true
    if not animated then
     body.Visible=not collapsed arrow.Rotation=collapsed and -90 or 0
     if body:IsA('CanvasGroup') then body.GroupTransparency=collapsed and 1 or 0 end
     return
    end
    serial+=1 local token=serial
    tw(arrow,.3,{Rotation=collapsed and -90 or 0},Enum.EasingStyle.Sine)
    local s=math.max(scale.Scale,.01)
    local holder=c.Parent
    local current=c.AbsoluteSize.Y/s -- read before disabling auto-size, which would zero it
    holder.AutomaticSize=Enum.AutomaticSize.None holder.Size=UDim2.new(1,0,0,current)
    c.AutomaticSize=Enum.AutomaticSize.None c.Size=UDim2.new(1,0,0,current) c.ClipsDescendants=true
    body.Visible=true
    if body:IsA('CanvasGroup') then tw(body,collapsed and .2 or .32,{GroupTransparency=collapsed and 1 or 0},Enum.EasingStyle.Sine) end
    task.defer(function()
     if token~=serial or not c.Parent then return end
     local layout=body:FindFirstChildOfClass('UIListLayout')
     local expanded=22+8+layout.AbsoluteContentSize.Y/s+14+16
     local target=UDim2.new(1,0,0,collapsed and 52 or expanded)
     tw(c,.4,{Size=target},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
     tw(holder,.4,{Size=target},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
     task.delay(.41,function()
      if token~=serial or not c.Parent then return end
      body.Visible=not collapsed
      c.AutomaticSize=Enum.AutomaticSize.Y c.Size=UDim2.new(1,0,0,0) c.ClipsDescendants=false
      holder.Size=UDim2.new(1,0,0,0) holder.AutomaticSize=Enum.AutomaticSize.Y
     end)
    end)
   end
   paint(false)
   hit.MouseButton1Click:Connect(function() if Hub.CloseInlineChoices then Hub:CloseInlineChoices(true) end Hub.CollapsedGroups[stateKey]=not Hub.CollapsedGroups[stateKey] paint(true) end)
   hit.MouseEnter:Connect(function() tw(arrow,.15,{ImageColor3=C.white}) end)
   hit.MouseLeave:Connect(function() tw(arrow,.2,{ImageColor3=C.sub}) end)
  end
 end
 return body,c
end
local function columns(parent,count)
 local row=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=nextOrd()},{hlist(12)})
 local out={}
 for i=1,count do out[i]=new('Frame',{Parent=row,BackgroundTransparency=1,Size=UDim2.new(1/count,count>1 and -6 or 0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=i},{vlist(12)}) end
 return out
end
local function rowBase(parent,h,order)
 local r=new('TextButton',{Parent=parent,Text='',AutoButtonColor=false,BackgroundColor3=C.hover,BackgroundTransparency=1,Size=UDim2.new(1,0,0,h),LayoutOrder=order or 0},{round(8)})
 r.MouseEnter:Connect(function() tw(r,.15,{BackgroundTransparency=.4}) end)
 r.MouseLeave:Connect(function() tw(r,.15,{BackgroundTransparency=1}) end)
 return r
end
local function switchMotion(knob,target)
 local origin=knob.Position
 local serial=(knob:GetAttribute('MotionSerial') or 0)+1
 knob:SetAttribute('MotionSerial',serial)
 task.spawn(function()
  local began=os.clock()
  repeat
   local progress=math.clamp((os.clock()-began)/.5,0,1)
   local lo,hi=0,1
   for _=1,14 do local t=(lo+hi)/2 local x=3*(1-t)^2*t*.26+3*(1-t)*t^2*.46+t^3 if x<progress then lo=t else hi=t end end
   local t=(lo+hi)/2 local y=3*(1-t)^2*t*2+3*(1-t)*t^2*.71+t^3
   if not knob.Parent or knob:GetAttribute('MotionSerial')~=serial then return end
   knob.Position=origin:Lerp(target,y)
   if progress>=1 then break end
   Run.RenderStepped:Wait()
  until false
  knob.Position=target
 end)
end

-- inline dropdown (Sora "Select an option" list with search)
local openDrop
function Hub:IsInlineOpen() return openDrop~=nil end
function Hub:CloseInlineChoices(immediate)
 local s=openDrop if not s then return end openDrop=nil
 if s.outside then s.outside:Disconnect() end
 if s.onDismiss then local fn=s.onDismiss s.onDismiss=nil task.spawn(pcall,fn) end
 if s.arrow and s.arrow.Parent then tw(s.arrow,.3,{Rotation=0}) end
 if s.row.Parent then if immediate then s.row.Size=UDim2.new(1,0,0,s.base) else tw(s.row,.32,{Size=UDim2.new(1,0,0,s.base)}) end end
 if s.pop.Parent then
  if immediate then s.pop:Destroy() else local p=s.pop tw(p,.28,{Size=UDim2.new(1,0,0,0)}) task.delay(.3,function() if p.Parent then p:Destroy() end end) end
 end
 if s.onClosed then pcall(s.onClosed) end
 if Hub.PendingRefresh then task.delay(immediate and 0 or .34,function() if Hub.Alive and not openDrop then Hub:RefreshTools() end end) end
end
-- opts.keepOpen: picking keeps the list open; onPick(entry,value) may return the refreshed entries.
-- Entries of kind 'Toggle' act as checkboxes (value flips); entry.visual / entry.detail add a thumbnail row.
local function openDropdown(row,base,arrow,entries,onPick,opts)
 opts=opts or{}
 Hub:CloseInlineChoices(true)
 local pop=new('Frame',{Name='InlineDropdown',Parent=row,BackgroundColor3=Color3.fromRGB(10,10,10),Position=UDim2.new(0,0,0,base),Size=UDim2.new(1,0,0,0),ClipsDescendants=true,ZIndex=20},{round(10)})
 local state={row=row,pop=pop,arrow=arrow,base=base,onDismiss=opts.onDismiss,onClosed=opts.onClosed}
 openDrop=state
 local searchBox,top,list,empty
 local entriesUI={}
 local pending=false
 local function rowHeight(o) return(type(o)=='table' and(o.visual~=nil or(o.detail and o.detail~=''))) and 46 or 34 end
 local function resize(animated)
  local total,shown=0,0
  for _,e in ipairs(entriesUI)do if e.button.Visible then shown+=1 if shown<=7 then total+=e.h end end end
  empty.Visible=shown==0
  local height=math.max(total,30)+top+6
  list.Size=UDim2.new(1,0,0,height-top)
  if animated then tw(row,.3,{Size=UDim2.new(1,0,0,base+4+height)}) tw(pop,.3,{Size=UDim2.new(1,0,0,height)})
  else row.Size=UDim2.new(1,0,0,base+4+height) pop.Size=UDim2.new(1,0,0,height) end
 end
 local fill
 local function choose(o,value)
  if pending or openDrop~=state then return end
  if not opts.keepOpen then
   Hub:CloseInlineChoices()
   task.spawn(function()
    local ok,err=xpcall(function() return onPick(o,value) end,debug.traceback)
    if not ok then toast(((tostring(err):match('^[^\n]+') or 'Selection failed'):gsub('^.-:%d+: ','')),nil,'error') end
   end)
   return
  end
  pending=true
  task.spawn(function()
   local ok,result=xpcall(function() return onPick(o,value) end,debug.traceback)
   pending=false
   if openDrop~=state then return end
   if not ok then toast(((tostring(result):match('^[^\n]+') or 'Selection failed'):gsub('^.-:%d+: ','')),nil,'error') return end
   -- Single-choice lists (one checkmark before and after; no checkbox rows) close like a Select.
   local function radio(list)
    local selected=0
    for _,e in ipairs(list or{})do
     if type(e)=='table' then
      if e.kind=='Toggle' then return false end
      if e.selected==true then selected+=1 end
     end
    end
    return selected==1
   end
   if type(result)=='table' and radio(state.values) and radio(result) then
    state.values=result
    Hub:CloseInlineChoices()
    return
   end
   if type(result)=='table' then fill(result,true) end
  end)
 end
 fill=function(values,keepScroll)
  state.values=values
  local scroll=list and list.CanvasPosition
  if list then list:Destroy() end
  table.clear(entriesUI)
  local count=#values
  local searchable=count>7
  top=searchable and 48 or 6
  list=new('ScrollingFrame',{Parent=pop,BackgroundTransparency=1,Position=UDim2.fromOffset(0,top),Size=UDim2.new(1,0,0,0),ScrollBarThickness=2,ScrollBarImageColor3=C.muted,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=21},{pad(5,0,5,5),vlist(0)})
  if not empty then empty=label({Parent=pop,Text='',TextSize=13,TextColor3=C.muted,Size=UDim2.new(1,-24,0,30),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=24}) end
  empty.Position=UDim2.fromOffset(12,top) empty.Text=count==0 and 'No options available yet' or 'No results'
  for i,o in ipairs(values)do
   local isToggle=type(o)=='table' and o.kind=='Toggle'
   local selected=type(o)=='table' and(o.selected==true or(isToggle and o.value==true))
   local hasVisual=type(o)=='table' and o.visual~=nil
   local detail=type(o)=='table' and o.detail and o.detail~='' and tidyText(o.detail) or nil
   local h=rowHeight(o)
   local ob=new('TextButton',{Parent=list,Text='',AutoButtonColor=false,BackgroundColor3=C.hover,BackgroundTransparency=selected and 0 or 1,Size=UDim2.new(1,0,0,h),LayoutOrder=i,ZIndex=22},{round(7)})
   local x=10
   if hasVisual then thumbnail(ob,o.visual,UDim2.fromOffset(4,(h-28)/2),UDim2.fromOffset(28,28),23) x=40 end
   local text=label({Parent=ob,Text=caption(o),TextSize=15,TextColor3=selected and C.white or C.sub,TextTransparency=keepScroll and 0 or 1,Size=UDim2.new(1,-x-30,0,detail and 22 or h),Position=UDim2.fromOffset(x,detail and 3 or 0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=23})
   if detail then label({Parent=ob,Text=detail,TextSize=12,TextColor3=C.muted,Size=UDim2.new(1,-x-30,0,18),Position=UDim2.fromOffset(x,24),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=23}) end
   local check=icon(ob,'check',C.text,15,UDim2.new(1,-17,.5,0)) check.ZIndex=23 check.Visible=selected
   entriesUI[#entriesUI+1]={button=ob,text=caption(o):lower(),h=h}
   if not keepScroll then task.delay(.045+math.min(i-1,6)*.025,function() if pop.Parent and openDrop==state then tw(text,.26,{TextTransparency=0},Enum.EasingStyle.Sine) end end) end
   ob.MouseEnter:Connect(function() if not selected then tw(ob,.15,{BackgroundTransparency=.45}) end end)
   ob.MouseLeave:Connect(function() if not selected then tw(ob,.2,{BackgroundTransparency=1}) end end)
   ob.MouseButton1Click:Connect(function() if isToggle then choose(o,not o.value) else choose(o) end end)
  end
  if searchable and not searchBox then
   local wrap=new('Frame',{Parent=pop,BackgroundColor3=C.field,Position=UDim2.fromOffset(7,7),Size=UDim2.new(1,-14,0,34),ZIndex=22},{round(8)})
   icon(wrap,'search',C.sub,14,UDim2.fromOffset(18,17)).ZIndex=24
   searchBox=new('TextBox',{Name='DropdownSearch',Parent=wrap,Text='',PlaceholderText='Search...',PlaceholderColor3=C.muted,TextColor3=C.text,TextSize=15,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Position=UDim2.fromOffset(34,0),Size=UDim2.new(1,-44,1,0),ZIndex=24})
   searchBox:GetPropertyChangedSignal('Text'):Connect(function()
    local query=searchBox.Text:lower():match('^%s*(.-)%s*$')
    for _,e in ipairs(entriesUI)do e.button.Visible=query=='' or e.text:find(query,1,true)~=nil end
    list.CanvasPosition=Vector2.zero resize(true)
   end)
  end
  if searchBox and searchBox.Text~='' then
   local query=searchBox.Text:lower():match('^%s*(.-)%s*$')
   for _,e in ipairs(entriesUI)do e.button.Visible=query=='' or e.text:find(query,1,true)~=nil end
  end
  if keepScroll and scroll then list.CanvasPosition=scroll task.defer(function() if list.Parent then list.CanvasPosition=scroll end end) end
  resize(keepScroll)
 end
 fill(entries,false)
 -- grow in from zero for the opening motion
 local target=pop.Size row.Size=UDim2.new(1,0,0,base) pop.Size=UDim2.new(1,0,0,0)
 tw(arrow,.35,{Rotation=180})
 tw(row,.42,{Size=UDim2.new(1,0,0,base+4+target.Y.Offset)}) tw(pop,.42,{Size=target})
 state.outside=UIS.InputBegan:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  if not row.Parent then Hub:CloseInlineChoices(true) return end
  if not inside(row,pointer(input)) then Hub:CloseInlineChoices() end
 end)
 -- keep the opened list inside the scroll view
 task.delay(.45,function()
  if openDrop~=state or not row.Parent then return end
  local overflow=row.AbsolutePosition.Y+row.AbsoluteSize.Y-(page.AbsolutePosition.Y+page.AbsoluteSize.Y-10)
  if overflow>0 then tw(page,.28,{CanvasPosition=Vector2.new(0,page.CanvasPosition.Y+overflow/scale.Scale)}) end
 end)
 return state
end

-- control rows -----------------------------------------------------------
local Controls={}
local function nameLabel(parent,item,width,height,y)
 return label({Parent=parent,Text=tidy(item.Name),TextSize=15,TextColor3=C.sub,Position=UDim2.fromOffset(8,y or 0),Size=UDim2.new(width,-12,0,height),TextWrapped=true,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
end
local function descLabel(parent,item,y,width)
 do return 0 end
 label({Parent=parent,Text=item.Description,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(8,y),Size=UDim2.new(width or 1,-16,0,28),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=3})
 return 30
end
function Controls.Toggle(parent,item,order)
 local hasDesc=false -- Sora style: titles only, no description lines
 local r=rowBase(parent,hasDesc and 64 or 38,order)
 nameLabel(r,item,1,hasDesc and 28 or 38,hasDesc and 4 or 0).Size=UDim2.new(1,-64,0,hasDesc and 28 or 38)
 if hasDesc then descLabel(r,item,32,1) end
 local track=new('Frame',{Parent=r,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,8),Size=UDim2.fromOffset(38,22),BackgroundColor3=Color3.fromRGB(8,8,8),ZIndex=3},{round(11)})
 local knob=new('Frame',{Parent=track,BackgroundColor3=Color3.fromRGB(155,155,155),Size=UDim2.fromOffset(16,16),Position=UDim2.fromOffset(3,3),ZIndex=4},{round(8)})
 local shown
 local function visual(v,instant)
  v=v==true if shown==v then return end shown=v
  local target=v and UDim2.fromOffset(19,3) or UDim2.fromOffset(3,3)
  if instant then track.BackgroundColor3=v and C.violet or Color3.fromRGB(8,8,8) knob.BackgroundColor3=v and C.white or Color3.fromRGB(155,155,155) knob.Position=target return end
  tw(track,.25,{BackgroundColor3=v and C.violet or Color3.fromRGB(8,8,8)}) tw(knob,.25,{BackgroundColor3=v and C.white or Color3.fromRGB(155,155,155)})
  switchMotion(knob,target)
 end
 visual(item.Value,true)
 item.UpdateView=function() if r.Parent then visual(item.Value) end end
 r.MouseButton1Click:Connect(function()
  if item.Busy then return end
  local before=item.Value==true
  item.Value=not before visual(item.Value)
  runItem(item,item.Value,function(ok)
   if not ok then item.Value=before end
   refreshValue(item)
   if r.Parent then visual(item.Value) end
   if ok and not item.Silent then toast(item.Name,item.Value and 'Enabled' or 'Disabled',item.Value and 'success' or 'info') end
  end)
 end)
 return r
end
local function selectBase(parent,item,order)
 local hasDesc=false -- Sora style: titles only, no description lines
 local base=hasDesc and 72 or 42
 local r=new('Frame',{Name='DropdownRow',Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,base),LayoutOrder=order or 0})
 nameLabel(r,item,.5,42,0)
 if hasDesc then descLabel(r,item,40,1) end
 local b=new('TextButton',{Name='DropdownButton',Parent=r,Text='',AutoButtonColor=false,BackgroundColor3=C.field,Size=UDim2.new(.5,0,0,32),Position=UDim2.new(.5,0,0,5),ZIndex=3},{round(8)})
 local v=label({Parent=b,Text='',TextSize=15,Size=UDim2.new(1,-34,1,0),Position=UDim2.fromOffset(10,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4})
 local arrow=icon(b,'chevron',C.sub,16,UDim2.new(1,-16,.5,0)) arrow.ZIndex=4
 b.MouseEnter:Connect(function() tw(b,.18,{BackgroundColor3=C.hover}) end)
 b.MouseLeave:Connect(function() tw(b,.2,{BackgroundColor3=C.field}) end)
 return r,b,v,arrow,base
end
function Controls.Select(parent,item,order)
 local r,b,v,arrow,base=selectBase(parent,item,order)
 local function paint() if r.Parent then v.Text=item.Busy and 'Working…' or  tidy(item.Value==nil and 'Select…' or item.Value) end end
 paint() item.UpdateView=paint
 b.MouseButton1Click:Connect(function()
  if openDrop and openDrop.row==r then Hub:CloseInlineChoices() return end
  if item.Busy then return end
  Hub:CloseInlineChoices(true)
  v.Text='Loading…'
  task.spawn(function()
   local ok,entries=pcall(item.Options or function() return{} end)
   paint()
   if not r.Parent then return end
   if not ok or type(entries)~='table' then toast('Options are not ready yet',nil,'warn') return end
   local complex=false
   for _,e in ipairs(entries)do if type(e)=='table' then if e.kind then complex=true end if e.selected==nil then e.selected=tostring(e.name or e.id)==tostring(item.Value) end end end
   local function pick(entry) runItem(item,entry,function() refreshValue(item) paint() end,Hub) end
   if complex then
    Hub:OpenChoices(item.Name,entries,function(entry) if item.Callback then item.Callback(entry,Hub) end refreshValue(item) paint() end,false)
   else openDropdown(r,base,arrow,entries,pick) end
  end)
 end)
 return r
end
local function actionCaption(item)
 if item.GetValue then return tidy(item.Value==nil and '' or item.Value) end
 if item.ActionLabel then return item.ActionLabel end
 return 'Open'
end
function Controls.Button(parent,item,order)
 if item.HasChoices or item.GetValue then
  local r,b,v,arrow,base=selectBase(parent,item,order)
  local function paint() if r.Parent then v.Text=item.Busy and 'Working…' or actionCaption(item) end end
  paint() item.UpdateView=paint
  if not item.HasChoices then arrow.Rotation=-90 end
  -- Choice lists from the bridge drop down under this row (same as Select); rich editors use the dialog.
  local context=setmetatable({},{__index=Hub})
  function context:OpenChoices(title,entries,onSelect,keepOpen,onDismiss)
   entries=entries or{}
   local rich=false
   for _,e in ipairs(entries)do if type(e)=='table' and(e.kind=='Slider' or e.kind=='Input' or e.kind=='Priority' or e.kind=='Transfer' or e.kind=='DungeonItem') then rich=true break end end
   if rich or not r.Parent then return Hub:OpenChoices(title,entries,onSelect,keepOpen,onDismiss) end
   openDropdown(r,base,arrow,entries,function(entry,value)
    local result=onSelect(entry,value)
    refreshValue(item) paint()
    return result
   end,{keepOpen=keepOpen,onDismiss=onDismiss,onClosed=function() task.defer(function() refreshValue(item) paint() end) end})
  end
  b.MouseButton1Click:Connect(function()
   if openDrop and openDrop.row==r then Hub:CloseInlineChoices() return end
   if item.Busy then return end
   Hub:CloseInlineChoices(true)
   v.Text='Working…'
   runItem(item,nil,function() refreshValue(item) paint() end,item.HasChoices and context or Hub)
  end)
  return r
 end
 local text=item.Name
 if item.ActionLabel and not tostring(item.Name):lower():find(tostring(item.ActionLabel):lower(),1,true) then text=item.Name..'  ·  '..item.ActionLabel end
 local b,cap,hold=sbutton(parent,text,function(cap)
  if item.Busy then return end
  cap.Text='Working…'
  runItem(item,nil,function() refreshValue(item) if cap.Parent then cap.Text=text end end,Hub)
 end,order)
 item.UpdateView=function() if cap.Parent then cap.Text=item.Busy and 'Working…' or text end end
 return hold
end
function Controls.Input(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,42),LayoutOrder=order or 0})
 nameLabel(r,item,.45,42,0)
 local input=fieldBox(r,item.Secret and 'Paste value' or 'Value',UDim2.new(.45,0,0,5),UDim2.new(.55,0,0,32),3)
 local function displayValue() return item.Secret and item.Value and item.Value~='' and 'Saved  ·  click to edit' or tostring(item.Value==nil and '' or item.Value) end
 input.Text=displayValue()
 input.TextTruncate=Enum.TextTruncate.AtEnd
 if item.Secret then input.Focused:Connect(function() input.Text=tostring(item.Value or '') end) end
 input.Focused:Connect(function() item.Editing=true tw(input,.18,{BackgroundColor3=C.hover}) end)
 item.UpdateView=function() if r.Parent and not input:IsFocused() then input.Text=displayValue() end end
 input.FocusLost:Connect(function()
  item.Editing=false tw(input,.2,{BackgroundColor3=C.field})
  local value=input.Text
  if item.Secret and value=='Saved  ·  click to edit' then return end
  if tostring(item.Value or '')==value then input.Text=displayValue() return end
  runItem(item,value,function(ok) if ok then item.Value=value end refreshValue(item) if item.UpdateView then item.UpdateView() end end)
 end)
 return r
end
function Controls.Slider(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,62),LayoutOrder=order or 0})
 nameLabel(r,item,1,32,0).Size=UDim2.new(1,-90,0,32)
 local number=fieldBox(r,'',UDim2.new(1,-74,0,2),UDim2.fromOffset(70,28),3) number.TextXAlignment=Enum.TextXAlignment.Right
 local function fmt(n) return string.format('%g',tonumber(n) or 0)..(item.Suffix or '') end
 number.Text=fmt(item.Value)
 local display=sliderWidget(r,46,item.Min,item.Max,item.Step or 1,tonumber(item.Value) or item.Min,function(v) item.Editing=true item.Value=v number.Text=fmt(v) end,function() item.Editing=false runItem(item,item.Value) end)
 number.FocusLost:Connect(function()
  local n=tonumber((number.Text:gsub('[^%d%.%-]','')))
  if not n then number.Text=fmt(item.Value) return end
  local step=item.Step or 1
  n=math.clamp(item.Min+math.floor((math.clamp(n,item.Min,item.Max)-item.Min)/step+.5)*step,item.Min,item.Max)
  item.Value=n number.Text=fmt(n) display(n,true) runItem(item,n)
 end)
 item.UpdateView=function() if r.Parent and not number:IsFocused() and not item.Editing then number.Text=fmt(item.Value) display(tonumber(item.Value) or item.Min,true) end end
 return r
end
function Controls.Status(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundColor3=Color3.fromRGB(9,9,10),BackgroundTransparency=.1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order or 0},{round(9),pad(10,8,10,8),vlist(2)})
 if item.Name and item.Name~='Status' then label({Parent=r,Text=tidy(item.Name):upper(),TextSize=11,TextColor3=C.muted,Size=UDim2.new(1,0,0,14),LayoutOrder=1,ZIndex=3}) end
 local message=label({Parent=r,Text=tidy(item.Value),TextSize=14,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=2,ZIndex=3})
 item.UpdateView=function() if r.Parent then message.Text=tidy(item.Value) end end
 return r
end
function Controls.Gallery(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,192),LayoutOrder=order or 0})
 label({Parent=r,Text=item.Name,TextSize=13,TextColor3=C.muted,Position=UDim2.fromOffset(4,0),Size=UDim2.new(1,-8,0,18),ZIndex=3})
 local strip=new('ScrollingFrame',{Parent=r,BackgroundTransparency=1,Position=UDim2.fromOffset(0,22),Size=UDim2.new(1,0,1,-22),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2,ScrollBarImageColor3=C.border,ZIndex=3},{hlist(8)})
 local function render()
  if not strip.Parent then return end
  for _,child in ipairs(strip:GetChildren())do if child:IsA('GuiObject') then child:Destroy() end end
  local ok,entries=pcall(item.Options or function() return{} end)
  if not ok or #entries==0 then
   label({Parent=strip,Text=item.Name=='Mythic+ pulls' and 'Mythic, Secret and Exclusive pulls appear here.' or 'Open the lobby to load this lineup.',TextSize=14,TextColor3=C.muted,TextWrapped=true,Size=UDim2.fromOffset(260,150),ZIndex=4})
   return
  end
  for index,entry in ipairs(entries)do
   local tile=new('Frame',{Parent=strip,LayoutOrder=index,BackgroundColor3=C.field,Size=UDim2.fromOffset(112,160),ZIndex=4},{round(10)})
   thumbnail(tile,entry.visual,UDim2.fromOffset(6,6),UDim2.fromOffset(100,100),5)
   label({Parent=tile,Text=caption(entry),TextSize=12,TextColor3=C.sub,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.fromOffset(4,110),Size=UDim2.new(1,-8,0,46),ZIndex=6})
  end
 end
 render() item.UpdateView=render
 return r
end
function Controls.Team(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order or 0})
 local grid=new('Frame',{Parent=r,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y},{new('UIGridLayout',{CellSize=UDim2.new(1/3,-6,0,138),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})})
 local function render()
  if not grid.Parent then return end
  for _,child in ipairs(grid:GetChildren())do if child:IsA('GuiObject') then child:Destroy() end end
  local ok,entries=pcall(item.Options) if not ok or type(entries)~='table' then return end
  for index,entry in ipairs(entries)do
   local tile=new('TextButton',{Parent=grid,Text='',AutoButtonColor=false,LayoutOrder=index,BackgroundColor3=C.field,ZIndex=4},{round(10)})
   thumbnail(tile,entry.visual,UDim2.fromOffset(6,6),UDim2.new(1,-12,0,72),5)
   local empty=entry.name=='Empty'
   label({Parent=tile,Text=empty and('Slot '..index) or caption(entry),TextSize=13,TextColor3=empty and C.muted or C.text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,82),Size=UDim2.new(1,-8,0,32),ZIndex=6})
   label({Parent=tile,Text=tostring(entry.detail or ''),TextSize=11,TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,114),Size=UDim2.new(1,-8,0,18),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=6})
   tile.MouseEnter:Connect(function() tw(tile,.15,{BackgroundColor3=C.hover}) end)
   tile.MouseLeave:Connect(function() tw(tile,.2,{BackgroundColor3=C.field}) end)
   tile.MouseButton1Click:Connect(function() if item.Busy then return end runItem(item,entry,nil,Hub) end)
  end
 end
 render() item.UpdateView=render
 return r
end
function Controls.NameList(parent,item,order)
 local r=new('Frame',{Parent=parent,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order or 0},{vlist(6)})
 nameLabel(r,item,1,22,0).LayoutOrder=1
 local inputRow=new('Frame',{Parent=r,BackgroundTransparency=1,Size=UDim2.new(1,0,0,34),LayoutOrder=2})
 local input=fieldBox(inputRow,'Username, or multiple names',UDim2.fromOffset(0,0),UDim2.new(1,-78,1,0),3)
 local add=new('TextButton',{Parent=inputRow,Text='Add',TextSize=15,TextColor3=C.onAccent,AutoButtonColor=false,BackgroundColor3=C.accent,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(70,34),ZIndex=3},{round(8)})
 local listFrame=new('Frame',{Parent=r,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=3},{vlist(4)})
 local last
 local function paint(force)
  if not r.Parent then return end
  local signature=tostring(item.Value or '') if last==signature and not force then return end last=signature
  for _,child in ipairs(listFrame:GetChildren())do if child:IsA('GuiObject') then child:Destroy() end end
  local ok,names=pcall(item.Options) if not ok then return end
  for n,entry in ipairs(names)do
   local tile=new('Frame',{Parent=listFrame,LayoutOrder=n,BackgroundColor3=C.field,Size=UDim2.new(1,0,0,34)},{round(8)})
   label({Parent=tile,Text='@'..caption(entry),TextSize=15,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-96,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
   local remove=new('TextButton',{Parent=tile,Text='Remove',TextSize=13,TextColor3=C.sub,AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(18,18,18),AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-4,.5,0),Size=UDim2.fromOffset(74,26),ZIndex=3},{round(7)})
   remove.MouseButton1Click:Connect(function() runItem(item,{Action='Remove',Name=entry.id},function() refreshValue(item) paint(true) end) end)
  end
  if #names==0 then label({Parent=listFrame,Text='No saved usernames',TextSize=13,TextColor3=C.muted,Size=UDim2.new(1,0,0,24)}) end
 end
 item.UpdateView=function() paint(false) end paint(true)
 local function submit()
  if input.Text:match('^%s*$') then return end
  runItem(item,{Action='Add',Names=input.Text},function(ok) if ok then input.Text='' end refreshValue(item) paint(true) end)
 end
 add.MouseButton1Click:Connect(submit)
 input.FocusLost:Connect(function(enter) if enter then submit() end end)
 return r
end
local function drawControl(parent,item,order)
 local f=Controls[item.Kind] or Controls.Button
 return f(parent,item,order)
end
local function estimateHeight(item)
 local hasDesc=false -- Sora style: titles only, no description lines
 if item.Kind=='Team' then return 300 elseif item.Kind=='Gallery' then return 196 elseif item.Kind=='Slider' then return 66
 elseif item.Kind=='Status' then return 60 elseif item.Kind=='NameList' then return 110 end
 return hasDesc and 70 or 44
end
local GROUP_ICONS={team='users',match='play',join='login',challenge='trophy',macro='record',plan='layers',circle='crosshair',placement='crosshair',
 summon='star',banner='star',trait='wand',shop='coins',merchant='coins',webhook='bell',notification='bell',reward='gift',dungeon='swords',
 weather='sun',party='users',automation='gamepad',card='list',portal='portal',buff='sliders'}
local function glyphForGroup(name)
 local lower=tostring(name):lower()
 for key,g in pairs(GROUP_ICONS)do if lower:find(key,1,true) then return g end end
 return 'sliders'
end

-- Home and Settings pages ------------------------------------------------
local homeLabels={}
local sessionStart=os.clock()
local function location()
 local ready=ENV.FyrelithGameReady local loader=ready and ready.Loader
 if loader and loader.IsLobby~=nil then return loader.IsLobby and 'Lobby' or 'In Match' end
 return 'In Game'
end
local function enabledTools()
 local out={} for _,item in ipairs(Hub.Items)do if item.Kind=='Toggle' and item.Value==true then out[#out+1]=item end end return out
end
local function renderHome()
 local cols=columns(page,main.Size.X.Offset-208>=620 and 2 or 1)
 local left,right=cols[1],cols[2] or cols[1]
 local welcome=card(left,'Welcome back',nil,'user')
 local banner=new('Frame',{Parent=welcome,BackgroundTransparency=1,Size=UDim2.new(1,0,0,64)})
 new('ImageLabel',{Parent=banner,BackgroundColor3=C.field,Image='rbxthumb://type=AvatarHeadShot&id='..player.UserId..'&w=150&h=150',Size=UDim2.fromOffset(56,56),Position=UDim2.fromOffset(0,4),ZIndex=3},{round(28)})
 label({Parent=banner,Text=player.DisplayName,TextSize=20,Position=UDim2.fromOffset(68,6),Size=UDim2.new(1,-68,0,24),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
 homeLabels.where=label({Parent=banner,Text='@'..player.Name..'  ·  '..location(),TextSize=13,TextColor3=C.sub,Position=UDim2.fromOffset(68,34),Size=UDim2.new(1,-68,0,18),ZIndex=3})
 local session=card(left,'Session',nil,'timer')
 local grid=new('Frame',{Parent=session,BackgroundTransparency=1,Size=UDim2.new(1,0,0,124)},{new('UIGridLayout',{CellSize=UDim2.new(.5,-4,0,58),CellPadding=UDim2.fromOffset(8,8)})})
 local function stat(name,glyph)
  local s=new('Frame',{Parent=grid,BackgroundColor3=C.field,ZIndex=3},{round(10)})
  icon(s,glyph,Color3.fromRGB(181,147,233),15,UDim2.fromOffset(18,16)).ZIndex=4
  label({Parent=s,Text=name,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(32,6),Size=UDim2.new(1,-36,0,18),ZIndex=4})
  homeLabels[name]=label({Parent=s,Text='—',TextSize=17,Position=UDim2.fromOffset(10,28),Size=UDim2.new(1,-16,0,24),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4})
 end
 stat('Status','info') stat('Uptime','timer') stat('Functions','list') stat('Enabled','check')
 local quick=card(left,'Quick actions',nil,'wand')
 if Hub.OpenSetupGuide then sbutton(quick,'Open Setup Guide',function() Hub:OpenSetupGuide() end,1) end
 sbutton(quick,'Hide window',function() Hub:SetVisible(false) end,2)
 local active=card(right,'Active functions',nil,'check')
 local list=new('Frame',{Parent=active,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y},{vlist(2)})
 homeLabels.active=list
 local function paintActive()
  if not list.Parent then return end
  for _,c in ipairs(list:GetChildren())do if c:IsA('GuiObject') then c:Destroy() end end
  local items=enabledTools()
  if #items==0 then label({Parent=list,Text=#Hub.Items==0 and 'Game controllers are loading…' or 'No functions enabled yet.',TextSize=14,TextColor3=C.muted,Size=UDim2.new(1,0,0,30)}) end
  for i,item in ipairs(items)do
   if i>14 then label({Parent=list,LayoutOrder=99,Text='+'..(#items-14)..' more',TextSize=13,TextColor3=C.muted,Size=UDim2.new(1,0,0,22)}) break end
   local r=rowBase(list,30,i)
   new('Frame',{Parent=r,BackgroundColor3=C.green,Position=UDim2.fromOffset(10,12),Size=UDim2.fromOffset(6,6),ZIndex=3},{round(3)})
   label({Parent=r,Text=item.Name,TextSize=14,TextColor3=C.text,Position=UDim2.fromOffset(24,0),Size=UDim2.new(.62,-24,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
   local nav=NAV_BY_KEY[pageOf(item)]
   label({Parent=r,Text=nav and nav.name or pageOf(item),TextSize=12,TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(.62,0,0,0),Size=UDim2.new(.38,-10,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
   r.MouseButton1Click:Connect(function() showPage(pageOf(item)) end)
  end
  homeLabels.activeSignature=#items
 end
 homeLabels.paintActive=paintActive
 paintActive()
 if Hub.BackendError then
  local err=card(right,'Game controllers could not start',nil,'alert')
  label({Parent=err,Text=tostring(Hub.BackendError):sub(1,700),TextSize=13,TextColor3=C.red,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y})
 end
 local help=card(right,'Shortcuts',nil,'keyboard')
 homeLabels.hotkey=label({Parent=help,Text='',TextSize=14,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y})
end
local function updateHome()
 if current~='Home' or not homeLabels.where or not homeLabels.where.Parent then return end
 homeLabels.where.Text='@'..player.Name..'  ·  '..location()
 local state=Hub.ConnectionState
 homeLabels.Status.Text=state=='ready' and 'Connected' or state=='warning' and 'Warning' or state=='stopped' and 'Offline' or 'Connecting'
 local t=math.floor(os.clock()-sessionStart)
 homeLabels.Uptime.Text=string.format('%d:%02d:%02d',t//3600,(t//60)%60,t%60)
 homeLabels.Functions.Text=tostring(#Hub.Items)
 local enabled=#enabledTools()
 homeLabels.Enabled.Text=tostring(enabled)
 if homeLabels.activeSignature~=enabled and homeLabels.paintActive then homeLabels.paintActive() end
 homeLabels.hotkey.Text=CONFIG.ToggleKey.Name..'  —  show / hide window\nSearch icon  —  find any function\nCard arrow  —  collapse a section'
end

local settingsItems
local function settingItem(t) t.Value=t.GetValue and t.GetValue() t.Silent=t.Silent t.Description=t.Description or '' return t end
local function buildSettingsItems()
 local hotkey
 local keyProxy=setmetatable({},{__index=function(_,k) if k=='Parent' then return true end end,__newindex=function(_,k,v) if k=='Text' and hotkey then hotkey.Value=v if hotkey.UpdateView then hotkey.UpdateView() end end end})
 hotkey=settingItem({Kind='Button',Name='Window hotkey',GetValue=function() return CONFIG.ToggleKey.Name end,Callback=function()
  if UIS.TouchEnabled and not UIS.KeyboardEnabled then error('Connect a keyboard to change this hotkey') end
  if Hub.CapturingToggleKey then Hub.CapturingToggleKey=nil hotkey.Value=CONFIG.ToggleKey.Name return end
  Hub.CapturingToggleKey=keyProxy
  task.defer(function() hotkey.Value='Press a key…' if hotkey.UpdateView then hotkey.UpdateView() end end)
 end})
 local function apply(fn,key) return function(value) local ok,err=fn(value) if ok==false then error(tostring(err or 'Could not apply setting'),0) end preferences[key]=value persistInterface() end end
 settingsItems={
  Interface={
   settingItem({Kind='Slider',Name='UI scale',Min=.6,Max=1.3,Step=.05,GetValue=function() return userScale end,Callback=function(v) preferences.Scale=v Hub:SetScale(v) persistInterface() end}),
   hotkey,
   settingItem({Kind='Toggle',Name='Show restore button',Description='Floating Sora button while the window is hidden.',GetValue=function() return preferences.ShowIcon end,Callback=function(v) preferences.ShowIcon=v Hub:SetIconVisible(v) persistInterface() end}),
  },
  Performance={
   settingItem({Kind='Slider',Name='FPS limit',Min=10,Max=240,Step=5,GetValue=function() return preferences.FPSLimit end,Callback=apply(applyFPS,'FPSLimit')}),
   settingItem({Kind='Toggle',Name='Disable 3D rendering',GetValue=function() return preferences.Disable3D end,Callback=apply(applyRendering,'Disable3D')}),
   settingItem({Kind='Toggle',Name='Remove map',Description='Hides scenery during matches; units stay visible.',GetValue=function() return preferences.MatchLite end,Callback=apply(applyMatchLite,'MatchLite')}),
   settingItem({Kind='Toggle',Name='Boost FPS',Description='Smooth materials and strip textures.',GetValue=function() return preferences.BoostFPS end,Callback=apply(applyBoostFPS,'BoostFPS')}),
  },
  Privacy={
   settingItem({Kind='Toggle',Name='Hide user',Description='Mask your name in on-screen text.',GetValue=function() return preferences.HideUser end,Callback=function(v) preferences.HideUser=v applyPrivacy() persistInterface() end}),
   settingItem({Kind='Input',Name='Hidden name',GetValue=function() return preferences.PrivacyName end,Callback=function(v) Hub:SetPrivacyName(v) end}),
  },
  Config={
   settingItem({Kind='Button',Name='Save config',Callback=function()
    assert(type(writefile)=='function' and type(makefolder)=='function','Config saving is unavailable in this environment')
    if type(isfolder)~='function' or not isfolder('.SoraRollAPlant') then pcall(makefolder,'.SoraRollAPlant') end
    writefile(preferencePath,HttpService:JSONEncode(preferences))
    local runtime=ENV.FyrelithRuntime
    if runtime and type(runtime.Save)=='function' then runtime.Save() end
    toast('Config saved','loads on next script start','success')
   end}),
   settingItem({Kind='Button',Name='Shut down hub',Callback=function() confirm('Shut down Sora Hub?','All Fyrelith controllers stop and the window closes.','Shut down',function() Hub:Destroy() end) end}),
  },
 }
end
local function renderSettings()
 if not settingsItems then buildSettingsItems() end
 local cols=columns(page,main.Size.X.Offset-208>=620 and 2 or 1)
 local left,right=cols[1],cols[2] or cols[1]
 local layout={{'Interface',left,'sliders'},{'Privacy',left,'eye'},{'Performance',right,'timer'},{'Config',right,'settings'}}
 for _,entry in ipairs(layout)do
  local body=card(entry[2],entry[1],'Settings/'..entry[1],entry[3])
  for i,item in ipairs(settingsItems[entry[1]])do refreshValue(item) drawControl(body,item,i) end
 end
end

-- Setup guide banner on recording pages
local function guideBanner(parent)
 if not Hub.OpenSetupGuide then return end
 local body=card(parent,'Setup Guide',nil,'layers')
 label({Parent=body,Text='Record a placement plan or a macro in 5 steps, then play it back automatically.',TextSize=14,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=1})
 sbutton(body,'Open guide',function() Hub:OpenSetupGuide() end,2)
end

local renderedSignature
local function signature(key)
 if key=='Home' or key=='Settings' then return key..'/'..(Hub.BackendError and 'e' or '')..'/'..main.Size.X.Offset end
 local parts={key,tostring(main.Size.X.Offset)}
 for _,item in ipairs(pageItems(key))do parts[#parts+1]=item.Id..':'..item.Kind..':'..tostring(item.Group) end
 return table.concat(parts,'|')
end
local function renderTools(key)
 local items=pageItems(key)
 if key=='Auto Play' or key=='Macro' then guideBanner(page) end
 if #items==0 then
  local body=card(page,Hub.BackendError and 'Game controllers could not start' or 'No functions here yet',nil,'info')
  label({Parent=body,Text=Hub.BackendError and tostring(Hub.BackendError):sub(1,700) or 'Functions appear once the game controllers finish loading.',TextSize=14,TextColor3=C.sub,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y})
  return
 end
 local groups,order={},{}
 for _,item in ipairs(items)do
  local g=groupKey(item)
  if not groups[g] then groups[g]={} order[#order+1]=g end
  table.insert(groups[g],item)
 end
 local count=(main.Size.X.Offset-208-52)>=580 and 2 or 1
 local cols=columns(page,count)
 local heights={} for i=1,count do heights[i]=0 end
 for _,g in ipairs(order)do
  local list=groups[g]
  table.sort(list,function(a,b) return(a.ControlOrder or 0)<(b.ControlOrder or 0) end)
  local estimate=46 for _,item in ipairs(list)do estimate+=estimateHeight(item) end
  -- wide groups (team / gallery) prefer the first column
  local side=1
  for i=2,count do if heights[i]<heights[side] then side=i end end
  heights[side]+=estimate
  local body=card(cols[side],titleCase(g),key..'/'..g,glyphForGroup(g))
  for i,item in ipairs(list)do
   local ok,err=pcall(drawControl,body,item,i)
   if not ok then warn('[Sora Hub] draw '..tostring(item.Name)..': '..tostring(err)) end
  end
 end
end
renderPage=function(animated,resetScroll)
 if not Hub.Alive then return end
 Hub:CloseInlineChoices(true)
 local position=page.CanvasPosition
 for _,child in ipairs(page:GetChildren())do if child:IsA('GuiObject') then child:Destroy() end end
 for _,item in ipairs(Hub.Items)do item.UpdateView=nil end
 if settingsItems then for _,list in pairs(settingsItems)do for _,item in ipairs(list)do item.UpdateView=nil end end end
 table.clear(revealCards) table.clear(homeLabels) ord=0
 if current=='Home' then renderHome() updateHome()
 elseif current=='Settings' then renderSettings()
 else renderTools(current) end
 renderedSignature=signature(current)
 pageSub.Text=subtitleFor(current)
 if resetScroll then page.CanvasPosition=Vector2.zero else page.CanvasPosition=position task.defer(function() if page.Parent then page.CanvasPosition=position end end) end
 if animated then
  for i,c in ipairs(revealCards)do
   if c:IsA('CanvasGroup') then c.GroupTransparency=1 end
   c.Position=UDim2.fromOffset(0,18)
   task.delay((i-1)*.045,function()
    if not c.Parent then return end
    local goal={Position=UDim2.new()} if c:IsA('CanvasGroup') then goal.GroupTransparency=0 end
    tw(c,.42,goal)
   end)
  end
 end
end

-- ───────────── Hub API ─────────────
function Hub:AddTool(options)
 assert(type(options)=='table' and type(options.Name)=='string','AddTool requires a Name')
 local item={
  Id=options.Id or('tool_'..(#self.Items+1)),Name=options.Name,Description=options.Description or '',Category=options.Category or 'Misc',
  Kind=options.Kind or 'Button',Callback=options.Callback,Value=options.Value,Min=options.Min or 0,Max=options.Max or 100,Step=options.Step or 1,
  Suffix=options.Suffix,Busy=false,GetValue=options.GetValue,Options=options.Options,Available=options.Available,Group=options.Group,
  ControlOrder=options.ControlOrder,ActionLabel=options.ActionLabel,HasChoices=options.HasChoices,Secret=options.Secret,
 }
 local valid={Button=true,Toggle=true,Slider=true,Select=true,Input=true,Status=true,Gallery=true,Team=true,NameList=true}
 assert(valid[item.Kind],'Unknown tool Kind')
 assert(item.Callback==nil or type(item.Callback)=='function','Callback must be a function')
 for _,existing in ipairs(self.Items)do assert(existing.Id~=item.Id,'Duplicate tool Id: '..item.Id) end
 if item.Kind=='Toggle' then item.Value=item.Value==true end
 if item.Kind=='Slider' then
  assert(item.Max>item.Min and item.Step>0,'Slider needs Max > Min and Step > 0')
  item.Value=math.clamp(tonumber(item.Value) or item.Min,item.Min,item.Max)
 end
 table.insert(self.Items,item)
 if not self.BatchRegister then task.defer(function() if Hub.Alive then Hub:RefreshTools() end end) end
 return item
end
function Hub:RefreshTools()
 if not self.Alive then return end
 if openDrop or sliderDrag then self.PendingRefresh=true return end
 self.PendingRefresh=false
 updateNavVisibility()
 if signature(current)~=renderedSignature then renderPage(false,false) end
end

updateStatus=function()
 if not Hub.Alive then return end
 local busy=0 for _,item in ipairs(Hub.Items)do if item.Busy then busy+=1 end end
 local state=Hub.ConnectionState or 'connecting'
 local text,color
 if state=='stopped' then text,color='Offline',C.red
 elseif state=='connecting' then text,color='Connecting',C.amber
 elseif busy>0 then text,color='Working',C.themeGlow
 else text,color=location(),state=='warning' and C.amber or C.green end
 if statusLbl.Text~=text then
  statusLbl.Text=text statusLbl.TextTransparency=1 tw(statusLbl,.3,{TextTransparency=0},Enum.EasingStyle.Sine)
  local width=TextService:GetTextSize(text,16,FONT,Vector2.new(400,40)).X
  tw(statusBadge,.3,{Size=UDim2.fromOffset(width+40,28)})
 end
 statusDot.BackgroundColor3=color
end
function Hub:SetHealth(state) self.ConnectionState=state updateStatus() if current=='Home' then pageSub.Text=subtitleFor('Home') end end
task.spawn(function()
 while Hub.Alive do
  updateStatus()
  if main.Visible then
   pageSub.Text=subtitleFor(current)
   updateHome()
  end
  task.wait(.5)
 end
end)
local resizeSerial=0
main:GetPropertyChangedSignal('Size'):Connect(function()
 resizeSerial+=1 local token=resizeSerial
 task.delay(.36,function() if token==resizeSerial and Hub.Alive then fitScale() renderPage(false,false) end end)
end)

-- ───────────── function search ─────────────
do
 local field=new('Frame',{Name='FunctionSearchField',Parent=content,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-156,0,18),Size=UDim2.fromOffset(0,30),BackgroundColor3=Color3.fromRGB(28,26,32),ClipsDescendants=true,Visible=false,ZIndex=190},{round(9)})
 local input=new('TextBox',{Parent=field,Text='',PlaceholderText='Search functions...',PlaceholderColor3=C.muted,TextColor3=C.text,TextSize=15,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-20,1,0),ZIndex=191})
 local results=new('Frame',{Name='FunctionSearchResults',Parent=content,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-120,0,56),Size=UDim2.fromOffset(310,0),BackgroundColor3=Color3.fromRGB(16,15,19),ClipsDescendants=true,Visible=false,ZIndex=190},{round(12)})
 local list=new('ScrollingFrame',{Parent=results,BackgroundTransparency=1,Position=UDim2.fromOffset(0,6),Size=UDim2.new(1,0,1,-12),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=Color3.fromRGB(167,129,220),ZIndex=191},{pad(7),vlist(4)})
 local open=false
 local function setSearch(value)
  open=value
  if value then field.Visible=true results.Visible=true task.delay(.2,function() if open then input:CaptureFocus() end end)
  else input:ReleaseFocus() task.delay(.3,function() if not open then field.Visible=false results.Visible=false end end) end
  tw(field,.3,{Size=UDim2.fromOffset(value and 230 or 0,30)})
  tw(searchIcon,.28,{ImageColor3=value and Color3.fromRGB(215,189,255) or C.sub,Rotation=value and -18 or 0})
  if not value then tw(results,.2,{Size=UDim2.fromOffset(310,0)}) end
 end
 local function refreshSearch()
  for _,v in ipairs(list:GetChildren())do if v:IsA('GuiObject') then v:Destroy() end end
  local query=input.Text:lower():match('^%s*(.-)%s*$')
  local matches={}
  for _,item in ipairs(Hub.Items)do
   if itemAvailable(item) then
    local hay=(tostring(item.Name)..' '..tostring(item.Group or '')..' '..pageOf(item)):lower()
    if query=='' or hay:find(query,1,true) then matches[#matches+1]=item end
   end
  end
  for i=1,math.min(#matches,40)do
   local item=matches[i]
   local b=new('TextButton',{Parent=list,Text='',AutoButtonColor=false,BackgroundColor3=C.hover,BackgroundTransparency=1,Size=UDim2.new(1,0,0,46),LayoutOrder=i,ZIndex=192},{round(8)})
   icon(b,'search',Color3.fromRGB(190,158,236),14,UDim2.fromOffset(16,23)).ZIndex=193
   label({Parent=b,Text=item.Name,TextSize=15,Position=UDim2.fromOffset(32,5),Size=UDim2.new(1,-40,0,20),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=193})
   local navInfo=NAV_BY_KEY[pageOf(item)]
   label({Parent=b,Text=(navInfo and navInfo.name or pageOf(item))..'  /  '..groupKey(item),TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(32,25),Size=UDim2.new(1,-40,0,16),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=193})
   b.MouseEnter:Connect(function() tw(b,.15,{BackgroundTransparency=0}) end)
   b.MouseLeave:Connect(function() tw(b,.2,{BackgroundTransparency=1}) end)
   b.MouseButton1Click:Connect(function()
    setSearch(false)
    local key=pageOf(item)
    Hub.CollapsedGroups[key..'/'..groupKey(item)]=false
    if current~=key then showPage(key,true) else renderPage(false,false) end
    task.delay(.25,function()
     for _,c in ipairs(page:QueryDescendants('TextLabel'))do
      if c.Text==item.Name then
       local y=(c.AbsolutePosition.Y-page.AbsolutePosition.Y)/scale.Scale+page.CanvasPosition.Y-60
       tw(page,.3,{CanvasPosition=Vector2.new(0,math.max(0,y))})
       local row=c.Parent
       if row and row:IsA('GuiObject') then local old=row.BackgroundTransparency row.BackgroundColor3=Color3.fromRGB(56,40,80) row.BackgroundTransparency=0 task.delay(.8,function() if row.Parent then tw(row,.4,{BackgroundTransparency=old}) end end) end
       break
      end
     end
    end)
   end)
  end
  if #matches==0 then label({Parent=list,Text='No functions found',TextSize=14,TextColor3=C.sub,Size=UDim2.new(1,0,0,40),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=192}) end
  if open then tw(results,.3,{Size=UDim2.fromOffset(310,math.min(6,math.max(1,#matches))*50+20)}) end
 end
 searchButton.MouseButton1Click:Connect(function() setSearch(not open) if open then refreshSearch() end end)
 searchButton.MouseEnter:Connect(function() tw(searchButton,.2,{BackgroundTransparency=.25}) end)
 searchButton.MouseLeave:Connect(function() tw(searchButton,.25,{BackgroundTransparency=1}) end)
 local pending=0
 input:GetPropertyChangedSignal('Text'):Connect(function() pending+=1 local token=pending task.delay(.08,function() if token==pending and open then refreshSearch() end end) end)
 connect(UIS.InputBegan,function(key) if open and key.KeyCode==Enum.KeyCode.Escape then setSearch(false) end end)
end

-- ───────────── setup guide (Sora styled) ─────────────
do
 local view={Step=1,Mode='Plan',Name='',Busy=false}
 local guide,mini,liveText,countText,render
 local titles={'Prepare','Name','Record','Review','Save'}
 local function api() return ENV.FyrelithSetupGuide end
 local function destroyGuide() if guide then guide:Destroy() guide=nil end end
 local function destroyMini() if mini then mini:Destroy() mini=nil end end
 local function message(text) if view.Message and view.Message.Parent then view.Message.Text=tostring(text):match('^[^\n]+') or tostring(text) end end
 local function action(fn)
  if view.Busy then return end view.Busy=true
  task.spawn(function()
   local ok,err=xpcall(fn,function(e) return tostring(e):gsub('^.-:%d+: ','') end)
   view.Busy=false
   if not ok then message(err) if not guide then toast(err,nil,'error') end end
  end)
 end
 local function finish() action(function() api().FinishRecording() view.Step=4 destroyMini() Hub:SetVisible(true) render() end) end
 local function showMini()
  destroyGuide() destroyMini() Hub:SetVisible(false)
  mini=new('Frame',{Name='SetupGuideRecorder',Parent=gui,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-20,0,96),Size=UDim2.fromOffset(300,196),BackgroundColor3=Color3.fromRGB(15,15,17),ZIndex=150},{round(14)})
  new('ImageLabel',{Parent=mini,BackgroundTransparency=1,Image='rbxassetid://122581593468926',ScaleType=Enum.ScaleType.Fit,Position=UDim2.fromOffset(8,6),Size=UDim2.fromOffset(44,44),ZIndex=151})
  label({Parent=mini,Text='Recording',TextSize=17,Position=UDim2.fromOffset(56,10),Size=UDim2.new(1,-70,0,20),ZIndex=151})
  label({Parent=mini,Text=view.Name,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(56,30),Size=UDim2.new(1,-70,0,16),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=151})
  new('Frame',{Parent=mini,BackgroundColor3=C.red,Position=UDim2.new(1,-24,0,18),Size=UDim2.fromOffset(8,8),ZIndex=152},{round(4)})
  liveText=label({Parent=mini,Text='Place your first unit in the game.',TextSize=14,TextColor3=C.sub,TextWrapped=true,Position=UDim2.fromOffset(14,58),Size=UDim2.new(1,-28,0,36),ZIndex=151})
  local well=new('Frame',{Parent=mini,BackgroundColor3=C.field,Position=UDim2.fromOffset(14,98),Size=UDim2.new(1,-28,0,32),ZIndex=151},{round(8)})
  countText=label({Parent=well,Text='0 confirmed actions',TextSize=15,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-20,1,0),ZIndex=152})
  local hold=new('Frame',{Parent=mini,BackgroundTransparency=1,Position=UDim2.fromOffset(14,140),Size=UDim2.new(1,-28,0,42),ZIndex=151})
  sbutton(hold,'Stop & review',finish)
  for _,d in ipairs(hold:QueryDescendants('GuiObject'))do d.ZIndex=d.ZIndex+150 end
 end
 function Hub:CloseSetupGuide()
  destroyGuide()
  local g=api() if g and g.Info().Recording then showMini() end
 end
 render=function()
  destroyGuide()
  if not Hub.Alive then return end
  closeModal()
  local g=api() local info=g.Info()
  guide=new('Frame',{Name='SetupGuide',Parent=main,BackgroundColor3=Color3.fromRGB(14,14,15),Position=UDim2.fromOffset(12,12),Size=UDim2.new(1,-24,1,-24),ZIndex=70},{round(14)})
  new('TextButton',{Parent=guide,Text='',BackgroundTransparency=1,AutoButtonColor=false,Size=UDim2.fromScale(1,1),ZIndex=70})
  new('ImageLabel',{Parent=guide,BackgroundTransparency=1,Image='rbxassetid://122581593468926',ScaleType=Enum.ScaleType.Fit,Position=UDim2.fromOffset(10,4),Size=UDim2.fromOffset(52,52),ZIndex=71})
  label({Parent=guide,Text='Setup Guide',TextSize=20,Position=UDim2.fromOffset(64,12),Size=UDim2.fromOffset(300,24),ZIndex=71})
  label({Parent=guide,Text=(view.Mode=='Plan' and 'Placement plan' or 'Macro')..'  ·  step '..view.Step..' of 5',TextSize=13,TextColor3=C.sub,Position=UDim2.fromOffset(64,36),Size=UDim2.fromOffset(300,16),ZIndex=71})
  local x=new('TextButton',{Parent=guide,Text='',AutoButtonColor=false,BackgroundColor3=C.field,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,14),Size=UDim2.fromOffset(30,30),ZIndex=72},{round(8)})
  icon(x,'x',C.sub,16).ZIndex=73
  x.MouseButton1Click:Connect(function() Hub:CloseSetupGuide() end)
  local steps=new('Frame',{Parent=guide,BackgroundTransparency=1,Position=UDim2.fromOffset(18,66),Size=UDim2.new(1,-36,0,34),ZIndex=71},{hlist(6)})
  for i,title in ipairs(titles)do
   local selected=i==view.Step local done=i<view.Step
   local chip=new('Frame',{Parent=steps,LayoutOrder=i,BackgroundColor3=selected and Color3.fromRGB(40,32,52) or C.field,Size=UDim2.new(.2,-5,1,0),ZIndex=72},{round(9)})
   local badge=new('Frame',{Parent=chip,BackgroundColor3=selected and C.violet or done and Color3.fromRGB(52,52,56) or Color3.fromRGB(18,18,18),Position=UDim2.fromOffset(6,6),Size=UDim2.fromOffset(22,22),ZIndex=73},{round(11)})
   label({Parent=badge,Text=done and '✓' or tostring(i),TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=74})
   label({Parent=chip,Text=title,TextSize=14,TextColor3=selected and C.text or C.sub,Position=UDim2.fromOffset(34,0),Size=UDim2.new(1,-38,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=73})
  end
  local body=new('ScrollingFrame',{Parent=guide,BackgroundTransparency=1,Position=UDim2.fromOffset(18,112),Size=UDim2.new(1,-36,1,-190),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=C.border,ZIndex=71},{vlist(10),pad(0,2,6,8)})
  local order=0
  local function line(value,size,color)
   order+=1
   return label({Parent=body,LayoutOrder=order,Text=value,TextSize=size,TextColor3=color or C.text,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=72})
  end
  local function panel(height)
   order+=1
   return new('Frame',{Parent=body,LayoutOrder=order,BackgroundColor3=Color3.fromRGB(20,20,22),Size=UDim2.new(1,0,0,height),ZIndex=72},{round(12)})
  end
  local function addButton(value,callback)
   order+=1
   local b=sbutton(body,value,callback,order)
   for _,d in ipairs(b.Parent:QueryDescendants('GuiObject'))do d.ZIndex=d.ZIndex+70 end b.ZIndex=b.ZIndex+70
  end
  if view.Step==1 then
   line('Build your next strategy',22)
   line(info.Lobby and 'You are in the lobby. Start recording after joining a match.' or('Current map: '..tostring(info.Map)),14,C.sub)
   if info.TeamEntries and #info.TeamEntries>0 then
    local team=panel(120)
    label({Parent=team,Text='CURRENT TEAM',TextSize=11,TextColor3=C.muted,Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,14),ZIndex=73})
    for i,entry in ipairs(info.TeamEntries)do if i<=6 then
     local tile=new('Frame',{Parent=team,BackgroundTransparency=1,Position=UDim2.new((i-1)/6,4,0,26),Size=UDim2.new(1/6,-8,0,90),ZIndex=73})
     thumbnail(tile,entry.visual,UDim2.new(.5,-26,0,0),UDim2.fromOffset(52,52),74)
     label({Parent=tile,Text=caption(entry),TextSize=12,TextColor3=C.sub,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,56),Size=UDim2.new(1,0,0,30),ZIndex=75})
    end end
   else line('Equip a team before recording.',14,C.muted) end
   order+=1
   local modes=new('Frame',{Parent=body,LayoutOrder=order,BackgroundTransparency=1,Size=UDim2.new(1,0,0,96),ZIndex=72},{hlist(10)})
   for i,mode in ipairs({'Plan','Macro'})do
    local selected=view.Mode==mode
    local choice=new('TextButton',{Parent=modes,LayoutOrder=i,Text='',AutoButtonColor=false,BackgroundColor3=selected and Color3.fromRGB(40,32,52) or Color3.fromRGB(20,20,22),Size=UDim2.new(.5,-5,1,0),ZIndex=73},{round(12)})
    icon(choice,mode=='Plan' and 'layers' or 'record',selected and C.themeGlow or C.sub,20,UDim2.fromOffset(26,26)).ZIndex=74
    label({Parent=choice,Text=mode=='Plan' and 'Placement Plan' or 'Macro',TextSize=17,Position=UDim2.fromOffset(46,14),Size=UDim2.new(1,-56,0,22),ZIndex=74})
    label({Parent=choice,Text=mode=='Plan' and 'Positions & upgrade steps' or 'Actions, waves & timing',TextSize=13,TextColor3=C.sub,TextWrapped=true,Position=UDim2.fromOffset(14,48),Size=UDim2.new(1,-28,0,36),ZIndex=74})
    if selected then icon(choice,'check',C.themeGlow,16,UDim2.new(1,-18,0,18)).ZIndex=74 end
    choice.MouseButton1Click:Connect(function() view.Mode=mode view.Name='' render() end)
   end
  elseif view.Step==2 then
   line('Name your '..(view.Mode=='Plan' and 'plan' or 'macro'),22)
   line('A new name keeps your existing recordings safe.',14,C.sub)
   local field=panel(92)
   label({Parent=field,Text='Recording name',TextSize=14,TextColor3=C.sub,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,20),ZIndex=73})
   local input=fieldBox(field,'Recording name',UDim2.fromOffset(14,32),UDim2.new(1,-28,0,36),73)
   local chars=label({Parent=field,Text='',TextSize=12,TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.fromOffset(14,70),Size=UDim2.new(1,-28,0,16),ZIndex=73})
   input.Text=view.Name~='' and view.Name or g.Suggest(view.Mode) view.Name=input.Text chars.Text=#input.Text..' / 60'
   input:GetPropertyChangedSignal('Text'):Connect(function() view.Name=input.Text chars.Text=#input.Text..' / 60' end)
  elseif view.Step==3 then
   line(info.Recording and 'Recording is in progress' or 'Ready to record',22)
   local ready=panel(112)
   label({Parent=ready,Text=view.Name,TextSize=17,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,22),ZIndex=73})
   label({Parent=ready,Text=info.Recording and 'Continue playing, then stop to review your confirmed actions.' or 'Place units, upgrade, sell or use skills normally.',TextSize=14,TextColor3=C.sub,TextWrapped=true,Position=UDim2.fromOffset(14,38),Size=UDim2.new(1,-28,0,36),ZIndex=73})
   label({Parent=ready,Text=info.Lobby and 'Enter a match before starting.' or 'Pause Auto Play and Macro playback first.',TextSize=13,TextColor3=C.amber,TextWrapped=true,Position=UDim2.fromOffset(14,80),Size=UDim2.new(1,-28,0,24),ZIndex=73})
   addButton(info.Recording and 'Continue recording in game' or 'Start recording',function()
    action(function() if not g.Info().Recording then g.Start(view.Mode,view.Name) end view.Step=3 showMini() end)
   end)
   if info.Recording then addButton('Stop & review',finish) end
  elseif view.Step==4 then
   line('Review your recording',22)
   line(view.Name..'  ·  '..tostring(info.Count)..' confirmed actions  ·  '..tostring(info.Places)..' placements',14,C.sub)
   if #info.Actions==0 then line('No confirmed actions yet. Return to the recording step.',14,C.muted) end
   view.ReviewPage=math.clamp(view.ReviewPage or 1,1,math.max(1,math.ceil(#info.Actions/50)))
   for i=(view.ReviewPage-1)*50+1,math.min(#info.Actions,view.ReviewPage*50)do
    local step=info.Actions[i]
    local row=panel(56)
    local badge=new('Frame',{Parent=row,BackgroundColor3=C.field,Position=UDim2.fromOffset(10,12),Size=UDim2.fromOffset(32,32),ZIndex=73},{round(9)})
    label({Parent=badge,Text=tostring(i),TextSize=14,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=74})
    label({Parent=row,Text=tostring(step.Name)..(step.UnitName and('  ·  '..step.UnitName) or ''),TextSize=15,Position=UDim2.fromOffset(52,8),Size=UDim2.new(1,-62,0,20),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=73})
    label({Parent=row,Text='Wave '..tostring(step.Wave)..(step.Time and('  ·  '..string.format('%.1fs',step.Time)) or '')..(step.Position and('  ·  '..tostring(step.Position)) or ''),TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(52,30),Size=UDim2.new(1,-62,0,18),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=73})
   end
   if #info.Actions>50 then
    line('Page '..view.ReviewPage..' / '..math.ceil(#info.Actions/50),13,C.muted)
    if view.ReviewPage>1 then addButton('Previous actions',function() view.ReviewPage-=1 render() end) end
    if view.ReviewPage<math.ceil(#info.Actions/50) then addButton('Next actions',function() view.ReviewPage+=1 render() end) end
   end
  else
   line('Saved and ready',22)
   local result=panel(86)
   label({Parent=result,Text=view.Name,TextSize=18,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24),ZIndex=73})
   label({Parent=result,Text=(view.Mode=='Macro' and 'MACRO LIBRARY' or 'AUTO PLAY PLANS')..'  ·  '..tostring(info.Count)..' confirmed actions saved',TextSize=13,TextColor3=C.sub,Position=UDim2.fromOffset(14,44),Size=UDim2.new(1,-28,0,20),ZIndex=73})
   addButton('Open saved '..(view.Mode=='Macro' and 'macro' or 'plan'),function() destroyGuide() Hub:OpenCategory(view.Mode=='Macro' and 'Macro' or 'Auto Play') end)
   addButton('Create another setup',function() action(function() g.Reset() view.Step=1 view.Name='' render() end) end)
  end
  view.Message=label({Parent=guide,Text='',TextSize=13,TextColor3=Color3.fromRGB(244,191,137),TextWrapped=true,Position=UDim2.new(0,18,1,-74),Size=UDim2.new(1,-36,0,22),ZIndex=72})
  local footer=new('Frame',{Parent=guide,BackgroundTransparency=1,Position=UDim2.new(0,18,1,-50),Size=UDim2.new(1,-36,0,40),ZIndex=72})
  if view.Step==2 or(view.Step==3 and not info.Recording) then
   local back=new('TextButton',{Parent=footer,Text='Back',TextSize=15,TextColor3=C.text,AutoButtonColor=false,BackgroundColor3=C.field,Size=UDim2.fromOffset(110,36),ZIndex=73},{round(9)})
   back.MouseButton1Click:Connect(function() view.Step=math.max(1,view.Step-1) render() end)
  end
  if view.Step==1 or view.Step==2 or view.Step==4 then
   local nextButton=new('TextButton',{Parent=footer,Text=view.Step==4 and 'Save & finish' or 'Next',TextSize=15,TextColor3=C.onAccent,AutoButtonColor=false,BackgroundColor3=C.accent,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(150,36),ZIndex=73},{round(9)})
   nextButton.MouseButton1Click:Connect(function() action(function()
    if view.Step==2 then view.Name=g.ValidateName(view.Mode,view.Name) elseif view.Step==4 then g.Save() end
    view.Step+=1 render()
   end) end)
  end
  guide.Position=UDim2.fromOffset(18,12) tw(guide,.25,{Position=UDim2.fromOffset(12,12)})
 end
 function Hub:OpenSetupGuide()
  local g=api() if not g then toast('Game controllers are still loading',nil,'warn') return end
  destroyMini()
  if g.Draft and g.Draft.Name~='' then view.Mode=g.Draft.Mode view.Name=g.Draft.Name view.Step=g.Info().Recording and 3 or g.Draft.Stage end
  self:SetVisible(true) render()
 end
 task.spawn(function()
  while Hub.Alive do
   task.wait(.4)
   if mini and mini.Parent and api() then
    local info=api().Info()
    if liveText and liveText.Parent then liveText.Text=info.Finishing and 'Finishing the latest confirmed actions…' or(info.Places>0 and 'Unit placement confirmed. Add units, upgrade or use skills.' or 'Place your first unit in the game.') end
    if countText and countText.Parent then countText.Text=tostring(info.Count)..' confirmed actions'..(info.Pending>0 and '  ·  confirming…' or '') end
   end
  end
 end)
 Hub:OnCleanup(function() destroyGuide() destroyMini() end)
end

function Hub:OpenCategory(key)
 if not navItems[key] then return false end
 closeModal() showPage(key) self:SetVisible(true) return true
end

-- ───────────── window behaviour ─────────────
do
 local dragging,ds,sp,mouseDrag=false,nil,nil,false
 local target
 local function hook(o)
  o.InputBegan:Connect(function(input)
   if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
   mouseDrag=input.UserInputType==Enum.UserInputType.MouseButton1
   dragging=true ds=pointer(input) sp=main.Position target=sp
   local ended ended=input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false ended:Disconnect() end end)
  end)
 end
 hook(new('Frame',{Parent=side,BackgroundTransparency=1,Size=UDim2.new(1,0,0,64),ZIndex=2}))
 hook(new('Frame',{Parent=content,BackgroundTransparency=1,Size=UDim2.new(1,-170,0,70),ZIndex=2}))
 connect(UIS.InputChanged,function(input)
  if dragging and not mouseDrag and input.UserInputType==Enum.UserInputType.Touch then
   local delta=pointer(input)-ds target=UDim2.new(sp.X.Scale,sp.X.Offset+delta.X,sp.Y.Scale,sp.Y.Offset+delta.Y)
  end
 end)
 connect(Run.RenderStepped,function()
  if not dragging or not main.Visible then return end
  if mouseDrag then local delta=mouseNow()-ds target=UDim2.new(sp.X.Scale,sp.X.Offset+delta.X,sp.Y.Scale,sp.Y.Offset+delta.Y) end
  if target then main.Position=target end
 end)
end
local expanded=false
local normalSize=main.Size
maximizeBtn.MouseButton1Click:Connect(function()
 expanded=not expanded
 if expanded then
  normalSize=main.Size
  local viewport=workspace.CurrentCamera.ViewportSize
  tw(main,.32,{Size=UDim2.fromOffset(math.floor(math.max(W,math.min(W*1.22,viewport.X/math.max(scale.Scale,.1)-64))),math.floor(math.max(H,math.min(H*1.18,viewport.Y/math.max(scale.Scale,.1)-80)))),Position=UDim2.fromScale(.5,.5)})
  tw(expandGlyph,.2,{Size=UDim2.fromOffset(10,10)})
 else
  tw(main,.32,{Size=normalSize}) tw(expandGlyph,.2,{Size=UDim2.fromOffset(12,12)})
 end
end)

-- restore pill (shown while the window is hidden), docked beside Roblox's top-left buttons
local prompt=new('TextButton',{Name='SoraRestore',Parent=gui,Text='',AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(13,13,13),BackgroundTransparency=.12,Size=UDim2.fromOffset(112,44),Position=UDim2.fromOffset(220,-60),Visible=false,ZIndex=120,ClipsDescendants=true},{round(22)})
local promptGlyph=new('ImageLabel',{Parent=prompt,BackgroundTransparency=1,Image='rbxassetid://122581593468926',ScaleType=Enum.ScaleType.Fit,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(44,44),Position=UDim2.fromOffset(21,22),ZIndex=124})
local promptScale=new('UIScale',{Parent=promptGlyph})
label({Parent=prompt,Text='Sora Hub',TextSize=16,TextColor3=Color3.fromRGB(245,245,245),Position=UDim2.fromOffset(35,0),Size=UDim2.fromOffset(72,44),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=124})
local promptOpen=label({Parent=prompt,Text='Open UI',TextSize=14,TextColor3=C.sub,TextTransparency=1,Position=UDim2.fromOffset(118,0),Size=UDim2.fromOffset(54,44),ZIndex=124})
local promptArrow=icon(prompt,'chevron',C.sub,12,UDim2.new(1,-12,.5,0)) promptArrow.Rotation=-90 promptArrow.ImageTransparency=1 promptArrow.ZIndex=124
local promptFollow=new('Frame',{Parent=prompt,BackgroundColor3=Color3.fromRGB(191,161,240),BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(100,70),Position=UDim2.fromOffset(45,22),ZIndex=122},{round(35)})
new('UIGradient',{Parent=promptFollow,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.5),NumberSequenceKeypoint.new(1,1)})})
local promptShine=new('Frame',{Parent=prompt,BackgroundColor3=Color3.fromRGB(239,229,255),BackgroundTransparency=.87,Rotation=20,Size=UDim2.fromOffset(30,90),Position=UDim2.fromOffset(-55,-23),ZIndex=123})
new('UIGradient',{Parent=promptShine,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.3),NumberSequenceKeypoint.new(1,1)})})
local DOCK=UDim2.fromOffset(220,12)
-- Track the right edge of Roblox's Unibar (it widens when its menu opens); fall back to a fixed spot.
do
 local unibar
 local function findUnibar()
  if unibar and unibar.Parent then return unibar end
  local ok,found=pcall(function()
   local top=game:GetService('CoreGui'):FindFirstChild('TopBarApp')
   return top and top:FindFirstChild('Unibar',true)
  end)
  unibar=ok and found or nil
  return unibar
 end
 local function dock(dt)
  local bar=findUnibar()
  if bar and bar.Visible and bar.AbsoluteSize.X>0 then
   -- The topbar reports positions below the GUI inset (negative Y); this window ignores the inset.
   local y=bar.AbsolutePosition.Y
   if y<0 then y+=GuiService:GetGuiInset().Y end
   DOCK=UDim2.fromOffset(math.floor(bar.AbsolutePosition.X+bar.AbsoluteSize.X+12),math.floor(y+(bar.AbsoluteSize.Y-44)/2))
  end
  if prompt.Visible and not prompt:GetAttribute('DockEntering') then
   prompt.Position=prompt.Position:Lerp(DOCK,1-math.exp(-20*(dt or 1)))
  end
 end
 dock()
 onFrame(dock)
end
-- Sora hover card: game cover, avatar, location and live FPS / ping
do
 local tip=new('CanvasGroup',{Name='SoraTooltip',Parent=gui,BackgroundColor3=Color3.fromRGB(17,17,19),GroupTransparency=1,Visible=false,Size=UDim2.fromOffset(286,236),ZIndex=130,ClipsDescendants=true},{round(14)})
 local cover=new('ImageLabel',{Name='GameCover',Parent=tip,BackgroundTransparency=1,Image='rbxthumb://type=GameThumbnail&id='..game.PlaceId..'&w=768&h=432',ScaleType=Enum.ScaleType.Crop,Size=UDim2.new(1,0,0,92),ImageTransparency=.18,ZIndex=131})
 task.spawn(function()
  pcall(function()
   local path='FyrelithSora/game-cover-'..tostring(game.GameId)..'.png'
   if not(isfile and isfile(path)) then
    local result=HttpService:JSONDecode(game:HttpGet('https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds='..game.GameId..'&countPerUniverse=1&defaults=true&size=768x432&format=Png&isCircular=false'))
    local thumb=result.data and result.data[1] and result.data[1].thumbnails and result.data[1].thumbnails[1]
    if not thumb or not thumb.imageUrl then return end
    if makefolder and not(isfolder and isfolder('FyrelithSora')) then makefolder('FyrelithSora') end
    writefile(path,game:HttpGet(thumb.imageUrl))
   end
   if cover.Parent then cover.Image=getcustomasset(path) end
  end)
 end)
 local shade=new('Frame',{Parent=tip,BackgroundColor3=Color3.fromRGB(17,17,19),Size=UDim2.new(1,0,0,92),ZIndex=132})
 new('UIGradient',{Parent=shade,Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.95),NumberSequenceKeypoint.new(.5,.8),NumberSequenceKeypoint.new(1,.05)})})
 new('Frame',{Parent=tip,BackgroundColor3=Color3.fromRGB(17,17,19),Position=UDim2.fromOffset(15,62),Size=UDim2.fromOffset(58,58),ZIndex=133},{round(29)})
 new('ImageLabel',{Name='UserPortrait',Parent=tip,BackgroundColor3=Color3.fromRGB(27,27,29),Image='rbxthumb://type=AvatarHeadShot&id='..player.UserId..'&w=150&h=150',Position=UDim2.fromOffset(19,66),Size=UDim2.fromOffset(50,50),ZIndex=134},{round(25)})
 label({Parent=tip,Text=player.DisplayName,TextSize=16,Position=UDim2.fromOffset(18,124),Size=UDim2.fromOffset(116,22),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=133})
 label({Parent=tip,Text='@'..player.Name,TextSize=12,TextColor3=C.muted,Position=UDim2.fromOffset(18,149),Size=UDim2.fromOffset(116,16),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=133})
 local gameRow=new('Frame',{Parent=tip,BackgroundTransparency=1,Position=UDim2.fromOffset(145,114),Size=UDim2.fromOffset(126,64),ZIndex=133})
 new('ImageLabel',{Name='GameThumbnail',Parent=gameRow,BackgroundTransparency=1,Image='rbxthumb://type=GameIcon&id='..game.GameId..'&w=150&h=150',Position=UDim2.fromOffset(0,4),Size=UDim2.fromOffset(32,32),ZIndex=134},{round(7)})
 label({Parent=gameRow,Text='Roll a Plant',TextSize=15,Position=UDim2.fromOffset(40,2),Size=UDim2.fromOffset(87,34),TextWrapped=true,ZIndex=134})
 new('Frame',{Parent=gameRow,BackgroundColor3=C.green,Position=UDim2.fromOffset(2,48),Size=UDim2.fromOffset(6,6),ZIndex=134},{round(3)})
 local locationLabel=label({Parent=gameRow,Text='Lobby',TextSize=14,TextColor3=C.sub,Position=UDim2.fromOffset(15,42),Size=UDim2.fromOffset(110,18),ZIndex=134})
 local telemetry=new('Frame',{Parent=tip,BackgroundColor3=Color3.fromRGB(25,25,28),Position=UDim2.fromOffset(12,188),Size=UDim2.new(1,-24,0,36),ZIndex=133},{round(10)})
 icon(telemetry,'timer',Color3.fromRGB(181,147,233),16,UDim2.fromOffset(18,18)).ZIndex=134
 local fpsLabel=label({Name='HoverFPS',Parent=telemetry,Text='— FPS',TextSize=16,Position=UDim2.fromOffset(34,0),Size=UDim2.fromOffset(92,36),ZIndex=134})
 new('Frame',{Parent=telemetry,BackgroundColor3=Color3.fromRGB(60,60,65),BackgroundTransparency=.45,Position=UDim2.fromOffset(131,11),Size=UDim2.fromOffset(1,14),ZIndex=134})
 icon(telemetry,'link',Color3.fromRGB(181,147,233),16,UDim2.fromOffset(151,18)).ZIndex=134
 local pingLabel=label({Name='HoverPing',Parent=telemetry,Text='— ms',TextSize=16,Position=UDim2.fromOffset(167,0),Size=UDim2.fromOffset(87,36),ZIndex=134})
 local entrance=new('NumberValue',{Name='EntranceOffset',Parent=tip,Value=-14})
 local pieces={}
 for _,node in ipairs(tip:GetChildren())do
  if node==gameRow or node==telemetry or node.Name=='UserPortrait' or node:IsA('TextLabel') then
   local base=node.Position
   local wrapper=new('CanvasGroup',{Name='RevealPiece',Parent=tip,BackgroundTransparency=1,Size=node.Size,Position=base,GroupTransparency=1,ZIndex=node.ZIndex})
   node.Parent=wrapper node.Position=UDim2.fromOffset(0,0) node.Size=UDim2.fromScale(1,1)
   pieces[#pieces+1]={group=wrapper,base=base}
  end
 end
 local coverSweep=new('Frame',{Parent=tip,BackgroundColor3=Color3.fromRGB(235,224,255),BackgroundTransparency=.93,Rotation=18,Size=UDim2.fromOffset(38,150),Position=UDim2.fromOffset(-70,-40),ZIndex=132})
 new('UIGradient',{Parent=coverSweep,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.45),NumberSequenceKeypoint.new(1,1)})})
 local frames,elapsed=0,0
 local hovering=false
 local serial=0
 local function leave()
  hovering=false serial+=1 local token=serial
  tw(prompt,.32,{Size=UDim2.fromOffset(112,44),BackgroundColor3=Color3.fromRGB(13,13,13),BackgroundTransparency=.12})
  tw(promptGlyph,.4,{Rotation=0}) tw(promptScale,.4,{Scale=1})
  tw(promptOpen,.14,{TextTransparency=1}) tw(promptArrow,.14,{ImageTransparency=1}) tw(promptFollow,.3,{BackgroundTransparency=1})
  tw(tip,.26,{GroupTransparency=1},Enum.EasingStyle.Sine)
  tw(entrance,.28,{Value=-10},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
  for i,item in ipairs(pieces)do
   task.delay((#pieces-i)*.018,function() if serial==token then tw(item.group,.19,{GroupTransparency=1,Position=item.base-UDim2.fromOffset(0,5)},Enum.EasingStyle.Quad) end end)
  end
  task.delay(.3,function() if serial==token then tip.Visible=false end end)
 end
 prompt.MouseEnter:Connect(function()
  hovering=true serial+=1 local token=serial
  locationLabel.Text=location()
  tw(prompt,.35,{Size=UDim2.fromOffset(194,44),BackgroundColor3=Color3.fromRGB(25,24,28),BackgroundTransparency=.03})
  tw(promptGlyph,.4,{Rotation=-12}) tw(promptScale,.4,{Scale=1.12})
  tw(promptOpen,.28,{TextTransparency=0}) tw(promptArrow,.28,{ImageTransparency=0}) tw(promptFollow,.3,{BackgroundTransparency=.92})
  promptShine.Position=UDim2.fromOffset(-55,-23) tw(promptShine,.65,{Position=UDim2.fromOffset(205,-23)},Enum.EasingStyle.Sine)
  if not tip.Visible then
   entrance.Value=-14 tip.GroupTransparency=1
   for _,item in ipairs(pieces)do item.group.GroupTransparency=1 item.group.Position=item.base+UDim2.fromOffset(0,9) end
  end
  tip.Position=prompt.Position+UDim2.fromOffset(0,52+entrance.Value) tip.Visible=true
  tw(entrance,.52,{Value=0},Enum.EasingStyle.Back)
  tw(tip,.28,{GroupTransparency=0},Enum.EasingStyle.Sine)
  for i,item in ipairs(pieces)do
   task.delay(.07+(i-1)*.04,function() if serial==token then tw(item.group,.4,{GroupTransparency=0,Position=item.base}) end end)
  end
  coverSweep.Position=UDim2.fromOffset(-70,-40) tw(coverSweep,.95,{Position=UDim2.fromOffset(330,-40)},Enum.EasingStyle.Sine)
 end)
 prompt.MouseLeave:Connect(leave)
 prompt:GetPropertyChangedSignal('Visible'):Connect(function() if not prompt.Visible then leave() tip.Visible=false end end)
 onFrame(function(dt)
  if tip.Visible and prompt.Visible then tip.Position=prompt.Position+UDim2.fromOffset(0,52+entrance.Value) end
  if not hovering or not prompt.Visible then return end
  frames+=1 elapsed+=dt
  if elapsed>=.5 then
   fpsLabel.Text=tostring(math.floor(frames/elapsed+.5))..' FPS'
   local ok,ping=pcall(function() return game:GetService('Stats').Network.ServerStatsItem['Data Ping']:GetValue() end)
   pingLabel.Text=ok and(tostring(math.floor(ping+.5))..' ms') or '— ms'
   locationLabel.Text=location()
   frames=0 elapsed=0
  end
  local mouse=mouseNow()-prompt.AbsolutePosition
  promptFollow.Position=promptFollow.Position:Lerp(UDim2.fromOffset(mouse.X,mouse.Y),1-math.exp(-18*dt))
 end)
 prompt.MouseButton1Click:Connect(function() Hub:SetVisible(true) end)
end

local shown=false
local blur
local function setShown(v)
 if v==shown then return end
 shown=v
 Hub:CloseInlineChoices(true)
 local serial=(main:GetAttribute('RevealSerial') or 0)+1
 main:SetAttribute('RevealSerial',serial)
 local rest=main:GetAttribute('WindowTarget') or main.Position
 if not v and not main:GetAttribute('WindowAnimating') then rest=main.Position end
 main:SetAttribute('WindowTarget',rest) main:SetAttribute('WindowAnimating',true)
 if not blur or not blur.Parent then
  blur=Instance.new('BlurEffect') blur.Name='SoraUIBlur' blur.Size=0
  pcall(function() blur.Parent=game:GetService('Lighting') end)
 end
 local travel=math.max(420,workspace.CurrentCamera.ViewportSize.Y*.7)
 if v then
  prompt:SetAttribute('DockEntering',true)
  tw(prompt,.2,{Position=DOCK-UDim2.fromOffset(0,64)},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
  task.delay(.2,function() if shown then prompt.Visible=false prompt:SetAttribute('DockEntering',false) end end)
  if not main.Visible then main.Position=rest-UDim2.fromOffset(0,travel) main.GroupTransparency=1 end
  main.Visible=true
  tw(main,.65,{Position=rest,GroupTransparency=0})
  tw(blur,.45,{Size=10},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
  task.delay(.66,function() if main:GetAttribute('RevealSerial')==serial then main:SetAttribute('WindowAnimating',false) end end)
  task.defer(placeNavSelection,true)
 else
  tw(main,.38,{Position=rest-UDim2.fromOffset(0,travel),GroupTransparency=1},Enum.EasingStyle.Cubic,Enum.EasingDirection.In)
  tw(blur,.38,{Size=0},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
  task.delay(.39,function()
   if main:GetAttribute('RevealSerial')~=serial then return end
   main.Visible=false main.Position=rest main:SetAttribute('WindowAnimating',false)
   if Hub.IconVisible~=false or UIS.TouchEnabled then
    prompt.Position=DOCK-UDim2.fromOffset(0,64) prompt.Visible=true prompt:SetAttribute('DockEntering',true) tw(prompt,.35,{Position=DOCK})
    task.delay(.36,function() if prompt.Parent then prompt:SetAttribute('DockEntering',false) end end)
   end
  end)
 end
end
function Hub:GetWindowVisible() return shown==true end
function Hub:SetVisible(value)
 setShown(value==true)
end
function Hub:SetIconVisible(value)
 self.IconVisible=value~=false
 if not shown then prompt.Visible=self.IconVisible or UIS.TouchEnabled end
 return self.IconVisible
end
closeBtn.MouseButton1Click:Connect(function() setShown(false) end)
minimizeBtn.MouseButton1Click:Connect(function() setShown(false) end)
connect(UIS.InputBegan,function(input,processed)
 if Hub.IgnoreToggleInput==input or Hub.CapturingToggleKey then return end
 if processed or UIS:GetFocusedTextBox() then return end
 if input.KeyCode==CONFIG.ToggleKey then setShown(not shown) end
end)

-- ───────────── sidebar category hover card (Sora feature inspector) ─────────────
do
 local STATIC={
  Home={{'OVERVIEW','Account and location','Session uptime and status','Active functions list'},{'SHORTCUTS','Setup Guide','Hide window'}},
  Settings={{'INTERFACE','UI scale','Window hotkey','Restore button'},{'PERFORMANCE','FPS limit','Disable 3D / Remove map','Boost FPS'},{'PRIVACY','Hide user / Hidden name'},{'CONFIG','Save config','Shut down hub'}},
 }
 local function groupsFor(key)
  if STATIC[key] then local total=0 for _,g in ipairs(STATIC[key])do total+=#g-1 end return STATIC[key],total end
  local order,byGroup={}, {}
  local total=0
  for _,item in ipairs(Hub.Items)do
   if pageOf(item)==key and itemAvailable(item) then
    total+=1
    local g=groupKey(item)
    if not byGroup[g] then byGroup[g]={g:upper()} order[#order+1]=g end
    local list=byGroup[g]
    if #list<=3 and item.Kind~='Status' then list[#list+1]=tidy(item.Name) end
   end
  end
  local out={}
  for i,g in ipairs(order)do
   if i>4 then out[#out+1]={'MORE','+'..(#order-4)..' more sections'} break end
   out[#out+1]=byGroup[g]
  end
  return out,total
 end
 local tip=new('CanvasGroup',{Name='CategoryDetails',Parent=main,Visible=false,Active=false,BackgroundColor3=Color3.fromRGB(14,14,17),BackgroundTransparency=.02,Size=UDim2.fromOffset(260,180),GroupTransparency=1,ZIndex=230},{round(13)})
 local title=label({Parent=tip,Text='',TextSize=17,Position=UDim2.fromOffset(17,13),Size=UDim2.new(1,-92,0,25),ZIndex=231})
 local count=label({Parent=tip,Text='',TextSize=11,TextColor3=Color3.fromRGB(192,180,210),TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-78,0,18),Size=UDim2.fromOffset(61,17),ZIndex=231})
 local body=new('Frame',{Parent=tip,BackgroundTransparency=1,Position=UDim2.fromOffset(17,49),Size=UDim2.new(1,-34,1,-61),ZIndex=231})
 local serial=0 local animation local owner
 local function hide()
  serial+=1 owner=nil if animation then animation:Cancel() end
  animation=tw(tip,.15,{GroupTransparency=1},Enum.EasingStyle.Sine)
  local token=serial task.delay(.16,function() if serial==token then tip.Visible=false end end)
 end
 for key,item in pairs(navItems)do
  item.btn.MouseEnter:Connect(function()
   serial+=1 local token=serial owner=item.btn
   task.delay(.3,function()
    if not alive() or token~=serial or owner~=item.btn or not item.btn.Parent then return end
    for _,v in ipairs(body:GetChildren())do v:Destroy() end
    local groups,total=groupsFor(key)
    if #groups==0 then groups={{'FUNCTIONS',#Hub.Items==0 and 'Loading game controllers…' or 'No functions available here'}} end
    local y=0
    for _,group in ipairs(groups)do
     label({Parent=body,Text=group[1],TextSize=10,TextColor3=Color3.fromRGB(125,122,134),Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,15),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=232}) y+=20
     for i=2,#group do
      new('Frame',{Parent=body,BackgroundColor3=Color3.fromRGB(167,123,226),Position=UDim2.fromOffset(1,y+7),Size=UDim2.fromOffset(3,3),ZIndex=232},{round(2)})
      label({Parent=body,Text=group[i],TextSize=13,TextColor3=Color3.fromRGB(205,203,212),Position=UDim2.fromOffset(12,y),Size=UDim2.new(1,-12,0,19),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=232})
      y+=22
     end
     y+=10
    end
    title.Text=item.info.name count.Text=total..(total==1 and ' feature' or ' features')
    local height=y+54
    local x=(item.btn.AbsolutePosition.X+item.btn.AbsoluteSize.X-main.AbsolutePosition.X)/scale.Scale+13
    local top=(item.btn.AbsolutePosition.Y-main.AbsolutePosition.Y)/scale.Scale
    x=math.clamp(x,8,math.max(8,main.AbsoluteSize.X/scale.Scale-268))
    top=math.clamp(top,8,math.max(8,main.AbsoluteSize.Y/scale.Scale-height-8))
    if animation then animation:Cancel() end
    tip.Size=UDim2.fromOffset(260,height) tip.Position=UDim2.fromOffset(x-6,top+4) tip.GroupTransparency=1 tip.Visible=true
    animation=tw(tip,.24,{GroupTransparency=0,Position=UDim2.fromOffset(x,top)})
   end)
  end)
  item.btn.MouseLeave:Connect(hide) item.btn.MouseButton1Click:Connect(hide)
 end
 main:GetPropertyChangedSignal('Visible'):Connect(function() if not main.Visible then hide() end end)
end

-- ───────────── profile: Session overview (Sora) ─────────────
do
 local detailsReveal=new('Frame',{Name='ProfileReveal',Parent=main,BackgroundTransparency=1,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,22,1,-90),Size=UDim2.fromOffset(304,266),ZIndex=60})
 local details=new('CanvasGroup',{Name='ProfileDetails',Parent=detailsReveal,Visible=false,GroupTransparency=1,BackgroundColor3=Color3.fromRGB(13,13,15),AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,0),Size=UDim2.fromOffset(304,266),ZIndex=60},{round(16)})
 icon(details,'info',Color3.fromRGB(225,225,225),20,UDim2.fromOffset(24,25)).ZIndex=64
 label({Parent=details,Text='Session overview',TextSize=16,Position=UDim2.fromOffset(42,12),Size=UDim2.new(1,-100,0,26),ZIndex=64})
 local detailClose=new('TextButton',{Parent=details,Text='×',TextSize=24,TextColor3=C.sub,BackgroundTransparency=1,Position=UDim2.new(1,-44,0,13),Size=UDim2.fromOffset(28,28),ZIndex=65})
 detailClose.MouseEnter:Connect(function() tw(detailClose,.2,{TextColor3=C.white,Rotation=90}) end)
 detailClose.MouseLeave:Connect(function() tw(detailClose,.25,{TextColor3=C.sub,Rotation=0}) end)
 label({Parent=details,Text='PERFORMANCE',TextSize=12,TextColor3=C.sub,Position=UDim2.fromOffset(14,48),Size=UDim2.fromOffset(132,16),ZIndex=64})
 label({Parent=details,Text='ACCOUNT & GAME',TextSize=12,TextColor3=C.sub,Position=UDim2.fromOffset(158,48),Size=UDim2.fromOffset(132,16),ZIndex=64})
 local detailValues,detailCards={}, {}
 local specs={{'Executor','keyboard',0,0},{'Game','map',1,0},{'Ping','link',0,1},{'User ID','user',1,1},{'FPS','timer',0,2},{'Game ID','home',1,2}}
 for _,spec in ipairs(specs)do
  local name,glyph,col,row=spec[1],spec[2],spec[3],spec[4]
  local x,y=14+col*144,70+row*60
  local cardFrame=new('CanvasGroup',{Name='SessionMetric',Parent=details,BackgroundColor3=Color3.fromRGB(22,22,25),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(132,52),ZIndex=62},{round(10)})
  icon(cardFrame,glyph,Color3.fromRGB(225,225,225),18,UDim2.fromOffset(15,14)).ZIndex=64
  label({Parent=cardFrame,Text=name,TextSize=12,TextColor3=Color3.fromRGB(178,174,189),Position=UDim2.fromOffset(31,7),Size=UDim2.fromOffset(92,14),ZIndex=64})
  detailValues[name]=label({Parent=cardFrame,Text='—',TextSize=16,TextColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(7,26),Size=UDim2.fromOffset(118,26),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=64})
  detailCards[#detailCards+1]={card=cardFrame,position=UDim2.fromOffset(x,y),name=name}
 end
 local executorName,executorVersion='Unknown','Not provided'
 pcall(function() local f=identifyexecutor or getexecutorname if f then local n,v=f() executorName=tostring(n) if v then executorVersion=tostring(v) end end end)
 detailValues.Executor.Text=executorName
 detailValues['User ID'].Text=tostring(player.UserId)
 detailValues['Game ID'].Text=tostring(game.GameId)
 detailValues.Game.Text='Roll a Plant' detailValues.Game.TextSize=13
 local detailsOpen,transition=false,0
 local active={}
 local function animate(object,duration,props,direction)
  if active[object] then active[object]:Cancel() end
  local t=TS:Create(object,TweenInfo.new(duration,Enum.EasingStyle.Quint,direction or Enum.EasingDirection.Out),props) active[object]=t t:Play()
 end
 local layer
 local function toggleDetails(value)
  detailsOpen=value transition+=1 local serial=transition
  local arrow=prof:FindFirstChild('ProfileChevron',true)
  if arrow then tw(arrow,.48,{Rotation=value and 180 or -90,ImageColor3=value and C.white or C.muted}) end
  if value then
   local fresh=not details.Visible
   details.Visible=true
   if fresh then details.Position=UDim2.new(0,0,1,8) details.Size=UDim2.fromOffset(304,266) end
   animate(details,.38,{GroupTransparency=0,Position=UDim2.new(0,0,1,0)})
   for i,item in ipairs(detailCards)do
    if fresh then item.card.GroupTransparency=1 item.card.Position=item.position+UDim2.fromOffset(0,13) end
    task.delay(.045+(i-1)*.07,function() if serial==transition and item.card.Parent then animate(item.card,.48,{GroupTransparency=0,Position=item.position}) end end)
   end
  else
   if layer then layer.Visible=false end
   for i,item in ipairs(detailCards)do
    task.delay((#detailCards-i)*.028,function() if serial==transition and item.card.Parent then animate(item.card,.34,{GroupTransparency=1,Position=item.position+UDim2.fromOffset(0,9)},Enum.EasingDirection.In) end end)
   end
   task.delay(.1,function() if serial==transition then animate(details,.44,{GroupTransparency=1,Position=UDim2.new(0,0,1,10)},Enum.EasingDirection.InOut) end end)
   task.delay(.57,function() if serial==transition then details.Visible=false end end)
  end
 end
 prof.MouseButton1Click:Connect(function() toggleDetails(not detailsOpen) end)
 detailClose.MouseButton1Click:Connect(function() toggleDetails(false) end)
 main:GetPropertyChangedSignal('Visible'):Connect(function() if not main.Visible and detailsOpen then toggleDetails(false) end end)
 -- live FPS / ping while the panel is open
 local frames,elapsed=0,0
 onFrame(function(dt)
  frames+=1 elapsed+=dt
  if elapsed<.5 then return end
  local fps=math.floor(frames/elapsed+.5) frames=0 elapsed=0
  if not detailsOpen then return end
  detailValues.FPS.Text=tostring(fps)
  local ok,ping=pcall(function() return game:GetService('Stats').Network.ServerStatsItem['Data Ping']:GetValue() end)
  detailValues.Ping.Text=ok and(tostring(math.floor(ping+.5))..' ms') or 'Unavailable'
 end)
 -- tap a metric for its detail page
 layer=new('CanvasGroup',{Name='MetricDetail',Parent=details,Visible=false,GroupTransparency=1,BackgroundColor3=Color3.fromRGB(13,13,15),Size=UDim2.fromScale(1,1),ZIndex=70},{round(16)})
 local back=new('TextButton',{Parent=layer,Text='‹',TextSize=28,BackgroundTransparency=1,TextColor3=C.text,Position=UDim2.fromOffset(10,12),Size=UDim2.fromOffset(30,28),ZIndex=73})
 local mTitle=label({Parent=layer,Text='',TextSize=16,Position=UDim2.fromOffset(44,13),Size=UDim2.new(1,-60,0,26),ZIndex=72})
 local mValue=label({Parent=layer,Text='',TextSize=21,TextColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(18,50),Size=UDim2.new(1,-36,0,40),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=72})
 local mBody=label({Parent=layer,Text='',TextSize=14,TextColor3=Color3.fromRGB(235,233,241),TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.fromOffset(18,98),Size=UDim2.new(1,-36,1,-110),ZIndex=72})
 local selected
 local function refreshMetric()
  if not selected then return end
  mValue.Text=detailValues[selected].Text
  if selected=='Executor' then mBody.Text='Executor: '..executorName..'\nVersion: '..executorVersion..'\n\nReported by the executor running this script.'
  elseif selected=='Ping' then mBody.Text='Network latency to the current Roblox server.\nLower is faster. Updates every 0.5 seconds.'
  elseif selected=='FPS' then local fps=tonumber(detailValues.FPS.Text) or 0 mBody.Text='Frames rendered per second.\nAverage frame time: '..(fps>0 and string.format('%.1f ms',1000/fps) or 'Unavailable')
  elseif selected=='User ID' then mBody.Text='Username: @'..player.Name..'\nDisplay name: '..player.DisplayName..'\nUser ID: '..player.UserId
  else mBody.Text='Game: Roll a Plant\nLocation: '..location()..'\nUniverse ID: '..game.GameId..'\nPlace ID: '..game.PlaceId..'\nServer: '..game.JobId end
 end
 back.MouseButton1Click:Connect(function()
  tw(layer,.2,{GroupTransparency=1,Position=UDim2.fromOffset(14,0)},Enum.EasingStyle.Sine)
  task.delay(.22,function() layer.Visible=false selected=nil end)
 end)
 for _,item in ipairs(detailCards)do
  local name=item.name
  local hit=new('TextButton',{Name='MetricHit_'..name,Parent=item.card,Text='',AutoButtonColor=false,BackgroundColor3=C.themeGlow,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=66},{round(8)})
  hit.MouseEnter:Connect(function() tw(hit,.18,{BackgroundTransparency=.92}) end)
  hit.MouseLeave:Connect(function() tw(hit,.2,{BackgroundTransparency=1}) end)
  hit.MouseButton1Click:Connect(function()
   selected=name mTitle.Text=name refreshMetric()
   layer.Visible=true layer.GroupTransparency=1 layer.Position=UDim2.fromOffset(10,0)
   tw(layer,.46,{GroupTransparency=0,Position=UDim2.fromOffset(0,0)})
  end)
  detailValues[name]:GetPropertyChangedSignal('Text'):Connect(function() if selected==name and layer.Visible then refreshMetric() end end)
 end
end

-- ───────────── lifecycle ─────────────
local function cleanup()
 if not Hub.Alive then return end
 Hub.Alive=false
 for _,c in ipairs(connections)do pcall(function() c:Disconnect() end) end
 table.clear(connections)
 for index=#cleanupTasks,1,-1 do local ok,err=pcall(cleanupTasks[index]) if not ok then warn('[Sora Hub cleanup] '..tostring(err)) end end
 table.clear(cleanupTasks)
 if blur then pcall(function() blur:Destroy() end) end
 if ENV.FyrelithSoraHub==Hub then ENV.FyrelithSoraHub=nil end
end
function Hub:Destroy()
 if not self.Alive then return end
 cleanup()
 if gui.Parent then gui:Destroy() end
end
gui.Destroying:Connect(cleanup)
ENV.FyrelithSoraHub=Hub
ENV.FyrelithSoraHubStop=function() Hub:Destroy() end

-- ───────────── start ─────────────
updateNavVisibility()
main.Visible=true
showPage('Home',true)
main.Visible=false
task.defer(function()
 if not Hub.Alive then return end
 setShown(true)
 task.delay(.5,function() toast('Sora Hub ready','Press '..CONFIG.ToggleKey.Name..' to show / hide','success') end)
end)
return Hub
end)()
local p=game:GetService("Players").LocalPlayer
local rs=game:GetService("ReplicatedStorage")
local http=game:GetService("HttpService")
local pg=p:WaitForChild("PlayerGui")
local config=require(rs:WaitForChild("Config"))
local qs=require(rs.Modules.QuestState)
local old=pg:FindFirstChild("AutoClaimRewards")
if old then old:Destroy() end
local oldState=pg:FindFirstChild("SoraRewardState")
if oldState then oldState:Destroy() end
local gui=Instance.new("Folder")
gui.Name="SoraRewardState"
gui.Parent=pg
local enabled,summaries,counters={},{},{}
local names={"Quests","Index","Santa","Drops"}
local titles={Quests="Auto Claim Quests",Index="Auto Claim Index",Santa="Auto Claim Advent",Drops="Auto Collect Santa Drops"}
Hub.BatchRegister=true
for i,name in ipairs(names) do
    enabled[name]=true
    counters[name]=0
    Hub:AddTool({Id="reward_toggle_"..name,Name=titles[name],Category="Misc",Group="Rewards",Kind="Toggle",Value=true,ControlOrder=i*2,
        GetValue=function() return enabled[name] end,
        Callback=function(value) enabled[name]=value==true end})
    summaries[name]=Hub:AddTool({Id="reward_status_"..name,Name=name=="Santa" and "Advent Status" or name.." Status",Category="Misc",Group="Rewards",Kind="Status",Value="Waiting...",ControlOrder=i*2+1})
end
Hub.BatchRegister=false
Hub:OnCleanup(function()
    for _,name in ipairs(names) do enabled[name]=false end
    gui:Destroy()
end)
local function decode(raw)
    if typeof(raw) ~= "string" then return {} end
    local ok, value = pcall(http.JSONDecode, http, raw)
    return ok and typeof(value)=="table" and value or {}
end
local function invoke(name, ...)
    local remote = rs:FindFirstChild(name)
    if not remote or not remote:IsA("RemoteFunction") then return false, "Remote unavailable" end
    local ok, result = pcall(remote.InvokeServer, remote, ...)
    if not ok then return false, "Request failed" end
    if typeof(result)=="table" and result.ok==true then return true, result end
    return false, typeof(result)=="table" and tostring(result.message or result.reason or result.code or "Not claimable") or "Not claimable"
end
local function report(name, text)
    if not Hub.Alive or gui.Parent ~= pg then return end
    local item=summaries[name]
    item.Value=text
    if item.UpdateView then pcall(item.UpdateView) end
    gui:SetAttribute(name.."Status",text)
    gui:SetAttribute(name.."Successes",counters[name])
end
local actions = {}
actions.Quests = function()
    local state = decode(p:GetAttribute("QuestState"))
    if not state.Daily or not state.Weekly then return "Waiting for quest data" end
    local ready = false
    for _, period in ipairs({"Daily", "Weekly"}) do
        for _, quest in pairs(config.Rewards.Quests[period]) do
            if qs.ready(state,period,quest) then ready=true end
        end
    end
    if not ready then return "No ready quests | claims: "..counters.Quests end
    local ok, result = invoke("ClaimQuestReward","All",nil,{Daily=state.Daily.Period,Weekly=state.Weekly.Period})
    if ok then counters.Quests+=1; return "Claimed ready quests | batches: "..counters.Quests end
    return "Server: "..result
end
actions.Index = function()
    local plants, fences = {}, {}
    for key, value in pairs(p:GetAttributes()) do
        if value=="Ready" and key:sub(1,12)=="IndexReward_" then
            local id=key:sub(13)
            if id:sub(1,6)=="Fence_" then table.insert(fences,id:sub(7))
            elseif p:GetAttribute("Unlocked_"..id)==true then table.insert(plants,id) end
        end
    end
    if #plants+#fences==0 then return "No ready Index rewards | batches: "..counters.Index end
    local ok,result=invoke("ClaimIndexReward","All","Everything",{Plants=plants,Fences=fences})
    if ok then counters.Index+=1; return "Claimed Index rewards | batches: "..counters.Index end
    return "Server: "..result
end
actions.Santa = function()
    local advent=config.Advent
    local now=workspace:GetServerTimeNow()
    if now<advent.StartsAt then return "Advent has not started" end
    if now>=advent.EndsAt then return "Advent ended" end
    local claimed=advent.Normalize(advent.Decode(p:GetAttribute("AdventClaimed")))
    local nextGift=advent.NextGift(claimed)
    if not nextGift then return "All Advent gifts claimed" end
    local today=advent.TodayCount(p:GetAttribute("AdventDayKey"),p:GetAttribute("AdventDayCount"),now)
    if today>=advent.PerDay then return "Daily limit: "..today.."/"..advent.PerDay end
    local nextAt=p:GetAttribute("AdventNextAt")
    if typeof(nextAt)~="number" then return "Waiting for Advent timer" end
    if nextAt>now then return "Gift "..tostring(nextGift).." in "..math.ceil(nextAt-now).."s" end
    local ok,result=invoke("ClaimAdvent",nextGift)
    if ok then
        counters.Santa+=1
        return "Advent gift "..tostring(nextGift).." claimed successfully"
    end
    return "Advent server: "..result
end
local dropRetry, firstSeen, confirmed = {}, {}, {}
actions.Drops = function()
    local events=rs:FindFirstChild("Events")
    if not events then return "Waiting for event data" end
    local gifts=decode(events:GetAttribute("WinterSharedPresents"))
    local claimed={}
    for _, id in pairs(decode(p:GetAttribute("WinterClaimed"))) do claimed[id]=true end
    local now=workspace:GetServerTimeNow()
    local visible, lastError=0, nil
    for _, gift in pairs(gifts) do
        if not enabled.Drops or gui.Parent~=pg then break end
        if typeof(gift)=="table" and typeof(gift.id)=="string" and not claimed[gift.id] and not confirmed[gift.id]
            and (not tonumber(gift.expires) or tonumber(gift.expires)>now) then
            visible+=1
            firstSeen[gift.id]=firstSeen[gift.id] or os.clock()
            if os.clock()-firstSeen[gift.id]>=2 and (dropRetry[gift.id] or 0)<=os.clock() then
                dropRetry[gift.id]=os.clock()+20
                local ok,result=invoke("ClaimWinterPresent",gift.id)
                if gui.Parent~=pg then return "Stopped" end
                if ok then
                    counters.Drops+=1
                    confirmed[gift.id]=true
                    gui:SetAttribute("LastClaimedDrop",gift.id)
                    report("Drops","Collected Santa gifts: "..counters.Drops)
                else
                    lastError=result
                    gui:SetAttribute("LastDropError",result)
                end
                task.wait(0.5)
            end
        end
    end
    if lastError then return "Server: "..lastError end
    if visible>0 then return "Gifts found: "..visible.." | collected: "..counters.Drops end
    return "Waiting for Santa drops | collected: "..counters.Drops
end
-- Mutually exclusive normal-roll and luck-training controllers.
local previousRoll=pg:FindFirstChild("CustomAutoRoll")
if previousRoll then previousRoll:Destroy() end
local farmMode=p:GetAttribute("AtCloverPatch")==true and "Train" or nil
local farmItems={}
local triggerPrompt=fireproximityprompt
local lastMode,waiting,nextRoll,deadline=nil,false,0,0
local rollCount=0
local giftBusy=false
local farmRevision=0
local restoreExcursion
local filterEnabled=false
local rarityRules,mutationRules={},{}
local pendingOffer
local filterItems={}
local function selectedValue(value)
    return typeof(value)=="table" and (value.id or value.name or value.Name) or value
end
local function refreshFilterItems()
    for _,item in pairs(filterItems) do
        if item.GetValue then item.Value=item.GetValue() end
        if item.UpdateView then pcall(item.UpdateView) end
    end
end
function Hub:EvaluateRollFilter(rarity,mutation)
    if not filterEnabled then return "Skip" end
    local key=typeof(mutation)=="string" and mutation~="" and mutation or "None"
    if rarityRules[rarity]~=true then return "Skip" end
    local hasMutationFilter=false
    for _,selected in pairs(mutationRules) do if selected then hasMutationFilter=true; break end end
    return (not hasMutationFilter or mutationRules[key]==true) and "Stop & Buy" or "Skip"
end
function Hub:RollPurchaseDecision(money,cost)
    if typeof(cost)~="number" or cost~=cost or cost<0 or cost==math.huge or typeof(money)~="number" or money~=money then return "Unavailable" end
    return money<cost and "Wait" or "Buy"
end
local function syncFarm()
    gui:SetAttribute("FarmMode",farmMode or "Off")
    for _,name in ipairs({"Roll","Train"}) do
        local item=farmItems[name]
        if item then item.Value=farmMode==name; if item.UpdateView then pcall(item.UpdateView) end end
    end
end
local function farmStatus(text)
    if not Hub.Alive then return end
    farmItems.Status.Value=text
    if farmItems.Status.UpdateView then pcall(farmItems.Status.UpdateView) end
    gui:SetAttribute("FarmStatus",text)
end
local function setFarmMode(name,value)
    farmRevision+=1
    if value then farmMode=name elseif farmMode==name then farmMode=nil end
    syncFarm()
end
Hub.BatchRegister=true
farmItems.Roll=Hub:AddTool({Id="farm_roll",Name="Auto Roll",Category="Farm",Group="Automation",Kind="Toggle",Value=farmMode=="Roll",ControlOrder=1,
    GetValue=function() return farmMode=="Roll" end,Callback=function(value) setFarmMode("Roll",value) end})
farmItems.Train=Hub:AddTool({Id="farm_train",Name="Auto Train Luck",Category="Farm",Group="Automation",Kind="Toggle",Value=farmMode=="Train",ControlOrder=2,
    GetValue=function() return farmMode=="Train" end,Callback=function(value) setFarmMode("Train",value) end})
farmItems.Status=Hub:AddTool({Id="farm_status",Name="Automation Status",Category="Farm",Group="Automation",Kind="Status",Value="Ready",ControlOrder=3})
filterItems.Enabled=Hub:AddTool({Id="roll_filter_on",Name="Roll Filter",Category="Farm",Group="Roll Filters",Kind="Toggle",Value=false,ControlOrder=1,
    GetValue=function() return filterEnabled end,Callback=function(value) filterEnabled=value==true end})
local function selectionText(rules)
    local out={}
    for name,selected in pairs(rules) do if selected then table.insert(out,name) end end
    table.sort(out)
    return #out>0 and table.concat(out,", ") or "None selected"
end
local function rarityNames()
    local out={"Common"}
    for i=#config.RarityThresholds,1,-1 do table.insert(out,config.RarityThresholds[i].Rarity) end
    return out
end
local function mutationNames()
    local out={"None"}
    for _,v in ipairs(config.Mutations) do table.insert(out,v.Name) end
    return out
end
local function checkboxEntries(names,rules)
    local out={}
    for _,name in ipairs(names) do table.insert(out,{id=name,name=name,kind="Toggle",value=rules[name]==true,selected=rules[name]==true}) end
    return out
end
local function multiPicker(title,names,rules,ui)
    ui:OpenChoices(title,checkboxEntries(names,rules),function(entry,value)
        local key=selectedValue(entry)
        if typeof(value)=="boolean" then rules[key]=value else rules[key]=not rules[key] end
        refreshFilterItems()
        return checkboxEntries(names,rules)
    end,true)
end
function Hub:SetRollSelections(kind,selected)
    local rules=kind=="Rarity" and rarityRules or mutationRules
    table.clear(rules)
    for _,name in ipairs(selected) do rules[name]=true end
    refreshFilterItems()
end
filterItems.Rarity=Hub:AddTool({Id="roll_filter_rarity",Name="Rarities",Category="Farm",Group="Roll Filters",Kind="Button",HasChoices=true,ControlOrder=2,
    GetValue=function() return selectionText(rarityRules) end,
    Options=function() return checkboxEntries(rarityNames(),rarityRules) end,
    Callback=function(_,ui) multiPicker("Rarities",rarityNames(),rarityRules,ui or Hub) end})
filterItems.Mutation=Hub:AddTool({Id="roll_filter_mutation",Name="Mutations",Category="Farm",Group="Roll Filters",Kind="Button",HasChoices=true,ControlOrder=3,
    GetValue=function() return selectionText(mutationRules) end,
    Options=function() return checkboxEntries(mutationNames(),mutationRules) end,
    Callback=function(_,ui) multiPicker("Mutations",mutationNames(),mutationRules,ui or Hub) end})
filterItems.Summary=Hub:AddTool({Id="roll_filter_summary",Name="Stop & Buy Rules",Category="Farm",Group="Roll Filters",Kind="Status",Value="All rules: Skip",ControlOrder=6})
local function paintRuleSummary()
    local out={}
    for key,value in pairs(rarityRules) do if value then table.insert(out,key) end end
    for key,value in pairs(mutationRules) do if value then table.insert(out,key) end end
    table.sort(out)
    filterItems.Summary.Value=#out>0 and table.concat(out,", ") or "All rules: Skip"
    if filterItems.Summary.UpdateView then pcall(filterItems.Summary.UpdateView) end
end
Hub.BatchRegister=false
syncFarm()
local rollConnection=rs.RollStarted.OnClientEvent:Connect(function(plot,plant,rarity,mutation,duration,slot)
    if plot~=p:GetAttribute("PlotName") then return end
    waiting=false
    nextRoll=os.clock()+math.clamp(tonumber(duration) or tonumber(config.RollTime) or 3,1,30)+1
    if farmMode=="Roll" then
        pendingOffer=nil
        rollCount+=1
        gui:SetAttribute("FarmRolls",rollCount)
        farmStatus("Rolls: "..rollCount.." | "..tostring(plant).." | "..tostring(rarity))
        if Hub:EvaluateRollFilter(rarity,mutation)=="Stop & Buy" then
            pendingOffer={plant=plant,rarity=rarity,mutation=mutation,slot=slot or "DisplayHere",readyAt=nextRoll,buying=false,retryAt=0}
            gui:SetAttribute("HeldRollOffer",plant)
        end
    end
end)
local resetConnection=rs.RollReset.OnClientEvent:Connect(function(plot,slot)
    if plot~=p:GetAttribute("PlotName") or not pendingOffer or pendingOffer.slot~=(slot or "DisplayHere") then return end
    local wasBuying=pendingOffer.buying
    pendingOffer=nil
    gui:SetAttribute("HeldRollOffer",nil)
    if wasBuying then
        waiting=false
        nextRoll=os.clock()+1
        farmStatus("Purchased selected offer. Continuing Auto Roll.")
        gui:SetAttribute("FilterPurchaseConfirmed",true)
    end
end)
local function leaveTraining()
    if p:GetAttribute("AtCloverPatch")==true then
        local remote=rs:FindFirstChild("CloverPatchLeave")
        if remote and remote:IsA("RemoteEvent") then remote:FireServer() end
        return false
    end
    return true
end
Hub:OnCleanup(function()
    if restoreExcursion then restoreExcursion() end
    farmMode=nil
    rollConnection:Disconnect()
    resetConnection:Disconnect()
    leaveTraining()
end)
task.spawn(function()
    local moveAt,leaveAt=0,0
    while Hub.Alive and gui.Parent==pg do
        local ok,err=pcall(function()
            if giftBusy then return end
            paintRuleSummary()
            if farmMode~=lastMode then
                waiting=false
                moveAt=0
                lastMode=farmMode
            end
            if farmMode~="Train" and p:GetAttribute("AtCloverPatch")==true then
                if os.clock()>=leaveAt then leaveTraining(); leaveAt=os.clock()+2 end
                farmStatus("Leaving training before rolling...")
                return
            end
            if not farmMode then farmStatus("OFF"); return end
            local character=p.Character
            local root=character and character:FindFirstChild("HumanoidRootPart")
            local plots=workspace:FindFirstChild("Plots")
            local plotName=p:GetAttribute("PlotName")
            local plot=plots and typeof(plotName)=="string" and plots:FindFirstChild(plotName)
            if not root or not plot or p:GetAttribute("SaveLoaded")~=true then farmStatus("Waiting for character / plot"); return end
            if farmMode=="Train" then
                if p:GetAttribute("AtCloverPatch")==true then
                    farmStatus("Training Luck: "..string.format("%.6g",p:GetAttribute("FarmedLuck") or 0))
                elseif os.clock()>=moveAt then
                    local resources=plot:FindFirstChild("Resources")
                    local trainer=resources and resources:FindFirstChild("LuckTrainer")
                    local hitbox=trainer and trainer:QueryDescendants("BasePart#Hitbox")[1]
                    if hitbox then root.CFrame=CFrame.new(hitbox.Position+Vector3.new(0,3,0)); farmStatus("Entering trainer...")
                    else farmStatus("No trainer found") end
                    moveAt=os.clock()+3
                end
                return
            end
            if typeof(triggerPrompt)~="function" then farmStatus("Prompt trigger unavailable"); return end
            local station=plot:FindFirstChild("RollSeed")
            local holder=station and station:FindFirstChild("Button")
            local part=holder and holder:FindFirstChild("InteractButton")
            local prompt=part and part:FindFirstChildOfClass("ProximityPrompt")
            if not prompt then farmStatus("Waiting for roll station"); return end
            if (root.Position-part.Position).Magnitude>8 then
                if os.clock()>=moveAt then root.CFrame=CFrame.new(part.Position+Vector3.new(4,1,0)); moveAt=os.clock()+2 end
                farmStatus("Moving to roll station...")
                return
            end
            if pendingOffer then
                local held=pendingOffer
                if Hub:EvaluateRollFilter(held.rarity,held.mutation)=="Skip" then
                    pendingOffer=nil
                    gui:SetAttribute("HeldRollOffer",nil)
                else
                    if os.clock()<held.readyAt then farmStatus("Matched "..held.plant.."; waiting for reveal"); return end
                    local displays=station:FindFirstChild("DisplaySeed")
                    local anchor=displays and displays:FindFirstChild(held.slot)
                    local card=anchor and anchor:FindFirstChildOfClass("BillboardGui")
                    local costLabel=card and card:FindFirstChild("Cost")
                    local offerPlant=costLabel and costLabel:GetAttribute("OfferPlant")
                    local cost=costLabel and costLabel:GetAttribute("OfferCost")
                    if offerPlant~=held.plant or typeof(cost)~="number" or cost<0 or cost~=cost or cost==math.huge then
                        farmStatus("Holding "..held.plant.."; waiting for verified price"); return
                    end
                    local stats=p:FindFirstChild("Stats")
                    local money=stats and stats:FindFirstChild("Money")
                    local decision=Hub:RollPurchaseDecision(money and money.Value,cost)
                    if decision~="Buy" then
                        farmStatus("Holding "..held.plant.." | need $"..string.format("%.6g",cost).."; waiting for money")
                        gui:SetAttribute("FilterWaitingForMoney",true)
                        return
                    end
                    gui:SetAttribute("FilterWaitingForMoney",false)
                    local buyPrompt=anchor:FindFirstChildOfClass("ProximityPrompt")
                    if not buyPrompt or not buyPrompt.Enabled then farmStatus("Holding offer; waiting for buy prompt"); return end
                    if (root.Position-anchor.Position).Magnitude>8 then root.CFrame=CFrame.new(anchor.Position+Vector3.new(4,1,0)); return end
                    if os.clock()>=held.retryAt then
                        held.buying=true
                        held.retryAt=os.clock()+10
                        farmStatus("Buying "..held.plant.." | $"..string.format("%.6g",cost))
                        task.spawn(function() if Hub.Alive and farmMode=="Roll" and not giftBusy and pendingOffer==held then pcall(triggerPrompt,buyPrompt,buyPrompt.HoldDuration) end end)
                    end
                    return
                end
            end
            if waiting then
                if os.clock()>deadline then waiting=false; nextRoll=os.clock()+3; farmStatus("No roll response; retrying") end
            elseif os.clock()>=nextRoll and prompt.Enabled then
                waiting=true
                deadline=os.clock()+10
                farmStatus("Rolling... | confirmed: "..rollCount)
                task.spawn(function() pcall(triggerPrompt,prompt,prompt.HoldDuration) end)
            end
        end)
        if not ok then farmStatus("Controller error: "..tostring(err)) end
        task.wait(0.4)
    end
end)

-- Temporarily owns character movement; the selected farm mode stays visible.
function Hub:RunFarmExcursion(callback,isEnabled)
    isEnabled=isEnabled or function() return enabled.Drops end
    if giftBusy or not Hub.Alive then return false,"Busy" end
    local character=p.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false,"Character unavailable" end
    local original=root.CFrame
    local revision=farmRevision
    local done=false
    giftBusy=true
    gui:SetAttribute("CollectingEventDrop",true)
    local function restore()
        if done then return end
        done=true
        if p.Character==character and root.Parent and farmRevision==revision then root.CFrame=original end
        giftBusy=false
        waiting=false
        lastMode=nil
        restoreExcursion=nil
        if gui.Parent then gui:SetAttribute("CollectingEventDrop",false) end
    end
    restoreExcursion=restore
    task.delay(20,restore)
    local ok,result=pcall(function()
        farmStatus("Pausing farm to collect rewards...")
        for _=1,15 do
            if p:GetAttribute("AtCloverPatch")~=true then break end
            leaveTraining()
            task.wait(0.2)
        end
        if done or not Hub.Alive or farmRevision~=revision or not isEnabled() then return {ok=false,reason="Cancelled"} end
        if p:GetAttribute("AtCloverPatch")==true then return {ok=false,reason="Could not leave training"} end
        return callback(root,function()
            return not done and Hub.Alive and farmRevision==revision and isEnabled() and p.Character==character
        end)
    end)
    restore()
    return ok,result
end

local dropSeen,dropCooldown,dropDone={},{},{}
actions.Drops=function()
    local events=rs:FindFirstChild("Events")
    if not events then return "Waiting for event data" end
    local claimed={}
    for _,id in pairs(decode(p:GetAttribute("WinterClaimed"))) do claimed[id]=true end
    local now=workspace:GetServerTimeNow()
    for _,gift in pairs(decode(events:GetAttribute("WinterSharedPresents"))) do
        if typeof(gift)=="table" and typeof(gift.id)=="string" and not claimed[gift.id] and not dropDone[gift.id]
            and (not tonumber(gift.expires) or tonumber(gift.expires)>now) then
            local x,y,z=tonumber(gift.x),tonumber(gift.y),tonumber(gift.z)
            if x and y and z and x==x and y==y and z==z and math.abs(x)<1e7 and math.abs(y)<1e7 and math.abs(z)<1e7 then
                dropSeen[gift.id]=dropSeen[gift.id] or os.clock()
                if os.clock()-dropSeen[gift.id]>=2 and (dropCooldown[gift.id] or 0)<=os.clock() then
                    dropCooldown[gift.id]=os.clock()+20
                    local ran,result=Hub:RunFarmExcursion(function(root,active)
                        if not active() then return {ok=false,reason="Cancelled"} end
                        root.CFrame=CFrame.new(x,y+3,z)
                        task.wait(0.8)
                        if not active() then return {ok=false,reason="Cancelled"} end
                        local ok,response=invoke("ClaimWinterPresent",gift.id)
                        return {ok=ok,response=response}
                    end)
                    if ran and typeof(result)=="table" and result.ok then
                        dropDone[gift.id]=true
                        counters.Drops+=1
                        gui:SetAttribute("LastClaimedDrop",gift.id)
                        return "Collected: "..counters.Drops.." | returning to farm"
                    end
                    local reason=typeof(result)=="table" and (result.reason or result.response) or result
                    return "Returned to farm | "..tostring(reason or "Claim failed")
                end
            end
        end
    end
    return "Waiting for drops | collected: "..counters.Drops
end
local collectMoney=true
local moneyClaims,moneyTotal=0,0
local moneyCollectionFormat=require(rs.Modules.Format)
local moneyStatusItem
local function moneyStatus(text)
    if not Hub.Alive then return end
    moneyStatusItem.Value=text
    if moneyStatusItem.UpdateView then pcall(moneyStatusItem.UpdateView) end
    gui:SetAttribute("MoneyCollectStatus",text)
end
Hub.BatchRegister=true
Hub:AddTool({Id="farm_money",Name="Auto Collect Money",Category="Farm",Group="Money Collection",Kind="Toggle",Value=true,ControlOrder=1,
    GetValue=function() return collectMoney end,Callback=function(value) collectMoney=value==true end})
moneyStatusItem=Hub:AddTool({Id="farm_money_status",Name="Money Collection Status",Category="Farm",Group="Money Collection",Kind="Status",Value="Waiting...",ControlOrder=2})
Hub.BatchRegister=false
local moneySignal=rs.MoneyClaimed.OnClientEvent:Connect(function(amount)
    if typeof(amount)=="number" and amount>0 then
        moneyClaims+=1
        moneyTotal+=amount
        gui:SetAttribute("MoneyClaims",moneyClaims)
        gui:SetAttribute("MoneyCollectedTotal",moneyTotal)
        moneyStatus("Collected $"..moneyCollectionFormat.abbreviate(amount).." | claims: "..moneyClaims)
    end
end)
Hub:OnCleanup(function() collectMoney=false; moneySignal:Disconnect() end)
task.spawn(function()
    while Hub.Alive and gui.Parent==pg do
        if collectMoney and p:GetAttribute("SaveLoaded")==true then
            local pending=p:GetAttribute("PendingMoney")
            if typeof(pending)=="number" and pending>=1 then
                local plots=workspace:FindFirstChild("Plots")
                local plotName=p:GetAttribute("PlotName")
                local plot=plots and typeof(plotName)=="string" and plots:FindFirstChild(plotName)
                local resources=plot and plot:FindFirstChild("Resources")
                local pad=resources and resources:FindFirstChild("MoneyCollect")
                local part=pad and pad:FindFirstChild("ClaimPart")
                if part and part:IsA("BasePart") then
                    local before=moneyClaims
                    local ok,result=Hub:RunFarmExcursion(function(root,active)
                        if not active() then return false end
                        root.CFrame=CFrame.new(part.Position+Vector3.new(0,part.Size.Y/2+2.5,0))
                        task.wait(0.7)
                        if active() and typeof(firetouchinterest)=="function" then
                            pcall(firetouchinterest,root,part,0)
                            task.wait(0.1)
                            pcall(firetouchinterest,root,part,1)
                        end
                        for _=1,10 do
                            if moneyClaims>before or not active() then break end
                            task.wait(0.2)
                        end
                        return moneyClaims>before
                    end,function() return collectMoney end)
                    if Hub.Alive and moneyClaims==before then
                        moneyStatus(ok and result=="Busy" and "Waiting for event collection" or "No collection confirmed; retry later")
                    end
                else moneyStatus("Money pad unavailable") end
            else moneyStatus("No pending money | claims: "..moneyClaims) end
        elseif not collectMoney then moneyStatus("OFF") end
        task.wait(15)
    end
end)
-- Use the game's own best-plant ranking and placement rules.
local autoBestPlants=true
local bestPlantStatus
local bestPlantCalls=0
Hub.BatchRegister=true
Hub:AddTool({Id="farm_best_plants",Name="Auto Equip Best Plant",Category="Farm",Group="Plants",Kind="Toggle",Value=true,ControlOrder=1,
    GetValue=function() return autoBestPlants end,Callback=function(value) autoBestPlants=value==true end})
bestPlantStatus=Hub:AddTool({Id="farm_best_plants_status",Name="Best Plant Status",Category="Farm",Group="Plants",Kind="Status",Value="Waiting...",ControlOrder=2})
Hub.BatchRegister=false
local function bestStatus(text)
    if not Hub.Alive then return end
    bestPlantStatus.Value=text
    if bestPlantStatus.UpdateView then pcall(bestPlantStatus.UpdateView) end
    gui:SetAttribute("BestPlantStatus",text)
end
Hub:OnCleanup(function() autoBestPlants=false end)
task.spawn(function()
    while Hub.Alive and gui.Parent==pg do
        if autoBestPlants and p:GetAttribute("SaveLoaded")==true then
            local remote=rs:FindFirstChild("PlantsPanel")
            if remote and remote:IsA("RemoteFunction") then
                local ok,result=pcall(remote.InvokeServer,remote,"EquipBest")
                if not Hub.Alive then return end
                bestPlantCalls+=1
                gui:SetAttribute("BestPlantRequests",bestPlantCalls)
                if ok and typeof(result)=="table" and result.ok then
                    local placed=tonumber(result.placed) or 0
                    gui:SetAttribute("BestPlantLastPlaced",placed)
                    gui:SetAttribute("BestPlantServerOK",true)
                    bestStatus("Server equipped best | placed: "..placed)
                else
                    gui:SetAttribute("BestPlantServerOK",false)
                    local message=typeof(result)=="table" and result.message or (ok and "No change" or "Request failed")
                    bestStatus(tostring(message or "Nothing to equip"))
                end
            else bestStatus("Equip Best unavailable") end
        elseif not autoBestPlants then bestStatus("OFF") end
        task.wait(15)
    end
end)
-- Sequential in-game-currency upgrades; recheck actual money before each request.
local upgradeEnabled={Trainer=true,Plot=true}
local upgradeFormat=require(rs.Modules.Format)
local function upgradeCash(amount)
    return "$"..upgradeFormat.abbreviate(math.max(0,amount))
end
local upgradeItems={}
local upgradeDefinitions={
    Trainer={attribute="TableLevel",config=config.CloverPatch,remote="BuyTableUpgrade"},
    Plot={attribute="PlotLevel",config=config.PlotLevels,remote="BuyPlotUpgrade"},
}
Hub.BatchRegister=true
for i,name in ipairs({"Trainer","Plot"}) do
    Hub:AddTool({Id="farm_upgrade_"..name,Name="Auto Upgrade "..name,Category="Farm",Group="Upgrades",Kind="Toggle",Value=true,ControlOrder=i*2,
        GetValue=function() return upgradeEnabled[name] end,Callback=function(value) upgradeEnabled[name]=value==true end})
    upgradeItems[name]=Hub:AddTool({Id="farm_upgrade_status_"..name,Name=name.." Upgrade Status",Category="Farm",Group="Upgrades",Kind="Status",Value="Waiting...",ControlOrder=i*2+1})
end
Hub.BatchRegister=false
local function upgradeStatus(name,text)
    if not Hub.Alive then return end
    upgradeItems[name].Value=text
    if upgradeItems[name].UpdateView then pcall(upgradeItems[name].UpdateView) end
    gui:SetAttribute(name.."UpgradeStatus",text)
end
Hub:OnCleanup(function() upgradeEnabled.Trainer=false; upgradeEnabled.Plot=false end)
task.spawn(function()
    -- Allow startup restoration of toggles before any spending.
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        for _,name in ipairs({"Trainer","Plot"}) do
            if not Hub.Alive then return end
            if not upgradeEnabled[name] then upgradeStatus(name,"OFF")
            elseif p:GetAttribute("SaveLoaded")~=true then upgradeStatus(name,"Waiting for save")
            elseif pendingOffer then upgradeStatus(name,"Paused while holding selected roll offer")
            else
                local def=upgradeDefinitions[name]
                local level=p:GetAttribute(def.attribute)
                if typeof(level)~="number" then upgradeStatus(name,"Level unavailable")
                elseif level>=def.config.MaxLevel then upgradeStatus(name,"MAX | level "..level)
                else
                    local nextLevel=def.config.Levels[level+1]
                    local price=nextLevel and nextLevel.Price
                    local stats=p:FindFirstChild("Stats")
                    local money=stats and stats:FindFirstChild("Money")
                    if typeof(price)~="number" or price<0 or price~=price or price==math.huge then upgradeStatus(name,"Cash price unavailable")
                    elseif not money or money.Value<price then
                        local balance=money and money.Value or 0
                        upgradeStatus(name,"Lv "..level.." > "..(level+1).." | Price "..upgradeCash(price).."\nShort "..upgradeCash(price-balance))
                    else
                        local remote=rs:FindFirstChild(def.remote)
                        if remote and remote:IsA("RemoteEvent") then
                            upgradeStatus(name,"Requesting level "..(level+1).." | Price "..upgradeCash(price))
                            if name=="Plot" then remote:FireServer(level+1) else remote:FireServer() end
                            for _=1,20 do
                                if not Hub.Alive then return end
                                if p:GetAttribute(def.attribute)~=level then break end
                                task.wait(0.2)
                            end
                            local actual=p:GetAttribute(def.attribute)
                            if typeof(actual)=="number" and actual>level then
                                gui:SetAttribute(name.."UpgradeConfirmedLevel",actual)
                                upgradeStatus(name,"Server upgraded to level "..actual)
                            else upgradeStatus(name,"No level change confirmed; retry later") end
                        else upgradeStatus(name,"Upgrade unavailable") end
                    end
                end
            end
        end
        task.wait(10)
    end
end)
local marketFormat=require(rs.Modules.Format)
local itemKeys=require(rs.Modules.ItemKeys)
local petList=require(rs.Modules.PetList)
local hatchReveal=require(rs.Modules.HatchReveal)
local marketItems={}
local selectedEgg=config.Eggs[1] and config.Eggs[1].Name
local sellType="Plants"
local sellRarities,sellMutations={},{}
local salePreview
local autoBuyEgg=false
local autoSell=false
local sellBusy=false
local autoSold=0
local sellFilterRevision=0
local eggBuyBusy=false
local autoBought=0
local function cash(n) return "$"..marketFormat.abbreviate(n) end
local function marketStatus(id,text)
    if not Hub.Alive then return end
    local item=marketItems[id]
    item.Value=text
    if item.UpdateView then pcall(item.UpdateView) end
    gui:SetAttribute("Market_"..id,text)
end
local function refreshMarket()
    for _,item in pairs(marketItems) do
        if item.GetValue then item.Value=item.GetValue() end
        if item.UpdateView then pcall(item.UpdateView) end
    end
end
local function invalidateSale()
    sellFilterRevision+=1
    salePreview=nil
    if marketItems.Sale then marketStatus("Sale","Choose filters, then Preview Sale") end
end
local function selectedList(rules)
    local out={}
    for name,value in pairs(rules) do if value then table.insert(out,name) end end
    table.sort(out)
    return #out>0 and table.concat(out,", ") or "None selected"
end
local function marketChoices(ui,title,names,rules)
    local function entries()
        local out={}
        for _,name in ipairs(names) do table.insert(out,{id=name,name=name,kind="Toggle",value=rules[name]==true,selected=rules[name]==true}) end
        return out
    end
    ui:OpenChoices(title,entries(),function(entry,value)
        local key=selectedValue(entry)
        if typeof(value)=="boolean" then rules[key]=value else rules[key]=not rules[key] end
        invalidateSale()
        refreshMarket()
        return entries()
    end,true)
end
local function matchesSell(rarity,mutation,isPet)
    if not sellRarities[rarity] then return false end
    if isPet then return true end
    -- Both filters are required for plant/seed sales. "None" means unmutated.
    local mutations=config.MutationList(mutation)
    if #mutations==0 then return sellMutations.None==true end
    for _,name in ipairs(mutations) do if sellMutations[name] then return true end end
    return false
end
local function buildSale()
    local payload,rows={},{}
    local count,total=0,0
    if sellType=="Pets" then
        local equipped=petList.parse(p:GetAttribute("EquippedPets"))
        for id,pet in pairs(config.Pets) do
            local owned=p:GetAttribute("Pet_"..id)
            local available=typeof(owned)=="number" and math.max(0,math.floor(owned)-hatchReveal.hiddenCount(id)-petList.count(equipped,id)) or 0
            if available>0 and not config.IsCodeItemPet(id) and matchesSell(config.RarityForPet(id),nil,true) then
                payload[id]=available
                count+=available
                total+=config.PetSellPrice(id)*available
                table.insert(rows,(pet.DisplayName or id).." x"..available)
            end
        end
    else
        local favorites={}
        for _,key in ipairs(itemKeys.decode(p:GetAttribute(itemKeys.FAVORITES_ATTRIBUTE))) do favorites[key]=true end
        for _,key in ipairs(itemKeys.owned(p)) do
            local kind,id,mutation=itemKeys.parse(key)
            local rightKind=sellType=="Seeds" and kind==itemKeys.SEED or sellType=="Plants" and (kind==itemKeys.GROWN or kind==itemKeys.GROWING)
            if rightKind and id and config.Plants[id] and not config.IsFeaturedPlant(id) and not favorites[key]
                and matchesSell(config.RarityForPlant(id),mutation,false) then
                local available=math.max(0,math.floor(itemKeys.count(p,key)))
                if available>0 then
                    payload[key]=available
                    count+=available
                    total+=itemKeys.sellPrice(key)*available
                    table.insert(rows,itemKeys.plantName(key).." x"..available)
                end
            end
        end
    end
    table.sort(rows)
    return {kind=sellType=="Pets" and "Pets" or "Plants",category=sellType,payload=payload,count=count,total=total,rows=rows}
end
-- Read-only inventory preview for the UI and focused verification.
function Hub:MarketSalePreview() return buildSale() end
function Hub:SetMarketSellFilters(category,rarities,mutations)
    sellType=category or sellType
    table.clear(sellRarities)
    table.clear(sellMutations)
    for _,name in ipairs(rarities or {}) do sellRarities[name]=true end
    for _,name in ipairs(mutations or {}) do sellMutations[name]=true end
    invalidateSale()
    refreshMarket()
end
local function buySelectedEgg(automatic)
    if eggBuyBusy or not Hub.Alive or (automatic and not autoBuyEgg) then return end
    eggBuyBusy=true
    local ran,err=pcall(function()
        local egg=config.EggByName(selectedEgg)
        if not egg then marketStatus("Purchase","Select an egg first"); return end
        local price=config.EggPriceFor(egg,p:GetAttribute("TutorialPet"))
        local stats=p:FindFirstChild("Stats")
        local money=stats and stats:FindFirstChild("Money")
        if typeof(price)~="number" or price~=price or price<0 or price==math.huge then marketStatus("Purchase","Egg price unavailable"); return end
        if not money or money.Value<price then marketStatus("Purchase","Waiting for money | price "..cash(price)); return end
        if (p:GetAttribute("BiomeTier") or 0)<(egg.MinBiomeTier or 0) then marketStatus("Purchase","This egg's biome is locked"); return end
        local expectedPet
        if p:GetAttribute("PaidRandomRestricted")==true then
            expectedPet=p:GetAttribute("EggOffer_"..egg.Name)
            if typeof(expectedPet)~="string" or not config.Pets[expectedPet] then marketStatus("Purchase","Waiting for the game's pet offer"); return end
        end
        if automatic and not autoBuyEgg then return end
        local ok,result=invoke("BuyEgg",egg.Name,expectedPet)
        if not Hub.Alive then return end
        if ok then
            if automatic then autoBought+=1 end
            marketStatus("Purchase","Purchased "..(egg.DisplayName or egg.Name).." | "..cash(price)..(automatic and (" | auto: "..autoBought) or ""))
            gui:SetAttribute("MarketLastBoughtEgg",egg.Name)
            gui:SetAttribute("MarketAutoBoughtEggs",autoBought)
        else marketStatus("Purchase","Server: "..tostring(result)) end
    end)
    eggBuyBusy=false
    if not ran then marketStatus("Purchase","Purchase failed; retry later") end
end
Hub.BatchRegister=true
marketItems.Egg=Hub:AddTool({Id="market_egg",Name="Pet Shop Egg",Category="Market",Group="Pet Shop",Kind="Select",Value=selectedEgg,ControlOrder=1,
    Options=function()
        local out={}
        for _,egg in ipairs(config.Eggs) do table.insert(out,{id=egg.Name,name=egg.DisplayName or egg.Name}) end
        return out
    end,GetValue=function() return selectedEgg end,Callback=function(value) selectedEgg=selectedValue(value) end})
marketItems.EggInfo=Hub:AddTool({Id="market_egg_info",Name="Egg Price / Contents",Category="Market",Group="Pet Shop",Kind="Status",Value="Select an egg",ControlOrder=2})
marketItems.Buy=Hub:AddTool({Id="market_egg_buy",Name="Buy Selected Egg",Category="Market",Group="Pet Shop",Kind="Button",ActionLabel="Buy 1",ControlOrder=3,
    Callback=function() buySelectedEgg(false) end})
marketItems.AutoBuy=Hub:AddTool({Id="market_egg_auto",Name="Auto Buy Selected Egg",Category="Market",Group="Pet Shop",Kind="Toggle",Value=false,ControlOrder=4,
    GetValue=function() return autoBuyEgg end,Callback=function(value)
        autoBuyEgg=value==true
        gui:SetAttribute("MarketAutoBuyEnabled",autoBuyEgg)
        marketStatus("Purchase",autoBuyEgg and "Auto Buy ON | buys one selected egg every 5s" or "Auto Buy OFF")
    end})
marketItems.Purchase=Hub:AddTool({Id="market_purchase_status",Name="Purchase Status",Category="Market",Group="Pet Shop",Kind="Status",Value="Auto Buy OFF | select an egg to begin",ControlOrder=5})
marketItems.Type=Hub:AddTool({Id="market_sell_type",Name="Inventory Type",Category="Market",Group="Sell Inventory",Kind="Select",Value=sellType,ControlOrder=1,
    Options=function() return {"Plants","Seeds","Pets"} end,GetValue=function() return sellType end,
    Callback=function(value) sellType=selectedValue(value); invalidateSale() end})
marketItems.Rarity=Hub:AddTool({Id="market_sell_rarity",Name="Sell Rarities",Category="Market",Group="Sell Inventory",Kind="Button",HasChoices=true,ControlOrder=2,
    GetValue=function() return selectedList(sellRarities) end,Options=function() return checkboxEntries(rarityNames(),sellRarities) end,
    Callback=function(_,ui) marketChoices(ui or Hub,"Sell Rarities",rarityNames(),sellRarities) end})
marketItems.Mutation=Hub:AddTool({Id="market_sell_mutation",Name="Sell Mutations",Category="Market",Group="Sell Inventory",Kind="Button",HasChoices=true,ControlOrder=3,
    GetValue=function() return sellType=="Pets" and "Not applicable to pets" or selectedList(sellMutations) end,
    Options=function() return checkboxEntries(mutationNames(),sellMutations) end,
    Callback=function(_,ui) if sellType~="Pets" then marketChoices(ui or Hub,"Sell Mutations",mutationNames(),sellMutations) end end})
marketItems.Preview=Hub:AddTool({Id="market_sell_preview",Name="Preview Sale",Category="Market",Group="Sell Inventory",Kind="Button",ControlOrder=4,
    Callback=function()
        salePreview=buildSale()
        if salePreview.count==0 then marketStatus("Sale","No inventory items match the selected filters"); return end
        local sample={}
        for i=1,math.min(3,#salePreview.rows) do sample[i]=salePreview.rows[i] end
        marketStatus("Sale",salePreview.count.." items | "..cash(salePreview.total).."\n"..table.concat(sample,", "))
        Hub:Notify("Sale preview: "..salePreview.count.." items for "..cash(salePreview.total))
    end})
marketItems.Confirm=Hub:AddTool({Id="market_sell_confirm",Name="Confirm Sale",Category="Market",Group="Sell Inventory",Kind="Button",ActionLabel="Sell previewed items",ControlOrder=5,
    Callback=function()
        if sellBusy then return end
        local preview=salePreview
        if not preview or preview.count==0 then marketStatus("Sale","Preview matching items first"); return end
        local current=buildSale()
        -- Sell only the snapshot previewed; never include newly acquired items.
        local payload={}
        local count=0
        for key,amount in pairs(preview.payload) do
            local available=current.payload[key] or 0
            local quantity=math.min(amount,available)
            if quantity>0 then payload[key]=quantity; count+=quantity end
        end
        if current.category~=preview.category or count==0 then invalidateSale(); return end
        salePreview=nil
        sellBusy=true
        local ok,result=invoke("SellItems",preview.kind,payload)
        sellBusy=false
        if ok then
            marketStatus("Sale","Sold "..tostring(result.sold or count).." | received "..cash(tonumber(result.earned) or 0))
            gui:SetAttribute("MarketSaleConfirmed",true)
        else marketStatus("Sale","Server: "..tostring(result)) end
    end})
marketItems.AutoSell=Hub:AddTool({Id="market_sell_auto",Name="Auto Sell Matching Items",Category="Market",Group="Sell Inventory",Kind="Toggle",Value=false,ControlOrder=6,
    GetValue=function() return autoSell end,Callback=function(value)
        autoSell=value==true
        gui:SetAttribute("MarketAutoSellEnabled",autoSell)
        if autoSell then invalidateSale() end
    end})
marketItems.Sale=Hub:AddTool({Id="market_sell_status",Name="Sale Preview / Result",Category="Market",Group="Sell Inventory",Kind="Status",Value="Choose rarity AND mutation, then Preview Sale or Auto Sell",ControlOrder=7})
Hub.BatchRegister=false
Hub:OnCleanup(function() autoBuyEgg=false; autoSell=false end)
task.spawn(function()
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        if autoSell and not sellBusy and p:GetAttribute("SaveLoaded")==true then
            local ran=pcall(function()
                if not next(sellRarities) then marketStatus("Sale","Auto Sell: choose rarities first"); return end
                local anyRarity=false
                for _,v in pairs(sellRarities) do if v then anyRarity=true; break end end
                if not anyRarity then marketStatus("Sale","Auto Sell: choose rarities first"); return end
                if sellType~="Pets" then
                    local anyMutation=false
                    for _,v in pairs(sellMutations) do if v then anyMutation=true; break end end
                    if not anyMutation then marketStatus("Sale","Auto Sell: choose mutations (None = unmutated)"); return end
                end
                local batch=buildSale()
                if batch.count==0 then marketStatus("Sale","Auto Sell ON | no matching inventory items"); return end
                if not autoSell or not Hub.Alive then return end
                local map=workspace:FindFirstChild("Map")
                local market=map and map:FindFirstChild("Market")
                local seller=market and market:FindFirstChild("SellStand")
                local sellerSettings=config.MarketWalkUp and config.MarketWalkUp.Seller
                local zone=seller and seller:FindFirstChild(sellerSettings and sellerSettings.ZonePart or "ProximityHitbox")
                if not zone or not zone:IsA("BasePart") then marketStatus("Sale","Waiting for seller location"); return end
                local revision=sellFilterRevision
                sellBusy=true
                marketStatus("Sale","Teleporting to seller | matching items: "..batch.count)
                local ran,result=Hub:RunFarmExcursion(function(root,active)
                    if not active() then return {ok=false,response="Cancelled"} end
                    root.CFrame=CFrame.new(zone.Position)
                    task.wait(0.8)
                    if not active() or revision~=sellFilterRevision then return {ok=false,response="Filters changed / cancelled"} end
                    local localPosition=zone.CFrame:PointToObjectSpace(root.Position)
                    if math.abs(localPosition.X)>zone.Size.X/2 or math.abs(localPosition.Z)>zone.Size.Z/2 then return {ok=false,response="Not inside seller zone"} end
                    local current=buildSale()
                    if current.category~=batch.category then return {ok=false,response="Inventory type changed"} end
                    local payload={}
                    local count=0
                    for key,quantity in pairs(batch.payload) do
                        local amount=math.min(quantity,current.payload[key] or 0)
                        if amount>0 then payload[key]=amount;count+=amount end
                    end
                    if count==0 then return {ok=false,response="No matching items remain"} end
                    marketStatus("Sale","At seller | selling "..count.." matching items")
                    local ok,response=invoke("SellItems",batch.kind,payload)
                    return {ok=ok,response=response}
                end,function() return autoSell end)
                sellBusy=false
                if not Hub.Alive then return end
                if ran and typeof(result)=="table" and result.ok then
                    local response=result.response
                    local sold=tonumber(response.sold) or 0
                    autoSold+=sold
                    gui:SetAttribute("MarketAutoSoldItems",autoSold)
                    gui:SetAttribute("MarketSaleConfirmed",sold>0)
                    marketStatus("Sale","Auto sold "..sold.." | received "..cash(tonumber(response.earned) or 0).." | returned to farm")
                else
                    local reason=typeof(result)=="table" and (result.reason or result.response) or result
                    marketStatus("Sale","Auto Sell: "..tostring(reason))
                end
            end)
            if not ran then sellBusy=false; marketStatus("Sale","Auto Sell: could not read inventory") end
        end
        task.wait(5)
    end
end)
task.spawn(function()
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        if autoBuyEgg and p:GetAttribute("SaveLoaded")==true then buySelectedEgg(true) end
        task.wait(5)
    end
end)
task.spawn(function()
    while Hub.Alive and gui.Parent==pg do
        local egg=config.EggByName(selectedEgg)
        if egg then
            local pets={}
            for _,row in ipairs(egg.Hatch or {}) do for _,id in ipairs(row.Pets or {}) do table.insert(pets,(config.Pets[id] and config.Pets[id].DisplayName) or id) end end
            marketStatus("EggInfo",cash(config.EggPriceFor(egg,p:GetAttribute("TutorialPet"))).." | "..table.concat(pets,", "))
        end
        task.wait(2)
    end
end)
local petAbilities=require(rs.Modules.PetAbilities)
local plotTiles=require(rs.Modules.PlotTiles)
local eggPlacementRules=config.PlacedEggs
local autoPlaceEggs,autoBestPets,autoOpenEggs=false,true,true
local allowedEggs={}
local petsItems={}
local function petsStatus(name,text)
    if not Hub.Alive then return end
    local item=petsItems[name]
    item.Value=text
    if item.UpdateView then pcall(item.UpdateView) end
    gui:SetAttribute("Pets_"..name,text)
end
local function eggInventoryCount(id)
    return math.max(0,math.floor(itemKeys.count(p,itemKeys.make(itemKeys.EGG,id))))
end
local function eggSelectionText()
    local names={}
    for id,value in pairs(allowedEggs) do if value then table.insert(names,id) end end
    table.sort(names)
    return #names>0 and table.concat(names,", ") or "No eggs selected"
end
local function eggChoices()
    local out={}
    for _,egg in ipairs(config.Eggs) do
        local count=eggInventoryCount(egg.Name)
        if count>0 or allowedEggs[egg.Name] then
            table.insert(out,{id=egg.Name,name=(egg.DisplayName or egg.Name).." x"..count,kind="Toggle",value=allowedEggs[egg.Name]==true,selected=allowedEggs[egg.Name]==true})
        end
    end
    return out
end
local function flatDistance(a,b) return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
local function placementPlan()
    local plotName=p:GetAttribute("PlotName")
    local plots=workspace:FindFirstChild("Plots")
    local plot=plots and typeof(plotName)=="string" and plots:FindFirstChild(plotName)
    if not plot then return nil,{},"Waiting for plot" end
    local existing={}
    local folder=plot:FindFirstChild("PlacedEggs")
    if folder then for _,egg in ipairs(folder:GetChildren()) do if egg:IsA("Model") then table.insert(existing,egg:GetPivot().Position) end end end
    if #existing>=eggPlacementRules.MaxPlaced then return plot,{},"Placed egg limit reached" end
    local landscape=plot:FindFirstChild("Landscape")
    local pathway=landscape and landscape:FindFirstChild("Pathway")
    if not pathway then return plot,{},"Pathway unavailable" end
    local spawn=plot:FindFirstChild("PlotSpawn")
    spawn=spawn and spawn:FindFirstChild("Spawnpoint")
    local floorY=spawn and spawn.Position.Y+spawn.Size.Y/2 or 0
    local station=plot:FindFirstChild("RollSeed")
    local lever=station and station:FindFirstChild("Button")
    lever=lever and lever:FindFirstChild("InteractButton")
    local parts=pathway:QueryDescendants("BasePart")
    table.sort(parts,function(a,b)
        if spawn then return (a.Position-spawn.Position).Magnitude<(b.Position-spawn.Position).Magnitude end
        return a:GetFullName()<b:GetFullName()
    end)
    local spacing=math.max(eggPlacementRules.MinSpacing+1,6)
    local spots={}
    for _,part in ipairs(parts) do
        if math.abs(part.CFrame.UpVector.Y)>0.9 then
            local margin=spacing/2
            for z=part.Size.Z/2-margin,-part.Size.Z/2+margin,-spacing do
                for x=-part.Size.X/2+margin,part.Size.X/2-margin,spacing do
                    local test=part.CFrame:PointToWorldSpace(Vector3.new(x,part.Size.Y/2,z))
                    local hit,isPath=plotTiles.groundUnder(plot,test)
                    if hit and isPath and hit.Normal.Y>=0.7 and math.abs(hit.Position.Y-floorY)<=eggPlacementRules.MaxStepUp then
                        local pos=hit.Position
                        local clear=not lever or flatDistance(pos,lever.Position)>=(eggPlacementRules.LeverClearance or 0)+1
                        if clear then for _,taken in ipairs(existing) do if flatDistance(pos,taken)<spacing then clear=false; break end end end
                        if clear then for _,taken in ipairs(spots) do if flatDistance(pos,taken)<spacing then clear=false; break end end end
                        if clear then table.insert(spots,pos) end
                        if #spots>=128 then return plot,spots,"Ready" end
                    end
                end
            end
        end
    end
    return plot,spots,#spots>0 and "Ready" or "No free grid positions"
end
function Hub:EggPlacementPreview()
    local _,spots,status=placementPlan()
    local out={}
    for i=1,math.min(5,#spots) do local v=spots[i]; out[i]={x=v.X,y=v.Y,z=v.Z} end
    return {freePositions=#spots,firstPositions=out,status=status,spacing=math.max(eggPlacementRules.MinSpacing+1,6),maxPlaced=eggPlacementRules.MaxPlaced}
end
local function bestPetList()
    local candidates={}
    local slots=math.max(0,math.floor(p:GetAttribute("PetSlots") or config.PetEquipSlots or 0))
    local cap=config.PetMaxSameEquipped or slots
    for id in pairs(config.Pets) do
        local count=p:GetAttribute("Pet_"..id)
        count=typeof(count)=="number" and math.max(0,math.floor(count)-hatchReveal.hiddenCount(id)) or 0
        if count>0 then table.insert(candidates,{id=id,count=math.min(count,cap),power=petAbilities.powerOf(id)}) end
    end
    table.sort(candidates,function(a,b) if a.power==b.power then return a.id<b.id end return a.power>b.power end)
    local out={}
    for _,item in ipairs(candidates) do for _=1,item.count do if #out>=slots then return out end; table.insert(out,item.id) end end
    return out
end
function Hub:BestPetsPreview() return bestPetList() end
Hub.BatchRegister=true
petsItems.Eggs=Hub:AddTool({Id="pets_selected_eggs",Name="Eggs to Place",Category="Pets",Group="Egg Placement",Kind="Button",HasChoices=true,ControlOrder=1,
    GetValue=eggSelectionText,Options=eggChoices,Callback=function(_,ui)
        (ui or Hub):OpenChoices("Eggs in Inventory",eggChoices(),function(entry,value)
            local id=selectedValue(entry)
            if typeof(value)=="boolean" then allowedEggs[id]=value else allowedEggs[id]=not allowedEggs[id] end
            petsItems.Eggs.Value=eggSelectionText()
            if petsItems.Eggs.UpdateView then pcall(petsItems.Eggs.UpdateView) end
            return eggChoices()
        end,true)
    end})
petsItems.Place=Hub:AddTool({Id="pets_auto_place",Name="Auto Place Eggs",Category="Pets",Group="Egg Placement",Kind="Toggle",Value=false,ControlOrder=2,
    GetValue=function() return autoPlaceEggs end,Callback=function(value) autoPlaceEggs=value==true end})
petsItems.PlaceStatus=Hub:AddTool({Id="pets_place_status",Name="Egg Placement Status",Category="Pets",Group="Egg Placement",Kind="Status",Value="Select inventory eggs, then enable Auto Place",ControlOrder=3})
petsItems.Open=Hub:AddTool({Id="pets_auto_open",Name="Auto Open Ready Eggs",Category="Pets",Group="Egg Hatching",Kind="Toggle",Value=true,ControlOrder=1,
    GetValue=function() return autoOpenEggs end,Callback=function(value) autoOpenEggs=value==true end})
petsItems.OpenStatus=Hub:AddTool({Id="pets_open_status",Name="Egg Hatching Status",Category="Pets",Group="Egg Hatching",Kind="Status",Value="Waiting for ready eggs",ControlOrder=2})
petsItems.Best=Hub:AddTool({Id="pets_auto_best",Name="Auto Equip Best Pets",Category="Pets",Group="Best Pets",Kind="Toggle",Value=true,ControlOrder=1,
    GetValue=function() return autoBestPets end,Callback=function(value) autoBestPets=value==true end})
petsItems.BestStatus=Hub:AddTool({Id="pets_best_status",Name="Best Pets Status",Category="Pets",Group="Best Pets",Kind="Status",Value="Waiting...",ControlOrder=2})
Hub.BatchRegister=false
Hub:OnCleanup(function() autoPlaceEggs=false; autoBestPets=false; autoOpenEggs=false end)
local hatchRetries=setmetatable({},{__mode="k"})
local openedEggs=0
task.spawn(function()
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        if autoOpenEggs and p:GetAttribute("SaveLoaded")==true then
            local safe=pcall(function()
                local plotName=p:GetAttribute("PlotName")
                local plots=workspace:FindFirstChild("Plots")
                local plot=plots and typeof(plotName)=="string" and plots:FindFirstChild(plotName)
                local folder=plot and plot:FindFirstChild("PlacedEggs")
                local ready,soonest=nil,math.huge
                local now=workspace:GetServerTimeNow()
                if folder then
                    local eggs=folder:GetChildren()
                    table.sort(eggs,function(a,b) return (a:GetAttribute("Order") or 0)<(b:GetAttribute("Order") or 0) end)
                    for _,egg in ipairs(eggs) do
                        local owner=egg:GetAttribute("OwnerUserId")
                        local ends=egg:GetAttribute("HatchEndsAt")
                        if egg:IsA("Model") and (owner==nil or owner==p.UserId) and typeof(ends)=="number" then
                            if ends<=now and (hatchRetries[egg] or 0)<=os.clock() then ready=egg; break end
                            if ends>now then soonest=math.min(soonest,ends-now) end
                        end
                    end
                end
                if not ready then
                    petsStatus("OpenStatus",soonest<math.huge and ("Next egg ready in "..math.ceil(soonest).."s | opened: "..openedEggs) or ("No ready eggs | opened: "..openedEggs))
                    return
                end
                hatchRetries[ready]=os.clock()+15
                local ran,result=Hub:RunFarmExcursion(function(root,active)
                    if not active() or ready.Parent~=folder then return {ok=false,reason="Cancelled"} end
                    local ends=ready:GetAttribute("HatchEndsAt")
                    if typeof(ends)~="number" or ends>workspace:GetServerTimeNow() then return {ok=false,reason="Egg not ready"} end
                    root.CFrame=CFrame.new(ready:GetPivot().Position+Vector3.new(0,3,0))
                    task.wait(0.5)
                    if not active() or not ready.Parent then return {ok=false,reason="Cancelled"} end
                    local ok,response=invoke("HatchPlacedEgg",ready)
                    for _=1,10 do if not ready.Parent or not active() then break end; task.wait(0.15) end
                    return {ok=ok or ready.Parent==nil,response=response}
                end,function() return autoOpenEggs end)
                if ran and typeof(result)=="table" and result.ok then
                    openedEggs+=1
                    gui:SetAttribute("AutoOpenedEggs",openedEggs)
                    petsStatus("OpenStatus","Opened "..ready.Name.." | total: "..openedEggs)
                else
                    if result=="Busy" then hatchRetries[ready]=os.clock()+2 end
                    petsStatus("OpenStatus",typeof(result)=="table" and tostring(result.reason or result.response) or tostring(result))
                end
            end)
            if not safe then petsStatus("OpenStatus","Hatching data unavailable") end
        elseif not autoOpenEggs then petsStatus("OpenStatus","OFF") end
        task.wait(3)
    end
end)
task.spawn(function()
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        if autoPlaceEggs and p:GetAttribute("SaveLoaded")==true then
            local ok,err=pcall(function()
                local selected
                for _,egg in ipairs(config.Eggs) do if allowedEggs[egg.Name] and eggInventoryCount(egg.Name)>0 then selected=egg.Name; break end end
                if not selected then petsStatus("PlaceStatus","No selected eggs available in inventory"); return end
                local plot,spots,status=placementPlan()
                if not plot or #spots==0 then petsStatus("PlaceStatus",status); return end
                local position=spots[1]
                local ran,result=Hub:RunFarmExcursion(function(root,active)
                    if not active() then return {ok=false,reason="Cancelled"} end
                    local character=p.Character
                    local oldTool=character and character:FindFirstChildOfClass("Tool")
                    local oldKey=oldTool and oldTool:GetAttribute(itemKeys.TOOL_ATTRIBUTE)
                    local key=itemKeys.make(itemKeys.EGG,selected)
                    local selectRemote=rs:FindFirstChild("SelectItem")
                    if not selectRemote then return {ok=false,reason="Item selection unavailable"} end
                    root.CFrame=CFrame.new(position+Vector3.new(0,3,0))
                    selectRemote:FireServer(key)
                    local held=false
                    for _=1,15 do
                        if not active() then break end
                        local tool=character:FindFirstChildOfClass("Tool")
                        if tool and tool:GetAttribute(itemKeys.TOOL_ATTRIBUTE)==key then held=true; break end
                        task.wait(0.15)
                    end
                    local placed,response=false,"Egg was not equipped"
                    if held and active() and eggInventoryCount(selected)>0 then
                        placed,response=invoke("PlaceEgg",position)
                    end
                    if character==p.Character and selectRemote.Parent then
                        local tool=character:FindFirstChildOfClass("Tool")
                        if tool and tool:GetAttribute(itemKeys.TOOL_ATTRIBUTE)==key then selectRemote:FireServer(oldKey) end
                    end
                    return {ok=placed,response=response}
                end,function() return autoPlaceEggs end)
                if ran and typeof(result)=="table" and result.ok then
                    gui:SetAttribute("LastAutoPlacedEgg",selected)
                    petsStatus("PlaceStatus","Placed "..selected.." on the grid")
                else petsStatus("PlaceStatus",typeof(result)=="table" and tostring(result.reason or result.response) or tostring(result)) end
            end)
            if not ok then petsStatus("PlaceStatus","Placement data unavailable") end
        elseif not autoPlaceEggs then petsStatus("PlaceStatus","OFF | select eggs to place") end
        task.wait(4)
    end
end)
task.spawn(function()
    task.wait(1)
    while Hub.Alive and gui.Parent==pg do
        if autoBestPets and p:GetAttribute("SaveLoaded")==true then
            local ok=pcall(function()
                local target=bestPetList()
                local desired={}
                for _,id in ipairs(target) do desired[id]=(desired[id] or 0)+1 end
                local current=petList.parse(p:GetAttribute("EquippedPets"))
                local function waitChanged(before)
                    for _=1,10 do if not autoBestPets or not Hub.Alive or p:GetAttribute("EquippedPets")~=before then break end; task.wait(0.2) end
                end
                local currentCounts={}
                for _,id in ipairs(current) do currentCounts[id]=(currentCounts[id] or 0)+1 end
                for id,count in pairs(currentCounts) do
                    for _=1,math.max(0,count-(desired[id] or 0)) do
                        if not autoBestPets or not Hub.Alive then return end
                        local before=p:GetAttribute("EquippedPets")
                        rs.UnequipPet:FireServer(id)
                        waitChanged(before)
                    end
                end
                for _,id in ipairs(target) do
                    if not autoBestPets or not Hub.Alive then return end
                    current=petList.parse(p:GetAttribute("EquippedPets"))
                    if petList.count(current,id)<desired[id] then
                        local before=p:GetAttribute("EquippedPets")
                        rs.EquipPet:FireServer(id)
                        waitChanged(before)
                    end
                end
                current=petList.parse(p:GetAttribute("EquippedPets"))
                local verified=#current==#target
                for id,count in pairs(desired) do if petList.count(current,id)~=count then verified=false end end
                gui:SetAttribute("BestPetsVerified",verified)
                petsStatus("BestStatus",(verified and "Best equipped: " or "Waiting for equipment: ")..table.concat(current,", "))
            end)
            if not ok then petsStatus("BestStatus","Pet data unavailable") end
        elseif not autoBestPets then petsStatus("BestStatus","OFF") end
        task.wait(10)
    end
end)

Hub:SetRollSelections('Rarity',PreviousSoraState.Rarity)
Hub:SetRollSelections('Mutation',PreviousSoraState.Mutation)
Hub:SetMarketSellFilters(PreviousSoraState.SellType,PreviousSoraState.SellRarity,PreviousSoraState.SellMutation)
for _,item in ipairs(Hub.Items) do
 if item.Id=='pets_selected_eggs' then for _,id in ipairs(PreviousSoraState.EggPlacement) do allowedEggs[id]=true end;item.Value=item.GetValue() end
 if item.Id=='market_egg' and PreviousSoraState.Egg then item.Callback(PreviousSoraState.Egg);item.Value=PreviousSoraState.Egg end
 local value=PreviousSoraState.toggles[item.Id]
 if value~=nil and item.Callback then item.Callback(value);item.Value=value;if item.UpdateView then pcall(item.UpdateView) end end
end

Hub:SetHealth("ready")
Hub:RefreshTools()
Hub:OpenCategory("Misc")
for _,name in ipairs(names) do
    task.spawn(function()
        while Hub.Alive and gui.Parent==pg do
            if enabled[name] and p:GetAttribute("SaveLoaded")==true then
                local ok,result=pcall(actions[name])
                report(name,ok and result or "Could not read reward data")
            elseif not enabled[name] then report(name,"OFF") end
            task.wait(name=="Drops" and 2 or 8)
        end
    end)
end
Hub:Notify("Roll a Plant reward controls connected")
return Hub
