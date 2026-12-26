-- Local data only. No translation launchers or native code are installed.
return {
    id = "mages-chaos-child-movies-cn",
    version = 1,
    title = "CHAOS;CHILD：中文影片包",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "Game.exe", 10402160, "3019451db5d5dc7ff13a24008601dbf05c57a670fadf4e112ce1057b46e50535")
        resources.check(ctx, "source", "USRDIR/script.mpk", 8376340, "54b29d4a048d6bd8fdc82dee15f443eb6977b72a2a10da79ef4837f991ba6052")
        local replacements = {
            ["usrdir/movie/1920x1080/diseff_001a.bk2"] = {"USRDIR/movie/1920x1080/DISEFF_001A.bk2","a2a4686cd6b4c0e299fb5d496bd3e8103b088e4669260e76749e97c2cd3ec003"},
            ["usrdir/movie/1920x1080/cc_ed001a.bk2"] = {"USRDIR/movie/1920x1080/cc_ed001a.bk2","58dc812d9e55312df2b8fa50e854387ed7d4924e8a94dc5de366b21a070bd820"},
            ["usrdir/movie/1920x1080/cc_ed002a.bk2"] = {"USRDIR/movie/1920x1080/cc_ed002a.bk2","d3b46291bb1d3554410c58e3cead64628a93d1efc1849fb4e3182993f6f07c07"},
            ["usrdir/movie/1920x1080/cc_mov005a.bk2"] = {"USRDIR/movie/1920x1080/cc_mov005a.bk2","31f29471330d63df0d2dfc0d26c96437cca1c70a82561109f5612e2c4fe49d37"},
            ["usrdir/movie/1920x1080/cc_ttl001a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl001a.bk2","6cd04296bdd71cd2ac03e27f3ae278a28e12b89314bbe0285538443c671f2360"},
            ["usrdir/movie/1920x1080/cc_ttl002a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl002a.bk2","2b753f025512fd5f0b1ed05d18daeb69daa44d1177f970ed07448dde62cea47d"},
            ["usrdir/movie/1920x1080/cc_ttl003a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl003a.bk2","6e7467f4971e9900982969fca50e9d306c0f47e515b103fff667732a363e89c8"},
            ["usrdir/movie/1920x1080/cc_ttl004a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl004a.bk2","03b53515a20c0bd20273d9995b30ec3c291822fb59674d56ad952188ebfd4063"},
            ["usrdir/movie/1920x1080/cc_ttl005a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl005a.bk2","d9e3aa7ab042c2346b8efaa41bedeadb08fa45345321421b87162bfe0c841b1f"},
            ["usrdir/movie/1920x1080/cc_ttl006a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl006a.bk2","7bd4bf4aee3cd40c8df3068ce13536156a6ac9666a1867e63cf83ac1ab4897b1"},
            ["usrdir/movie/1920x1080/cc_ttl007a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl007a.bk2","b8f4815182a450de74c7cdfdc00a8dbdd81464aa82a784abdce8314e5fe7ce6f"},
            ["usrdir/movie/1920x1080/cc_ttl008a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl008a.bk2","7e54e3fc80863b42ce31001677bfa8ebda4a7bc2e66cf124fda06574ac5f3641"},
            ["usrdir/movie/1920x1080/cc_ttl009a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl009a.bk2","96cb9a16d7d2aaae66f19f77a01366c8e0185472c61523655b9d3f4545760be5"},
            ["usrdir/movie/1920x1080/cc_ttl010a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl010a.bk2","8d9e6140c2f59c04e9707f39742d3d6551f1ceef8c56f6ad6d8b3974176feeb0"},
            ["usrdir/movie/1920x1080/cc_ttl011a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl011a.bk2","d3d57c1761a9448e9c7cc7ade3796a89710f3fc11a1bbb1322f08f2e1afcdf91"},
            ["usrdir/movie/1920x1080/cc_ttl012a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl012a.bk2","d55ec4703379c07a4ac3e904ceb5e66fdec8906a3ad141856ac2e2f1a1b837cb"},
            ["usrdir/movie/1920x1080/cc_ttl013a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl013a.bk2","95dc24d18c95f626c5501921147a9f20bd709473d348d2de9179aa0735f2c47e"},
            ["usrdir/movie/1920x1080/cc_ttl014a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl014a.bk2","11b23e73c0b40ada3d215dee79903937ea8898cbb07489bb2799d82f3adf43cb"},
            ["usrdir/movie/1920x1080/cc_ttl015a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl015a.bk2","3f3a3dff6a90225234e31bed7c4709c5c91c6496927d327ff56109e3311a8eb4"},
            ["usrdir/movie/1920x1080/cc_ttl016a.bk2"] = {"USRDIR/movie/1920x1080/cc_ttl016a.bk2","ec100be22af8eef1481383b64ec03fd021999511d4ce1a46d1b506a951506773"},
            ["usrdir/movie/1920x1080/movie_op.bk2"] = {"USRDIR/movie/1920x1080/movie_op.bk2","877bb6b1f937d520bf68e0bb59f2719dfb69dbfb7a5cde496b52bb049bec2123"},
            ["usrdir/movie/1920x1080/movie_op2.bk2"] = {"USRDIR/movie/1920x1080/movie_op2.bk2","0b2a6a1cdb79f5a8b3c80c7676c44d4b821349a9c377d9ea235f1a2955f3c126"},
        }
        for _,item in replacements do
            ctx.check(item[1],ctx.open("patch",item[1]):sha256()==item[2],"Wrong movie revision")
        end
        local keep=resources.extensions({mpk=true,bk2=true})
        copy.tree(ctx,"source","USRDIR","USRDIR",function(path,kind)
            if not keep(path,kind) then return false end
            local id=path:lower()
            if replacements[id] then
                ctx.copy("patch",replacements[id][1],path)
                replacements[id]=nil
                return false
            end
            return true
        end)
        ctx.check("Movie coverage",next(replacements)==nil,"Wrong Steam movie layout")
        return {plugin_id="impacto",configuration={profile="cc-steam"}}
    end,
}
