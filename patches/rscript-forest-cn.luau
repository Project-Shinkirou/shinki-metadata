-- Local data only. No translation launchers or native code are installed.
return {
    id = "rscript-forest-cn",
    version = 1,
    title = "Forest：中文脚本与图像资源",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "Forest.exe", 430080, "8eb71d07304d362ec26cc47d93c6ef5854b5acadd7c9fe941755ad50820a3e56")
        resources.check(ctx, "source", "scr.xfl", 1539983, "8bc16affe0c131f1ade9a07a87c6c8eab6d9a07410429e586308a4d3924ee4d6")
        resources.check(ctx, "patch", "forest_chs.exe", 20205568, "a483bc4becd839f5f3a52b2c754b466a435e698e9b76469b0ae67080432baf95")
        local vfs = ctx.load("common/enigma_vfs.luau")
        local source = ctx.open("patch","forest_chs.exe")
        local archive = vfs.directory(ctx,source,{
            directory_offset=569572,directory_length=30401,
            payload_offset=599973,payload_length=19250709-30469,
        })
        local allowed = {scr={gsc=true},grps={lwg=true,wcg=true},grpo={wcg=true},grpe={wcg=true}}
        local root = {["logo.mpg"]=true,["scr.xfl"]=true,["keywords.json"]=true}
        local written,seen = 0,{}
        for _,file in ipairs(archive.files) do
            local dir = file.parent.name
            local ext = string.match(file.name,"%.(%w+)$")
            local path = nil
            if file.level==3 and allowed[dir] and allowed[dir][ext] then
                if not file.name:match("^[%w_%-%.]+$") then ctx.fail("UNSUPPORTED_INPUT","Unexpected name") end
                ctx.mkdir(dir)
                path = dir .. "/" .. file.name
            elseif file.level==2 and root[file.name] then
                path = file.name
            elseif file.level~=2 or file.name~="hook.dll" then
                ctx.fail("UNSUPPORTED_INPUT","Unexpected VFS resource")
            end
            if path then
                if seen[path] then ctx.fail("INTEGRITY","Duplicate resource") end
                seen[path]=true
                local out=ctx.create(path)
                vfs.decode(ctx,archive,file,function(at,bytes) out:write(at,bytes) end)
                out:close()
                written+=1
            end
        end
        ctx.check("Forest files",written==328 and seen["scr.xfl"],"Incomplete Forest patch")
        copy.files(ctx,"source",{"Forest.exe","op.mpg","grpe.xfl","grpo_bg.xfl","grpo_bu.xfl",
            "grpo_ci.xfl","grpo_f.xfl","grpo.xfl","grps.xfl","voice.xfl","wav.xfl"})
        local media=resources.extensions({ogg=true,wav=true,mpg=true,avi=true,wma=true,wmv=true,mp3=true})
        for _,d in {"bgm","mov"} do copy.tree(ctx,"source",d,d,media) end
        return {plugin_id="crysirror-rscript",configuration={}}
    end,
}
