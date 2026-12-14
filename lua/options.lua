require "nvchad.options"

local opt = vim.opt
local g = vim.g
local wo = vim.wo

-----------------------------------------------------------
-- 🪶 UI / LOOK
-----------------------------------------------------------

opt.cursorline = true
opt.guicursor = "" -- vertical block cursor
wo.number = true
wo.relativenumber = true
opt.cursorlineopt = "both"

-- Visual selection highlight
--vim.api.nvim_set_hl(0, "Visual", { fg = "White", bg = "DarkGrey" })
--vim.cmd("hi LineNr guifg=#6c707b")

-----------------------------------------------------------
-- 🧩 INDENTATION / FORMATTING
-----------------------------------------------------------

-- Default indentation
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.expandtab = true
opt.wrap = true
opt.linebreak = true

-----------------------------------------------------------
-- 🔭 OTHER SETTINGS
-----------------------------------------------------------

opt.spell = true
opt.clipboard = ""
g.copilot_no_tab_map = true
g.vimtex_view_method = "sioyek_keep_position"
g.vimtex_context_pdf_viewer = "sioyek"
if vim.fn.has("macunix") == 1 then
  -- Launch the app bundle so macOS registers the viewer window with yabai.
  local executable = vim.fn.resolve(vim.fn.exepath("sioyek"))
  local bundle = executable:match("^(.*%.app)/Contents/MacOS/[^/]+$") or "sioyek"
  g.vimtex_view_sioyek_exe = "/usr/bin/open"
  g.sioyek_launch_args = { "-n", "-a", bundle, "--args" }
  -- open only delivers --args to a new process. Sioyek forwards subsequent
  -- searches to its existing window through its single-instance connection.
  g.vimtex_view_sioyek_options = "-n -a " .. vim.fn.shellescape(bundle) .. " --args"
end
g.vimtex_quickfix_mode = 0
g.quickfix_open = false
g.copilot_enabled = false
