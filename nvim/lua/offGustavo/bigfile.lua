-- TODO: This should work with my custom syntax_highlight()
-- TODO: Make this a hard dependencie on my config, all heavy optoins should pass by it

-- Turns off expensive features for big or minified files.
-- Usage: require("bigfile").setup()  (call it before the file is opened)

local M = {}

local defaults = {
  notify = true,
  size = 1.5 * 1024 * 1024, -- bytes
  line_length = 1000, -- average line length (catches minified files)

  -- Runs inside the big buffer. ctx = { buf = number, ft = real filetype }
  setup = function(ctx)
    -- global: turns bracket matching off until :DoMatchParen
    if vim.fn.exists(":NoMatchParen") ~= 0 then
      vim.cmd("NoMatchParen")
    end

    for name, value in pairs({
      foldmethod = "manual",
      statuscolumn = "",
      conceallevel = 0,
    }) do
      vim.api.nvim_set_option_value(name, value, { scope = "local", win = 0 })
    end

    vim.b[ctx.buf].completion = false -- respected by blink.cmp
    vim.b[ctx.buf].minihipatterns_disable = true
    vim.b[ctx.buf].minianimate_disable = true
    vim.bo[ctx.buf].synmaxcol = 500

    -- keep basic regex highlighting; no treesitter or LSP attaches
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ctx.buf) then
        vim.bo[ctx.buf].syntax = ctx.ft
      end
    end)
  end,
}

function M.setup(opts)
  local config = vim.tbl_deep_extend("force", defaults, opts or {})

  -- A big file gets the filetype "bigfile", so plugins and LSP servers
  -- tied to the real filetype never start
  vim.filetype.add({
    pattern = {
      [".*"] = {
        function(path, buf)
          if not path or not buf or vim.bo[buf].filetype == "bigfile" then
            return
          end
          local name = vim.api.nvim_buf_get_name(buf)
          if vim.fs.normalize(path) ~= vim.fs.normalize(name) then
            return
          end
          local bytes = vim.fn.getfsize(name)
          if bytes <= 0 then
            return
          end
          if bytes > config.size then
            return "bigfile"
          end
          local lines = vim.api.nvim_buf_line_count(buf)
          if (bytes - lines) / lines > config.line_length then
            return "bigfile"
          end
        end,
        { priority = math.huge },
      },
    },
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("bigfile", { clear = true }),
    pattern = "bigfile",
    callback = function(ev)
      vim.b[ev.buf].bigfile = true -- other modules can check this
      -- the detector above skips "bigfile" buffers, so this is the real type
      local ft = vim.filetype.match({ buf = ev.buf }) or ""
      if config.notify then
        local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(ev.buf), ":~:.")
        vim.schedule(function()
          vim.notify("Big file: some features disabled for " .. name, vim.log.levels.WARN)
        end)
      end
      vim.api.nvim_buf_call(ev.buf, function()
        config.setup({ buf = ev.buf, ft = ft })
      end)
    end,
  })
end

return M
