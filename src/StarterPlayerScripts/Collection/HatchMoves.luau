--!nonstrict
-- Pure choreography. Sample once per frame with elapsed seconds and a line callback.
-- Coordinates in studs relative to the egg centre, X right, Y up, Z toward camera.
local V=Vector3.new
local sin,cos,pi=math.sin,math.cos,math.pi
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function sat(t) return math.max(0, math.min(1,t)) end
local function ease(t) t=sat(t) return t*t*(3-2*t) end
local function polar(a) return X*cos(a)+Y*sin(a) end
local function flat(a) return X*cos(a)+Z*sin(a) end
local tier={Common=1,Uncommon=2,Rare=3,Epic=4,Legendary=5,Mythical=6,Secret=7,Divine=8}
local windup={.52,.67,.83,1.02,1.24,1.5,1.75,1.98}
local extra={Normal=0,Silver=.1,Golden=.2,Diamond=.33,Rainbow=.5,Abyssal=0}
local M={}
function M.plan(egg,rarity,mutation)
 local n=tier[rarity] or 1
 local hit=windup[n]+(extra[mutation] or 0)
 return {egg=egg,tier=n,mutation=mutation,hit=hit,finish=hit+1.25,supernova=mutation=="Abyssal"}
end
function M.sample(plan,t,line)
 local egg,n,m=plan.egg,plan.tier,plan.mutation
 local d=t-plan.hit
 local a=sat(t/plan.hit)
 local k=ease(a)
 local fade=1-ease((d-.13)/.74)
 local force=ease(a*3)*fade
 local pop=1-(1-sat(d/.72))^3
 local center=Y*(.34+1.1*k+.45*sin(pop*pi))
 local tilt,spin=0,0
 local function path(f,count,w,c,p)
  if p<.01 then return end
  if plan.lite then count=math.max(3,math.ceil(count*.5)) end
  local old=f(0)
  for j=1,count do local q=f(j/count) line(old,q,w,c,p) old=q end
 end
 local function loop(o,u,v,r,w,c,p,b,span,steps)
  path(function(x) local s=b+x*span return o+(u*cos(s)+v*sin(s))*r end,steps,w,c,p)
 end
 local R=1.65+.4*k+pop*2.4
 if egg=="AnemoneEgg" then
  tilt=.43*sin(2*pi*a)
  center=center+X*(.63*sin(a*2*pi))
  for i=1,8 do
   local dir=flat(i*pi/4)
   path(function(x)
    return -Y*1.36+dir*(.8+x*(.72+pop*2.5)+.37*sin(5*x+t*6+i))+Y*(x*(3.8*k-2.6*pop))
   end,7,.125,1+i%2,force)
  end
 elseif egg=="CoralEgg" then
  tilt=.22*sin(a*5*pi)
  for _,side in ipairs({-1,1}) do
   local p=V(side*.7,-1.36,0)
   for i=1,6 do
    local g=ease(6*a-i+1)
    local q=p+V(side*(.39+.25*sin(i*4)),.73,-.04)*g
    line(p,q,.19-i*.017,1,force*g)
    line(q,q+V(side*(-1)^i*.63,.51,0)*g,.085,2,g*force)
    p=q
   end
  end
 elseif egg=="ShellEgg" then
  spin=pi*2*k
  for j=-5,5 do
   local theta=pi/2+j*.235*(.2+k+.36*pop)
   local p=-Y*1.25
   local tip=p+polar(theta)*(5.85-.068*j*j)*k-Z*.9
   line(p,tip,.066,1+j%2,force)
   loop(tip,X,Y,.32,.062,2,force,0,pi*2,7)
  end
 elseif egg=="StingEgg" then
  tilt=.56*sin(3*pi*a)
  center=center+X*(sin(4*pi*a)*.88)
  for sign=-1,1,2 do
   for j=1,3 do
    path(function(x)
     return center+V(sign*x*5,(.5+sin(x*pi*2+t*6)*.45)*x*3+(j-2)*.68+.31*sin(x*39+j+t*45),-.3)
    end,11,.089,1+j%2,force)
   end
  end
 elseif egg=="CrownEgg" then
  spin=4*pi*k
  for j=0,11 do
   local function point(i)
    return Y*(4.65-2.2*k+pop*1.9+(i%2)*1.14)+flat(i*pi/6+t*2)*(2.42+pop)
   end
   line(point(j),point(j+1),.135,1,force)
  end
  loop(Y*(4.65-2.2*k+pop*1.9),X,Z,2.42+pop,.14,2,force,0,pi*2,24)
 elseif egg=="PrismEgg" then
  spin=pi*4*k
  for j=0,5 do
   local b=t*2+j*pi/3
   local p=center+polar(b)*(4.4-1.92*k+2*pop)
   local u,v=polar(b),polar(b+pi/2)
   loop(p,u,v,1,.09,1+j%2,force,0,pi*2,4)
   line(p-u,p+u,.042,3,force)
  end
 else
  center=center+Y*(.63*math.abs(sin(a*pi*2))*(1-a))
  tilt=.17*sin(5*pi*a)
  for j=0,11 do
   local u=polar(j*pi/6+.32*k)
   line(center+u*R,center+u*(R+.4+.84*(j%2)),.108,1+j%2,force)
  end
 end
 -- Rarity changes the shape and timing of the second beat.
 if d>=0 then
  local f=1-ease(d/.84)
  local r=.45+pop*4
  if n<=2 then
   for j=1,4+n*3 do
    local p=polar(j*2.4)*r+Y*(pop*.8)
    loop(p,X,Y,.09+j%3*.085,.045,2,f,0,pi*2,7)
   end
  elseif n==3 then
   for j=1,2 do loop(Y*(-1.2+j*.29),X,Z,r*j*.8,.11,2,f,0,2*pi,24) end
  elseif n==4 then
   for s=-1,1,2 do line(center+V(-r,s*r,0),center+V(r,-s*r,0),.16,2,f*(1-pop)) end
  elseif n==5 then
   for j=-4,4 do local p=V(j*1.18,-1.3,-1) line(p,p+Y*pop*(8-math.abs(j)),.21,2,f) end
  elseif n==6 then
   for j=1,3 do loop(center,X,Y*cos(j)+Z*sin(j),r,.082,2,f,t*3,2*pi,24) end
  elseif n==7 then
   for j=1,5 do loop(center,X,Y,5*(1-pop)+j*.46,.084,2,f,t+j,pi,12) end
  else
   for j=1,10 do local u=polar(j*pi/5) line(center+u*r*.6,center+u*7,.23,2,f) end
  end
 end
 local strength=ease(a*2.2)*(1-ease((d-.27)/.73))
 if m=="Silver" then
  for i=1,2 do loop(center,X,Y,2+i*.28,.108,3,strength,t*6+i*pi,pi*.88,15) end
 elseif m=="Golden" then
  for i=1,14 do
   local p=V(4*sin(i*31),((i*1.69-t*6)%7)-2,-.55)
   line(p,p+Y*.64,.13,3,strength)
  end
 elseif m=="Diamond" then
  for j=0,1 do loop(center,X,Y,2.35+j*.69+pop,.115,3,strength,pi*.5+(1-2*j)*a*2*pi,pi*2,4) end
 elseif m=="Rainbow" then
  for j=0,5 do
   path(function(x) return center+flat(x*3.8+t*5+j*pi/3)*(2+pop)+Y*(x*5-2.5) end,12,.12,4+j,strength)
  end
 end
 return center,tilt,spin,pop
end
return M
