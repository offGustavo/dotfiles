"if exists('g:loaded_tatr_vim')
"  finish
"endif
"let g:loaded_tatr_vim = 1

function! tatr#Tatr(args) abort
  call setqflist([], ' ', {
        \ 'title': 'tatr ' . a:args,
        \ 'lines': systemlist('tatr ' . a:args),
        \ })
  copen
endfunction

" Turn "# TODO: text" into a tatr task and rewrite it as "# TASK(id): text"
function! tatr#TodoToTask() abort
  let l:parts = split(&commentstring, '%s', 1)
  let l:pre = trim(l:parts[0])
  let l:suf = len(l:parts) > 1 ? trim(l:parts[1]) : ''

  let l:pat = '^\(\s*\)\V' . escape(l:pre, '\') . '\m\s*TODO:\?\s*\(.\{-}\)\s*'
  if !empty(l:suf)
    let l:pat .= '\V' . escape(l:suf, '\') . '\m\s*'
  endif
  let l:pat .= '$'

  let l:m = matchlist(getline('.'), l:pat)
  if empty(l:m) || empty(l:m[2])
    echohl WarningMsg | echo 'Tatr: no "TODO: text" on this line' | echohl None
    return
  endif
  let l:indent = l:m[1]
  let l:text = l:m[2]

  let l:out = systemlist('tatr new ' . shellescape(l:text))
  if v:shell_error
    echohl ErrorMsg | echo 'Tatr: ' . join(l:out, ' ') | echohl None
    return
  endif

  " [INFO] created directory `./tasks/20261126-011941`
  let l:id = ''
  for l:l in l:out
    let l:id = matchstr(l:l, 'created directory `\?\S\{-}\zs[^/`]\+\ze`\?$')
    if !empty(l:id) | break | endif
  endfor
  if empty(l:id)
    echohl ErrorMsg | echo 'Tatr: could not find task id in output' | echohl None
    return
  endif

  let l:new = 'TASK(' . l:id . '): ' . l:text
  if !empty(l:pre) | let l:new = l:pre . ' ' . l:new | endif
  if !empty(l:suf) | let l:new .= ' ' . l:suf | endif
  call setline('.', l:indent . l:new)
endfunction

" From a tasks/<id>/TASK.md buffer, grep the project for that task id
function! tatr#TatrFind() abort
  if expand('%:t') !=# 'TASK.md'
    echohl WarningMsg | echo 'Tatr: current file is not TASK.md' | echohl None
    return
  endif

  let l:dir  = expand('%:p:h')                 " .../tasks/20261126-011941
  let l:id   = fnamemodify(l:dir, ':t')        " 20261126-011941
  let l:root = fnamemodify(l:dir, ':h:h')      " project root (parent of tasks/)
  if fnamemodify(l:dir, ':h:t') !=# 'tasks'
    let l:root = getcwd()
  endif

  " Set grepprg explicitly so this works regardless of your setup (rg, git grep, ...)
  "let l:save = &grepprg
  "let &grepprg = 'grep -rnIF --exclude-dir=.git --exclude-dir=tasks -e $*'
  try
    execute 'silent grep!' shellescape(l:id) fnameescape(l:root)
  finally
    execute 'copen'
    "let &grepprg = l:save
  endtry
  redraw!

  if empty(getqflist())
    echo 'Tatr: no references to ' . l:id
  else
    copen
  endif
endfunction
