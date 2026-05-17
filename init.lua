-- ====================================================================
-- 1. BOOTSTRAP LAZY.NVIM
-- ====================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  end
  vim.opt.rtp:prepend(lazypath)

  -- ====================================================================
  -- 2. BASIC EDITOR SETTINGS
  -- ====================================================================
  vim.g.mapleader = " "
  vim.opt.number = true
  vim.opt.relativenumber = true
  vim.opt.shiftwidth = 2
  vim.opt.tabstop = 2
  vim.opt.expandtab = true
  vim.opt.termguicolors = true

  -- ====================================================================
  -- 3. ALL PLUGINS CONFIGURATION
  -- ====================================================================
  require("lazy").setup({
    -- Dark Theme
    {
      "folke/tokyonight.nvim",
      lazy = false,
      priority = 1000,
      config = function()
      vim.cmd([[colorscheme tokyonight-night]])
      end,
    },

    -- Code Syntax Highlighting
    {
      "nvim-treesitter/nvim-treesitter",
      build = ":TSUpdate",
      event = { "BufReadPost", "BufNewFile" },
      config = function()
      local status, ts = pcall(require, "nvim-treesitter.configs")
      if status then
        ts.setup({
          ensure_installed = { "java", "javascript", "typescript", "lua" },
          highlight = { enable = true },
        })
        end
        end,
    },

    -- Package Manager for Language Servers (LSPs)
  {
    "williamboman/mason.nvim",
    lazy = false,
    config = function()
    require("mason").setup()
    end,
  },

  -- Modern LSP Setup for Neovim v0.11+
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    config = function()
    require("mason-lspconfig").setup({
      ensure_installed = { "ts_ls", "jdtls" },
    })

    -- Native Neovim 0.11 registration configurations
    if vim.lsp.config then
      vim.lsp.config["ts_ls"] = { cmd = { "typescript-language-server", "--stdio" } }
      vim.lsp.config["jdtls"] = { cmd = { "jdtls" } }

      -- Start them using the registered native config objects
      vim.api.nvim_create_autocmd('FileType', {
        -- CRITICAL FIX: Make sure 'java' is nowhere near ts_ls
        pattern = { 'javascript', 'typescript', 'javascriptreact', 'typescriptreact' },
        callback = function()
        vim.lsp.start(vim.lsp.config["ts_ls"])
        end,
      })
      vim.api.nvim_create_autocmd('FileType', {
        pattern = 'java',
        callback = function()
        vim.lsp.start(vim.lsp.config["jdtls"])
        end,
      })
      end
      end,
  },

  -- Modern File Tree Sidebar (Fontless Text Mode)
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
    },
    config = function()
    -- Configure neo-tree to use basic text characters instead of Nerd Font icons
    require("neo-tree").setup({
      default_component_configs = {
        icon = {
          folder_closed = "[+]",
          folder_open = "[-]",
          folder_empty = "[ ]",
          default = "  ", -- Leaves files clean and aligned without weird squares
        },
        git_status = {
          symbols = {
            added     = "A",
            modified  = "M",
            deleted   = "D",
            renamed   = "R",
            untracked = "?",
            ignored   = "I",
            unstaged  = "U",
            staged    = "S",
            conflict  = "X",
          }
        }
      }
    })

    -- Create a handy shortcut: Pressing Leader (Space) + e toggles the tree!
    vim.keymap.set('n', '<leader>e', ':Neotree toggle left<CR>', { silent = true })
    end
  },

  -- Ollama AI Integration
  {
    "milanglacier/minuet-ai.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
    require('minuet').setup({
      provider = 'openai_compatible',
      provider_options = {
        openai_compatible = {
          end_point = "http://localhost:11434/v1/chat/completions",
          model = "qwen2.5-coder:1.5b",
          api_key = "TERM",
          optional = { max_tokens = 256, top_p = 0.9 }
        }
      },
      -- Let nvim-cmp completely manage the completion frontend UI maps natively
      virtualtext = {
        auto_trigger_ft = {},
        keymap = {
          accept = false,
          accept_line = false,
          dismiss = false,
        },
      },
    })
    end,
  },

  -- Interactive AI Chat & Prompts via Local Qwen/Ollama
  {
    "olimorris/codecompanion.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    config = function()
    require("codecompanion").setup({
      strategies = {
        -- 1. Sets up the inline instruction generation tool
        inline = {
          adapter = "ollama",
        },
        -- 2. Sets up a beautiful interactive chat sidebar window
        chat = {
          adapter = "ollama",
        },
      },
      adapters = {
        ollama = function()
        return require("codecompanion.adapters").extend("ollama", {
          schema = {
            model = {
              default = "qwen2.5-coder:1.5b", -- Directing it to your exact local model
            },
          },
        })
        end,
      },
    })

    -- Keymaps to invoke your local AI prompts on demand!
    -- Press Space + a to prompt the AI to insert/modify code inline
    vim.keymap.set({ "n", "v" }, "<leader>a", "<cmd>CodeCompanionActions<cr>", { silent = true })
    -- Press Space + c to toggle a full ChatGPT-style chat window right inside Neovim
    vim.keymap.set({ "n", "v" }, "<leader>c", "<cmd>CodeCompanionChat Toggle<cr>", { silent = true })
    end,
  },

  -- Code Completion Menu Popup Engine
  {
    "hrsh7th/nvim-cmp",
    dependencies = { "hrsh7th/cmp-nvim-lsp", "hrsh7th/cmp-buffer" },
    config = function()
    local cmp = require("cmp")

    cmp.setup({
      -- Give the LLM ample time (2 seconds) to stream code suggestions into the menu list
      performance = {
        fetching_timeout = 2000,
      },
      mapping = cmp.mapping.preset.insert({
        ['<C-Space>'] = cmp.mapping.complete(),

                                          -- Enter key confirms whatever item is highlighted in the menu box
                                          ['<CR>'] = cmp.mapping.confirm({ select = true }),

                                          -- TAB cycles down the popup options smoothly
                                          ['<Tab>'] = cmp.mapping(function(fallback)
                                          if cmp.visible() then
                                            cmp.select_next_item()
                                            else
                                              fallback()
                                              end
                                              end, { "i", "s" }),

                                              -- Shift + TAB cycles backwards up the popup menu list
                                              ['<S-Tab>'] = cmp.mapping(function(fallback)
                                              if cmp.visible() then
                                                cmp.select_prev_item()
                                                else
                                                  fallback()
                                                  end
                                                  end, { "i", "s" }),
      }),
      sources = cmp.config.sources({
        { name = 'nvim_lsp' }, -- Native LSP syntax diagnostics
        { name = 'minuet' },   -- Qwen Local AI engine suggestions
      }, {
        { name = 'buffer' },   -- Words found in current open file text
      })
    })
    end,
  },

  -- Lightning-fast Code Formatter (Runs Prettier exclusively on Save)
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    config = function()
    require("conform").setup({
      formatters_by_ft = {
        javascript      = { "prettier" },
        typescript      = { "prettier" },
        javascriptreact = { "prettier" },
        typescriptreact = { "prettier" },
        json            = { "prettier" },
        html            = { "prettier" },
        css             = { "prettier" },
        java            = { "lsp" },
      },
      -- Triggers instantly right before you execute :w to write to disk
      format_on_save = {
        lsp_fallback = false,
        timeout_ms = 500,
      },
      -- CRITICAL FIX: Forces conform to bypass the shell environment check
      -- and call your local user Prettier binary directly
      formatters = {
        prettier = {
          command = vim.fn.expand("$HOME/.local/share/npm-global/bin/prettier"),
        },
      },
    })
    end,
  },
  })

-- ====================================================================
-- 4. ADDITIONAL CUSTOM AUTOCOMMANDS
-- ====================================================================
-- ====================================================================
-- 4. ADDITIONAL CUSTOM AUTOCOMMANDS
-- ====================================================================
local format_on_esc_group = vim.api.nvim_create_augroup("FormatOnEsc", { clear = true })

vim.api.nvim_create_autocmd("InsertLeave", {
  group = format_on_esc_group,
  -- UPDATED: Added "*.java" to the targeted file extensions list
  pattern = { "*.js", "*.ts", "*.jsx", "*.tsx", "*.json", "*.html", "*.css", "*.java" },
  callback = function()
  -- Safely call conform to format the current file asynchronously
  require("conform").format({
    bufnr = vim.api.nvim_get_current_buf(),
                            lsp_fallback = true, -- Allowed here so Java can fall back to using jdtls smoothly
                            quiet = true         -- Keeps your command line clean from spam
  })
  end,
})
