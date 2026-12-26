-- Release-bound native resources. Do not mix two revisions of a patch.
local resources = {}
function resources.check(ctx, root, path, size, digest)
    local f = ctx.open(root, path)
    if f:size() ~= size or f:sha256() ~= digest then
        ctx.fail("UNSUPPORTED_INPUT", "Unexpected release or patch revision: " .. path)
    end
    return f
end

function resources.extensions(allowed)
    return function(path, kind)
        if kind == "directory" then
            local name = string.lower(string.match(path, "[^/]+$"))
            return name ~= "save" and name ~= "savedata" and string.sub(name, 1, 1) ~= "."
        end
        local ext = string.match(string.lower(path), "%.([%w]+)$")
        return kind == "file" and ext ~= nil and allowed[ext] == true
    end
end
return resources
