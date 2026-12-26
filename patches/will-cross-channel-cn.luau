-- Local data only. No translation launchers or native code are installed.
return {
    id = "will-cross-channel-cn",
    version = 1,
    title = "CROSS†CHANNEL 复刻版：中文界面图包",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "CROSSCHANNEL.exe", 1284608, "f1ecaa413053c6b3a40fd5a4f55135149b2ab5e1e1821061823c37b068d06b7d")
        resources.check(ctx, "source", "Rio.arc", 2556917, "d16e4a30bbdd9f62591518fc9f8b6f8493bf43e0a8d9db8aad5eabf275685803")
        resources.check(ctx, "patch", "Chip_E.chs", 4321258, "2823c670dcd3c2d1e66c478df575b4bc78dfcfa454c113133969e8733059f13f")
        resources.check(ctx, "patch", "Chip_S.chs", 9520788, "81fb7154ac8751ce07b47a5b70b7a38811084054452a4a01775b19aba0eeaf90")
        resources.check(ctx, "patch", "Chip_T.chs", 85514316, "37bc54519e31a4bd62f6975b6a1764c7bd07cc142ed238db999a9de146f03f6e")
        copy.files(ctx,"source",{"Bgm.arc","Chip.arc","Chip_B.arc","Chip_I.arc","Effect.arc","Rio.arc","Se.arc","Voice.arc","ccop_a.dat","ccop_b.dat","ED.dat"})
        for _,id in {"E","S","T"} do
            ctx.copy("patch","Chip_"..id..".chs","Chip_"..id..".arc")
        end
        return {plugin_id="crysirror-willplus", configuration={}}
    end,
}
