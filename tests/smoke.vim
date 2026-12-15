set nomore
call delete('smoke-errors.log')
try
  let runtime = fnamemodify(v:progpath, ':h') . '/runtime'
  call assert_equal(tr(runtime, '\', '/'), tr($VIMRUNTIME, '\', '/'))
  call assert_true(filereadable($VIMRUNTIME . '/defaults.vim'))
  call assert_true(has('gui_win32'))
  call assert_true(has('terminal'))
  call assert_true(has('channel'))
  call assert_equal(str2nr($EXPECT_PYTHON), has('python3_compiled'))
  let plug = $VIMRUNTIME . '/autoload/plug.vim'
  call assert_equal(str2nr($EXPECT_PLUG), filereadable(plug))
  if str2nr($EXPECT_PLUG)
    execute 'source ' . fnameescape(plug)
    call assert_true(exists('*plug#begin'))
  endif
catch
  call add(v:errors, v:throwpoint . ' ' . v:exception)
endtry
if !empty(v:errors)
  call writefile(v:errors, 'smoke-errors.log')
  cquit
endif
qa!
