local vim = vim
local opt = vim.opt

vim.g.mapleader = "-"

-- A half-typed mapping gives up after timeoutlen instead of waiting forever. The
-- which-key popup is unaffected: it stays open until a key is chosen or Escape is
-- pressed. With timeout off, any prefix that missed the popup (e.g. right after
-- leaving terminal mode) hung with the key in the showcmd area and no feedback.
-- Terminal key codes still use the separate ttimeout/ttimeoutlen settings.
opt.timeout = true
opt.timeoutlen = 1000

-- Disable unused providers to silence health warnings
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

-- Filetype tweaks
vim.filetype.add({
   extension = { mdx = "markdown.mdx" },
})

opt.number = true
opt.relativenumber = true

opt.expandtab = true
opt.tabstop = 3
opt.shiftwidth = 3
opt.softtabstop = 3
opt.smarttab = true
opt.numberwidth = 4
opt.autoread = true
opt.clipboard = "unnamedplus"

-- Visualize all spaces, tabs, etc.
opt.listchars = {
   tab = "󰑃 ",
   trail = "·",
   precedes = "←",
   extends = "→",
   nbsp = "␣",
   space = ".",
   -- eol = "󱞣",
}
opt.list = true
