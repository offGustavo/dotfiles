if exists('g:loaded_tatr_vim')
  finish
endif
let g:loaded_tatr_vim = 1

command! -nargs=* -complete=file Tatr call tatr#Tatr(<q-args>)
command! -nargs=0 TatrTodo call tatr#TodoToTask()
command! -nargs=0 TatrFind call tatr#TatrFind()
