# AGENTS — globo de IA

- Qué es
  - Globo flotante abajo a la derecha que responde preguntas con el agente elegido en Ajustes avanzados → Agentes de IA. No usa la barra de búsqueda: se abre solo por IPC.
  - La categoría de ajustes está oculta (`hidden: true` en `SettingsRegistry`) hasta desbloquearla: 7 pulsaciones sobre «OozeShell» en Acerca de, o `qs ipc call agent unlock`. `lock` la vuelve a ocultar. Ocultar es solo visual: el IPC y el globo siguen funcionando.
- Archivos
  - `Services/Agents/AgentsService.qml` → singleton: configuración, estado de claves/CLIs, conversación, `ask`, copia y apertura del globo.
  - `Services/Agents/MathText.js` → librería JS (`.pragma library`) que convierte LaTeX a texto Unicode; la usan `AgentBubble.qml` (mostrar y copiar) y `AgentsService.qml` (`copyLast`).
  - `Services/Agents/AgentBubble.qml` → ventana overlay a pantalla completa transparente: clic fuera o Esc cierran; el globo tiene ✕, nuevo chat, copiar por respuesta, franja de miniaturas adjuntas y campo de mensaje con botones de captura 󰹑, pegar 󰆒 y enviar.
  - `Core/Ipc/AgentIpc.qml` → target `agent`.
  - `Settings/pages/AgentsPage.qml` → agente activo, cuentas con API key, CLI/locales, ayuda de IPC y botón Ocultar.
  - `Tools/agent-secrets.sh` → almacén de claves. `Tools/agent-ask.sh` → consulta a cada proveedor y detección de CLIs.
- IPC (`qs ipc call agent …`)
  | función | efecto |
  |---|---|
  | `toggle` / `open` / `close` | abre o cierra el globo en el monitor enfocado |
  | `ask "texto"` | abre el globo y envía la pregunta |
  | `capture` | oculta el globo, deja elegir una zona con la pantalla congelada y la adjunta al mensaje; el globo vuelve a abrirse con la miniatura |
| `shot "texto"` | igual que `capture`, pero envía de inmediato; con `""` usa la frase por defecto («Mira esta captura y ayúdame…») |
| `pasteimage` | abre el globo y adjunta la imagen que haya en el portapapeles |
| `copy` | copia la última respuesta con `wl-copy` |
  | `newchat` | borra la conversación |
  | `unlock` / `lock` | muestra u oculta la categoría de ajustes |
- Fórmulas y formato de las respuestas
  - El chat muestra Markdown (`TextEdit.MarkdownText`) y no puede dibujar LaTeX; sin tratamiento salían `\boxed{…}`, `\Rightarrow` o `3x^2` literales, y Markdown se comía la barra de `\[` y `\(`.
  - Dos capas: (1) `AgentsService.formatRule` se añade siempre a la instrucción del sistema y pide al modelo texto plano con Unicode (x², √, ⇒, a/b) sin LaTeX; no depende de la instrucción que guardes en Ajustes. (2) `Services/Agents/MathText.js` convierte lo que llegue igualmente.
  - `MathText.clean(texto, md)`: respeta los bloques de código (``` y `…`); convierte `\[ \]`, `$$ $$`, `\( \)`, `$…$` (solo si dentro hay `\`, `^`, `_`, `{}` o `=`, para no tocar «$5») y líneas sueltas del tipo `[ … ]` que contengan `\` o `^`. Dentro del bloque matemático: `^`/`_` pasan a superíndices y subíndices Unicode (con paréntesis si algún carácter no existe), `\frac` → `a/b`, `\sqrt` → `√`, `\boxed` → negrita, letras griegas, operadores, flechas, `\text{}`, acentos, `\begin{…}` y `\\`. Fuera de esos bloques solo se tocan comandos conocidos, de modo que rutas como `C:\Users\nombre` no se alteran.
  - `md = true` es para mostrar (escapa `_`, `*` y deja `**` en `\boxed`); `md = false` es para copiar y deja texto plano. El botón de copiar y el IPC `copy` copian la versión limpia.
  - Límite: no hay renderizado matemático real (matrices, fracciones apiladas, raíces con barra). Lo no representable en una línea queda en texto lineal, por ejemplo `(n(n+1))/2`.
- Capturas adjuntas
  - Flujo del botón 󰹑 (o `capture` / `shot`): `AgentsService.captureArea` cierra el globo, espera 320 ms a que se desvanezca (para que no salga en la captura) y llama a `ScreenshotBackend.agentCapture`. Ese es el selector de zona de siempre (`ScreenshotFreeze`) en modo `agent`: guarda un PNG en `$XDG_RUNTIME_DIR/oozeshell-agent/shot-<ms>.png` con el mismo comando `editshot` que usa el editor y emite `agentCaptureDone(ruta)`. Con la ruta vacía (Esc, clic derecho o fallo de `grim`) no se adjunta nada. En ambos casos el globo vuelve a abrirse en el mismo monitor.
  - Portapapeles: el botón 󰆒 y `Ctrl+V` / `Shift+Insert` llaman primero a `AgentsService.pasteImage`, que mira `wl-paste --list-types`; si hay una imagen la guarda en la misma carpeta (los formatos que no son PNG ni JPEG se convierten con `ffmpeg`). Si no hay imagen, emite `clipboardHasNoImage` y el globo pega el texto como antes.
  - Pendientes: `AgentsService.pending` guarda las rutas por enviar (máximo `maxImages` = 4); se ven como miniaturas con ✕ sobre el campo de mensaje, y la tarjeta crece lo justo para mostrarlas. Se puede enviar solo con imagen: el texto es entonces `agentsImageDefault`.
  - Mensajes: cada mensaje de usuario guarda `images` y las muestra encima del texto. Al enviar solo viajan las imágenes de los últimos `historyImages` = 2 mensajes que las tengan, para no repetir megas en cada turno.
  - Borrador: lo escrito en el campo se guarda en `AgentsService.draft`, de modo que sobrevive al cierre temporal del globo durante la captura. Cerrar el globo a mano lo borra.
  - Limpieza: `newChat`, cambiar de agente y arrancar el shell borran las imágenes de la carpeta temporal; quitar una miniatura borra su archivo. Nada se guarda en disco fuera de `$XDG_RUNTIME_DIR` ni en la carpeta de capturas.
  - Qué recibe cada proveedor (`Tools/agent-ask.sh`):
    | agente | cómo van las imágenes |
    |---|---|
    | `anthropic` | bloques `image` en base64 antes del texto |
    | `openai`, `openrouter`, `groq` | partes `image_url` con `data:` URI (el modelo elegido debe admitir visión) |
    | `gemini` | partes `inline_data` |
    | `ollama` | campo `images` del mensaje (necesita un modelo con visión, por ejemplo `llava` o `llama3.2-vision`) |
    | `codex-cli` | `codex exec -i <ruta>` |
    | `gemini-cli` | referencia `@<ruta>` en el prompt y `--include-directories` a la carpeta temporal |
    | `claude-cli` | la ruta en el prompt, con `--allowedTools Read --add-dir` a la carpeta temporal para que pueda abrirla |
  - Seguridad del script: solo acepta rutas reales dentro de `$XDG_RUNTIME_DIR/oozeshell-agent/` con extensión `.png` o `.jpg` (cualquier otra se ignora), reduce la imagen a 1568 px de lado mayor con `ffmpeg` si está instalado, y codifica en base64 desde archivos temporales (no por argumentos ni variables de entorno, que tienen límite de tamaño). Esa carpeta temporal se borra al terminar.
  - Limitación: los tres CLI abren la imagen con sus propias herramientas; si la versión instalada cambia esas opciones, la imagen puede no llegar. Las APIs y Ollama no dependen de eso.
- Agentes
  - API key: `anthropic`, `openai`, `gemini`, `openrouter`, `groq`. Sin facturación: `gemini` (AI Studio), `openrouter` con modelos `:free` o `openrouter/free`, y `groq` tienen nivel gratuito sin tarjeta.
  - CLI con su propio login: `claude-cli` (`claude -p`), `gemini-cli` (`gemini -p`), `codex-cli` (`codex exec`). El botón «Iniciar sesión» abre la terminal con el login del CLI; OozeShell no guarda ningún token de ellos.
  - Local: `ollama` en `127.0.0.1:11434`, sin cuenta.
- Claves y cifrado
  - Nunca van en `ui.toml`, `agents.toml` ni dentro de la carpeta del shell (que suele estar en un repo de dotfiles).
  - Con llavero del sistema activo (`secret-tool` + `org.freedesktop.secrets`) se guardan ahí. Si no, en `~/.local/share/oozeshell/agents/<proveedor>.enc`, cifradas con AES-256-CBC (PBKDF2, 300000 iteraciones) con una frase derivada de `/etc/machine-id` y el uid; carpeta 700 y archivo 600. Copiar el archivo a otro equipo no permite descifrarlo.
  - Limitación: cualquier proceso que corra como tu mismo usuario en este equipo puede pedirle la clave al script. La protección es contra copias de archivos, respaldos y repos, no contra malware local.
  - La clave viaja al script por variable de entorno y a `curl` por un descriptor interno (`--config`), nunca como argumento visible en `ps`.
- Apariencia
  - Ajustes avanzados → Agentes de IA → «Tamaño de la ventana» y «Tamaño de letra» (Mínimo, Compacto, Pequeño, Normal, Grande). Mínimo (valor por defecto) es una cápsula discreta con el título fijo «Chat» (no muestra el nombre del agente ni el modelo); Compacto es similar y algo más estrecha; Pequeño es el tamaño intermedio; Normal reproduce el globo original. Cada nivel de tamaño escala también el campo de mensaje.
- Estado
  - `~/.config/oozeshell/agents.toml` guarda solo datos no secretos: desbloqueo, agente, modelos, instrucción del sistema y niveles de tamaño y letra.
