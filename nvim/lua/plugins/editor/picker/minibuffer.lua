return {
  "simifalaye/minibuffer.nvim",
  -- enabled = false,
  lazy = false,
  init = function()
    -- Default configuration
    vim.g.minibuffer = {
      dynamic_window_resize = true, -- Shrink other windows when the minibuffer is expanded
      cmd = {
        -- NOTE: minibuffer cmd is not compatible with command line plugins that force `wildtrigger()` each `wildchar` such as mini.cmdline
        enabled = true, -- Enable command line wildmenu replacement through the minibuffer
        autotrigger = true, -- Display completion suggestions as you type
        dynamic_height = false, -- Whether the completion window should shrink as items disappear.
        max_height = 8, -- Maximum height when using the command line
      },
    }
  end,
  -- event = "VeryLazy",
  config = function()
    -- HACK: Fix the wrong resize
    vim.o.cmdheight = 0
    vim.ui.select = require("minibuffer.builtin.ui_select")
    vim.ui.input = require("minibuffer.builtin.ui_input")
    vim.keymap.set("n", "<leader>;", function()
      require("minibuffer.builtin.history")({ type = "cmd" })
    end, { desc = "Find command history" })
    vim.keymap.set("n", "<leader>?", function()
      require("minibuffer.builtin.history")({ type = "search" })
    end, { desc = "Find command history" })
    vim.keymap.set("n", "<leader>'", function()
      require("minibuffer.builtin.marks")()
    end, { desc = "Find mark" })
    vim.keymap.set("n", "<M-/>", require("minibuffer.builtin.live-grep"), { desc = "Live grep" })
    vim.keymap.set("n", "<M-,>", require("minibuffer.builtin.buffers"), { desc = "Find buffers" })
    vim.keymap.set("n", "<M-.>", require("minibuffer.builtin.files"), { desc = "Find files" })
    vim.keymap.set("n", "<leader>/", require("minibuffer.builtin.live-grep"), { desc = "Live grep" })

    vim.keymap.set("n", "<leader>fb", require("minibuffer.builtin.buffers"), { desc = "Find buffers" })
    vim.keymap.set("n", "<leader>ff", require("minibuffer.builtin.files"), { desc = "Find files" })
    vim.keymap.set("n", "<leader>fc", function()
      require("minibuffer.builtin.files")({ cwd = vim.fn.stdpath("config") })
    end, { desc = "Find files" })
    vim.keymap.set("n", "<leader>fd", function()
      require("minibuffer.builtin.diagnostics")({ scope = "buffer" })
    end, { desc = "Find diagnostics" })
    vim.keymap.set("n", "<leader>fD", function()
      require("minibuffer.builtin.diagnostics")({ scope = "workspace" })
    end, { desc = "Find diagnostics (workspace)" })
    vim.keymap.set("n", "<leader>fg", require("minibuffer.builtin.git-files"), { desc = "Find gitfiles" })
    vim.keymap.set("n", "<leader>fl", function()
      require("minibuffer.builtin.list")({ type = "loclist" })
    end, { desc = "Find in loclist" })
    vim.keymap.set("n", "<leader>fm", require("minibuffer.builtin.manpages"), { desc = "Find manpages" })
    vim.keymap.set("n", "<leader>fo", function()
      require("minibuffer.builtin.oldfiles")({ cwd = vim.fn.getcwd() })
    end, { desc = "Find oldfiles (cwd)" })
    vim.keymap.set("n", "<leader>fO", require("minibuffer.builtin.oldfiles"), { desc = "Find oldfiles (all)" })
    vim.keymap.set("n", "<leader>fq", function()
      require("minibuffer.builtin.list")({ type = "quickfix" })
    end, { desc = "Find in quickfix" })

    vim.keymap.set("n", "<leader>hh", ":h ", { desc = "Help" })

    vim.keymap.set("n", "<leader>.", function()
      local buf_path = vim.api.nvim_buf_get_name(0)
      local dir = vim.fn.fnamemodify(buf_path, ":p:h")
      if dir == "" then
        dir = "."
      end
      local cmd = ":e " .. vim.fn.fnameescape(dir) .. "/"
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(cmd, true, false, true), "n", true)
    end, { desc = "Find file" })

    -- local function win_is_active()
    --   local ok, mb = pcall(require, "minibuffer")
    --   local winid = vim.api.nvim_get_current_win()
    --   local curwin = (ok and mb.get_active_window()) or tonumber(vim.g.actual_curwin)
    --   return winid == curwin
    -- end

    -- local function statusline()
    --   if win_is_active() then
    --     -- Display your active statusline
    --     return "%f %m %= %l:%c"
    --   else
    --     -- Display your inactive statusline
    --     return "%f %m"
    --   end
    -- end
    --
    -- _G.my_statusline = statusline
    --
    -- vim.go.statusline = "%!v:lua.my_statusline()"
  end,
}
