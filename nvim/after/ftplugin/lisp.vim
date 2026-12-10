" HACK: Only apply if the file ends in .el 
if expand('%:e') ==# 'el'
  "" Standard 2-space Lisp indentation
  "setlocal expandtab
  "setlocal shiftwidth=2
  "setlocal softtabstop=2
  "setlocal tabstop=2

  " Include hyphens and symbols as part of a word for easier navigation
  setlocal iskeyword+=-,*,/,+,=,<,>,:,?,!

  " Comment formatting with single or double semicolons
  setlocal commentstring=;;\ %s
setlocal comments=:;;;,:;;,:;

  " Example buffer-local mapping to evaluate the current buffer with Emacs
  nnoremap <buffer> <localleader>eb :!emacs --batch -l %<CR>
endif
