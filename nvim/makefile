.PHONY: test docs diff sync

MINI ?= deps/mini.nvim

test: 
	kitty -e nvim --clean -u ./test/minimal_init.lua

docs: $(MINI)
	nvim --headless --noplugin -u NONE --cmd "set rtp+=$(MINI)" -c "luafile scripts/minidoc.lua" -c "helptags doc" -c "qa!"

$(MINI):
	git clone --filter=blob:none --depth 1 https://github.com/echasnovski/mini.nvim $(MINI)

diff:
	diff --color=always ./lua/minibuf/ ~/.config/nvim/lua/minibuf/

sync: 
	cp -r ./lua/minibuf/* ~/.config/nvim/lua/minibuf/
