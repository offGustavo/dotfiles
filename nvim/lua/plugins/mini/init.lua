return {
  "nvim-mini/mini.nvim",
  lazy = false,
  event = "VeryLazy",

  -- Declare only here: these lists are appended, not merged by index
  opts_extend = { "init_hooks", "config_hooks" },
  opts = {
    extra = {},
  },

  -- The only `init` for mini.nvim
  init = function(plugin)
    local opts = require("lazy.core.plugin").values(plugin, "opts", false)
    for _, hook in ipairs(opts.init_hooks or {}) do
      hook()
    end
  end,

  -- The only `config` for mini.nvim
  config = function(_, opts)
    for _, hook in ipairs(opts.config_hooks or {}) do
      hook(opts) -- runs first, so hooks can still add opts.clue etc.
    end
    local reserved = { init_hooks = true, config_hooks = true }
    for name, module_opts in pairs(opts) do
      if not reserved[name] and module_opts ~= false then
        -- vim.api.nvim_create_autocmd("User", {
        --   pattern = "VeryLazy",
        --   callback = function()
            require("mini." .. name).setup(module_opts)
        --   end,
        -- })
      end
    end
  end,
}
