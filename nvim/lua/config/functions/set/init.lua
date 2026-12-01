local M = {}

---Set options like `:set`.
---
---See `config.functions.set` for the supported value types.
---@param opts table<string, OptValue>
---@param scope? OptScope Defaults to `"both"`
---@usage lua
--- set {
---   number     = true,
---   wildignore = { append = { "*.o", "*.obj" }, remove = "*.tmp" },
---   shortmess  = function(o) o:remove("I") end,
--- }
--- set({ wrap = false }, "local") -- same as set_local
function M.set(opts, scope)
  require("config.functions.set_opt").set(opts, scope)
end

---Set options like `:setlocal` (current buffer/window only).
---@param opts table<string, OptValue>
---@usage lua
--- set_local { wrap = false, colorcolumn = "80" }
function M.set_local(opts)
  require("config.functions.set_opt").set(opts, "local")
end

---Set options like `:setglobal` (global value only, not the current buffer/window).
---@param opts table<string, OptValue>
---@usage lua
--- set_global { shiftwidth = 4 }
function M.set_global(opts)
  require("config.functions.set.set_opt").set(opts, "global")
end

return M
