-- The two things every provider registration does at startup: leave a bespoke server file alone,
-- and arm the FileType activation.

local shims = require("lvim-lang.core.shims")

describe("lvim-lang: startup")

it("finds the bespoke server files and nothing else", function()
    eq(true, shims.on_disk("gopls"))
    eq(false, shims.on_disk("no-such-server"))
end)

it("keeps one FileType autocmd however many providers register", function()
    local registry = require("lvim-lang.registry")
    for i = 1, 3 do
        registry.register({ name = "spec" .. i, filetypes = { "speclang" .. i } })
    end
    eq(1, #vim.api.nvim_get_autocmds({ group = "lvim_lang_registry", event = "FileType" }))
end)
