-- Local data only. No translation launchers or native code are installed.
return {
    id = "musica-perseus-cn",
    version = 1,
    title = "夏空的英仙座：旧版转换结果迁移",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "perseus.exe", 1875456, "f5d0dd7feaff814093325e48059b3b6398dd554bdedbab16ea48b086ea77523a")
        resources.check(ctx, "source", "scr.paz", 1914452, "8d0134ff74e527ed4dac5730959908fc6971577d5ac43b106cceab0cea8dd48c")
        resources.check(ctx, "source", "sys.paz", 32418204, "b3e0c5c3aa98c69bd4aadead0d0896b1a3c3cd4c0ab2f1c65221b5c91c6b7a27")
        -- Import only the old recipe's plain resource outputs. No loader or
        -- executable patch is used. Match the source edition independently.
        local name="shinki-patch-result.json"
        if not ctx.exists("patch",name) then
            ctx.fail("UNSUPPORTED_INPUT","Select the old native output directory containing shinki-patch-result.json")
        end
        local src=ctx.open("patch",name)
        assert(src:size()<=4194304)
        local receipt=ctx.json.decode(buffer.tostring(src:read(0,src:size())))
        ctx.check("Native export",receipt.schema=="shinki.emu.file_patch.v1"
            and receipt.recipe.id=="musica-perseus-cn" and receipt.recipe.version==1
            and receipt.profile.plugin_id=="shinki.emu.musica","Expected a Perseus v1 export")
        local seen,sc={},0
        for _,f in ipairs(receipt.outputs) do
            local key=f.path
            if key=="key.toml" or key:sub(1,18)=="localized/perseus/" then
                local ext=key:lower():match("%.([%w]+)$")
                local allowed={png=true,sc=true,ttf=true,otf=true,ass=true,json=true}
                assert((key=="key.toml" or allowed[ext]) and not seen[key])
                seen[key]=true
                resources.check(ctx,"patch",key,f.size,f.sha256)
                if key:match("^localized/perseus/scripts/.*%.sc$") then sc+=1 end
                copy.files(ctx,"patch",{key})
            end
        end
        ctx.check("Perseus native data",sc>0 and seen["key.toml"] and seen["localized/perseus/subtitles.json"],"Incomplete native export")
        copy.files(ctx,"source",{"perseus.exe","bg.paz","bgm.paz","mov.paz","scr.paz","se.paz","st.paz","sys.paz","voice.paz"})
        for _,part in {"A","B","C","D","E","F","G","H","I","J"} do
            local path="bg.paz"..part
            ctx.copy("source",path,path)
        end
        local title={background="musica:/sys/topMenu0.png",hover="musica:/sys/topMenu0Over.png",buttons={
            {rect={1056,32,224,32},action="new_game"},
            {rect={1056,80,224,32},action="load"},
            {rect={1056,128,224,32},action="config"},
            {rect={1056,224,224,32},action="exit"},
        }}
        ctx.load("common/musica_config.luau")(ctx)
        return {plugin_id="shinki.emu.musica",configuration={
            profile_file="key.toml",script_encoding="gbk",launch_mode="title",
            script_directory="localized/perseus/scripts",subtitle_map="localized/perseus/subtitles.json",
            frontend=ctx.json.encode({titles={title}}),
        }}
    end,
}
