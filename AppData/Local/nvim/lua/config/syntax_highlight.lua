local M = {}

local function ts_can_highlight(buf)
  local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
  if not lang then
    return false
  end
  if not pcall(vim.treesitter.language.add, lang) then
    return false
  end
  return vim.treesitter.query.get(lang, "highlights") ~= nil
end

--- Applies or removes Treesitter and LSP semantic highlighting for a specific buffer.
--- Automatically falls back to classic regex syntax if a Treesitter parser is unavailable.
---
--- @param buf number The buffer handle/ID to modify.
--- @param enabled boolean `true` to enable Treesitter and semantic tokens; `false` to fallback to regex syntax.
--- @return boolean `true` if Treesitter was successfully enabled for the buffer, `false` otherwise.
local function apply_highlight(buf, enabled)
  if not (vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf)) then
    return false
  end
  if vim.bo[buf].buftype ~= "" then
    return false
  end

  local ft = vim.bo[buf].filetype
  local ts_ok = false

  vim.api.nvim_buf_call(buf, function()
    pcall(vim.treesitter.stop, buf)

    if enabled and ts_can_highlight(buf) and pcall(vim.treesitter.start, buf) then
      ts_ok = true
      vim.cmd("syntax clear")
      vim.lsp.semantic_tokens.enable(true, { bufnr = buf })
      pcall(vim.lsp.semantic_tokens.force_refresh, buf)
    else
      vim.lsp.semantic_tokens.enable(false, { bufnr = buf })
      if ft ~= "" then
        -- re-setting 'syntax' reloads regex highlight for THIS buffer
        vim.bo[buf].syntax = ft
      end
    end
  end)

  return ts_ok
end

--- Toggles or explicitly sets the global syntax highlighting state across all open buffers.
--- Updates `Fish.highlight_state`, refreshes all valid buffers, and triggers a notification.
---
--- @param state? boolean Optional explicit state to set. If omitted or `nil`, toggles the current `Fish.highlight_state`.
--- @param silent? boolean Option Set Log
--- @usage
--- ```lua
--- require("config.syntax_highlight").toggle_highlight(true)  -- Force enable everywhere
--- require("config.syntax_highlight").toggle_highlight()      -- Toggle current state
--- ```
function M.toggle_highlight(state, silent)
  if state == nil then
    state = not Fish.highlight_state
  end
  Fish.highlight_state = state

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    apply_highlight(buf, state)
  end

  if not silent then
    vim.notify("Treesitter + LSP highlight: " .. (state and "on" or "off"))
  end
end

-- vim.api.nvim_create_autocmd("FileType", {
--   pattern = "*",
--   callback = function(args)
--     apply_highlight(args.buf, Fish.highlight_state)
--   end,
-- })
--
-- -- LSP attaches after the buffer opens, so semantic tokens need a nudge then
-- vim.api.nvim_create_autocmd("LspAttach", {
--   callback = function(args)
--     local client = vim.lsp.get_client_by_id(args.data.client_id)
--     if client and client.server_capabilities then
--       vim.lsp.semantic_tokens.enable(Fish.highlight_state, { bufnr = args.buf })
--     end
--   end,
-- })

return M
