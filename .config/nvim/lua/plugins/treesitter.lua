-- ============================================================
--  lua/plugins/treesitter.lua  –  Resaltado y textobjects
-- ============================================================
local parsers = {
  "bash", "c", "diff", "html", "lua", "luadoc", "markdown", "markdown_inline", "query", "vim", "vimdoc",
  "rust", "regex", "php", "blade", "nix", "kdl", "toml", "qmljs", "json",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy   = false,
    build  = ":TSUpdate",
    config = function()
      if vim.fn.executable("tree-sitter") == 1 then
        require("nvim-treesitter").install(parsers)
      end
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event  = "VeryLazy",
    config = function()
      require("nvim-treesitter-textobjects").setup({ select = { lookahead = true } })
      local select = require("nvim-treesitter-textobjects.select")
      local swap   = require("nvim-treesitter-textobjects.swap")
      for lhs, capture in pairs({ af = "@function.outer", ["if"] = "@function.inner", ac = "@class.outer", ic = "@class.inner" }) do
        vim.keymap.set({ "x", "o" }, lhs, function() select.select_textobject(capture, "textobjects") end)
      end
      vim.keymap.set("n", "<leader>xs", function() swap.swap_next("@parameter.inner") end)
      vim.keymap.set("n", "<leader>xS", function() swap.swap_previous("@parameter.inner") end)
    end,
  },
}
