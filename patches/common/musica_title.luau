-- Original title plates use logical pixels. Always expose the title's own
-- Load action; neither an empty save directory nor a patch selects New Game.
local function item(action,x,y,w,h)
    return {action=action,rect={x,y,w,h}}
end
local titles = {
    ["eden_en.exe"] = {
        width=1024, height=640,
        background="topmenu0.png", hover="topmenu0over.png",
        buttons={
            item("new_game",878,100,124,29),item("load",878,129,124,29),
            item("config",896,158,106,28),item("memories",884,186,118,29),
            item("exit",930,242,72,30),
        },
    },
    ["ef_first_AA.exe"] = {
        width=800, height=600,
        background="topmenu.png", hover="topmenuOver.png",
        buttons={
            item("new_game",680,43,120,28),item("load",680,71,120,31),
            item("config",680,102,120,30),item("exit",680,157,120,29),
        },
    },
    ["yorino.exe"] = {
        width=1280, height=720, background="topmenu/TopMenuA.png",
        buttons={
            item("new_game",282,228,90,46),item("load",386,228,112,46),
            item("config",511,228,160,46),item("memories",680,228,192,46),
            item("exit",890,228,111,46),
        },
    },
}
return function(ctx, executable, config)
    local layout = assert(titles[executable], "Unknown native title layout")
    local title = {background="musica:/sys/"..layout.background,buttons=layout.buttons}
    if layout.hover then title.hover="musica:/sys/"..layout.hover end
    config.frontend=ctx.json.encode({titles={title}})
    config.logical_width=tostring(layout.width)
    config.logical_height=tostring(layout.height)
    config.launch_mode="title"
    return config
end
