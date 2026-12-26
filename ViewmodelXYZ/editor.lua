local vm = _G.PD2ViewmodelXYZ
local keys = {"x","y","z","pitch","yaw","roll"}
local names = {"X    /    HORIZONTAL","Y    /    DEPTH","Z    /    HEIGHT","PITCH","YAW","ROLL"}
local cyan,pink,white,muted = Color("55E5EA"),Color("FF87B9"),Color("F1F6FF"),Color("A7B7CE")
local function fit(e)
    for i,k in ipairs(keys) do
        local r = i<=3 and 10 or 45
        while math.abs(vm.values[k]) >= r do r=r*2 end
        e.range[i]=r
    end
end

local function close(cam)
    local e=cam._xyz_editor
    if not e then return end
    cam._xyz_editor=nil
    if e.mouse then pcall(function() managers.mouse_pointer:remove_mouse(e.mouse) end) end
    if e.state then pcall(function() e.state:set_controller_enabled(true) end) end
    if e.ws then pcall(function() managers.gui_data:destroy_workspace(e.ws) end) end
    if e.changed then
        vm:save()
        if vm.sync_menu then vm.sync_menu() end
    end
end

local function draw(e)
    local p=e.panel
    p:clear()
    local function box(x,y,w,h,c,a,layer)
        p:rect({x=x,y=y,w=w,h=h,color=c,alpha=a or 1,layer=layer or 1})
    end
    local function label(x,y,w,s,size,c,align)
        p:text({x=x,y=y,w=w,h=24,text=s,font=tweak_data.menu.pd2_small_font,
            font_size=size,color=c or white,align=align or "left",vertical="center",layer=5})
    end
    box(0,0,320,476,Color("0B1120"),0.94)
    box(0,0,222,3,cyan)
    box(222,0,98,3,pink)
    label(16,12,190,"VIEWMODEL",25)
    label(196,12,64,"LIVE",15,cyan,"right")
    box(274,10,32,28,white,0.09)
    label(274,12,32,"X",17,white,"center")
    for i,k in ipairs(keys) do
        local y=e.rows[i]
        local c=i<=3 and cyan or pink
        if i==1 or i==4 then
            label(16,y-26,130,i==1 and "01    POSITION" or "02    ROTATION",15,c)
            box(147,y-14,157,1,c,0.32)
        end
        local v=vm.values[k]
        local x=160+140*v/e.range[i]
        if e.hover==i or e.drag==i then box(8,y,304,48,c,0.09) end
        label(18,y,154,names[i],15,muted)
        label(170,y,132,string.format("%+.1f",v)..(i>3 and " deg" or ""),18,c,"right")
        box(20,y+33,280,4,white,0.17)
        box(math.min(x,160),y+33,math.abs(x-160),4,c,1,2)
        box(159,y+29,2,12,white,0.65,3)
        box(x-5,y+27,10,16,c,1,4)
    end
    label(14,402,292,"WHEEL   0.1      /      RIGHT CLICK   RESET AXIS",14,muted,"center")
    for i,s in ipairs({"RESET ALL","UNDO","DONE   /   F7"}) do
        local x=14+(i-1)*100
        box(x,432,92,30,i==3 and cyan or white,i==3 and 1 or 0.1)
        label(x,435,92,s,15,i==3 and Color("091829") or white,"center")
    end
end

local function open(cam)
    local state=game_state_machine:current_state()
    if not state or not state.set_controller_enabled then return end
    local e={rows={73,124,175,254,305,356},range={},before={}}
    cam._xyz_editor=e
    for _,k in ipairs(keys) do e.before[k]=vm.values[k] end
    fit(e)
    e.ws=managers.gui_data:create_fullscreen_workspace()
    local root=e.ws:panel()
    e.left=18
    e.top=math.floor((root:h()-476)/2)
    e.panel=root:panel({x=e.left,y=e.top,w=320,h=476,layer=tweak_data.gui.MOUSE_LAYER-1})
    draw(e)
    local function hit(x,y)
        if x>=8 and x<=312 then
            for i,t in ipairs(e.rows) do if y>=t and y<t+49 then return i end end
        end
    end
    local function set(i,v)
        vm:set(keys[i],v)
        e.changed=true
        e.dirty=true
    end
    local function slide(x)
        local i=e.drag
        set(i,math.max(-1,math.min(1,(x-160)/140))*e.range[i])
    end
    local function finish(i)
        if math.abs(vm.values[keys[i]])>=e.range[i] then e.range[i]=e.range[i]*2 end
        e.drag=nil
        e.dirty=true
    end
    local function press(_,b,x,y)
        x,y=x-e.left,y-e.top
        local i=hit(x,y)
        if i then
            if b==Idstring("0") then e.drag=i; slide(x)
            elseif b==Idstring("1") then set(i,0); e.range[i]=i<=3 and 10 or 45
            elseif b==Idstring("mouse wheel up") or b==Idstring("mouse wheel down") then
                set(i,vm.values[keys[i]]+(b==Idstring("mouse wheel up") and 0.1 or -0.1))
                finish(i)
            end
        elseif b==Idstring("0") then
            if x>=274 and x<=306 and y>=10 and y<=38 then e.exit=true end
            if y>=432 and y<=462 and x>=14 and x<=306 and (x-14)%100<=92 then
                local n=math.floor((x-14)/100)
                if n==2 then e.exit=true
                else
                    for j,k in ipairs(keys) do set(j,n==0 and 0 or e.before[k]) end
                    fit(e)
                end
            end
        end
    end
    local mp=managers.mouse_pointer
    local id=mp:get_id()
    mp:use_mouse({id=id,mouse_press=press,mouse_move=function(_,x,y)
        local i=hit(x-e.left,y-e.top)
        if i~=e.hover then e.hover=i; e.dirty=true end
        if e.drag then slide(x-e.left) end
    end,mouse_release=function(_,b)
        if e.drag and b==Idstring("0") then finish(e.drag) end
    end})
    e.mouse=id
    e.state=state
    state:set_controller_enabled(false)
end

local key=Idstring("f7")
local function tick(cam)
    local kb=Input:keyboard()
    local toggle=kb:pressed(key)
    local e=cam._xyz_editor
    if not toggle and not e then return end
    local blocked=cam._flui or kb:pressed(Idstring("f6")) or kb:pressed(Idstring("esc"))
        or managers.menu:active_menu() or managers.system_menu:is_active()
        or managers.player:current_state()~="standard" or not alive(cam._parent_unit)
        or cam._parent_unit~=managers.player:player_unit()
    if e then
        if toggle or blocked or e.exit then close(cam)
        elseif e.dirty then e.dirty=false; draw(e) end
    elseif not blocked then open(cam) end
end
Hooks:PreHook(FPCameraPlayerBase,"update","VMXYZ_live",function(cam)
    local ok,err=pcall(tick,cam)
    if not ok then
        pcall(close,cam)
        if not cam._xyz_warned then log("[Viewmodel XYZ] "..tostring(err)); cam._xyz_warned=true end
    end
end)
Hooks:PreHook(FPCameraPlayerBase,"destroy","VMXYZ_exit",function(cam) pcall(close,cam) end)
