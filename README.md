# Minecraft OP Prison en GitHub Actions

Servidor **Paper 1.20.6** con modalidad **OP Prison**: mundo plano, spawn
central, **26 minas (A-Z)** con reinicio automático, **rangos A-Z** con costo en
dinero, tienda de venta/compra, tokens y encantamientos personalizados de
minería. Corre en un runner de GitHub Actions con túnel de **playit.gg** y, al
terminar el turno, guarda el mundo y las configuraciones en un Release y se
relanza solo.

> ⚠️ **Esto es para pruebas o partidas chicas, no para hosting 24/7.**
> GitHub Actions no es un servicio de hosting de juegos: usarlo para un servidor
> continuo puede violar los Términos de Servicio de GitHub y la cuenta puede ser
> suspendida. Para algo estable usá Oracle Cloud Free Tier, un VPS, Fly.io,
> Railway o una PC propia. Más abajo hay alternativas.

---

## Qué hace

- Corre **5 h 15 min** por run y avisa en el chat 1 minuto antes de reiniciar.
- Hace `stop`, comprime el mundo y los datos de plugins, y los sube al Release
  **`backup`** del repo.
- Al arrancar restaura ese backup, así el mundo, las minas y las cuentas
  sobreviven entre runs.
- En el **primer arranque** (cuando no existe `world/.prison-initialized`)
  ejecuta los comandos de `scripts/prison-setup.txt`: crea la plataforma del
  spawn, el marco de barrera de las 26 minas y aplica las gamerules de prisión.
- Abre un túnel TCP con playit.gg para que entren desde Minecraft Java (y
  opcionalmente Bedrock y voz).
- Si el servidor crashea, igual intenta el backup y relanza (si el backup salió
  bien).
- Si cancelás el run, **no** se relanza.

Cada run es un runner nuevo: no hay IP pública ni disco persistente. Todo lo que
importa vive en el Release `backup`.

---

## Estructura

```
MinecraftServer/
├─ .github/workflows/minecraft.yml   # el workflow (OP Prison)
├─ server/
│  ├─ server.properties              # Paper 1.20.6, mundo plano, online-mode=false
│  └─ plugins/                       # configs commiteadas; los jars se descargan
│     ├─ AxMines/mines/a.yml .. z.yml # 26 minas (contenido, selección, reset)
│     ├─ AxMines/messages.yml         # mensajes en español
│     ├─ zMRankup/
│     │  ├─ config.yml                # idioma ES, prestigio desactivado
│     │  ├─ systems/rankups.yml       # rangos A-Z, costos y recompensas
│     │  └─ permissions.yml           # grupos a-z: desbloquean /warp a..z
│     ├─ Essentials/
│     │  ├─ config.yml                # per-warp-permission: true
│     │  ├─ spawn.yml                 # spawn en la plataforma central
│     │  └─ warps/a.yml .. z.yml      # warp de cada mina
│     ├─ EconomyShopGUI/
│     │  ├─ config.yml                # lang-es.yml, locale es-ES, comandos
│     │  ├─ sections/{Vender,Comprar}.yml
│     │  └─ shops/{Vender,Comprar}.yml
│     └─ CrazyEnchantments/config.yml # costos de libros en XP
├─ scripts/
│  ├─ plugins.tsv                     # lista de plugins + URLs (16 base + 6 prison)
│  ├─ install-plugins.sh              # descarga los plugins
│  ├─ run-server.sh                   # arranca Paper, stop programado y setup inicial
│  └─ prison-setup.txt                # comandos del primer arranque (spawn/minas)
├─ custom-plugins/                    # tus .jar extra
└─ README.md
```

---

## Requisitos

- Cuenta de GitHub y un repo (recomendado **público**: los minutos de Actions son gratis).
- Cuenta gratis en [playit.gg](https://playit.gg).
- Cliente de Minecraft Java (1.20.6 o más nuevo; ViaVersion traduce).
- Opcional: `gpg` no hace falta instalarlo, el runner ya lo trae.

---

## 1. Publicar el repo

Creá un repo vacío en GitHub (por ejemplo `minecraft-op-prison`) y subí esta carpeta.

**Con GitHub Desktop**

1. `File > Add local repository` y elegí la carpeta del proyecto.
2. Si dice que no es un repo, aceptá **create a repository**.
3. Commit y **Publish repository**. Elegí **Public** si querés minutos gratis.

**Con Git en PowerShell (dentro de la carpeta)**

```powershell
git init -b main
git add .
git commit -m "Servidor OP Prison en Actions"
git remote add origin https://github.com/TU_USUARIO/minecraft-op-prison.git
git push -u origin main
```

Verificá que esté `.github/workflows/minecraft.yml` (en el Explorador de Windows
activá `Ver > Mostrar > Elementos ocultos`).

---

## 2. Permisos de Actions

En el repo: **Settings > Actions > General > Workflow permissions** →
**Read and write permissions** → Save.

El workflow necesita `contents: write` (Releases) y `actions: write`
(relanzarse). Si el repo es de una organización, un admin tiene que habilitarlo.

---

## 3. playit.gg

1. Creá una cuenta en [playit.gg](https://playit.gg).
2. En **Agents**, creá un agente y copiá el **secret**.
3. En **Tunnels**, creá un túnel:
   - Tipo: **Minecraft Java** (TCP).
   - Origen/local: `127.0.0.1:25565`.
   - Asignalo al agente que creaste.
4. Copiá la dirección pública que te da playit (algo como
   `algo.playit.gg`). Esa es la IP para entrar.

El agente corre dentro del runner, así que `127.0.0.1:25565` es el servidor
correcto. No hace falta abrir puertos en ningún router.

### Bedrock (celular, consola, Windows Bedrock)

Geyser necesita **TCP y UDP en el mismo puerto**: desde Bedrock 26.60 la
señalización (para encontrar el servidor) va por TCP y el juego por UDP. Creá un
túnel con protocolo **TCP+UDP** ("Both"):

- Tipo: **Custom** con protocolo **TCP+UDP**.
- Origen/local: `127.0.0.1:19132`.
- Asignalo al mismo agente.

Guardá la dirección pública completa (`host:puerto`) y cargala en el secreto
`BEDROCK_HOST`. Si el túnel es solo UDP, los clientes de Bedrock actuales no van
a poder entrar aunque el puerto esté abierto.

### Voz (opcional)

Simple Voice Chat necesita un túnel **UDP** aparte apuntando a
`127.0.0.1:24454`. Guardá la dirección pública completa en `VOICE_HOST`.

---

## 4. Secretos

En **Settings > Secrets and variables > Actions > New repository secret**:

| Secreto | Obligatorio | Para qué |
|---|---|---|
| `PLAYIT_SECRET` | Sí | El secret del agente de playit.gg. |
| `BACKUP_PASSPHRASE` | Muy recomendado | Cifra el backup con AES256. Sin esto, el mundo y la base de AuthMe quedan públicos si el repo es público. |
| `OP_USERNAME` | Recomendado | Tu nombre exacto de Minecraft. Al entrar vas a ser OP (nivel 4). |
| `VOICE_HOST` | Opcional | Dirección `host:puerto` del túnel UDP de Simple Voice Chat. |
| `BEDROCK_HOST` | Para Bedrock | Dirección `host:puerto` del túnel TCP+UDP de Geyser (ej. `147.185.221.218:57840`). Sin esto Geyser anuncia la IP del runner y no se puede entrar desde Bedrock. |

Notas:

- **No cambies `BACKUP_PASSPHRASE`** si ya hay un backup cifrado: no se puede
  descifrar con otra frase. Guardala en un gestor de contraseñas.
- `OP_USERNAME` usa el UUID "offline" (el mismo que genera el servidor con
  `online-mode=false`). Escribí el nombre **con las mayúsculas exactas** con las
  que entrás.
- Si preferís un servidor solo para premium: poné `online-mode=true` en
  `server/server.properties`, quitá AuthMe de `scripts/plugins.tsv` y **no uses
  `OP_USERNAME`** (su UUID es offline y no coincide). En ese caso, agregá tu UUID
  de Mojang a mano en `server/ops.json` o usá LuckPerms. Para amigos no-premium,
  `online-mode=false` + AuthMe es lo más simple.

---

## 5. Arrancar

1. Pestaña **Actions > Minecraft OP Prison > Run workflow > Run workflow**.
2. Esperá el run. La primera vez tarda unos minutos: descarga Paper y los
   plugins, crea el mundo plano y construye el spawn y las minas.
3. En el log del step **Correr servidor** vas a ver `Servidor listo: Done.` y
   después `[OP Prison] Spawn y minas listos (marcador world/.prison-initialized creado).`
   Cuando aparezca eso, ya podés entrar.
4. Mirá el **Summary** del run: ahí aparece la versión y, si se pudo leer del log,
   la dirección de playit. La fuente de verdad es el dashboard de playit.

El servidor queda ~5 h 15 min y después se reinicia solo. Hay una pausa de unos
minutos entre runs (backup + nuevo runner).

---

## 6. Entrar

En Minecraft: **Multijugador > Conexión directa** y pegá la dirección de playit
(`algo.playit.gg`). No pongas `http://` ni el puerto si playit no te lo muestra.

La primera vez AuthMe te pide registrarte:

```
/register <clave> <clave>
```

Después, cada vez que entres:

```
/login <clave>
```

Si no podés moverte, romper bloques ni usar comandos, es que no iniciaste sesión.

### Desde Bedrock (celular, consola o Windows)

1. En Minecraft Bedrock: **Jugar > Servidores > Añadir servidor**.
2. Dirección: el `host:puerto` de `BEDROCK_HOST` (el túnel **TCP+UDP**).
3. La primera vez puede salir un aviso de conexión no segura ("trust on first
   use"): aceptalo.
4. Entrás como `.TuNombre` (Floodgate agrega el punto). AuthMe te pide
   `/register` / `/login` igual que a los de Java.
5. La voz por proximidad no existe en Bedrock: el mod no está disponible para
   esa edición.

Si Bedrock dice "no se pudo conectar", revisá que el túnel sea **TCP+UDP** y que
`BEDROCK_HOST` tenga el puerto correcto.

---

## 7. Guía OP Prison

### Primer paso: reclamar el rango A (gratis)

Los jugadores nuevos aparecen en el spawn **sin rango**. El rango **A es gratis**
y desbloquea la mina A:

- Abrí `/rankups` (o `/rankup`, `/rangos`, `/subir`) y hacé clic en el rango A.
- O escribí `/rankups auto` para reclamar todos los rangos que puedas pagar
  (al principio, solo el A).

Cada rango desbloquea su mina con `/warp <letra>` y da monedas, tokens y (en el
caso de A) un kit inicial. Los permisos de los warps son acumulativos: al llegar
a C podés usar `/warp a`, `/warp b` y `/warp c`.

### Minas

- Hay **26 minas**, de la **A** a la **Z**, alrededor del spawn (cuanto más lejos
  del centro, mejor la mina).
- Cada mina es un cubo de **9×5×9** rodeado por una cáscara de barrera para que
  no puedas caer. El interior se rellena solo con los bloques de su archivo
  `server/plugins/AxMines/mines/<letra>.yml`.
- Al entrar por `/warp a` (etc.) aparecés arriba de la mina. La barra de acción
  muestra el tiempo hasta el próximo reinicio y el porcentaje restante.
- La mina se reinicia sola cuando pasa el tiempo configurado **o** cuando queda
  menos del 20 % de bloques. Al reiniciar te teletransporta arriba de nuevo.
- Además de los minerales, al romper bloques tenés una chance chica de recibir
  dinero extra o tokens (recompensas aleatorias de AxMines).
- A medida que subís de rango las minas tienen más deepslate, oro, lapislázuli,
  redstone, diamante y esmeralda.

### Rangos y costos

Los rangos se guardan en `server/plugins/zMRankup/systems/rankups.yml`. El costo
se paga con dinero de EssentialsX (Vault) y se descuenta al subir. Esta es la
progresión inicial:

| Rango | Costo | Rango | Costo | Rango | Costo |
|---|---:|---|---:|---|---:|
| A | Gratis | J | 7.500 | S | 41.500 |
| B | 2.500 | K | 8.500 | T | 45.000 |
| C | 3.000 | L | 11.500 | U | 47.000 |
| D | 3.500 | M | 17.000 | V | 51.500 |
| E | 4.000 | N | 20.000 | W | 53.000 |
| F | 4.500 | O | 21.500 | X | 55.000 |
| G | 5.500 | P | 24.000 | Y | 55.500 |
| H | 6.000 | Q | 32.500 | Z | 56.000 |
| I | 6.500 | R | 38.500 | | |

Cada rango da un bono de dinero y tokens. Los valores están pensados para que el
costo del siguiente rango se pague minando aproximadamente una mina completa del
rango actual (con los precios de venta por defecto). Podés cambiarlos cuando
quieras.

### Comandos para jugadores

| Comando | Qué hace |
|---|---|
| `/register <clave> <clave>` / `/login <clave>` | AuthMe (obligatorio). |
| `/rankups`, `/rankup`, `/rangos`, `/subir` | Abre el menú de rangos. |
| `/rankups auto` | Sube automáticamente todos los rangos que puedas pagar. |
| `/warp a` … `/warp z` | Va a la mina desbloqueada (según tu rango). |
| `/warp` | Lista los warps que tenés desbloqueados. |
| `/spawn` | Vuelve al spawn central. |
| `/shop`, `/market`, `/tienda` | Abre la tienda (secciones **Vender** y **Comprar**). |
| `/sellall`, `/vender` | Vende todo lo vendible del inventario. |
| `/sellgui`, `/venderinv` | Abre un inventario para vender lo que pongas adentro. |
| `/points`, `/points me` | Muestra tu saldo de tokens (PlayerPoints). |
| `/points pay <jugador> <cantidad>` | Pasa tokens a otro jugador. |
| `/ce` | Menú de CrazyEnchantments: libros y encantamientos. |
| `/tinker` | Recicla encantamientos de ítems en XP. |
| `/blacksmith` | Combina libros/encantamientos. |
| `/mines`, `/mine`, `/axmines` | Muestra ayuda y `/mines list` lista las minas. El teletransporte directo es solo para OP; los jugadores usan `/warp <letra>` según su rango. |
| `/sethome`, `/home`, `/tpa`, `/msg` | EssentialsX. |
| `/sit`, `/lay` | GSit. |
| `/skin set <nick>` | SkinsRestorer (no-premium). |

### Encantamientos de minería (CrazyEnchantments)

Con `/ce` comprás libros usando **niveles de XP** (los costos por categoría se
bajaron a 5/10/20/40 niveles para que sean accesibles desde el principio) y los
aplicás a tu pico. Encantamientos útiles para la prisión:

- **AutoSmelt**: chance de fundir minerales al romperlos (más lingotes).
- **Experience**: más XP de minerales.
- **Telepathy**: manda lo minado directo al inventario.
- **Haste**: velocidad de minado mientras sostenés la herramienta.
- **VeinMiner**: rompe minerales conectados.
- **Blast**: rompe un área de 3×3 y hasta 3 bloques de profundidad según el nivel.
- **Furnace**: funde automáticamente los minerales.

En `server/plugins/CrazyEnchantments/config.yml` podés ajustar costos, rarezas y
opciones; los encantamientos en sí están en los archivos por defecto del plugin.

### Tienda y economía

- La economía principal es **EssentialsX** (dinero), conectada por
  **VaultUnlocked**. Los rangos y la tienda usan ese saldo.
- **Vender** (`/shop` → Vender): minerales, menas, lingotes, bloques y bloques de
  mineral con precios en pesos. Todo lo que sale de las minas (incluidos los
  drops de AutoSmelt como lingotes) se puede vender con `/sellall` o `/sellgui`.
- **Comprar** (`/shop` → Comprar): comida, antorchas, perlas, manzanas doradas,
  botellas de experiencia y picos de hierro/diamante con encantamientos.
- **PlayerPoints** son los **tokens**: se ganan en recompensas de minas y rangos y
  se consultan/pagan con `/points`, `/points me` y `/points pay` (los permisos
  para todos los jugadores se otorgan al grupo `default` de LuckPerms en el
  primer arranque). No se usan para comprar rangos.

### Administrar como OP

Si configuraste `OP_USERNAME`, entrás como OP. Comandos útiles:

| Comando | Para qué |
|---|---|
| `/op <nombre>` | Dar OP a un amigo (nombre exacto). |
| `/lp user <nombre> permission set * true` | Dar todos los permisos con LuckPerms (opcional). |
| `/co i`, `/co rollback` | CoreProtect: investigar/revertir grief. |
| `/axmines reload` | Recargar las minas de AxMines. |
| `/axmines teleport <letra>` | Teletransportarse a una mina (evita el bloqueo por rango; solo OP). |
| `/zmrankup admin reload` | Recargar zMRankup. |
| `/sreload` | Recargar EconomyShopGUI. |
| `/setwarp <nombre>` / `/delwarp <nombre>` | Crear/borrar warps de EssentialsX. |
| `/eco give <jugador> <cantidad>` | Dar dinero. |
| `/points give <jugador> <cantidad>` | Dar tokens. |
| `/gamerule ...` | Cambiar reglas del mundo. |

---

## 8. Configuración y personalización

### Primer arranque y marcador

`scripts/run-server.sh` espera a que el log diga `Done (`. Si no existe
`server/world/.prison-initialized`, envía por consola los comandos de
`scripts/prison-setup.txt`:

- Gamerules: `doDaylightCycle false`, `doWeatherCycle false`,
  `doMobSpawning false`, `keepInventory true`, `doFireTick false`,
  `spawnRadius 0`, sin anuncios de avances.
- Plataforma del spawn en `y=64` (de `(-10,64,-10)` a `(10,64,10)`) con muro de
  barrera, spawn en `(0, 65, 0)`.
- Cáscara de barrera de cada una de las 26 minas (interior `9×5×9` en
  `y=64..68`, base en `y=63`, borde superior en `y=69`).
- Permisos en LuckPerms para el grupo `default`: `/points me` y `/points pay`
  (`playerpoints.me`, `playerpoints.pay`) y la ayuda/lista de AxMines
  (`axmines.command.help`, `axmines.command.list`). El teletransporte de
  AxMines sigue siendo solo para OP para no saltar el bloqueo de warps por
  rango.

Al final manda `save-all` y espera a que el log confirme el guardado
(`Saved the game`) para recién crear el marcador. Si no se confirma, no lo crea
y los comandos se reintentan en el próximo arranque (son idempotentes). Si
borrás `server/world/.prison-initialized` (por ejemplo desde el backup o
consola), en el próximo arranque se vuelven a ejecutar esos comandos; las minas
igual mantienen su interior porque AxMines las rellena al cargar.

> El mundo es plano (`level-type=minecraft\:flat`, sin estructuras, Nether
> desactivado) y `pvp=false` está puesto en `server/server.properties`.

### Minas (AxMines)

Cada archivo `server/plugins/AxMines/mines/<letra>.yml` define:

- `contents`: bloques y pesos (la probabilidad relativa de cada bloque).
- `selection.1` y `selection.2`: esquina inferior y superior del volumen que se
  rellena y reinicia (coordenadas `mundo;x;y;z;yaw;pitch`). Solo el interior; la
  barrera queda afuera.
- `teleport-location`: a dónde te lleva al entrar y al reiniciar
  (`teleport-on-reset: 1`).
- `reset.ticks` y `reset.percent`: reinicio por tiempo (20 ticks = 1 s) y por
  porcentaje restante (se reinicia cuando queda menos de ese %).
- `actionbar`, `broadcast-reset` y `random-rewards`: barra de acción, aviso de
  reinicio y recompensas aleatorias con comandos (`eco give`, `points give`).

Si movés una mina o cambiás su tamaño, actualizá también el `selection`, el
`teleport-location` y el archivo de warp en
`server/plugins/Essentials/warps/<letra>.yml`. Los warps se crean con
`/setwarp` o editando el YAML (formato `world`, `world-name`, `x`, `y`, `z`,
`yaw`, `pitch`, más `name`).

### Rangos y warps (zMRankup)

- `systems/rankups.yml`: menú, plantillas y definición de los rangos A-Z
  (`requirements.money` con `type: vault_balance` y `amount`; `rewards.displays`
  y `rewards.commands`; `permission-group`; `slot`; `page`).
- `permissions.yml`: grupos internos `a` … `z`. Cada grupo hereda del anterior
  (`parent`) y agrega `essentials.warps.<letra>`. El grupo `a` también incluye
  `essentials.warp` y `essentials.warp.list`. zMRankup aplica estos permisos con
  un `PermissionAttachment` al entrar y al subir de rango.
- `config.yml`: `language: ES`, prestigio deshabilitado, auto-rankup apagado y
  textos de títulos/sonidos.

> **Importante con los backups:** el workflow restaura el Release `backup`
> después de descargar los plugins y antes de arrancar. El backup incluye las
> carpetas de configuración de `plugins/`, así que **una vez que existe un
> backup, los cambios que hagas en los archivos commiteados de `server/plugins/`
> pueden ser pisados por la versión del backup**. Si querés aplicar un cambio de
> config desde el repo, hacelo antes del primer run, o borrá el Release `backup`
> (perdés el mundo) para empezar de cero, o aplicá el cambio por consola/comandos
> dentro del servidor para que quede guardado en el próximo backup. Las configs
> de Geyser, Floodgate y AuthMe sí se reescriben en cada arranque por el workflow.

### Tienda (EconomyShopGUI)

- `config.yml`: `language-file: lang-es.yml`, `locale: es-ES`, comandos
  `/shop` (`/market`, `/tienda`), `/sellall` (`/vender`) y `/sellgui`
  (`/venderinv`), `override-sell-command: true` y `old-sellall-command: true`
  (así `/sellall` y `/vender` sin argumentos venden todo el inventario).
- `sections/Vender.yml` y `sections/Comprar.yml`: las dos secciones del menú
  principal y sus ítems.
- `shops/Vender.yml` y `shops/Comprar.yml`: los ítems y precios. En `Vender.yml`
  cada ítem tiene `sell`; en `Comprar.yml` cada ítem tiene `buy` (y
  `enchantments` para los picos).

### Encantamientos (CrazyEnchantments)

`config.yml` es el archivo por defecto con los costos de libros en XP ajustados
(Common 5, Rare 10, Legendary 20, Mythical 40). El resto de los archivos
(`Enchantments.yml`, `Messages.yml`, `Tinker.yml`, etc.) se generan solos la
primera vez que arranca el plugin.

---

## 9. Parar

**Actions > el run en curso > Cancel workflow.** El paso de relanzar tiene
`!cancelled()`, así que no vuelve a arrancar.

El backup tiene `if: always()`, así que intenta guardar aunque canceles. Si
cancelás muy rápido, puede que no llegue a completarse; en ese caso queda el
backup anterior.

Si el backup falla, el workflow **no** se relanza a propósito: así no se pisa un
backup bueno con un mundo a medio guardar. Revisá el error y volvé a arrancar a
mano.

---

## Cómo funciona el ciclo

```
Run workflow
  ├─ checkout + Java 21
  ├─ descarga Paper 1.20.6 (SHA256 fijo)
  ├─ descarga plugins de scripts/plugins.tsv
  ├─ restaura Release "backup" (mundo + configs)
  ├─ configura Geyser/Floodgate/AuthMe
  ├─ agrega OP_USERNAME a ops.json
  ├─ configura voz y abre playit.gg
  ├─ corre Paper 5h15 (avisa y manda "stop")
  │    └─ primer arranque: comandos de prison-setup.txt y marcador
  ├─ backup cifrado + dividido → Release "backup"
  └─ gh workflow run (nuevo run)
```

- **Release `backup`**: guarda solo el último backup. Las partes se llaman
  `world-<run>-<attempt>.tar.gz[.gpg].part-000`, etc., y `world.parts` es el
  manifiesto que dice cuáles usar. Los backups viejos se borran para no acumular.
- **Límite de 2 GB por archivo** en Releases: por eso se divide en partes de
  1.8 GB.
- **RAM**: 8 GB (`SERVER_MEMORY`), el runner tiene 16 GB.
- **Tiempo**: `STOP_AFTER_SECONDS=18900` (5h15) y `timeout-minutes: 350`.
  Si tu mundo es enorme y el backup tarda, bajá el stop a 4h45 o 5h.

---

## Backups

- Se guardan en **Releases > backup** del repo.
- Incluyen: `world`, `world_nether`, `world_the_end`, `ops.json`,
  `whitelist.json`, bans, `usercache.json`, `config/`, `bukkit.yml`,
  `spigot.yml`, `commands.yml`, `help.yml`, `permissions.yml` y las carpetas de
  configuración de `plugins/` (incluidas las de AxMines, zMRankup,
  EconomyShopGUI, Essentials con sus warps y CrazyEnchantments). El marcador
  `world/.prison-initialized` viaja dentro de `world/`.
- **No** incluyen los jars de plugins (se bajan de `plugins.tsv` en cada run) ni
  los logs.
- Si configuraste `BACKUP_PASSPHRASE`, el archivo está cifrado con AES256. Sin la
  frase no se puede abrir. El nombre del archivo y las partes son públicos, pero
  el contenido no.
- Si no configuraste la frase, el backup queda **sin cifrar**. En un repo público
  eso incluye el mundo y la base de AuthMe (hashes de contraseñas, no las
  contraseñas en texto plano, pero igual es información privada). Configurá la
  frase.

Para restaurar a mano:

```bash
# descargá world.parts y todas las partes del release backup
cat world-*.tar.gz.gpg.part-* > world.tar.gz.gpg
gpg -o world.tar.gz -d world.tar.gz.gpg
tar xzf world.tar.gz -C server
```

---

## Plugins

Están en `scripts/plugins.tsv`. El workflow los baja en cada arranque.

| Plugin | Versión | Para qué |
|---|---|---|
| EssentialsX + EssentialsXSpawn | 2.22.0 | `/sethome`, `/home`, `/tpa`, `/spawn`, `/warp`, `/eco`, `/msg`, kits |
| AuthMe | 5.7.0 | `/register` y `/login` (obligatorio con `online-mode=false`) |
| LuckPerms | 5.5.71 | Permisos y rangos de LuckPerms (`/lp`) |
| Simple Voice Chat | 2.5.36 | Voz por proximidad (mod 2.5.22 en 1.20.6) |
| GSit | 3.9.0 | `/sit`, `/lay`, sentarse en escaleras |
| SkinsRestorer | 15.12.7 | `/skin set <nick>` en servidor no-premium |
| Chunky | 1.4.40 | Pre-generar chunks (`/chunky start`) |
| GrimAC | 2.3.75 | Anticheat: bloquea hacks (sin baneos automáticos) |
| Geyser-Spigot | 2.12.2 | Puente Bedrock ↔ Java (TCP+UDP en 19132) |
| Floodgate | 2.2.5 | Deja entrar a Bedrock sin cuenta Java (prefijo `.` en el nick) |
| CoreProtect CE | 25.0 | `/co i`, `/co rollback` |
| ViaVersion | 5.13.0 | Clientes más nuevos que 1.20.6 (hasta 26.4) |
| ViaBackwards | 5.13.0 | Clientes más viejos que 1.20.6 |
| ViaRewind | 4.2.1 | Clientes 1.8.x |
| VaultUnlocked | 2.21.0 | API de economía (Vault) entre EssentialsX, zMRankup y EconomyShopGUI |
| AxMines | 1.10.0 | Minas A-Z con reinicio automático, actionbar y recompensas |
| zMRankup | 1.6.1 | Rangos A-Z, costos en dinero, recompensas y permisos por rango |
| EconomyShopGUI | 7.4.0 | Tienda `/shop`, `/sellall`, `/sellgui` y compra de ítems |
| PlayerPoints | 3.3.5 | Tokens (`/points`) |
| CrazyEnchantments | 2.3.1 | Encantamientos personalizados de minería (`/ce`, `/tinker`, `/blacksmith`) |

Para agregar un plugin propio: poné el `.jar` en `custom-plugins/` y commitealo.
El workflow lo copia a `server/plugins/`.

El workflow reescribe tres configs en cada arranque, así que no hace falta
tocarlas a mano: `plugins/Geyser-Spigot/config.yml` (puerto 19132, NetherNet y la
dirección pública), `plugins/floodgate/config.yml` (prefijo `.`) y
`plugins/AuthMe/config.yml` (máximo de registros por IP y punto permitido en el
nick).

Paper 1.20.6 está **EOL**. Los plugins de arriba son compatibles con esa versión;
ViaVersion se actualizó para que entren clientes nuevos. Si algún día migrás a
26.x, hay que actualizar Paper, Java y los plugins.

---

## Voz (opcional)

Simple Voice Chat necesita **UDP**, no TCP. Para que funcione desde playit:

1. Creá un segundo túnel en playit, tipo **UDP**, a `127.0.0.1:24454`.
2. Copiá la dirección completa que te da (incluye puerto).
3. Agregá el secreto `VOICE_HOST` con esa dirección (ej. `algo.playit.gg:12345`).
4. En el cliente, instalá **Simple Voice Chat 2.5.22** (Fabric, Forge o
   NeoForge) y entrá con **Minecraft 1.20.6**.
5. Probá con `V` (tecla por defecto).

El plugin del servidor es **2.5.36** y solo habla con mods **2.5.x**. Los mods
2.6.x (clientes 1.21+/26.x) no son compatibles: si jugás con una versión más
nueva que 1.20.6, para usar la voz tenés que entrar con 1.20.6. Si querés voz
también en clientes nuevos, hay que cambiar el plugin a 2.6.x y usar mod 2.6.x.

Si no te interesa la voz, no configures `VOICE_HOST` y listo; el plugin queda
cargado pero nadie va a poder conectarse a la voz desde afuera. En Bedrock no
hay voz por proximidad: el mod no existe para esa edición.

---

## Seguridad

- `online-mode=false` significa que **cualquiera puede escribir tu nombre**. Por
  eso está AuthMe: sin `/login` no podés moverte, romper ni usar comandos.
- No des OP a cualquiera. Para rangos usá LuckPerms.
- No pongas contraseñas, tokens ni datos privados en `server.properties` ni en
  archivos que se commitean.
- El Release `backup` es público en un repo público. Usá `BACKUP_PASSPHRASE`.
- El link/túnel de playit es público: cualquiera que lo tenga puede intentar
  entrar. AuthMe + whitelist (si la activás) ayudan.
- Si el servidor es solo para premium, cambiá a `online-mode=true` y quitá
  AuthMe; es más seguro y más simple.

---

## Problemas comunes

**"Falta PLAYIT_SECRET"**
Agregá el secreto en Settings > Secrets and variables > Actions. No lo pongas en
el YAML.

**playit no conecta**
- Revisá que el secret sea el del agente correcto.
- Revisá que el túnel esté asignado a ese agente y apunte a `127.0.0.1:25565`.
- Algunos IPs de datacenter pueden estar bloqueadas por playit. Probá de nuevo o
  usá otra red/túnel.
- Mirá `playit.log` en el artifact de logs si el run falla.

**"Outdated client" o no puedo entrar**
El servidor es 1.20.6; ViaVersion 5.13.0 deja entrar clientes hasta 26.4. Si tu
cliente es más nuevo, actualizá ViaVersion en `plugins.tsv`. Si no, probá con un
cliente 1.20.6.

**Me quedo trabado y no puedo hacer nada**
No iniciaste sesión en AuthMe. Escribí `/login <clave>`. Si es tu primera vez,
`/register <clave> <clave>`.

**No soy OP**
Configurá `OP_USERNAME` con tu nombre exacto y volvé a correr. El workflow agrega
tu UUID offline a `ops.json` sin borrar los OPs que ya estaban.

**No veo el spawn, las minas o las barreras**
El primer arranque no terminó de ejecutar `scripts/prison-setup.txt` o el mundo
restaurado no tenía el marcador. Revisá en el log el mensaje `[OP Prison] Spawn y
minas listos`. Si no aparece, esperá a `Done (` y verificá que exista
`world/.prison-initialized`; podés forzar el setup borrando ese archivo del
backup/mundo y reiniciando.

**No puedo usar `/warp a` o no aparece ninguna mina en `/warp`**
Primero reclamá el rango A con `/rankups` (clic en A) o `/rankups auto`. El rango
A es gratis y otorga `essentials.warps.a`. Si el menú de rangos no abre o no
sube, revisá que VaultUnlocked y zMRankup estén cargados y que el archivo
`zMRankup/systems/rankups.yml` no tenga errores de YAML.

**No puedo vender un ítem en `/shop`**
El ítem no está en `EconomyShopGUI/shops/Vender.yml` o no coincide con el drop
real (por ejemplo, romper `iron_ore` sin Toque de Seda da `raw_iron`, no
`iron_ore`). Agregá el material/drop que corresponda en `Vender.yml` y recargá con
`/sreload`. Si querés cambiar precios, editá `sell`.

**El backup no existe o el run falla en "Restaurar backup"**
El primer run crea el Release `backup`. Si el repo no tiene permisos de escritura,
falla. Revisá Settings > Actions > General > Workflow permissions.

**"El backup está cifrado" y no tengo la frase**
Sin `BACKUP_PASSPHRASE` no se puede descifrar. Si la perdiste, borrá el Release
`backup` (perdés el mundo) y arrancá de cero.

**El backup tarda mucho / el job se corta**
Bajá `STOP_AFTER_SECONDS` en el workflow (por ejemplo a `17100` = 4h45) para dejar
más margen. También podés reducir el mundo o limpiar dimensiones viejas.

**Un plugin rompe el arranque**
Mirá el artifact `logs-<run_id>` en el run fallido o el `console.log`. Para
descartar el último cambio, probá con el backup anterior o sacá el plugin de
`scripts/plugins.tsv` y volvé a correr sin restaurar configs nuevas.

---

## Actualizar versiones

- **Paper**: en `.github/workflows/minecraft.yml`, cambiá `MC_VERSION`,
  `PAPER_BUILD` y `PAPER_SHA256`. El SHA y la URL salen de
  `https://fill.papermc.io/v3/projects/paper/versions/<version>/builds/latest`.
- **Plugins**: editá `scripts/plugins.tsv` con la nueva versión, el nombre del
  archivo y la URL. Probá el run y mirá el log.
- **Java**: si pasás a Paper 26.x, probablemente necesites Java 25 (cambiá
  `java-version` en `setup-java`).
- **Plugins propios**: `custom-plugins/*.jar`.

---

## Alternativas más estables

GitHub Actions sirve para probar, pero no está pensado para un servidor 24/7.
Opciones gratis o baratas:

- **Oracle Cloud Free Tier**: ARM Ampere, hasta 4 OCPU y 24 GB de RAM gratis
  (sujeto a disponibilidad). Es la opción gratuita más usada para Minecraft.
- **Un VPS**: Hetzner, Contabo, OVH, etc. Por unos pocos dólares al mes tenés
  IP fija, disco y el servidor siempre encendido.
- **Fly.io / Railway**: cómodos para contenedores, pero revisá límites de TCP/UDP
  y de volumen persistente.
- **Una PC propia + playit.gg**: si la dejás encendida, no dependés de Actions.

---

## Aviso

Este proyecto usa la EULA de Minecraft (el workflow escribe `eula=true`). Al
ejecutarlo aceptás la EULA. No está afiliado a Mojang, Microsoft, GitHub ni
playit.gg.

Usalo bajo tu responsabilidad. GitHub puede limitar o suspender cuentas que usan
Actions para hosting continuo; para un servidor serio, movelo a un VPS o a
Oracle Cloud.
