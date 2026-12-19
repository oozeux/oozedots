# OozeShell con flakes

El `flake.nix` va en la raíz de los dotfiles, junto a `OozeShell.zip`. Construye el shell desde ese mismo zip, así que el instalador y Arch siguen usando exactamente lo mismo que antes.

## Publicarlo

```bash
cd ~/dotfiles
git add flake.nix oozeshell-setup.sh Flake.md
nix flake lock
git add flake.lock
nix build .#default
git commit -m "Agrega flake de OozeShell"
git push
```

El flake toma `.config/`, `.zshrc`, `random-fastfetch` y `nix-rofi` del repositorio. Nix solo ve lo que git conoce.

## Usarlo

En el `flake.nix` de tu sistema:

```nix
oozeshell = {
  url = "github:oozeux/oozedots";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

En un módulo (instala el shell, Hyprland, dependencias, servicios y fuentes):

```nix
{ inputs, ... }:

{
  imports = [ inputs.oozeshell.nixosModules.default ];
  programs.oozeshell.enable = true;
  programs.oozeshell.oozewalls.enable = true;
}
```

Reconstruye y ejecuta una vez, sin `sudo`:

```bash
oozeshell-setup
```

### OozeAudio

Importante: es el backend de audio y el ecualizador.

* **Con el módulo:** `programs.oozeshell.oozeaudio.enable = true;` lo instala desde su flake (`github:oozeux/oozeaudio`). Instala el daemon y la app gráfica, con su entrada en el launcher.
* **Sin el módulo:** `oozeshell-setup` pregunta (por defecto sí) si instalarlo y registra la entrada del launcher. Si lo omites, Ajustes → OozeAudio muestra el botón «Instalar OozeAudio».
* Con el módulo activo, `oozeshell-setup` solo registra la entrada del launcher.

### OozeWalls

Hay tres casos y no se duplica nada:

* **Con el módulo:** la línea `oozewalls.enable` lo instala desde su flake. Es opcional.
* **Con tu propio input de OozeWalls o con el instalador:** quita esa línea; el setup lo detecta y no pregunta.
* **Sin ninguno:** `oozeshell-setup` pregunta si quieres instalarlo con `nix profile install`.

## La carpeta `~/OozeShell`

```text
~/OozeShell/
├── shell/    código de OozeShell (QML)
├── config/   hypr, matugen, terminales, waybar, rofi...
├── home/     .zshrc
└── bin/      random-fastfetch, nix-rofi
```

Edita ahí: `~/.config` y `~/.local/bin` solo tienen enlaces a esta carpeta. Reconstruir el sistema no pisa tus cambios.

| Comando | Qué hace |
| --- | --- |
| `oozeshell-setup` | Copia lo que falte y crea los enlaces. Respalda lo que ya exista. |
| `oozeshell-setup --replace` | Además reemplaza los enlaces de la instalación normal (`~/dotfiles`). |
| `oozeshell-setup --update` | Respalda `~/OozeShell` completa y copia la versión nueva. |
| `oozeshell-setup --update-config` | Respalda y renueva solo `config/`, `home/` y `bin/`; deja `shell/` como está. |
| `oozeshell-start` | Arranca o reinicia el shell. Con la instalación normal usa el de `~/dotfiles` y no copia nada. |
| `oozeshell launcher toggle` | Envía una orden IPC. |

Sin `--replace`, la instalación normal se conserva tal como está.

## Actualizar

```bash
nix flake update oozeshell
sudo nixos-rebuild switch --flake .
oozeshell-setup --update
```

`nix flake update` solo ve lo que está en el commit publicado: sube `.config/` con `git add .config`, commit y push antes. El último comando es opcional: trae la versión nueva a `~/OozeShell`. Tus cambios quedan en el respaldo para que los copies de vuelta.

## Estructura de `flake.nix`

| Bloque | Qué contiene |
| --- | --- |
| Sistemas | Arquitecturas para las que se construye. |
| Paquetes | Función que arma todo lo de abajo. |
| Núcleo nativo | Compila el módulo C++ `OozeShell.Native` con el mismo Qt de nixpkgs. |
| Dependencias en ejecución | Programas que el shell llama (audio, red, capturas, fondos). |
| Shell | Empaqueta el zip y las configuraciones, y crea los comandos. |
| Módulo de NixOS | Opción `programs.oozeshell.enable`. |

## Cosas a tener en cuenta

* **Ajustes de tu equipo:** revisa monitores, teclado y variables de NVIDIA en `~/OozeShell/config/hypr`.
* **quickshell-git:** se usa el `quickshell` de nixpkgs. Para otro, usa `.override { quickshell = tuPaquete; }`; debe usar el mismo Qt que nixpkgs o el núcleo nativo no cargará.
* **TLP:** si lo usas, pon `services.power-profiles-daemon.enable = false;`.
* **Actualizador del shell:** actualiza el repositorio, no el paquete del flake.

## Estructura de `oozeshell-setup.sh`

| Bloque | Qué hace |
| --- | --- |
| Opciones | Lee `--replace`, `--update` o el modo de arranque. |
| Copia editable | Copia a `~/OozeShell` solo lo que no existe. |
| Enlaces | Apunta `~/.config` y `~/.local/bin` a esa carpeta, con respaldo. |
| OozeAudio | Si no está instalado, pregunta (por defecto sí); siempre registra la entrada del launcher. |
| OozeWalls | Si no está instalado, pregunta antes de instalarlo. |
