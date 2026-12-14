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
  -- Use the same launcher for automatic compilation and explicit :VimtexView.
  local launcher = vim.fn.stdpath("config") .. "/scripts/sioyek-view.sh"
  g.vimtex_view_sioyek_exe = "/bin/sh"
  g.sioyek_launch_args = { launcher }
  g.vimtex_view_sioyek_options = vim.fn.shellescape(launcher)
end
g.vimtex_quickfix_mode = 0
g.quickfix_open = false
g.copilot_enabled = false
