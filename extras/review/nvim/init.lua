-- Neovim config for review.sh, kept apart from the person's own (NVIM_APPNAME=tokyo-review):
-- lazy.nvim, diffview and Tokyo Night Moon, with the review keys from lua/review_popup.lua.
vim.g.mapleader = " "
vim.o.termguicolors = true
vim.o.number = true
vim.o.signcolumn = "yes"
vim.o.mouse = "a"
vim.o.clipboard = "unnamedplus"

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

local review = require("review_popup")

require("lazy").setup({
  {
    "folke/tokyonight.nvim",
    priority = 1000,
    opts = {
      style = "moon",
      on_highlights = function(hl, colors)
        hl.DiffAdd = { bg = "#1e3a2a" }
        hl.DiffDelete = { bg = "#4a1e2a" }
        hl.DiffChange = { bg = "#2a3a5a" }
        hl.DiffText = { bg = "#3e5a8a", bold = true }
        -- Diffview's titles naming each side's version; the dim default is near the background
        hl.WinBar = { fg = colors.blue, bold = true }
        hl.WinBarNC = hl.WinBar
      end,
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight-moon")
    end,
  },
  { "nvim-tree/nvim-web-devicons", lazy = true },
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory" },
    init = function()
      if review.enabled then
        review.setup()
      end
    end,
    opts = function()
      local actions = require("diffview.actions")
      -- <S-h>/<S-l> step through the changed files
      local step_files = {
        { "n", "<S-h>", actions.select_prev_entry, { desc = "Open the diff for the previous file" } },
        { "n", "<S-l>", actions.select_next_entry, { desc = "Open the diff for the next file" } },
      }
      local opts = {
        -- Lines only the old side has show red, not the green of added lines
        enhanced_diff_hl = true,
        view = { default = { winbar_info = true }, file_history = { winbar_info = true } },
        keymaps = { view = step_files, file_panel = step_files },
      }
      if review.enabled then
        review.extend_diffview(opts, actions)
      end
      return opts
    end,
  },
}, { install = { colorscheme = { "tokyonight-moon" } }, change_detection = { enabled = false } })
