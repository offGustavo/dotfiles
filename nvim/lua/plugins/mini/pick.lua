-- {{{ Pick
if vim.fn.executable("fzf") ~= 1 then
  -- -- Centered on screen
  -- local win_config = function()
  -- local height = math.floor(0.618 * vim.o.lines)
  -- local width = math.floor(0.618 * vim.o.columns)
  -- return {
  -- anchor = "NW",
  -- height = height,
  -- width = width,
  -- row = math.floor(0.5 * (vim.o.lines - height)),
  -- col = math.floor(0.5 * (vim.o.columns - width)),
  -- }
  -- end
  -- require("mini.pick").setup({ window = { config = win_config } })
  require("mini.pick").setup()
  -- vim.ui.select = ui_select_orig
  vim.cmd([[
    nmap <M-.> :Pick files<Cr>
    nmap <M-/> :Pick grep_live<Cr>
    nmap <M-,> :Pick buffers<Cr>
    nmap <leader>fo :Pick oldfiles<Cr>
    nmap <leader>vh :Pick help<Cr>
    nmap <leader>bs :Pick buf_lines<Cr>
  ]])
end
-- }}}
