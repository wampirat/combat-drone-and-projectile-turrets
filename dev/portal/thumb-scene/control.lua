-- The three turrets for the thumbnails: shooting on Nauvis, or with Space Age frozen on Aquilo
local FROST=script.active_mods["space-age"]~=nil
local function put(s,n,x,y,f,d) return s.create_entity{name=n,position={x,y},force=f or "player",direction=d,raise_built=true} end
script.on_init(function()
  local s
  if FROST then
    s=game.planets.aquilo.create_surface(); s.request_to_generate_chunks({0,0},2); s.force_generate_chunk_requests()
    local t={} for x=-40,40 do for y=-40,40 do t[#t+1]={name="snow-flat",position={x,y}} end end s.set_tiles(t)
    for _,e in pairs(s.find_entities_filtered{}) do e.destroy() end
  else
    local g=game.surfaces.nauvis.map_gen_settings
    g.seed=20; g.width=300; g.height=300; for _,o in pairs{"enemy-base","iron-ore","copper-ore","coal","stone","uranium-ore","crude-oil"} do g.autoplace_controls[o]={frequency=1,size=0,richness=1} end
    g.autoplace_controls["water"]={frequency=1,size=0.01,richness=1}; g.cliff_settings={cliff_elevation_0=1024,name="cliff"}
    s=game.create_surface("d",g); s.request_to_generate_chunks({0,0},4); s.force_generate_chunk_requests()
    for _,e in pairs(s.find_entities_filtered{type={"tree","simple-entity","unit-spawner","turret"}}) do e.destroy() end
    s.destroy_decoratives{area={{-6,-6},{6,6}}}
  end
  s.always_day=true; storage.s=s
  local e=put(s,"electric-energy-interface",-20,-20); e.power_production=1e7 e.electric_buffer_size=1e9 e.energy=1e9
  put(s,"substation",-16,-16); put(s,"substation",-10,-3)
  put(s,"substation",0,-9)
  local a,b,c=put(s,"drone-turret",0,-1),put(s,"projectile-turret",-2.4,0),put(s,"mine-turret",2.4,0,nil,4)
  a.insert{name="destroyer-capsule-sabot",count=9} b.insert{name="grenade-sabot",count=40} c.insert{name="land-mine-sabot",count=40}
  storage.b=put(s,"behemoth-biter",15,16,"enemy") storage.b.disabled_by_script=true
  storage.h={}
  if FROST then for _,p in pairs{{.5,-2.5},{-3.9,.5},{3.9,.5}} do local h=put(s,"heat-interface",p[1],p[2]) if h then h.set_heat_setting{temperature=1000,mode="exactly"} storage.h[#storage.h+1]=h end end end
end)
script.on_event(defines.events.on_tick,function(ev)
  local t,s=ev.tick,storage.s
  if storage.b.valid then storage.b.health=storage.b.max_health end
  if t==150 then for _,h in pairs(storage.h) do h.destroy() end end
  if (not FROST and t>=60 and t<240 and t%3==0) or (FROST and t==280) then game.take_screenshot{surface=s,position={0,-.35},zoom=4,path=string.format("%s/%04d.png",FROST and "frost" or "thumb",t),resolution={1100,1100},show_entity_info=false,force_render=true,daytime=0} end
  if t==290 then game.set_wait_for_screenshots_to_finish() end
  if t==300 then log("SHOT DONE") end
end)
