" vim: foldmethod=marker

" 'Minimal' Vim Config

" {{{ Kitty
let &t_ti = &t_ti . "\033]1337;SetUserVar=in_editor=MQ==\007"
let &t_te = &t_te . "\033]1337;SetUserVar=in_editor\007"
" }}}

" {{{ Variables
let g:mapleader = "\<Space>" 
let g:maplocalleader = "\<C-c>" 

let g:font_name = 'JetBrainsMono NFM'
let g:font_size = 12

if has('nvim')
  let s:root = stdpath('data')
  let s:plug = s:root . '/site/autoload/plug.vim'
elseif has('win32') || has('win64')
  let s:root = expand('~/vimfiles')
  let s:plug = s:root . '/autoload/plug.vim'
else
  let s:root = expand('~/.vim')
  let s:plug = s:root . '/autoload/plug.vim'
endif


" }}}

" {{{ Functions
function! s:SetFont(delta) abort
  " 1. If global font name isn't set, parse it from the current &guifont
  if empty(g:font_name) && !empty(&guifont)
    if &guifont =~# ':h\d\+'
      " Windows / MacVim / Neovim GUI style (e.g., JetBrainsMono_NFM:h12)
      let l:match = matchlist(&guifont, '^\(.\+\):h\(\d\+\)')
      if !empty(l:match)
        let g:font_name = l:match[1]
        let g:font_size = str2nr(l:match[2])
      endif
    elseif &guifont =~# ' \d\+$'
      " GTK / Linux style (e.g., Monospace 12)
      let l:match = matchlist(&guifont, '^\(.\+\) \(\d\+\)$')
      if !empty(l:match)
        let g:font_name = l:match[1]
        let g:font_size = str2nr(l:match[2])
      endif
    else
      let g:font_name = &guifont
    endif
  endif

  " Fallback default if name is still empty
  if empty(g:font_name)
    let g:font_name = 'JetBrainsMono NFM'
  endif

  " 2. Handle size adjustment and bounds (min: 6, max: 48)
  if a:delta == 0
    let g:font_size = 12
  else
    let g:font_size = max([6, min([48, g:font_size + a:delta])])
  endif

  " 3. Apply the font format based on your operating system/GUI
  if has('gui_gtk')
    let &guifont = g:font_name . ' ' . g:font_size
  else
    let &guifont = g:font_name . ':h' . g:font_size
  endif
endfunction

let s:fnames = []

func s:GetFiles() abort
  " fd is called 'fdfind' on Debian/Ubuntu
  let l:fd = executable('fd') ? 'fd' : executable('fdfind') ? 'fdfind' : ''
  if !empty(l:fd)
    let l:files = systemlist([l:fd, '--hidden', '--type', 'f', '--color=never', '--exclude', '.git'])
    if !v:shell_error | return l:files | endif
  endif

  if executable('rg')
    let l:files = systemlist(['rg', '--files', '--hidden', '--color=never', '--glob', '!.git'])
    if !v:shell_error | return l:files | endif
  endif

  if executable('git')
    let l:files = systemlist(['git', 'ls-files'])
    if !v:shell_error | return l:files | endif   " fails outside a git repo
  endif

  return filter(glob('**/*', v:false, v:true), '!isdirectory(v:val)')
endfunc

func FindFiles(cmdarg, cmdcomplete) abort
  if empty(s:fnames)
    let s:fnames = s:GetFiles()
  endif
  if empty(a:cmdarg)
    return copy(s:fnames)
  endif
  return matchfuzzy(s:fnames, a:cmdarg)
endfunc

let s:last_cmd = ""
function! Compile(...)
  let l:cmd = ""
  if a:0 > 0
    let l:cmd = a:1
  endif
  let l:cmd = input('$ ', s:last_cmd, 'shellcmdline')

  if empty(l:cmd)
    echoe 'Empty input, provide a command to compile. Operation canceled'
    return
  endif

  call setqflist([], ' ', {'title': l:cmd, 'lines': []})
  call setqflist([], 'a', {'lines': ["Compilation Started", " "]})
  
  copen

  call job_start(l:cmd, {
        \ 'out_cb': {_, data -> setqflist([], 'a', {'lines': [data]})},
        \ 'err_cb': {_, data -> setqflist([], 'a', {'lines': [data]})},
        \ 'exit_cb': {_, code -> setqflist([], 'a', {'lines': ['', 'finished (code ' . code . ')']})},
        \ })

  let s:last_cmd = l:cmd
endfunction

" }}}

" {{{ Options
syntax on
" silent color tokyo
set termguicolors nu nowrap
call s:SetFont(0)
if !has('nvim')
  set guioptions=!acC
endif
set mouse=a keymodel=startsel,stopsel
set laststatus=2 
set tabstop=2 shiftwidth=2 softtabstop=2 expandtab
set signcolumn=yes foldcolumn=1 
set foldlevel=99
if has('nvim')
  set statuscolumn=%s%l%C\ 
endif
set fillchars=foldopen:-,foldclose:+,foldsep:\ ,foldinner:\ ,fold:\ 
set viminfofile=NONE
set nobackup noswapfile foldmethod=indent
set hidden belloff=all
set wildmode=noselect:lastused,full wildoptions=pum
set complete=.,b completeopt=noinsert,menuone,popup autocomplete
set findfunc=FindFiles
if executable('rg')
  set grepprg=rg\ --vimgrep\ --hidden
endif

" }}}

" {{{ Autocmds
autocmd CmdlineChanged [:] call wildtrigger()

augroup FindFilesCache
  autocmd!                                                             
  autocmd CmdlineEnter : let s:fnames = []                             
augroup END                                                            


augroup FishTerminal
  autocmd!
  if has("nvim")
    autocmd TermOpen * setlocal nonumber norelativenumber signcolumn=no foldcolumn=0
  else
    autocmd TerminalOpen * setlocal nonumber norelativenumber signcolumn=no foldcolumn=0
  endif
augroup END
" }}}

" {{{ Commands
command! Compile   call Compile()
command! Recompile call Compile(s:last_cmd)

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
" Plug 'Ashik80/VimExplorer'
Plug 'tpope/vim-fugitive'
Plug 'chriskempson/base16-vim'
"Plug 'ghifarit53/tokyonight-vim'
Plug 'offGustavo/dired.lua'
Plug 'offGustavo/minibuf.nvim'
call plug#end()


" color base16-nord
color tokyo

let g:cuik = {
      \ 'default_cmd': 'rg ',
      \ 'run_async': v:false,
      \ 'open_qf': v:true,
      \ 'auto_scroll': v:true,
      \ 'prompt': '$ ',
      \ 'short_cmds': v:true,
      \ 'really_short_cmds': v:false,
      \ }
set rtp+=/home/gustavo/Projects/cuik.vim/

let g:tatr_short_cmd = v:true
set rtp+=/home/gustavo/Projects/tatr.vim/

" let g:vimexplorer_show_hidden = 1   " show dotfiles by default (default: 0)
" let g:vimexplorer_detail      = 0   " show perms + size prefix (default: 1)
" let g:vimexplorer_show_header = 0   " show path/hint header lines (default: 1)
" }}}

" {{{ Keymaps

" Clipboard
nmap <S-C-C>  "+y
nmap <S-C-C>  "+y
xmap <S-C-X>  "+d
xmap <S-C-X>  "+d
nmap <S-C-V>  "+p
xmap <S-C-V>  "+p
imap <S-C-V>  <C-r>+

" File
nmap <M-e>      :Ex<Cr>
nmap <leader>fc :e $MYVIMDIR<CR>
nmap <leader>fC :e $MYVIMRC<CR>

" Compile
nmap <M-C>  <Cmd>CuikCompile<CR>
nmap <M-CR> <Cmd>CuikRecompile<CR>

" Picker
nmap <leader><space> :find<space>
nmap <leader>.       :e <C-r>=expand('%:h')<Cr>/
nmap <leader>,       :b<space>
nmap <leader>/       :grep<space> " TODO: make LiveGrep

" Fzf
nmap <M-.>  :Files<Cr>
nmap <M-,>  :Buffers<Cr>
nmap <M-/>  :Rg<Cr>
nmap <leader><space> :find<space>
nmap <leader>.       :e <C-r>=expand('%:h')<Cr>/
nmap <leader>,       :b<space>
nmap <leader>/       :grep<space> " TODO: make LiveGrep

autocmd FileType fzf nmap <nowait> <Esc> <Esc>

" Git
nmap <M-G> :Git<Cr>

" Terminal
tmap <Esc>       <C-\><C-n>
tmap <C-c><C-c>  <C-c>
tmap <C-c><Esc>  <Esc>
tmap <C-c><C-[>  <Esc>

" Font
nmap <C-=>     <Cmd>IncreaseFont<CR>
nmap <C-->     <Cmd>DecreaseFont<CR>
nmap <C-0>     <Cmd>ResetFont<CR>

" Toggle Options
nmap <leader>uw :set wrap!<CR>
nmap <leader>ul :set cursorline!<CR>

" Duplicate Line
nmap <silent> <C-,> mz:t.<CR>`zj 

" Neovim Default's
nmap Y y$
nmap [q :cprev<CR>
nmap ]q :cnext<CR>
nmap [b :bprevious<CR>
nmap ]b :bnext<CR>
nmap [<Space> O<Esc>j
nmap ]<Space> o<Esc>k

" }}}
