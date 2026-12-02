-- lvim-lang.health: :checkhealth lvim-lang.
-- Reports the core picture (enabled, ecosystem dependencies present) and then delegates to
-- each registered provider's own health() for its language-specific checks (SDK found, server
-- available, …). Read-only — it never mutates config or state.
--
---@module "lvim-lang.health"

local config = require("lvim-lang.config")
local registry = require("lvim-lang.registry")

local M = {}

-- The plugins lvim-lang cannot work without (pack.lua `requires`).
---@type string[][]
local REQUIRED = {
    { "lvim-utils", "config merge / theming / store" },
    { "lvim-ui", "pickers / panels" },
    { "lvim-lsp", "LSP registration + outline bridge" },
}

-- The plugins it bridges into when present; a missing one loses that feature.
---@type string[][]
local OPTIONAL = {
    { "lvim-cmp", "completion client capabilities" },
    { "lvim-dap", "debugging" },
    { "lvim-pack", "loading lvim-tasks on demand" },
    { "lvim-pkg", "toolchain / SDK installation" },
    { "lvim-tasks", "process running (build / dependency commands)" },
}

--- Run the health check.
---@return nil
function M.check()
    local health = vim.health
    health.start("lvim-lang")

    if config.enabled then
        health.ok("Enabled")
    else
        health.warn("Disabled (config.enabled = false) — no provider activates")
    end

    local complete = true
    for _, dep in ipairs(REQUIRED) do
        if pcall(require, dep[1]) then
            health.ok(("%s available (%s)"):format(dep[1], dep[2]))
        else
            health.error(("%s not found — required: %s"):format(dep[1], dep[2]))
            complete = false
        end
    end
    for _, dep in ipairs(OPTIONAL) do
        if pcall(require, dep[1]) then
            health.ok(("%s available (%s)"):format(dep[1], dep[2]))
        else
            health.warn(("%s not found — %s unavailable"):format(dep[1], dep[2]))
        end
    end
    -- the provider checks below load modules that require the dependencies
    if not complete then
        return
    end

    local names = registry.names()
    if #names == 0 then
        health.info("No providers registered")
    else
        table.sort(names)
        health.info("Providers: " .. table.concat(names, ", "))
    end

    local reqs = require("lvim-lang.core.requirements")
    local root = vim.uv.cwd() or "."
    for _, name in ipairs(names) do
        local provider = registry.get(name)
        if provider and (provider.health or provider.requirements) then
            health.start("lvim-lang: " .. name)
            if provider.health then
                provider.health(health)
            end
            -- Declared tool/runtime requirements (JDK 21 for jdtls, Node, the .NET/Go/Rust/Dart
            -- toolchains, a clangd compile DB, …), each reported ok / warn+hint against the cwd root.
            reqs.health(name, root, health)
        end
    end
end

return M
