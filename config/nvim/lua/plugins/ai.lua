-- In-editor AI via codecompanion.nvim. API key read from $ANTHROPIC_API_KEY only.
return {
  {
    "olimorris/codecompanion.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    opts = {
      adapters = {
        anthropic = function()
          return require("codecompanion.adapters").extend("anthropic", {
            env = { api_key = "ANTHROPIC_API_KEY" },
            schema = { model = { default = "claude-sonnet-4-6" } },
          })
        end,
        -- Uncomment for offline use with a local model:
        -- ollama = function()
        --   return require("codecompanion.adapters").extend("ollama", {})
        -- end,
      },
      strategies = {
        chat = { adapter = "anthropic" },
        inline = { adapter = "anthropic" },
        cmd = { adapter = "anthropic" },
      },
    },
    -- Kept under the <leader>c (code) group but off <leader>cc / <leader>ca, which
    -- LazyVim already uses for Run Codelens / Code Action. cj/ck/ci don't collide
    -- with LazyVim's <leader>c defaults; which-key surfaces the AI descriptions.
    keys = {
      { "<leader>cj", "<cmd>CodeCompanionChat Toggle<cr>", desc = "AI Chat", mode = { "n", "v" } },
      { "<leader>ck", "<cmd>CodeCompanionActions<cr>", desc = "AI Actions", mode = { "n", "v" } },
      { "<leader>ci", "<cmd>CodeCompanion<cr>", desc = "AI Inline", mode = { "n", "v" } },
    },
  },
}
