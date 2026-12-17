-- prefer the project's node_modules binary over the global one
local function bin(name, file)
  for dir in vim.fs.parents(file) do
    local path = dir .. "/node_modules/.bin/" .. name
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  return vim.fn.executable(name) == 1 and name or nil
end

-- first one available wins: prettierd, then prettier
require("format").attach({
  function(file)
    local prettierd = bin("prettierd", file)
    if prettierd then
      return { prettierd, file }
    end
    local prettier = bin("prettier", file)
    return prettier and { prettier, "--stdin-filepath", file }
  end,
})
