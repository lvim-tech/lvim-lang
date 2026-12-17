-- lvim-lang.core.shims: which server-config modules exist as real files.
--
-- A package.preload shim is checked BEFORE the searchers, so a shim must not be installed where a
-- bespoke lvim-lang/servers/<key>.lua exists. `package.searchpath` cannot answer that (Neovim
-- resolves rtp `lua/` modules through its own searcher), and asking the runtime once per key scans
-- the whole runtimepath every time — some 15 ms at startup over a hundred keys. So the directory is
-- listed once, and again only when the runtimepath has changed.
--
---@module "lvim-lang.core.shims"

local M = {}

---@type table<string, true>  server keys that have a file
local files = {}
---@type string?  the 'runtimepath' `files` was listed from
local listed_from = nil

--- Whether a real lvim-lang/servers/<key>.lua is on the runtimepath.
---@param key string
---@return boolean
function M.on_disk(key)
    local rtp = vim.o.runtimepath
    if rtp ~= listed_from then
        listed_from, files = rtp, {}
        for _, path in ipairs(vim.api.nvim_get_runtime_file("lua/lvim-lang/servers/*.lua", true)) do
            files[vim.fn.fnamemodify(path, ":t:r")] = true
        end
    end
    return files[key] == true
end

return M
