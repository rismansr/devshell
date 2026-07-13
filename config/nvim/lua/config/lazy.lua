-- Bootstrap lazy.nvim, LazyVim, and local plugins.
-- DevOps language extras (yaml/json/toml/docker/terraform/ansible/python) are
-- enabled in lazyvim.json and imported automatically by LazyVim — manage them
-- with :LazyExtras.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  -- stylua: ignore
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- LazyVim core + default plugins (also loads extras listed in lazyvim.json)
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },

    -- Local plugin specs (lua/plugins/*.lua)
    { import = "plugins" },
  },
  defaults = { lazy = false, version = false },
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = { enabled = true, notify = false },
  performance = {
    rtp = {
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
