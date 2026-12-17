-- ============================================================
--  lua/plugins/neo-tree.lua  –  Árbol de archivos
-- ============================================================
local function collapse(state)
  local node = state.tree:get_node()
  if node.type == "directory" and node:is_expanded() then
    state.commands.toggle_node(state)
  elseif node:get_parent_id() then
    require("neo-tree.ui.renderer").focus_node(state, node:get_parent_id())
  end
end

local function expand(state)
  local node = state.tree:get_node()
  if node.type ~= "directory" then
    state.commands.open(state)
  elseif not node:is_expanded() then
    state.commands.toggle_node(state)
  end
end

local function context_menu()
  local mouse = vim.fn.getmousepos()
  if mouse.line == 0 then return end
  vim.api.nvim_set_current_win(mouse.winid)
  vim.api.nvim_win_set_cursor(mouse.winid, { mouse.line, 0 })
  pcall(vim.cmd, "aunmenu ]Arbol")
  for _, item in ipairs({
    { "Abrir", "<CR>" }, { "Abrir\\ al\\ lado", "s" }, { "Nuevo\\ archivo", "a" },
    { "Nueva\\ carpeta", "A" }, { "Renombrar", "r" }, { "Copiar", "y" }, { "Cortar", "x" },
    { "Pegar", "p" }, { "Copiar\\ ruta", "Y" }, { "Eliminar", "d" },
  }) do
    vim.cmd(("nmenu ]Arbol.%s %s"):format(item[1], item[2]))
  end
  vim.cmd("popup ]Arbol")
end

local function copy_path(state)
  local path = state.tree:get_node():get_id()
  vim.fn.setreg("+", path)
  vim.notify("Ruta copiada: " .. path)
end

return {
  "nvim-neo-tree/neo-tree.nvim",
  branch       = "v3.x",
  lazy         = false,
  priority     = 1000,
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-tree/nvim-web-devicons",
    "MunifTanjim/nui.nvim",
  },
  keys = {
    { "<leader>e",  "<cmd>Neotree toggle<CR>",     desc = "Toggle árbol" },
    { "<C-b>",      "<cmd>Neotree toggle<CR>",     desc = "Toggle árbol" },
    { "<leader>o",  "<cmd>Neotree focus<CR>",      desc = "Enfocar árbol" },
    { "<leader>E",  "<cmd>Neotree reveal<CR>",     desc = "Revelar archivo actual" },
    { "<leader>ge", "<cmd>Neotree git_status<CR>", desc = "Git status en árbol" },
  },
  opts = {
    close_if_last_window = false,
    popup_border_style   = "rounded",

    default_component_configs = {
      indent = {
        indent_size        = 2,
        padding            = 1,
        with_markers       = true,
        indent_marker      = "│",
        last_indent_marker = "└",
        with_expanders     = true,
      },
      icon = {
        folder_closed = "",
        folder_open   = "",
        folder_empty  = "󰜌",
      },
      git_status = {
        symbols = {
          added     = "✚",
          modified  = "",
          deleted   = "✖",
          renamed   = "󰁕",
          untracked = "",
          ignored   = "",
          unstaged  = "󰄱",
          staged    = "",
          conflict  = "",
        },
      },
    },

    window = {
      position = "left",
      width    = 32,
      mappings = {
        ["<space>"] = "toggle_node",
        ["<cr>"]    = "open",
        ["S"]       = "open_split",
        ["s"]       = "open_vsplit",
        ["t"]       = "open_tabnew",
        ["P"]       = { "toggle_preview", config = { use_float = true } },
        ["a"]       = { "add",            config = { show_path = "relative" } },
        ["d"]       = "delete",
        ["r"]       = "rename",
        ["y"]       = "copy_to_clipboard",
        ["x"]       = "cut_to_clipboard",
        ["p"]       = "paste_from_clipboard",
        ["c"]       = "copy",
        ["m"]       = "move",
        ["q"]       = "close_window",
        ["R"]       = "refresh",
        ["?"]       = "show_help",
        ["A"]             = "add_directory",
        ["<LeftRelease>"] = "open",
        ["<RightMouse>"]  = context_menu,
        ["<Right>"]       = expand,
        ["<Left>"]        = collapse,
        ["<F2>"]          = "rename",
        ["<Del>"]         = "delete",
        ["<C-n>"]         = "add",
        ["<C-c>"]         = "copy_to_clipboard",
        ["<C-x>"]         = "cut_to_clipboard",
        ["<C-v>"]         = "paste_from_clipboard",
        ["<C-b>"]         = "close_window",
        ["Y"]             = copy_path,
      },
    },

    filesystem = {
      filtered_items = {
        visible         = false,
        hide_dotfiles   = false,
        hide_gitignored = true,
        hide_by_name    = { "node_modules", ".git" },
      },
      follow_current_file    = { enabled = true },
      use_libuv_file_watcher = true,
    },

    buffers = {
      follow_current_file = { enabled = true },
    },

    git_status = {
      window = { position = "float" },
    },
  },
}