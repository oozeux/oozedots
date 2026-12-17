# Configuración de Neovim

## Estructura

| Archivo | Bloques |
|---|---|
| `init.lua` | Opciones, instalación de lazy.nvim, atajos globales, atajos estilo VSCodium y validación de compositores |
| `lua/plugins/neo-tree.lua` | `collapse` y `expand` (flechas), `context_menu` (clic derecho), `copy_path` y opciones del árbol |
| `lua/plugins/completion.lua` | Menú de autocompletado (blink.cmp): teclas, documentación y fuentes |
| `lua/plugins/lsp.lua` | `nixd_settings` (opciones de NixOS), `hypr_stubs` (API `hl`), `kdl_root` (separa niri del resto de KDL), lista de servidores y atajos LSP |
| `lua/plugins/treesitter.lua` | Parsers, resaltado, indentación y textobjects |
| `lua/plugins/ui.lua` | Barra, pestañas, guías, dashboard y which-key |
| `lua/plugins/animations.lua` | Scroll suave y estela del cursor |
| `lua/plugins/telescope.lua`, `matugen.lua` | Búsqueda y tema |

## Árbol

| Atajo | Acción |
|---|---|
| `Ctrl+b` / `Espacio e` | Abrir o cerrar |
| `Espacio o` / `Espacio E` | Enfocar / mostrar archivo actual |
| `Espacio g e` | Árbol de Git |
| Clic / clic derecho | Abrir / menú |
| `→` / `←` | Expandir / colapsar o subir |
| `Ctrl+n` / `A` | Archivo / carpeta nueva |
| `F2` / `Supr` | Renombrar / eliminar |
| `Ctrl+c` `Ctrl+x` `Ctrl+v` | Copiar, cortar, pegar |
| `Y` | Copiar ruta |

`Ctrl+b` ya no sube una página; usa `Ctrl+u` o `RePág`.

## Autocompletado

Los servidores solo se activan si el programa está instalado.

| Para | Programa | Qué da |
|---|---|---|
| NixOS | `nixd`, `nixfmt` | Paquetes, opciones y formato |
| Hyprland Lua y Neovim | `lua-language-server` | API `hl.*` desde los stubs de Hyprland |
| niri | `niri-lsp` | Autocompletado y diagnósticos de KDL |
| Otros KDL | `kdl-lsp` | Solo diagnósticos |
| Umbriel (TOML) | `taplo` | Sintaxis y formato, sin opciones propias de Umbriel |
| Mango | ninguno | Palabras del archivo y validación al guardar |

NixOS:

```nix
environment.systemPackages = with pkgs; [ nixd nixfmt lua-language-server taplo tree-sitter gcc fd ripgrep ];
```

Arch:

```sh
sudo pacman -S lua-language-server taplo-cli kdl-lsp tree-sitter-cli gcc fd ripgrep
```

`niri-lsp`: `cargo install --git https://github.com/LemonTreeLT/niri-lsp`

En Arch, `nixd` solo hace falta si editas archivos Nix.

`nixd` busca las opciones en `/etc/nixos` usando el nombre del equipo. Si tu flake está en otra ruta, cámbiala en `nixd_settings`.

## Treesitter

`nvim-treesitter` está archivado desde abril de 2026. Se usa la versión fijada en `lazy-lock.json`; requiere Neovim 0.12 y `tree-sitter`.

## Primer arranque

1. `:Lazy sync`
2. `:checkhealth vim.lsp`
