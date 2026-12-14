" VimTeX's Sioyek viewer sends a forward search on every _start, including
" the first compiler callback. Keep its normal :VimtexView for explicit jumps.
function! vimtex#view#sioyek_keep_position#new() abort
  let viewer = vimtex#view#sioyek#new()
  let viewer.compiler_callback = s:hooks.compiler_callback
  return viewer
endfunction

let s:hooks = {}
function! s:hooks.compiler_callback(outfile) dict abort
  if !g:vimtex_view_automatic || has_key(self, 'started_through_callback')
    return
  endif

  let editor = get(g:, 'vimtex_callback_progpath', v:progpath)
  let inverse = printf('"%s" --headless -c "VimtexInverseSearch %%2 ''%%1''"', editor)
  let args = [g:vimtex_view_sioyek_exe] + get(g:, 'sioyek_launch_args', [])
        \ + ['--nofocus', '--inverse-search', inverse, a:outfile]
  if jobstart(args, {'detach': v:true}) <= 0
    call vimtex#log#error('Could not launch Sioyek')
    return
  endif
  let self.started_through_callback = 1
  if exists("#User#VimtexEventView")
    doautocmd <nomodeline> User VimtexEventView
  endif
endfunction
