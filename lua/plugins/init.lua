return {
  {
    "nvim-telescope/telescope.nvim",
    opts = {
      defaults = {
        initial_mode = "normal",
        mappings = {
          n = { ["/"] = { "A", type = "command" } },
        },
      },
    },
  },

  {
    "folke/which-key.nvim",
    opts = { win = { border = "single" } },
  },

  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },

  {
  	"nvim-treesitter/nvim-treesitter",
  	opts = {
  		ensure_installed = {
  			"vim", "lua", "vimdoc",
       "html", "css"
  		},
  	},
  },

  {
    "NvChad/nvterm",
    config = function(_, opts)
      require "base46.term"
      require("nvterm").setup(opts)
    end,
    lazy = false,
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
    end,
  },
  {
    "williamboman/mason.nvim",
    opts = {
      ensure_installed = {
        "eslint-lsp",
        "prettierd",
        "tailwindcss-language-server",
        "typescript-language-server",
      },
    },
  },

  {
    "windwp/nvim-ts-autotag",
    ft = {"javascript", "javascriptreact", "typescript", "typescriptreact"},
    config = function()
      require("nvim-ts-autotag").setup()
    end,
  },

  --{"github/copilot.vim", lazy = false }, 

  { "lervag/vimtex", lazy = false }, 

  {
    'kaarmu/typst.vim',
    ft = 'typst',
    lazy=false,  
  },

  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = "cd app && yarn install",
    init = function()
      vim.g.mkdp_filetypes = { "markdown" }
    end,
    ft = { "markdown" },
    lazy = false,
  },

  {
    "nvim-mini/mini.align",
    lazy = false,
    config = function()
      require("mini.align").setup()
    end,
  },

  {
    'MeanderingProgrammer/render-markdown.nvim',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },            -- if you use the mini.nvim suite
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' },        -- if you use standalone mini plugins
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    init = function()
      vim.treesitter.query.set("markdown", "injections", [[
        (fenced_code_block
          (info_string
            (language) @injection.language)
          (code_fence_content) @injection.content)

        ((inline) @injection.content
          (#set! injection.language "markdown_inline"))

        ((html_block) @injection.content
          (#set! injection.language "html"))
      ]])
    end,
    opts = {},
    lazy = false,
  },



--  {
--    "xiyaowong/nvim-transparent",
--    config = function()
--      require("transparent").setup({
--        extra_groups = { -- add any highlight groups you want transparent
--          "NormalFloat",
--          "NvimTreeNormal",
--          "TelescopeNormal",
--          "TelescopeBorder",
--          "FloatBorder",
--        },
--        exclude_groups = {}, -- leave empty unless you want to keep some opaque
--      })
--    end,
--    lazy = false,
--  },
}
