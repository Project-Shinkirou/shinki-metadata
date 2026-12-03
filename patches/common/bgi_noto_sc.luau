local font = {}
local assets = {
    { name = "bgi-localized.ttf", size = 17772300,
      url = "https://raw.githubusercontent.com/google/fonts/2894aab31764f10f29c421bdfd2340d3b382d384/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf",
      sha256 = "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da" },
    { name = "OFL-NotoSansSC.txt", size = 4388,
      url = "https://raw.githubusercontent.com/google/fonts/2894aab31764f10f29c421bdfd2340d3b382d384/ofl/notosanssc/OFL.txt",
      sha256 = "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9" },
}

function font.install(ctx)
    local chunk_size = 1024 * 1024
    for _, asset in ipairs(assets) do
        local input = ctx.download(asset.url, asset.sha256, asset.size)
        local output = ctx.create(asset.name)
        for offset = 0, asset.size - 1, chunk_size do
            ctx.check_cancelled()
            output:write(offset, input:read(offset, math.min(chunk_size, asset.size - offset)))
        end
        output:close()
    end
end

return font
