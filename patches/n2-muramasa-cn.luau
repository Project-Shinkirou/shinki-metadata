-- Local data only. No translation launchers or native code are installed.
return {
    id = "n2-muramasa-cn",
    version = 1,
    title = "装甲恶鬼村正：中文 NPA 资源整合",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "system.npa", 1570, "5dfc9d4d098f0ca2ba1382cf71ef8ba428be791883af95e7c7ef43f511c9d1d4")
        resources.check(ctx, "source", "cg.npa", 1308328684, "0de895f2f3e0336b0963f646569347afad40121efa8b7a2bdef201df78498a69")
        resources.check(ctx, "patch", "nss.npa", 4125149, "aa6eba5cbef722216ad281df1f1433c0d3eaa2acf6251bf382984385fb9f85bb")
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
