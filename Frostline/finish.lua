if IS_VR then return end
local dir=ModPath
local labels={"Gloves","Arms / sleeves"}
local names={"Original","Color"}
local colors={"FFFFFF","BE9449","8B3741","98DBFF","C7A6FF","262534","95E46A","FF695C"}
local settings={}
local function reset(i) settings[i]={1,255,255,255,0,0} end
local file=SavePath.."FrostlineArms.txt"
local f=io.open(file,"r")
local legacy=not f
if legacy then f=io.open(SavePath.."Frostline19.txt","r") end
local lines={}
if f then
    for i=1,(legacy and 5 or 2) do lines[i]=f:read("*l") end
    f:close()
end
for i=1,2 do
    reset(i)
    local line=lines[legacy and (i==1 and 3 or 5) or i] or ""
    local mode,r,g,b=line:match("^([12]) (%d+) (%d+) (%d+)")
    local fade,h=line:match("^%d+ %d+ %d+ %d+ (%d+) ([01])$")
    if mode then settings[i]={tonumber(mode),math.min(255,tonumber(r)),math.min(255,tonumber(g)),math.min(255,tonumber(b)),math.min(100,tonumber(fade) or 0),tonumber(h) or 0} end
end
local function save()
    local out=io.open(file,"w")
    if out then
        for _,v in ipairs(settings) do out:write(table.concat(v," "),"\n") end
        out:close()
    end
end
local ext=Idstring("material_config")
local cache={}
local function read(id)
    if not DB:has(ext,id) then return end
    local input=DB:open("material_config",id)
    if input and not input:at_end() then
        return ScriptSerializer:from_custom_xml(input:read())
    end
end
local made={}
local function word(n)
    return string.char(n%256,math.floor(n/256)%256,math.floor(n/65536)%256,math.floor(n/16777216)%256)
end
local function paint(style)
    local tex="@frostline/rgb_"..style
    if made[style] then return tex end
    local r,g,b,alpha=style:match("^(%d+)_(%d+)_(%d+)_(%d+)$")
    local buf={"DDS "}
    for _,v in ipairs({124,4111,64,64,256,0,0,0,0,0,0,0,0,0,0,0,0,0,32,65,0,32,16711680,65280,255,4278190080,4096,0,0,0,0}) do
        buf[#buf+1]=word(v)
    end
    buf[#buf+1]=string.rep(string.char(tonumber(b),tonumber(g),tonumber(r),tonumber(alpha)),4096)
    local path=dir.."rgb_"..style..".dds"
    local out=assert(io.open(path,"wb"));assert(out:write(table.concat(buf)));out:close()
    DB:create_entry(Idstring("texture"),Idstring(tex),path)
    made[style]=true
    return tex
end
local function build(id,style)
    local key=tostring(id:key()).."_"..style
    if cache[key] then return unpack(cache[key]) end
    local data=read(id)
    if not data then return end
    local mode,rgb,t=style:match("^(%d):([%d_]+):(%d+)$")
    local fraction=1-tonumber(t)/100
    local changed,miss=false,0
    for _,m in ipairs(data) do
        if m.name and not m.name:lower():find("shadow") then
            local adjusted=false
            if fraction<1 then
                for _,v in ipairs(m) do
                    local n=(v.name or ""):lower()
                    if v._meta=="variable" and v.type=="scalar" and tonumber(v.value)
                        and (n=="opacity" or n=="opacity_multiplier" or n=="alpha") then
                        v.value=tostring(tonumber(v.value)*fraction)
                        changed,adjusted=true,true
                        break
                    end
                end
            end
            local surface=false
            for _,v in ipairs(m) do
                if v._meta=="diffuse_texture" or v._meta=="diffuse_layer1_texture" or v._meta=="diffuse_layer2_texture" then
                    surface=true
                    if mode=="2" then
                        local alpha=255
                        if fraction<1 and not adjusted and (m.render_template or ""):lower():match("^opacity:") and v._meta=="diffuse_texture" then
                            alpha=math.floor(255*fraction+0.5)
                            adjusted=true
                        end
                        v.file=paint(rgb.."_"..alpha)
                        changed=true
                    end
                end
            end
            if fraction<1 and surface and not adjusted then miss=miss+1 end
        end
    end
    if not changed then return nil,miss end
    local xml=ScriptSerializer:to_custom_xml(data):gsub("<(/?)table","<%1materials")
    local filename=dir.."finish_"..tostring(xml:key())..".xml"
    local file=assert(io.open(filename,"wb"))
    assert(file:write(xml))
    file:close()
    local target=Idstring(filename)
    DB:create_entry(ext,target,filename)
    managers.dyn_resource:load(ext,target,managers.dyn_resource.DYN_RESOURCES_PACKAGE)
    cache[key]={target,miss}
    return target,miss
end
local function release(cam,wanted)
    for u,e in pairs(cam._frost or {}) do
        if not alive(u) or wanted[u]~=e.style then
            if alive(u) and e.models then
                for _,obj in pairs(u:get_objects_by_type(Idstring("model"))) do
                    if e.models[obj:name():key()] then obj:set_visibility(true) end
                end
            elseif alive(u) and e.target and u:material_config()==e.target then
                u:set_material_config(e.original,true)
            end
            cam._frost[u]=nil
        end
    end
end
local function clear(cam)
    release(cam,{})
    cam._frost=nil
    cam._flGloves,cam._flSuit,cam._flAdapter=nil,nil,nil
end
local function apply(cam,force)
    local sm=cam._unit:spawn_manager()
    local gloves=sm and sm:get_unit("char_gloves")
    local suit=sm and sm:get_unit("char_mesh")
    local adapter=sm and sm:get_unit("char_glove_adapter")
    if not force and cam._frost and gloves==cam._flGloves and suit==cam._flSuit and adapter==cam._flAdapter then return end
    cam._flGloves,cam._flSuit,cam._flAdapter=gloves,suit,adapter
    local wanted={}
    local function add(u,i)
        local v=settings[i]
        if not alive(u) then return end
        if v[6]==1 or v[5]==100 then wanted[u]="hide"
        elseif v[1]==2 or v[5]>0 then wanted[u]=v[1]..":"..table.concat(v,"_",2,4)..":"..v[5] end
    end
    add(suit,2)
    if not alive(suit) and alive(gloves) then add(cam._unit,2) end
    add(gloves,1)
    add(adapter,1)
    release(cam,wanted)
    cam._frost=cam._frost or {}
    local count,hidden,miss=0,0,0
    for u,style in pairs(wanted) do
        local e=cam._frost[u]
        if style=="hide" then
            e=e or {style=style,models={}}
            cam._frost[u]=e
            for _,obj in pairs(u:get_objects_by_type(Idstring("model"))) do
                local id=obj:name():key()
                if obj:visibility() then
                    e.models[id]=true
                    obj:set_visibility(false)
                end
                if e.models[id] then hidden=hidden+1 end
            end
        else
            local current=u:material_config()
            if current and (not e or current~=(e.target or e.original)) then
                e={original=current,style=style}
                cam._frost[u]=e
                local ok,target,n=pcall(build,current,style)
                if ok then
                    e.miss=n or 0
                    if target then
                        e.target=target
                        u:set_material_config(target,true)
                    end
                else log("[Frostline] "..tostring(target)) end
            end
            if e then
                miss=miss+(e.miss or 0)
                if e.target and u:material_config()==e.target then count=count+1 end
            end
        end
    end
    cam._details=string.format("Hidden meshes %d    /    Edited models %d    /    Unsupported fades %d",hidden,count,miss)
end
local row=1
local function limit() return 2 end
local function close(cam)
    _G.FrostlineDismiss=nil
    if cam._flmouse then
        pcall(function() managers.mouse_pointer:remove_mouse(cam._flmouse) end)
        cam._flmouse=nil
    end
    if cam._flstate then
        pcall(function() cam._flstate:set_controller_enabled(true) end)
        cam._flstate=nil
    end
    if cam._drag then cam._drag=nil;cam._nextFrost=0;save() end
    cam._flRedraw=nil
    if cam._flui then managers.gui_data:destroy_workspace(cam._flui);cam._flui=nil end
end
local function draw(cam)
    local root=cam._flui:panel()
    root:clear()
    local p=root:panel({x=24,y=cam._fy,w=520,h=368,layer=1100})
    local lime,white,dim="B6D64B","E9E9ED","A5A6B0"
    local function box(x,y,w,h,c)
        p:rect({x=x,y=y,w=w,h=h,color=Color(c)})
    end
    local function txt(x,y,w,s,size,c,align)
        p:text({x=x,y=y,w=w,h=22,text=s,font=tweak_data.menu.pd2_small_font,font_size=size,
            color=Color(c or white),align=align or "left",vertical="center",layer=2})
    end
    cam._hits={}
    local function hit(x,y,w,h,kind,i)
        table.insert(cam._hits,{x,y,w,h,kind,i})
    end
    box(0,0,520,368,"060608");box(2,2,516,364,"48484C");box(3,3,514,362,"151517")
    for i,c in ipairs({"45BCD8","BE62CB",lime}) do box(5+170*(i-1),5,170,2,c) end
    txt(18,15,140,"FROSTLINE",21,lime)
    txt(156,15,245,"MATERIAL EDITOR",14,dim)
    txt(418,15,84,"F6   CLOSE",15,white,"right");hit(410,10,102,32,"close")
    local v=settings[row]
    box(12,46,496,263,"1D1D21")
    for i,title in ipairs(labels) do
        local x=24+(i-1)*240
        box(x,56,232,34,row==i and "354027" or "303035")
        txt(x,62,232,title,18,row==i and lime or white,"center")
        hit(x,56,232,34,"row",i)
    end
    txt(26,104,144,"Finish",16,dim)
    for i,title in ipairs(names) do
        local x=178+(i-1)*160
        box(x,100,154,30,v[1]==i and "354027" or "303035")
        txt(x,104,154,title,16,v[1]==i and lime or white,"center")
        hit(x,100,154,30,"mat",i)
    end
    txt(26,146,148,"Color",15,dim)
    txt(26,173,148,string.format("#%02X%02X%02X",v[2],v[3],v[4]),18,lime)
    local function bar(y,idx,title,c,max)
        local w=math.floor(230*v[idx]/max)
        txt(177,y,30,title,15,c)
        box(209,y+9,230,5,"48484C")
        box(209,y+9,w+1,5,c);box(207+w,y+5,5,13,white)
        txt(442,y,52,v[idx]..(max==100 and "%" or ""),15,white,"right")
        hit(204,y,242,22,"level",idx)
    end
        box(26,207,112,22,string.format("%02X%02X%02X",v[2],v[3],v[4]))
        for i,c in ipairs(colors) do
            local x=178+(i-1)*40
            box(x,144,34,19,c);hit(x,144,34,19,"color",i)
        end
        bar(165,2,"R","F17578",255)
        bar(189,3,"G","8BCF86",255)
        bar(213,4,"B","76AFFB",255)
    txt(26,237,148,"Transparency",15,dim)
    bar(237,5,"T",lime,100)
    box(26,267,140,29,v[6]==1 and "455431" or "303035")
    txt(26,270,140,(row==1 and "No gloves" or "No arms")..(v[6]==1 and "   ON" or "   OFF"),15,white,"center")
    hit(26,267,140,29,"hide")
    for i,n in ipairs({"Reset slot","White","Reset all"}) do
        local x=178+(i-1)*107
        box(x,267,102,29,"303035");txt(x,270,102,n,15,white,"center")
        hit(x,267,102,29,"action",i)
    end
    txt(24,310,472,"100% hides the slot. Partial fades depend on material support.",15,dim)
    txt(18,339,488,cam._details or "Original finishes    /    End   Reset all    Esc   Close",14,dim)
end
local function edit(cam,k,i)
    local v=settings[row]
    if k=="close" then return close(cam)
    elseif k=="hide" then
        v[6]=1-v[6]
        if v[6]==0 and v[5]==100 then v[5]=0 end
    elseif k=="row" then row=i
    elseif k=="mat" then v[1]=i
    elseif k=="color" then
        for n=1,3 do v[n+1]=tonumber(colors[i]:sub(n*2-1,n*2),16) end
        if v[1]==1 then v[1]=2 end
    elseif k=="action" then
        if i==1 then reset(row)
        elseif i==2 then v[1],v[2],v[3],v[4]=2,255,255,255
        else reset(1);reset(2) end
    end
    if k~="row" then save();cam._nextFrost=0 end
    draw(cam)
end
local function open(cam)
    if _G.QuickDeckActive or cam._flui then return end
    _G.FrostlineDismiss=function() close(cam) end
    cam._flui=managers.gui_data:create_fullscreen_workspace()
    cam._fy=math.floor((cam._flui:panel():h()-368)/2)
    draw(cam)
    local mp=managers.mouse_pointer
    if not mp then return end
    local function slide(x)
        local idx=cam._drag
        local v=settings[row]
        v[idx]=math.floor(math.max(0,math.min(1,(x-233)/230))*(idx==5 and 100 or 255)+0.5)
        if idx==5 then v[6]=v[5]==100 and 1 or 0 else v[1]=2 end
        cam._flRedraw=true
    end
    cam._flmouse=mp:get_id()
    mp:use_mouse({id=cam._flmouse,
        mouse_press=function(_,button,x,y)
            if button~=Idstring("0") then return end
            local a,b=x-24,y-cam._fy
            for j=#cam._hits,1,-1 do
                local h=cam._hits[j]
                if a>=h[1] and b>=h[2] and a<h[1]+h[3] and b<h[2]+h[4] then
                    if h[5]=="level" then cam._drag=h[6];slide(x)
                    else edit(cam,h[5],h[6]) end
                    return
                end
            end
        end,
        mouse_move=function(_,x,y) if cam._drag then slide(x) end end,
        mouse_release=function() if cam._drag then cam._drag=nil;save();cam._nextFrost=0 end end})
    local state=game_state_machine and game_state_machine:current_state()
    if state and state.set_controller_enabled then
        cam._flstate=state
        state:set_controller_enabled(false)
    end
end
local f6=Idstring("f6")
local function input(cam,toggle)
    local kb=Input:keyboard()
    local function key(k) return kb:pressed(Idstring(k)) end
    local v=settings[row]
    if toggle then
        if cam._flui then return close(cam) end
        open(cam)
    elseif not cam._flui then return
    elseif key("up") then edit(cam,"row",(row-2)%2+1)
    elseif key("down") then edit(cam,"row",row%2+1)
    elseif key("left") then edit(cam,"mat",(v[1]-2)%limit()+1)
    elseif key("right") then edit(cam,"mat",v[1]%limit()+1)
    elseif key("home") then edit(cam,"action",2)
    elseif key("end") then edit(cam,"action",3) end
end
QuickDeckOpenFrostline=function()
    local p=managers.player:player_unit()
    local u=alive(p) and p:camera():camera_unit()
    local cam=alive(u) and u:base()
    if cam and not cam._flui and not cam._frostError then open(cam) end
end
local function tick(cam,t)
    local toggle=Input:keyboard():pressed(f6)
    if not cam._flui and not toggle and t<(cam._nextFrost or 0) then return end
    local p=cam._parent_unit
    local c=alive(p) and p:camera()
    if not alive(p) or p~=managers.player:player_unit() or (c and c.third_person and c:third_person()) then
        if cam._flui then close(cam) end
        if cam._frost then clear(cam) end
        cam._nextFrost=t+0.25
        return
    end
    if cam._flui or toggle then
        local kb=Input:keyboard()
        if managers.system_menu:is_active() or managers.menu:active_menu() or
            (cam._flui and (kb:pressed(Idstring("esc")) or kb:pressed(Idstring("escape")) or kb:pressed(Idstring("f11")))) then
            if cam._flui then close(cam) end
            return
        end
        input(cam,toggle)
        if cam._flui and cam._flRedraw then cam._flRedraw=nil;draw(cam) end
    end
    if cam._drag or t<(cam._nextFrost or 0) then return end
    local force=not cam._nextFrost or cam._nextFrost==0
    cam._nextFrost=t+1
    local old=cam._details
    local active=false
    for _,v in ipairs(settings) do if v[1]>1 or v[5]>0 or v[6]==1 then active=true end end
    if not active then
        if cam._frost then clear(cam) end
        cam._details=nil
    else apply(cam,force) end
    if cam._flui and old~=cam._details then draw(cam) end
end
Hooks:PostHook(FPCameraPlayerBase,"update","FrostlineTick",function(cam,unit,t)
    if cam._frostError then return end
    local ok,err=pcall(tick,cam,t)
    if not ok then
        cam._frostError=true
        pcall(close,cam)
        pcall(clear,cam)
        log("[Frostline] "..tostring(err))
    end
end)
Hooks:PreHook(FPCameraPlayerBase,"destroy","FrostlineReset",function(cam)
    cam._frost=nil -- engine is tearing down these units
    close(cam)
end)
