-- TODO(1+): move this to a global wrapper
local command = vim.api.nvim_create_user_command

-- Better Cd with Zoxide (window)
command("Z", function(opts)
  require("functions.zoxide").zoxide_commmand(opts.args, "cd")
end, {
  nargs = "?",
  complete = function(_, cmd_line)
    return require("functions.zoxide").zoxide_complete(cmd_line)
  end,
})

-- Better Cd with Zoxide (tab)
command("Zt", function(opts)
  require("functions.zoxide").zoxide_commmand(opts.args, "tcd")
end, {
  nargs = "?",
  complete = function(_, cmd_line)
    return require("functions.zoxide").zoxide_complete(cmd_line)
  end,
})

-- TODO: Change this to use mini.align
command("AlignRegexp", function(opts)
  require("functions.align").align_regexp(opts)
end, { range = true })
