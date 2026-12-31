-- Generate doc/minibuf.txt with mini.doc. Run with `make docs`.
local minidoc = require("mini.doc")
if _G.MiniDoc == nil then
	minidoc.setup()
end

local out = "doc/minibuf.txt"
minidoc.generate({
	"lua/minibuf/init.lua",
	"lua/minibuf/select.lua",
}, out)

-- Sources are tab-indented; help uses ts=8, so expand tabs to 2 spaces.
local lines = vim.fn.readfile(out)
for i, l in ipairs(lines) do
	lines[i] = l:gsub("\t", "  ")
end
vim.fn.writefile(lines, out)
