-- DevOps extras layered on top of the LazyVim lang extras.
return {
  -- Helm chart syntax/templating
  { "towolf/vim-helm", ft = "helm" },

  -- Hide secrets/values in cloaked files (e.g. .env, values-*.yaml)
  {
    "laytan/cloak.nvim",
    event = "BufReadPre",
    opts = {
      patterns = {
        { file_pattern = { ".env*", "*.env", "wrangler.toml" }, cloak_pattern = "=.+" },
      },
    },
  },

  -- Make sure common ops tools are installed via mason
  {
    "williamboman/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "yaml-language-server",
        "bash-language-server",
        "dockerfile-language-server",
        "helm-ls",
      })
    end,
  },
}
