" vim: foldmethod=marker

" 'Minimal' Vim Config (shared by Vim and Neovim)

" {{{ Kitty
" Tell kitty when we're inside an editor (used by kitty.conf keybinds).
let &t_ti .= "\033]1337;SetUserVar=in_editor=MQ==\007"
let &t_te .= "\033]1337;SetUserVar=in_editor\007"
" }}}

" {{{ Variables
let g:mapleader      = "\<Space>"
let g:maplocalleader = "\<C-c>"

let g:font_name         = 'JetBrainsMono NFM'
let g:font_size_default = 12
let g:font_size         = g:font_size_default

if has('nvim')
  let s:root = stdpath('data')
  let s:plug = s:root . '/site/autoload/plug.vim'
else
  let s:root = expand(has('win32') ? '~/vimfiles' : '~/.vim')
  let s:plug = s:root . '/autoload/plug.vim'
endif
" }}}

" {{{ Functions
" Font: delta 0 resets, otherwise grows/shrinks within [6, 48].
function! s:SetFont(delta) abort
  let g:font_size = a:delta == 0
        \ ? g:font_size_default
        \ : max([6, min([48, g:font_size + a:delta])])
  let l:sep = has('gui_gtk') ? ' ' : ':h'
  let &guifont = g:font_name . l:sep . g:font_size
endfunction

" Fuzzy :find, backed by fd > rg > git > glob. Cache resets per cmdline.
let s:fnames = []

function! s:GetFiles() abort
  let l:fd = executable('fd') ? 'fd' : executable('fdfind') ? 'fdfind' : ''
  let l:cmds = [
        \ empty(l:fd) ? [] : [l:fd, '--hidden', '--type', 'f', '--color=never', '--exclude', '.git'],
        \ executable('rg')  ? ['rg', '--files', '--hidden', '--color=never', '--glob', '!.git'] : [],
        \ executable('git') ? ['git', 'ls-files'] : [],
        \ ]
  for l:cmd in l:cmds
    if empty(l:cmd) | continue | endif
    let l:files = systemlist(l:cmd)
    if !v:shell_error | return l:files | endif
  endfor
  return filter(glob('**/*', v:false, v:true), '!isdirectory(v:val)')
endfunction

function! FindFiles(cmdarg, cmdcomplete) abort
  if empty(s:fnames)
    let s:fnames = s:GetFiles()
  endif
  return empty(a:cmdarg) ? copy(s:fnames) : matchfuzzy(s:fnames, a:cmdarg)
endfunction

" Async compile into the quickfix list.
let s:last_cmd = ''

function! s:QfAppend(lines) abort
  call setqflist([], 'a', {'lines': a:lines})
endfunction

function! s:Compile(rerun) abort
  let l:cmd = a:rerun && !empty(s:last_cmd)
        \ ? s:last_cmd
        \ : input('$ ', s:last_cmd, 'shellcmdline')
  if empty(l:cmd)
    echoerr 'Empty input, provide a command to compile. Operation canceled'
    return
  endif
  let s:last_cmd = l:cmd

  call setqflist([], ' ', {'title': l:cmd, 'lines': ['Compilation Started', '']})
  copen

  if has('nvim')
    let l:Out = {_, data, __ -> s:QfAppend(filter(copy(data), '!empty(v:val)'))}
    call jobstart(l:cmd, {
          \ 'on_stdout': l:Out,
          \ 'on_stderr': l:Out,
          \ 'on_exit':   {_, code, __ -> s:QfAppend(['', 'finished (code ' . code . ')'])},
          \ })
  else
    let l:Out = {_, data -> s:QfAppend([data])}
    call job_start(l:cmd, {
          \ 'out_cb':  l:Out,
          \ 'err_cb':  l:Out,
          \ 'exit_cb': {_, code -> s:QfAppend(['', 'finished (code ' . code . ')'])},
          \ })
  endif
endfunction
" }}}

" {{{ Options
syntax on
set termguicolors number nowrap list
set mouse=a keymodel=startsel,stopsel
set laststatus=2
set tabstop=2 shiftwidth=2 softtabstop=2 expandtab
set signcolumn=yes foldcolumn=1 foldmethod=indent foldlevel=99
set fillchars=foldopen:-,foldclose:+,foldsep:\ ,foldinner:\ ,fold:\
set incsearch hlsearch
set hidden belloff=all
set viminfofile=NONE nobackup noswapfile
set wildmode=noselect:lastused,full wildoptions=pum
set complete=.,b completeopt=noinsert,menuone,popup autocomplete
set findfunc=FindFiles
if executable('rg')
  set grepprg=rg\ --vimgrep\ --hidden
endif

if has('nvim')
  set statuscolumn=%s%l%C\
else
  set guioptions=!acC
endif

call s:SetFont(0)
" }}}

" {{{ Autocmds
augroup VimrcCmdline
  autocmd!
  autocmd CmdlineChanged :  call wildtrigger()
  autocmd CmdlineEnter   :  let s:fnames = []
augroup END

augroup VimrcTerminal
  autocmd!
  execute 'autocmd' (has('nvim') ? 'TermOpen' : 'TerminalOpen') '*'
        \ 'setlocal nonumber norelativenumber signcolumn=no foldcolumn=0'
augroup END
" }}}

" {{{ Commands
command! Compile   call s:Compile(v:false)
command! Recompile call s:Compile(v:true)

command! IncreaseFont call s:SetFont(1)
command! DecreaseFont call s:SetFont(-1)
command! ResetFont    call s:SetFont(0)
" }}}

" {{{ Plugins
if empty(glob(s:plug)) && executable('curl')
  silent execute '!curl -fLo ' . shellescape(s:plug) . ' --create-dirs '
        \ . 'https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'
endif

call plug#begin(s:root . '/plugged')
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'
Plug 'tpope/vim-fugitive'
Plug 'tpope/vim-surround'
Plug 'justinmk/vim-sneak'
Plug 'mg979/vim-visual-multi', { 'branch': 'master' }
call plug#end()

" Local plugins (dev checkouts)
let g:cuik = {
      \ 'default_cmd':       'rg ',
      \ 'run_async':         v:false,
      \ 'open_qf':           v:true,
      \ 'auto_scroll':       v:true,
      \ 'prompt':            '$ ',
      \ 'short_cmds':        v:true,
      \ 'really_short_cmds': v:false,
      \ }
let g:tatr_short_cmd = v:true

for s:dir in ['~/Projects/cuik.vim', '~/Projects/tatr.vim']
  if isdirectory(expand(s:dir))
    execute 'set rtp+=' . fnameescape(expand(s:dir))
  endif
endfor

" vim-visual-multi (multicursor)
let g:VM_default_mappings = 0   " disable the default \\ and <C-n> maps
let g:VM_mouse_mappings   = 1
let g:VM_maps = {
      \ 'Exit':               '<Esc>',
      \ 'Add Cursor At Pos':  'Q',
      \ 'Add Cursor Down':    '<C-J>',
      \ 'Add Cursor Up':      '<C-K>',
      \ 'Find Under':         '<C-n>',
      \ 'Find Subword Under': '<C-n>',
      \ 'Find Next':          '<C-n>',
      \ 'Find Prev':          '<C-p>',
      \ 'Skip Region':        '<M-n>',
      \ 'Remove Region':      '<M-p>',
      \ 'Align':              '<C-m>',
      \ }

silent! colorscheme tokyo
" }}}

" {{{ Keymaps
nnoremap <C-[> <Cmd>nohlsearch<CR>

" Pickers (builtin)
nnoremap <leader><space> :find<space>
nnoremap <leader>.       :e <C-r>=expand('%:h')<CR>/
nnoremap <leader>,       :b<space>
" TODO: make LiveGrep
nnoremap <leader>/       :grep<space>

" Pickers (fzf)
nnoremap <M-.> <Cmd>Files<CR>
nnoremap <M-,> <Cmd>Buffers<CR>
nnoremap <M-/> <Cmd>Rg<CR>

" Clipboard
nnoremap <S-C-C> "+y
xnoremap <S-C-C> "+y
xnoremap <S-C-X> "+d
nnoremap <S-C-V> "+p
xnoremap <S-C-V> "+p
inoremap <S-C-V> <C-r>+

" Files
nnoremap <M-e>      <Cmd>Explore<CR>
nnoremap <leader>fc <Cmd>edit $MYVIMDIR<CR>
nnoremap <leader>fC <Cmd>edit $MYVIMRC<CR>

" Compile (cuik.vim)
nnoremap <M-C>  <Cmd>CuikCompile<CR>
nnoremap <M-CR> <Cmd>CuikRecompile<CR>

" Git
nnoremap <M-G> <Cmd>Git<CR>

" Terminal
tnoremap <Esc>      <C-\><C-n>
tnoremap <C-c><C-c> <C-c>
tnoremap <C-c><Esc> <Esc>
tnoremap <C-c><C-[> <Esc>

" Font
nnoremap <C-=> <Cmd>IncreaseFont<CR>
nnoremap <C--> <Cmd>DecreaseFont<CR>
nnoremap <C-0> <Cmd>ResetFont<CR>

" Toggle options
nnoremap <leader>uw <Cmd>set wrap!<CR>
nnoremap <leader>ul <Cmd>set cursorline!<CR>

" Duplicate line
nnoremap <silent> <C-,> mz:t.<CR>`zj

" Neovim defaults
nnoremap Y y$
nnoremap [q <Cmd>cprevious<CR>
nnoremap ]q <Cmd>cnext<CR>
nnoremap [b <Cmd>bprevious<CR>
nnoremap ]b <Cmd>bnext<CR>
nnoremap <silent> [<Space> O<Esc>Vr<Space>j
nnoremap <silent> ]<Space> o<Esc>Vr<Space>k

" Move text
nnoremap <C-S-k> :move -2<CR>==
nnoremap <C-S-j> :move +1<CR>==
xnoremap <C-S-j> :move '>+1<CR>gv=gv
xnoremap <C-S-k> :move '<-2<CR>gv=gv
" }}}
