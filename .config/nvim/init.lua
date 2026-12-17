-- ============================================================
--  ~/.config/nvim/init.lua
-- ============================================================

-- ── Opciones generales ───────────────────────────────────────
vim.opt.number         = true
vim.opt.relativenumber = true
vim.opt.tabstop        = 2
vim.opt.shiftwidth     = 2
vim.opt.expandtab      = true
vim.opt.termguicolors  = true
vim.opt.signcolumn     = "yes"
vim.opt.wrap           = false
vim.opt.scrolloff      = 8
vim.opt.updatetime     = 250
vim.opt.splitright     = true
vim.opt.splitbelow     = true
vim.opt.ignorecase     = true
vim.opt.smartcase      = true
vim.opt.clipboard      = "unnamedplus"

vim.g.mapleader      = " "
vim.g.maplocalleader = " "

-- ── Bootstrap lazy.nvim ──────────────────────────────────────
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- ── Cargar plugins ───────────────────────────────────────────
require("lazy").setup("plugins", {
  change_detection = {
    notify = false,
  },
})


-- ── Keymaps generales ────────────────────────────────────────

local map = vim.keymap.set


-- ── Guardar / salir ─────────────────────────────────────────

map("n", "<leader>w", "<cmd>w<CR>", {
  desc = "Guardar archivo",
})

map("n", "<leader>q", "<cmd>q<CR>", {
  desc = "Salir",
})

map("n", "<leader>Q", "<cmd>qa<CR>", {
  desc = "Salir todo",
})


-- ── Moverse entre splits ────────────────────────────────────

map("n", "<C-h>", "<C-w>h", {
  desc = "Split izquierda",
})

map("n", "<C-l>", "<C-w>l", {
  desc = "Split derecha",
})

map("n", "<C-j>", "<C-w>j", {
  desc = "Split abajo",
})

map("n", "<C-k>", "<C-w>k", {
  desc = "Split arriba",
})


-- ── Quitar resaltado de búsqueda ────────────────────────────

map("n", "<Esc>", "<cmd>nohlsearch<CR>", {
  desc = "Quitar resaltado",
})


-- ── Tema (matugen) ───────────────────────────────────────────
map("n", "<leader>tr", "<cmd>MatugenReload<CR>", {
  desc = "Recargar tema de Matugen",
})



-- ── Atajos estilo VSCodium ──────────────────────────────────

map({ "n", "i", "v" }, "<C-s>", "<Esc><cmd>w<CR>", {
  desc = "Guardar archivo",
})

map("n", "<C-p>", "<cmd>Telescope find_files<CR>", {
  desc = "Buscar archivos",
})


-- ── Validar compositores al guardar ─────────────────────────

local config_home = vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")

local validators = {
  niri    = { "niri", "validate", "-c", config_home .. "/niri/config.kdl" },
  mango   = { "mango", "-c", config_home .. "/mango/config.conf", "-p" },
  umbriel = { "umbriel", "config", "validate" },
  hypr    = { "Hyprland", "--verify-config", "-c", config_home .. "/hypr/hyprland.lua" },
}

vim.api.nvim_create_autocmd("BufWritePost", {
  callback = function(ev)
    local file = vim.api.nvim_buf_get_name(ev.buf)
    for name, cmd in pairs(validators) do
      if vim.startswith(file, config_home .. "/" .. name .. "/") and vim.fn.executable(cmd[1]) == 1 then
        vim.system(cmd, { text = true }, vim.schedule_wrap(function(out)
          if out.code ~= 0 then
            vim.notify((out.stderr or "") .. (out.stdout or ""), vim.log.levels.ERROR, { title = name })
          end
        end))
      end
    end
  end,
})
