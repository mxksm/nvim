-- Run from dotfiles: nvim --headless -u NONE -i NONE -l nvim/tests/latex_labels.lua
local root, temp = vim.fn.getcwd(), vim.fn.tempname()
vim.fn.mkdir(temp, "p")
vim.fn.writefile({
  [[\documentclass{article}]], [[\begin{document}]],
  [[\label{fig:old}]],
  [[See \ref{fig:old}, \autoref{fig:old}, \ref{fig:older}.]],
  [[\cref{fig:old,fig:other} \crefrange{fig:old}{fig:other}]],
  [[\hyperref[fig:old]{See figure}]],
  [[% \ref{fig:old}]],
  [[\verb|\ref{fig:old}|]],
  [[\begin{verbatim}]], [[\ref{fig:old}]], [[\end{verbatim}]],
  [[\label{fig:other}]], [[\input{chapter} \ref{sec:chapter}]], [[\end{document}]],
}, temp .. "/main.tex")
vim.fn.writefile({ [[\autoref{fig:old}]], [[\ref{fig:old}]], [[\label{sec:chapter}]] }, temp .. "/chapter.tex")
local child = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-n", "-u", "NONE", "-i", "NONE" }, { rpc = true })
local function lua(code, ...) return vim.rpcrequest(child, "nvim_exec_lua", code, { ... }) end
local function expect(code, message)
  assert(vim.wait(3000, function() return lua(code) end, 20), message)
end
local function input(keys) vim.rpcrequest(child, "nvim_input", keys) end
local ok, err = pcall(function()
  lua([[
    local root, temp = ...
    vim.opt.rtp:prepend(root .. "/nvim")
    vim.opt.rtp:prepend(vim.fn.stdpath("data") .. "/lazy/vimtex")
    vim.g.vimtex_compiler_enabled = 0
    vim.g.vimtex_view_enabled = 0
    vim.g.vimtex_syntax_enabled = 0
    vim.cmd("filetype plugin on")
    require("configs.latex_labels").setup()
    vim.cmd.edit(temp .. "/main.tex")
    vim.bo.filetype = "tex"
    assert(vim.fn.exists("b:vimtex") == 1, "real VimTeX project initialized")
    _G.main = vim.api.nvim_get_current_buf()
    _G.chapter_path = temp .. "/chapter.tex"
    _G.messages = {}
    vim.notify = function(message) table.insert(_G.messages, message) end
    vim.api.nvim_win_set_cursor(0, {3, 9})
  ]], root, temp)
  input("ci{fig:new")
  expect([[return vim.api.nvim_get_current_line() == '\\label{fig:new}']], "typed new label")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:old}', 1, true) ~= nil]]), "waits until leaving insert")
  input("<Esc>")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1] == 'See \\ref{fig:new}, \\autoref{fig:new}, \\ref{fig:older}.']], "ref/autoref update, similar key untouched")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 4, 5, false)[1] == '\\cref{fig:new,fig:other} \\crefrange{fig:new}{fig:other}']]), "lists and ranges")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 5, 6, false)[1] == '\\hyperref[fig:new]{See figure}']]), "hyperref")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 6, 7, false)[1] == '% \\ref{fig:old}' and vim.api.nvim_buf_get_lines(main, 7, 8, false)[1] == '\\verb|\\ref{fig:old}|' and vim.api.nvim_buf_get_lines(main, 9, 10, false)[1] == '\\ref{fig:old}']]), "comments and verbatim untouched")
  assert(lua([[local b = vim.fn.bufnr(chapter_path); return b > 0 and vim.api.nvim_buf_get_lines(b, 0, 1, false)[1] == '\\autoref{fig:new}' and vim.bo[b].modified]]), "included file opened and updated in buffer")
  assert(vim.fn.readfile(temp .. "/chapter.tex")[1] == [[\autoref{fig:old}]], "no silent disk writes")
  input("u")
  expect([[return vim.api.nvim_buf_get_lines(main, 2, 4, false)[1] == '\\label{fig:old}' and vim.api.nvim_buf_get_lines(main, 2, 4, false)[2]:find('ref{fig:old}', 1, true) ~= nil]], "one undo restores label and local refs")
  expect([[return vim.api.nvim_buf_get_lines(vim.fn.bufnr(chapter_path), 0, 1, false)[1] == '\\autoref{fig:old}']], "undo propagates to included refs")
  input("<C-r>")
  expect([[return vim.api.nvim_buf_get_lines(vim.fn.bufnr(chapter_path), 0, 1, false)[1] == '\\autoref{fig:new}']], "redo propagates")
  lua('vim.api.nvim_win_set_cursor(0, {3, 9})')
  input("ci{fig:other<Esc>")
  expect([[return #messages > 0 and messages[#messages]:find('already exists', 1, true) ~= nil]], "duplicate target rejected")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:new}', 1, true) ~= nil]]), "duplicate does not retarget refs")
  input("ci{fig:unique<Esc>")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:unique}', 1, true) ~= nil]], "valid correction uses original key")
  lua('vim.api.nvim_win_set_cursor(0, {3, 9})')
  input("ci{<Esc>")
  expect([[return vim.api.nvim_get_current_line() == '\\label{}']], "empty label left pending")
  input("aagain<Esc>")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{again}', 1, true) ~= nil]], "empty edit can be completed later")
  -- A normal-mode replacement also propagates, without entering insert mode.
  lua('vim.api.nvim_win_set_cursor(0, {3, 7})')
  input("rA")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{Again}', 1, true) ~= nil]], "normal-mode replacement")
  lua('vim.bo[vim.fn.bufnr(chapter_path)].readonly = true')
  input("ci{fig:blocked<Esc>")
  expect([[return messages[#messages]:find('read-only', 1, true) ~= nil]], "read-only include blocks propagation")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{Again}', 1, true) ~= nil]]), "no partial local edits on error")
  lua('vim.bo[vim.fn.bufnr(chapter_path)].readonly = false')
  input("ci{fig:a.b+1<Esc>")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:a.b+1}', 1, true) ~= nil]], "literal punctuation in keys")
  input("ci{fig:final<Esc>")
  expect([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:final}', 1, true) ~= nil]], "punctuation key renames literally")
  lua('vim.cmd.wall()')
  assert(vim.fn.readfile(temp .. "/chapter.tex")[1] == [[\autoref{fig:final}]], ":wall saves included changes")
  -- Deleting a definition must not retarget it to the next label.
  lua('vim.api.nvim_win_set_cursor(0, {3, 0})')
  input("dd")
  expect([[return vim.api.nvim_buf_get_lines(main, 2, 3, false)[1]:find('ref{fig:final}', 1, true) ~= nil]], "deleted definition leaves refs intact")
  -- New labels become tracked only after their first edit is complete.
  input("O\\label{fresh}<Esc>")
  expect([[return vim.api.nvim_get_current_line() == '\\label{fresh}']], "new label inserted")
  assert(lua([[return vim.api.nvim_buf_get_lines(main, 3, 4, false)[1]:find('ref{fig:final}', 1, true) ~= nil]]), "new definition does not steal old references")
  lua([[
    vim.api.nvim_set_current_buf(vim.fn.bufnr(chapter_path))
    assert(vim.bo.filetype == 'tex', 'included chapter has LaTeX filetype, got ' .. vim.bo.filetype)
    assert(vim.fn.exists('b:vimtex') == 1, 'included chapter has VimTeX context')
    vim.api.nvim_win_set_cursor(0, {3, 9})
  ]])
  input("ci{sec:renamed<Esc>")
  expect([[return table.concat(vim.api.nvim_buf_get_lines(main, 0, -1, false), '\n'):find('ref{sec:renamed}', 1, true) ~= nil]], "editing included label updates main document")
end)
vim.fn.jobstop(child)
vim.fn.jobwait({ child }, 1000)
vim.fn.delete(temp, "rf")
assert(ok, err)
print("PASS: automatic label edits, real VimTeX includes, undo/redo, collisions, comments and verbatim")
vim.cmd "qa!"
