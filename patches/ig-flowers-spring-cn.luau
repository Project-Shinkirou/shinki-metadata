-- Local data only. No translation launchers or native code are installed.
return {
    id = "ig-flowers-spring-cn",
    version = 1,
    title = "FLOWERS 春篇：中文补丁资源导出",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "FLOWERS.exe", 235008, "bd51906e3c4a7ddc3c361c38b9e6d1cde33e65891d02002b62d313c7ce54c5ec")
        resources.check(ctx, "source", "script.iga", 1568726, "6daadc2bb91fada2f4709f3ef7a668f1427719ded4d3a5958b8a2832a12c6dc5")
        resources.check(ctx, "patch", "FLOWERS_CHS.exe", 26170368, "d803e2437a2b301c6e3ebdab578030d28fdf6def6abea97afc5bf193b46d46c8")
        resources.check(ctx, "source", "plugin/Script.dll", 489984, "92a12ed2a15fbd7da557300c17618ebce4e2b3831c48eab364707edb5003861f")
        resources.check(ctx, "source", "plugin/Himorogi.dll", 335360, "893da26d127fc57fdf2a3ce8b132598935aa92dd18ef7ca2b5ed17388cb5d816")
        local carrier = ctx.open("patch","FLOWERS_CHS.exe")
        local volumes = {
            {239003,1434853}, {1673944,5702457}, {7376489,1600227},
            {8976804,9537735}, {18514627,7124837},
        }
        -- These are ordinary embedded IGA containers. The sixth entry is a
        -- launcher DLL and must never be installed as a resource.
        for i,span in ipairs(volumes) do
            local offset,size=span[1],span[2]
            local name=string.format("data%02d.iga",i-1)
            local header=carrier:read(offset-88,88)
            assert(buffer.readu32(header,0)==84 and buffer.readu32(header,80)==size)
            assert(ctx.encoding.decode(buffer.fromstring(buffer.readstring(header,16,20)),"utf16le")==name)
            local bytes=carrier:read(offset,size)
            assert(buffer.readstring(bytes,0,4)=="IGA0")
            local out=ctx.create(name)
            out:write(0,bytes)
            out:close()
        end
        copy.files(ctx,"source",{"FLOWERS.exe","FLOWERS.TTF","plugin/Script.dll","plugin/Himorogi.dll","bgimage.iga","bgm.iga","fgimage.iga",
            "script.iga","se.iga","system.iga","video.iga","voice.iga"})
        return {plugin_id="shinki.emu.system-omega",configuration={}}
    end,
}
