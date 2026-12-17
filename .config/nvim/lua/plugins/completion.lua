-- ============================================================
--  lua/plugins/completion.lua  –  Autocompletado
-- ============================================================
return {
  "saghen/blink.cmp",
  version      = "1.*",
  event        = { "InsertEnter", "CmdlineEnter" },
  dependencies = { "rafamadriz/friendly-snippets" },
  opts = {
    keymap = {
      preset      = "enter",
      ["<Tab>"]   = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    },
    completion = {
      list          = { selection = { preselect = false, auto_insert = true } },
      menu          = { border = "rounded" },
      documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
    },
    signature = { enabled = true },
    sources   = { default = { "lsp", "path", "snippets", "buffer" } },
  },
}
