-- ============================================================
--  lua/plugins/lsp.lua  –  Servidores de lenguaje
-- ============================================================
local function nixd_settings()
  local options = "(import <nixpkgs/nixos> { }).options"
  if vim.uv.fs_stat("/etc/nixos/flake.nix") then
    options = string.format('(builtins.getFlake "/etc/nixos").nixosConfigurations."%s".options', vim.uv.os_gethostname())
  end
  return {
    nixd = {
      nixpkgs    = { expr = "import <nixpkgs> { }" },
      options    = { nixos = { expr = options } },
      formatting = { command = { "nixfmt" } },
    },
  }
end

local function hypr_stubs()
  return vim.tbl_filter(function(dir) return vim.uv.fs_stat(dir) ~= nil end, {
    "/usr/share/hypr/stubs",
    "/run/current-system/sw/share/hypr/stubs",
  })
end

local function kdl_root(niri)
  return function(buf, on_dir)
    local file = vim.api.nvim_buf_get_name(buf)
    if (file:find("/niri/", 1, true) ~= nil) == niri then on_dir(vim.fs.dirname(file)) end
  end
end

return {
  { "folke/lazydev.nvim", ft = "lua", opts = {} },
  {
    "neovim/nvim-lspconfig",
    lazy         = false,
    dependencies = { "saghen/blink.cmp" },
    config = function()
      local servers = {
        lua_ls = {
          cmd      = "lua-language-server",
          settings = { Lua = { workspace = { library = hypr_stubs() }, diagnostics = { globals = { "hl" } } } },
        },
        nixd     = { cmd = "nixd", settings = nixd_settings() },
        niri_lsp = {
          cmd    = "niri-lsp",
          config = { cmd = { "niri-lsp" }, filetypes = { "kdl" }, root_dir = kdl_root(true) },
        },
        kdl_lsp  = {
          cmd    = "kdl-lsp",
          config = { cmd = { "kdl-lsp" }, filetypes = { "kdl" }, root_dir = kdl_root(false) },
        },
        taplo    = { cmd = "taplo" },
      }

      for name, server in pairs(servers) do
        if vim.fn.executable(server.cmd) == 1 then
          local config = server.config or {}
          config.settings = server.settings
          vim.lsp.config(name, config)
          vim.lsp.enable(name)
        end
      end

      vim.diagnostic.config({ virtual_text = true, severity_sort = true, float = { border = "rounded" } })

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local function map(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
          end
          map("gd", vim.lsp.buf.definition, "Ir a definición")
          map("K", vim.lsp.buf.hover, "Documentación")
          map("<F2>", vim.lsp.buf.rename, "Renombrar símbolo")
          map("<leader>ca", vim.lsp.buf.code_action, "Acciones de código")
          map("<leader>cf", vim.lsp.buf.format, "Formatear archivo")
          map("<leader>cd", vim.diagnostic.open_float, "Ver diagnóstico")
        end,
      })
    end,
  },
}
