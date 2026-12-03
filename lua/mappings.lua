require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
--map("i", "jk", "<ESC>")

map("n", "j", function()
  return vim.v.count == 0 and "gj" or "j"
end, { expr = true, desc = "Visual line down" })

map("n", "k", function()
  return vim.v.count == 0 and "gk" or "k"
end, { expr = true, desc = "Visual line up" })


-----------------------------------------------------------
-- 🧠 GENERAL / UTILITY MAPPINGS
-----------------------------------------------------------

local function toggle_reading_margin()
  local api = vim.api

  -- Close an existing reading margin in this tab.
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local ok, is_margin = pcall(api.nvim_win_get_var, win, "reading_margin")

    if ok and is_margin then
      api.nvim_win_close(win, true)
      return
    end
  end

  local text_width = 100
  local text_win = api.nvim_get_current_win()
  local was_fixed = api.nvim_get_option_value("winfixwidth", {
    win = text_win,
  })

  -- Unlisted scratch buffer: won't appear in the buffer bar.
  local margin_buf = api.nvim_create_buf(false, true)
  vim.bo[margin_buf].bufhidden = "wipe"
  vim.bo[margin_buf].modifiable = false

  vim.cmd("botright vsplit")

  local margin_win = api.nvim_get_current_win()
  api.nvim_win_set_buf(margin_win, margin_buf)
  api.nvim_win_set_var(margin_win, "reading_margin", true)

  local margin_options = {
    number = false,
    relativenumber = false,
    cursorline = false,
    cursorcolumn = false,
    signcolumn = "no",
    foldcolumn = "0",
    statuscolumn = "",
    colorcolumn = "",
    statusline = " ",
    winbar = "",
    fillchars = "eob: ",
  }

  for option, value in pairs(margin_options) do
    api.nvim_set_option_value(option, value, {
      win = margin_win,
    })
  end

  -- Keep the editing window at the chosen width.
  api.nvim_set_current_win(text_win)
  pcall(api.nvim_win_set_width, text_win, text_width)
  api.nvim_set_option_value("winfixwidth", true, {
    win = text_win,
  })

  -- Restore the original setting whenever the margin closes.
  api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(margin_win),
    once = true,
    callback = function()
      if api.nvim_win_is_valid(text_win) then
        api.nvim_set_option_value("winfixwidth", was_fixed, {
          win = text_win,
        })
      end
    end,
  })
end

map("n", "<leader>rm", toggle_reading_margin, {
  desc = "Toggle reading margin",
})

-- Smart Ctrl‑n: open tree, focus it, or close it only when focused
map("n", "<C-n>", function()
  local ft = vim.bo.filetype
  if ft == "NvimTree" then
    -- If the tree window is currently focused → close it
    vim.cmd("NvimTreeClose")
  else
    -- If the tree is open but not focused → focus it
    -- `:NvimTreeFocus` opens the tree if it’s closed
    vim.cmd("NvimTreeFocus")
  end
end, { desc = "Smart toggle/focus NvimTree", noremap = true, silent = true })

-- Save file with Enter
map("n", "<CR>", ":w<CR>", { desc = "Save file", noremap = true, silent = true })
map("n", "<leader><leader>", ":w<CR>", { desc = "Save file", noremap = true, silent = true })

-- Move to end and center
map("n", "G", "Gzz", { desc = "Go to end of file and center" })

-- Don't overwrite clipboard on paste
-- map({ "n", "x" }, "p", "P")
map("x", "p", '"_dP')

map("n", "<leader>z", function()
  vim.cmd.normal({ args = { "1z=" }, bang = true })
end, { desc = "Fix spelling (no popup)" }
)

map("n", "<leader>s", function()
  local start = vim.fn.getpos("'{")[2]
  local finish = vim.fn.getpos("'}")[2]
  if start <= finish then
    local cursor = vim.fn.getpos(".")
    vim.cmd(
      string.format(
        "silent! %d,%ds/\\(\\.[)]*\\|[!?]\\)\\s\\+/\\1\\r/g | noh",
        start,
        finish
      )
    )
    vim.fn.setpos(".", { cursor[1], start + 1, cursor[3], cursor[4] })
  end
end, { desc = "Split sentences in current paragraph without highlighting" })

-----------------------------------------------------------
-- 🤖 COPILOT
-----------------------------------------------------------

map("n", "<leader>ce", ':Lazy load copilot.vim<CR>:Copilot enable<CR>:Copilot status<CR>:echo "Copilot Enabled"<CR>', { desc = "Enable Copilot", noremap = true, silent = true })
map("n", "<leader>cd", ':Copilot disable<CR>:echo "Copilot Disabled"<CR>', { desc = "Disable Copilot", noremap = true, silent = true })
map("n", "<leader>pa", ':Lazy load copilot.vim<CR>:Copilot panel<CR>:echo "Copilot Panel"<CR>', { desc = "Open Copilot Panel", noremap = true, silent = true })
map("i", "<C-J>", 'copilot#Accept("<CR>")', { 
  expr = true, 
  silent = true, 
  replace_keycodes = false, -- This prevents the junk characters
  desc = "Accept Copilot suggestion" 
})

-----------------------------------------------------------
-- 🔍 TELESCOPE
-----------------------------------------------------------

map("n", "<leader>ff", ":Telescope find_files<CR>", { desc = "Find files", noremap = true, silent = true })
map("n", "<leader>fw", ":Telescope live_grep<CR>", { desc = "Search words", noremap = true, silent = true })

-----------------------------------------------------------
-- 📄 LATEX / TYPST
-----------------------------------------------------------

-- Function for LaTeX compile + view
local function la_compile()
  -- Evaluate in Vimscript so VimTeX's dictionary method retains its self argument.
  local running = vim.fn.eval("exists('b:vimtex.compiler') && b:vimtex.compiler.is_running()") == 1
  if not running then
    vim.cmd("VimtexCompileSS")
  end
  vim.cmd("VimtexView")
end

map("n", "<leader>la", la_compile, { desc = "LaTeX compile + view", noremap = true, silent = true })
map("n", "<leader>cc", ":VimtexCompile<CR>", { desc = "Compile LaTeX", noremap = true, silent = true })
map("n", "<leader>pd", ':lua vim.fn.jobstart({"zsh", "-c", "source ~/.zshrc && pdf"}, {detach = true})<CR>', { desc = "Open PDF", noremap = true, silent = true })
map("n", "<leader>lo", function() require("configs.typst_sioyek").compile_and_view() end,
  { desc = "Typst compile + PDF", silent = true })


local nvterm = require("nvterm.terminal")

-- Match the editor background; the contrasting frame distinguishes the float.
map({ "n", "t" }, "<A-i>", function()
  require("nvchad.term").toggle {
    pos = "float",
    id = "floatTerm",
    winopts = {
      winhighlight = "Normal:NormalFloat,NormalFloat:NormalFloat,FloatBorder:SioyekTerminalBorder",
    },
  }
end, { desc = "Toggle floating terminal" })

local typst_autosave = false
local typst_autosave_timer_ref = {}

map("n", "<leader>ta", function()
  typst_autosave = not typst_autosave
  vim.notify(
    "Typst autosave: " .. (typst_autosave and "ON" or "OFF"),
    vim.log.levels.INFO
  )
end, { desc = "Toggle Typst autosave" })

local function typst_args(file)
  local now = os.date("%Y %m %d %H %M %S")
  return file or require("configs.typst_sioyek").source_file(), now
end

local typst_state = {
  last_ok = true,
  last_error = nil,
}

local function typst_compile_silent(source)
  local file, now = typst_args(source)
  vim.fn.jobstart(
    require("configs.typst_sioyek").command(file, now),
    {
      stdout_buffered = true,
      stderr_buffered = true,

      on_stderr = function(_, data)
        if data and #data > 0 then
          typst_state.last_error = table.concat(data, "\n")
        end
      end,

      on_exit = function(_, code)
        vim.schedule(function()
          if code == 0 then
            typst_state.last_ok = true
            typst_state.last_error = nil
            vim.api.nvim_echo(
              { { "Typst: compilation successful", "None" } },
              false,
              {}
            )
          else
            typst_state.last_ok = false

            local short = "Typst: compilation failed"
            if typst_state.last_error then
              for line in typst_state.last_error:gmatch("[^\n]+") do
                if line ~= "" then
                  short = "Typst error: " .. line
                  break
                end
              end
            end

            vim.api.nvim_echo({ { short, "ErrorMsg" } }, false, {})
          end
        end)
      end,
    }
  )
end

local typst_timer = nil
local latex_timer = nil

local function debounce(timer_ref, delay, fn)
  if timer_ref.timer then
    timer_ref.timer:stop()
    timer_ref.timer:close()
  end

  timer_ref.timer = vim.loop.new_timer()
  timer_ref.timer:start(delay, 0, vim.schedule_wrap(fn))
end

local typst_timer_ref = {}

local function typst_compile_debounced(file)
  debounce(typst_timer_ref, 500, function()
    typst_compile_silent(file)
  end)
end

local latex_timer_ref = {}

local function latex_compile_debounced()
  debounce(latex_timer_ref, 500, function()
    vim.cmd("VimtexCompileSS")
  end)
end

vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
  callback = function(args)
    if not typst_autosave or vim.bo[args.buf].filetype ~= "typst" or not vim.bo[args.buf].modified then
      return
    end

    debounce(typst_autosave_timer_ref, 2500, function()
      if vim.api.nvim_buf_is_valid(args.buf) and vim.bo[args.buf].modified then
        vim.api.nvim_buf_call(args.buf, function()
          vim.cmd("silent noautocmd write")
        end)
      end
    end)
  end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
  callback = function(args)
    if args.file:sub(-4) == ".typ" then
      local source = vim.api.nvim_buf_call(args.buf, function()
        return vim.fn.fnamemodify(require("configs.typst_sioyek").source_file(), ":p")
      end)
      typst_compile_debounced(source)
    end
  end,
})

local latex_float_win = nil
local latex_float_buf = nil

local function toggle_quickfix()
  local cur_win = vim.api.nvim_get_current_win()  -- remember current window
  local qf_exists = vim.fn.getqflist({ winid = 1 }).winid ~= 0

  if qf_exists then
    vim.cmd("cclose")
    vim.g.quickfix_open = false
  else
    vim.cmd("copen")       -- open quickfix
    vim.cmd("wincmd p")    -- go back to previous window immediately
    vim.g.quickfix_open = true
  end

  -- restore focus just in case
  vim.api.nvim_set_current_win(cur_win)
end

local function toggle_latex_quickfix_float()
  if latex_float_win and vim.api.nvim_win_is_valid(latex_float_win) then
    vim.api.nvim_win_close(latex_float_win, true)
    latex_float_win = nil
    latex_float_buf = nil
    return
  end

  local qf = vim.fn.getqflist()
  local lines = {}

  for _, item in ipairs(qf) do
    if item.text and item.text ~= "" then
      for line in item.text:gmatch("[^\n]+") do
        table.insert(lines, line)
      end
    end
  end

  if #lines == 0 then
    vim.notify("LaTeX: no quickfix entries", vim.log.levels.INFO)
    return
  end

  latex_float_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(latex_float_buf, 0, -1, false, lines)

  local width = math.floor(vim.o.columns * 0.6)
  local height = math.floor(vim.o.lines * 0.4)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  latex_float_win = vim.api.nvim_open_win(latex_float_buf, false, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
  })
end

local function toggle_typst_terminal()
  local cur_win = vim.api.nvim_get_current_win()
  local cur_pos = vim.api.nvim_win_get_cursor(cur_win)

  if not typst_state.last_ok and typst_state.last_error then
    nvterm.toggle("float", 1)

    vim.defer_fn(function()
      -- FULL reset: clears scrollback + screen
      nvterm.send([[printf '\033[3J\033c']], "float", 1)
      -- nvterm.send("typst compile main.typ", "float", 1)

      local file, now = typst_args()
      nvterm.send(
        table.concat(vim.tbl_map(vim.fn.shellescape, require("configs.typst_sioyek").command(file, now)), " "),
        "float",
        1
      )

    end, 20)
  else
    vim.notify("Typst: last compilation successful", vim.log.levels.INFO)
  end

  vim.api.nvim_set_current_win(cur_win)
  vim.api.nvim_win_set_cursor(cur_win, cur_pos)
end

map("n", "<leader>q", function()
  local filename = vim.api.nvim_buf_get_name(0)

  if filename:sub(-4) == ".typ" then
    toggle_typst_terminal()
  elseif filename:sub(-4) == ".tex" then
    --toggle_quickfix()
    toggle_latex_quickfix_float()
  end
end, { desc = "Toggle Typst or LaTeX log/quickfix", silent = true })

-----------------------------------------------------------
-- 🧰 TERMINAL
-----------------------------------------------------------

map("t", "<C-j>", [[<C-\><C-n>]], { desc = "Exit terminal mode", noremap = true, silent = true })

-----------------------------------------------------------
-- ⌨️ INSERT REMAPS
-----------------------------------------------------------

map("i", "kk", "^", { desc = "Insert caret" })
map("i", "jj", "_", { desc = "Insert underscore" })
map("i", "jk", "{", { remap = true, desc = "Insert opening brace with autopair" })
map("i", "kj", "}", { desc = "Insert closing brace" })
map("i", "ii", "*", { desc = "Insert asterisk" })
map("v", "<leader>y", '"+y', { desc = "Copy to OS clipboard" })

--map("n", "<leader>tt", ":lua require('base46').toggle_transparency()<CR>", { noremap = true, silent = true, desc = "Toggle Background Transparency" })
