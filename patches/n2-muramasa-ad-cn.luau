-- Local data only. No translation launchers or native code are installed.
return {
    id = "n2-muramasa-ad-cn",
    version = 1,
    title = "装甲恶鬼村正 邪念篇：中文 NPA 资源整合",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "system.npa", 2576, "c3aeed1a6b13a55480970ee98f8e5b9fabfbb3256a19f240963c531588c45b80")
        resources.check(ctx, "source", "cg.npa", 1402084625, "f20f41cb6695b0749e7c539f3ea28b61fd3c38d7600a8b62e52f48a003cf9ed8")
        resources.check(ctx, "patch", "nss.npa", 2118867, "fe00bbec314d45e815fc3985cbef705ce00e07dae3c466ef2055782c3b4a015f")
        -- Preserve the native archive format and load order. The interpreter
        -- is still responsible for all normal edition-specific requirements.
        copy.files(ctx,"source",{"cg.npa","system.npa","sound.npa","voice.npa"})
        for _,file in {"cg2.npa","sound2.npa","voice2.npa","system.ini"} do
            if ctx.exists("source",file) then ctx.copy("source",file,file) end
        end
        ctx.copy("patch","nss.npa","nss.npa")
        return {plugin_id="crysirror-n2system",configuration={}}
    end,
}
