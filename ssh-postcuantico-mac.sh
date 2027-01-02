#!/bin/zsh
# ssh-postcuantico-mac.sh, versión 3.1.1 (2 de enero de 2027)
#
# QUÉ HACE
#   Revisa cómo protege tu Mac las conexiones SSH: las que usan, por ejemplo, git
#   con GitHub o el acceso a un NAS. Si se puede mejorar, te propone un cambio y
#   te pide permiso antes de hacerlo. También revisa tus claves SSH.
#
#   El script se fija en el "intercambio de claves". Es el momento en que tu Mac y
#   el servidor acuerdan la clave secreta de la conexión. Hay dos tipos de método:
#   - No post-cuántico (también llamado clásico): no hay ningún ataque publicado,
#     pero en diciembre de 2026 la NSA recomendó dejar de usarlos cuanto antes.
#   - Post-cuántico: combina uno de los de siempre con otro diseñado para resistir
#     a los futuros ordenadores cuánticos. Si uno de los dos fallara, el otro
#     sigue protegiendo.
#   Tu Mac ofrece una lista de métodos en orden. El servidor elige el primero de
#   la lista que también admite. Por eso importa cuál va primero.
#
#   En algunos Mac, un ajuste de Apple (/etc/ssh/crypto.conf) pone primero un
#   método no post-cuántico. Ocurre, por ejemplo, en Mac que vienen de fábrica con
#   macOS 26. Algunos Mac antiguos que se han ido actualizando no tienen ese
#   ajuste. Ejecuta --comprobar para ver tu caso. La mejora son unas líneas al
#   final de tu ~/.ssh/config: post-cuánticos primero y cifrado AES-256-GCM
#   primero.
#
# CÓMO SE USA (en Terminal, en la carpeta del script)
#   zsh ssh-postcuantico-mac.sh
#       Modo guiado. Revisa el Mac. Si se puede mejorar, propone el cambio y pide
#       permiso.
#   zsh ssh-postcuantico-mac.sh --comprobar
#       Solo lectura. Dice cómo está el Mac y qué hacer después.
#       También explica cada comprobación y dice los cambios que ha hecho.
#       Otras formas de verlo, también de solo lectura:
#       --resumen  sin la explicación: cada control en una línea
#       --pasos    todos los pasos completos, con sus comandos
#       --breve    seis líneas
#       --json     resultado estructurado, para automatizar
#   zsh ssh-postcuantico-mac.sh --servidores
#       Comprueba cada servidor que escribas y muestra una tabla: estado, método
#       (KEX), clave del servidor (HOST-KEY), mejor tipo de clave tuya que acepta
#       (AUTH-KEY) y una nota. Pulsa Intro sin escribir nada para terminar. No
#       cambia nada.
#   zsh ssh-postcuantico-mac.sh --servidores lista.txt
#       Igual, con una lista. Una línea por servidor: "nombre dirección [puerto]".
#       Si escribes solo la dirección, la dirección aparece en el resultado. Las
#       líneas que empiezan por # no se leen.
#   zsh ssh-postcuantico-mac.sh --claves
#       Para cada bloque Host de tu ~/.ssh/config: qué clave usa ssh y, si hay que
#       cambiarla, qué tipo de clave acepta el servidor. Solo se conecta a esos
#       servidores, sin autenticación. No cambia nada.
#   zsh ssh-postcuantico-mac.sh --deshacer
#       Quita la línea que añadió este script. Pide permiso antes.
#   zsh ssh-postcuantico-mac.sh --actualizaciones
#       Pregunta a Apple si hay actualizaciones de macOS pendientes. Necesita
#       Internet y puede tardar hasta 90 segundos. No instala nada.
#   zsh ssh-postcuantico-mac.sh --ayuda
#       Muestra esta ayuda.
#   Informe: cada vez que ejecutas el script, guarda la salida en un fichero de
#   texto con la versión, el día y la hora, en ~/Library/Logs/ssh-postcuantico
#   (solo lo puede leer tu usuario). Para no guardarlo, añade --sin-informe.
#   Idioma: el script usa el idioma de macOS. Para elegir otro, añade --lang es o
#   --lang en al principio (por ejemplo: zsh ssh-postcuantico-mac.sh --lang en
#   --comprobar).
#
# QUÉ SIGNIFICA EL RESULTADO
#   ESTADO ACTUAL: lo más urgente, cuántas cosas hay y si estás protegido frente a
#   ordenadores cuánticos. Debajo, cada control en su grupo; lo que hay
#   que arreglar, al final:
#     FAIL  Grave: corrígelo ya.
#     WARN  Conviene mejorarlo.
#     SKIP  Sin comprobar: el script no ha podido leerlo. Nunca cuenta como bueno.
#     OK    Correcto.
#     EXT   Depende de otros (el sistema o tus servidores). No tienes que hacer
#           nada.
#     INFO  Información.
#   SIGUIENTES PASOS: qué hacer, en orden. El primero sale completo; los demás,
#   con --pasos.
#   Código de salida: 0 nada que hacer; 1 cosas que mejorar; 2 problemas graves; 3
#   error, o algo sin comprobar.
#   Criterio: el más estricto de la NSA, NIST y ENISA. NIST (30 de diciembre de
#   2026) desaconseja ya las claves Ed25519 y P-256 y las retira al acabar 2027:
#   salen WARN, y FAIL desde 2028. P-384, P-521 y RSA, desaconsejadas desde 2029
#   (WARN) y retiradas desde 2033 (FAIL; NIST lo da como previsto).
#   sntrup761 es post-cuántico, pero no es un estándar de NIST; ML-KEM, sí.
#
# QUÉ SIGNIFICA CADA PASO
#   1. Mac: versión de macOS, programas ssh y métodos post-cuánticos que admite
#      cada uno. Si hay varios ssh (por ejemplo, uno de Homebrew), se revisan
#      todos, porque todos leen tu ~/.ssh/config. OpenSSH admite
#      sntrup761x25519-sha512 desde la versión 9.0 y mlkem768x25519-sha256 desde
#      la 9.9. El script no juzga si una versión es "la última": Apple puede
#      corregir fallos sin cambiar el número de versión. Para saber si tu Mac está
#      al día, usa --actualizaciones.
#   2. Primer método: el intercambio de claves que tu Mac ofrece primero a los
#      servidores. Es el resultado que importa. Debajo, el primer cifrado: lo
#      mejor es AES-256-GCM. La mejora pone primero el post-cuántico más fuerte
#      que admite tu ssh (ML-KEM-1024 con P-384 si lo tiene) y AES-256-GCM.
#      Criterio: el más estricto de la NSA y de ENISA.
#   3. Por qué: las dos cosas que deciden el orden. Primero, el ajuste de Apple
#      (si existe, qué pide y si ssh lo usa). Después, las líneas de tu
#      ~/.ssh/config, que ssh lee antes. "Manual" significa que la línea no la
#      puso este script. "Sin efecto" significa que otra línea anterior manda. Al
#      final, cuál sería el primer método sin tu ~/.ssh/config.
#   4. Claves SSH: una tabla con cada clave de ~/.ssh: su tipo, qué hacer con
#      ella y para qué la usas (los servidores de ~/.ssh/config y la firma de
#      git). Sustituir: cámbiala por una ECDSA P-384. Retirar: no la usas.
#      Revisar: ssh la prueba en cualquier servidor; mira si la usas. Los
#      siguientes pasos dan los comandos. El script no crea ni cambia
#      claves.
#      Al final, si tu configuración obliga a algoritmos antiguos (firma RSA con
#      SHA-1 o solo intercambios antiguos), en general o en un bloque Host. GitHub
#      los rechaza desde el 13 de enero de 2027.
#      Después, otros ajustes de seguridad: bloques Host cuya línea
#      KexAlgorithms deja fuera los post-cuánticos, que ssh compruebe la clave del
#      servidor, que no reenvíe el agente ni X11 a todos los servidores, los
#      permisos de ~/.ssh, las claves privadas sin contraseña o con el formato
#      antiguo, y si este Mac acepta conexiones SSH (Sesión remota). Nunca muestra
#      ni guarda el contenido de una clave privada.
#   5. Historial (solo con --comprobar): cada cambio que este script hizo con tu
#      permiso (aplicar o deshacer la mejora), con el primer método antes y
#      después, y la copia que guardó. Si después cambiaste ~/.ssh/config a mano
#      (o lo cambió otro programa), dice cuántas líneas.
#   Colores: en Terminal, OK en verde, WARN en amarillo, FAIL y ERR en rojo. El
#   texto dice lo mismo sin color. Sin color: NO_COLOR=1 delante del comando, o al
#   guardar la salida en un fichero.
#
# AJUSTES POR SERVIDOR
#   Si un servidor no admite métodos post-cuánticos (por ejemplo, un NAS con
#   OpenSSH antiguo) y acuerda una curva de 256 bits (curve25519-sha256 o
#   ecdh-sha2-nistp256), puedes pedirle una curva mayor, si la admite.
#   --servidores te dice si la admite. Añade un bloque así en ~/.ssh/config, por
#   encima de la línea de este script:
#       Host nas
#         HostName 192.168.1.11
#         KexAlgorithms ecdh-sha2-nistp521,ecdh-sha2-nistp384
#   Desde la versión 2.0, la línea de este script va al final del fichero, así que
#   los bloques Host que tengas antes funcionan. Con versiones anteriores, la
#   línea iba al principio y los bloques Host con KexAlgorithms no tenían efecto:
#   ejecuta --deshacer y después el modo guiado para moverla.
#
# CLAVES SSH
#   Clave post-cuántica: la mejor es ML-DSA-87 con P-384
#   (ssh-keygen -t mldsa87-p384), la que piden la NSA (CNSA 2.0) y ENISA.
#   Necesita OpenSSH 10.7 (28 de diciembre de 2026) en los dos lados.
#   Otra opción: ML-DSA-44 con Ed25519 (ssh-keygen -t mldsa44-ed25519)
#   necesita OpenSSH 10.6 en tu Mac y en el servidor. Las claves creadas con
#   versiones anteriores (de tipo ssh-mldsa44-ed25519@openssh.com) hay que
#   crearlas otra vez con la 10.6. Mientras el servidor no la acepte, una clave
#   ECDSA P-384 (ssh-keygen -t ecdsa -b 384) o RSA de 3072 bits o más sirve como
#   solución temporal. --claves te dice qué tipo acepta cada servidor de tu
#   ~/.ssh/config. No borres la clave antigua hasta que la nueva funcione.
#
# LISTA CERRADA DE MÉTODOS (FIPS)
#   Algunos Mac de empresa usan una lista cerrada de métodos, por ejemplo para
#   cumplir la norma FIPS 140. La mejora anularía esa lista para tu usuario. En
#   ese caso, el script te avisa y te pide que escribas ANULAR. Antes, consulta al
#   administrador.
#
# SEGURIDAD
#   - Sin tu permiso, el script no cambia nada. Con --comprobar, --servidores,
#     --claves y --actualizaciones, nunca.
#   - Solo cambia tu ~/.ssh/config. Antes guarda una copia en ~/.ssh. También
#     escribe el informe (ver "Informe").
#   - No toca tus claves, la lista de servidores conocidos ni los ficheros del
#     sistema. De tus claves públicas (*.pub) lee el tipo. De las privadas,
#     ssh-keygen solo comprueba si tienen contraseña, y el script lee su
#     primera línea (el formato). Nunca muestra ni guarda su contenido.
#   - No necesita la contraseña de administrador. No funciona con sudo.
#   - La salida no muestra tu usuario, direcciones IP ni rutas personales. Sí
#     muestra el nombre de los ficheros de tus claves públicas. Lo que escribes en
#     --servidores queda en la pantalla y en el informe: quita esas líneas antes
#     de compartir la salida o el informe.
#   - Al comprobar servidores, el script se conecta sin autenticación (con ssh y,
#     si la clave del servidor es RSA, con ssh-keyscan para saber su tamaño): no
#     se inicia sesión y no se envía ninguna contraseña ni clave. No lee ni cambia
#     tu lista de servidores conocidos. No usa ProxyJump ni ProxyCommand: los
#     servidores que los necesitan salen como "sin conexión".
#   - Solo --servidores, --claves y --actualizaciones usan la red. El resto
#     funciona sin Internet.
#
# LICENCIA
#   MIT. Copyright (c) 2026 Luis Grañana (luisgranana). Código y documentación:
#   https://github.com/luisgranana/ssh-postcuantico-mac

# ==== ENGLISH HELP ====
# ssh-postcuantico-mac.sh, version 3.1.1 (2 January 2027)
#
# WHAT IT DOES
#   Checks how your Mac protects SSH connections: those used, for example, by git
#   with GitHub or to reach a NAS. If it can be improved, it proposes a change and
#   asks for your permission before making it. It also checks your SSH keys.
#
#   The script looks at the "key exchange": the moment when your Mac and the
#   server agree on the secret key of the connection. There are two kinds of
#   method:
#   - Not post-quantum (also called classical): no attack has been published, but
#     in December 2026 the NSA recommended moving away from them as soon as
#     possible.
#   - Post-quantum: combines a traditional method with one designed to resist
#     future quantum computers. If one of the two failed, the other one still
#     protects you.
#   Your Mac offers a list of methods in order. The server picks the first one on
#   the list that it also supports. That is why the first one matters.
#
#   On some Macs, an Apple setting (/etc/ssh/crypto.conf) puts a method that is
#   not post-quantum first. This happens, for example, on Macs that shipped with
#   macOS 26. Some older Macs that were upgraded over time do not have that
#   setting. Run --check to see your case. The improvement is a few lines at the
#   end of ~/.ssh/config: post-quantum methods first and the AES-256-GCM cipher
#   first.
#
# HOW TO USE IT (in Terminal, in the script's folder)
#   zsh ssh-postcuantico-mac.sh
#       Guided mode. Checks the Mac. If it can be improved, proposes the change
#       and asks.
#   zsh ssh-postcuantico-mac.sh --check
#       Read only. Says how the Mac is and what to do next.
#       It also explains each check and tells you the changes that it made.
#       Other ways to see it, also read only:
#       --summary      without the explanation: each control in one line
#       --remediation  all the steps in full, with their commands
#       --short        six lines
#       --json         structured result, for automation
#   zsh ssh-postcuantico-mac.sh --servers
#       Checks each server you type and shows a table: status, method (KEX),
#       server key (HOST-KEY), best type of your keys that it accepts (AUTH-KEY)
#       and a note. Press Return without typing anything to finish. Changes
#       nothing.
#   zsh ssh-postcuantico-mac.sh --servers list.txt
#       The same, with a list. One line per server: "name address [port]". If you
#       write only the address, the address appears in the result. Lines that
#       start with # are ignored.
#   zsh ssh-postcuantico-mac.sh --keys
#       For each Host block of your ~/.ssh/config: which key ssh uses and, if it
#       must be replaced, which key type the server accepts. It connects only to
#       those servers, without authentication. Changes nothing.
#   zsh ssh-postcuantico-mac.sh --undo
#       Removes the line that this script added. Asks first.
#   zsh ssh-postcuantico-mac.sh --updates
#       Asks Apple whether there are pending macOS updates. Needs the Internet and
#       can take up to 90 seconds. Installs nothing.
#   zsh ssh-postcuantico-mac.sh --help
#       Shows this help.
#   Report: each time you run the script, it saves the output in a text file
#   with the version, the date and the time, in ~/Library/Logs/ssh-postcuantico
#   (only your user can read it). To not save it, add --no-report.
#   Language: the script uses the macOS language. To choose another one, add
#   --lang en or --lang es first (for example:
#   zsh ssh-postcuantico-mac.sh --lang en --check). The Spanish option names
#   (--comprobar, --servidores, --claves, --deshacer, --actualizaciones, --ayuda)
#   also work.
#
# WHAT THE RESULT MEANS
#   CURRENT STATE: the most urgent thing, how many things there are and whether
#   you are protected against quantum computers. Below, each control in its group;
#   what you must repair is at the end:
#     FAIL  Serious: fix it now.
#     WARN  You should improve it.
#     SKIP  Not checked: the script could not read it. It never counts as good.
#     OK    Good.
#     EXT   Depends on others (the system or your servers). You do not have to do
#           anything.
#     INFO  Information.
#   NEXT STEPS: what to do, in order. The first one is shown in full; the others,
#   with --remediation.
#   Exit code: 0 nothing to do; 1 things to improve; 2 serious problems; 3 error,
#   or something not checked.
#   Criterion: the stricter of the NSA, NIST and ENISA. NIST (30 December 2026)
#   already advises against Ed25519 and P-256 keys and withdraws them at the end
#   of 2027: they are WARN, and FAIL from 2028. P-384, P-521 and RSA, advised
#   against from 2029 (WARN) and withdrawn from 2033 (FAIL; NIST says planned).
#   sntrup761 is post-quantum, but not a NIST standard; ML-KEM is.
#
# WHAT EACH STEP MEANS
#   1. Mac: macOS version, ssh programs and the post-quantum methods each one
#      supports. If there are several ssh programs (for example, one from
#      Homebrew), all of them are checked, because all of them read your
#      ~/.ssh/config. OpenSSH supports sntrup761x25519-sha512 since version 9.0
#      and mlkem768x25519-sha256 since 9.9. The script does not judge whether a
#      version is "the latest": Apple can fix bugs without changing the version
#      number. To know whether your Mac is up to date, use --updates.
#   2. First method: the key exchange your Mac offers first to servers. This is
#      the result that matters. Below it, the first cipher: the best one is
#      AES-256-GCM. The improvement puts first the strongest post-quantum method
#      that your ssh supports (ML-KEM-1024 with P-384 if it has it) and
#      AES-256-GCM. Criterion: the stricter of the NSA and ENISA.
#   3. Why: the two things that decide the order. First, the Apple setting
#      (whether it exists, what it asks for and whether ssh uses it). Then, the
#      lines of your ~/.ssh/config, which ssh reads first. "Manual" means that
#      this script did not add the line. "No effect" means that an earlier line
#      wins. At the end, which would be the first method without your
#      ~/.ssh/config.
#   4. SSH keys: a table with each key in ~/.ssh: its type, what to do with it
#      and what you use it for (the servers of ~/.ssh/config and git signing).
#      Replace: change it for an ECDSA P-384 key. Retire: you do not use it.
#      Check: ssh tries it on any server; see if you use it. The result gives
#      the steps, with the commands. The script creates and changes no keys.
#      At the end, if your configuration forces old algorithms (RSA signing with
#      SHA-1 or only old key exchanges), in general or in a Host block. GitHub
#      rejects them from 13 January 2027.
#      Then, other security settings: Host blocks whose KexAlgorithms line
#      leaves out post-quantum methods, that ssh checks the server key, that it
#      does not forward the agent or X11 to all servers, the permissions of
#      ~/.ssh, the private keys without a passphrase or in the old format, and
#      if this Mac accepts SSH connections (Remote Login). It never shows or saves
#      the content of a private key.
#   5. History (only with --check): each change that this script made with your
#      permission (apply or undo the improvement), with the first method before
#      and after, and the copy that it saved. If you then changed ~/.ssh/config
#      by hand (or another program changed it), it says how many lines.
#   Colors: in Terminal, OK in green, WARN in yellow, FAIL and ERR in red. The
#   text says the same without color. No color: NO_COLOR=1 before the command, or
#   when you save the output to a file.
#
# PER-SERVER SETTINGS
#   If a server does not support post-quantum methods (for example, a NAS with an
#   old OpenSSH) and agrees on a 256-bit curve (curve25519-sha256 or
#   ecdh-sha2-nistp256), you can ask it for a larger curve, if it supports one.
#   --servers tells you whether it does. Add a block like this to ~/.ssh/config,
#   above this script's line:
#       Host nas
#         HostName 192.168.1.11
#         KexAlgorithms ecdh-sha2-nistp521,ecdh-sha2-nistp384
#   Since version 2.0, this script's line goes at the end of the file, so the Host
#   blocks before it work. In earlier versions, the line went at the beginning and
#   Host blocks with KexAlgorithms had no effect: run --undo and then guided mode
#   to move it.
#
# SSH KEYS
#   Post-quantum key: the best one is ML-DSA-87 with P-384
#   (ssh-keygen -t mldsa87-p384), the one that the NSA (CNSA 2.0) and ENISA ask
#   for. It needs OpenSSH 10.7 (28 December 2026) on both sides.
#   Another option: ML-DSA-44 with Ed25519 (ssh-keygen -t mldsa44-ed25519) needs
#   OpenSSH 10.6 on your Mac and on the server. Keys made with earlier versions
#   (type ssh-mldsa44-ed25519@openssh.com) must be created again with 10.6.
#   Until the server accepts it, an ECDSA P-384 key (ssh-keygen -t ecdsa -b 384)
#   or an RSA key of 3072 bits or more works as a temporary solution. --keys
#   tells you which type each server of your ~/.ssh/config accepts. Do not
#   delete the old key until the new one works.
#
# CLOSED LIST OF METHODS (FIPS)
#   Some company Macs use a closed list of methods, for example to comply with
#   FIPS 140. The improvement would override that list for your user. In that
#   case, the script warns you and asks you to type OVERRIDE. Ask the
#   administrator first.
#
# SAFETY
#   - Without your permission, the script changes nothing. With --check,
#     --servers, --keys and --updates, never.
#   - It only changes your ~/.ssh/config. It saves a copy in ~/.ssh first. It
#     also writes the report (see "Report").
#   - It does not touch your keys, the list of known hosts or system files. Of
#     your public keys (*.pub), it reads the type. Of the private keys,
#     ssh-keygen only checks if they have a passphrase, and the script reads
#     their first line (the format). It never shows or saves their content.
#   - It does not need the administrator password. It does not work with sudo.
#   - The output does not show your user name, IP addresses or personal paths. It
#     does show the file names of your public keys. What you type in --servers
#     stays on the screen and in the report: remove those lines before you share
#     the output or the report.
#   - When checking servers, the script connects without authentication (with ssh
#     and, if the server key is RSA, with ssh-keyscan to know its size): no
#     session starts and no password or key is sent. It does not read or change
#     your list of known hosts. It does not use ProxyJump or ProxyCommand: servers
#     that need them show as "no connection".
#   - Only --servers, --keys and --updates use the network. The rest works without
#     Internet.
#
# LICENSE
#   MIT. Copyright (c) 2026 Luis Grañana (luisgranana). Code and documentation:
#   https://github.com/luisgranana/ssh-postcuantico-mac

# --- Notas técnicas (no salen en la ayuda) -------------------------------------------
# Escribe solo en: ~/.ssh/config, ~/.ssh/config.bak-postcuantico-* (copias), los informes
# en ~/Library/Logs/ssh-postcuantico y una carpeta temporal propia en $TMPDIR que se borra
# al salir.
# Códigos de salida. Al comprobar y en el modo guiado, según cómo queda el equipo: 0 nada
# que hacer; 1 hay cosas que mejorar; 2 hay problemas graves; 3 error, o algo sin comprobar.
# --deshacer: 0 hecho o nada que deshacer; 1 cancelado; 3 error.
# Las líneas se añaden al final, dentro de "Match all": así los bloques Host anteriores
# siguen mandando (ssh usa el primer valor que encuentra para cada opción).
# Textos de salida: reglas de ASD-STE100 adaptadas al español; en inglés, ASD-STE100.
# Herramientas: en macOS (BSD) las opciones van antes de los operandos; el patrón de grep y
# el guion de sed van con -e para que "--" se lea como fin de opciones.

emulate zsh
setopt no_unset pipe_fail

readonly SCRIPT=${0:A}
readonly VERSION='3.1.1'
readonly FECHA_VERSION='2027-01-02'   # fecha de publicación de esta versión (AAAA-MM-DD)
fecha_version() { printf '%s' "$FECHA_VERSION"; }

# Marcas que deja en ~/.ssh/config (no cambiar: así se reconocen instalaciones anteriores)
readonly MARCA='# ssh-postcuantico-mac: línea añadida por ssh-postcuantico-mac.sh (no borrar esta marca a mano)'
readonly MARCA_ANTIGUA='# ssh-pq-kex: línea añadida por ssh-pq-kex.sh (no borrar esta marca a mano)'
readonly MARCA_LINUX='# ssh-postcuantico-linux: línea añadida por ssh-postcuantico-linux.sh (no borrar esta marca a mano)'
readonly PREFIJO_BAK='config.bak-postcuantico-'
readonly PREFIJO_BAK_ANTIGUO='config.bak-pqkex-'
readonly ALG_MLKEM='mlkem768x25519-sha256'
readonly ALG_SNTRUP='sntrup761x25519-sha512'
readonly ALG_SNTRUP_OLD='sntrup761x25519-sha512@openssh.com'
# Orden de los post-cuánticos, del más fuerte al más débil. Criterio: el más estricto de
# la NSA y de ENISA. ML-KEM-1024 con P-384 primero (ENISA recomienda el ML-KEM más grande;
# la NSA pide evitar curvas de 256 bits). Siempre híbridos (ENISA lo exige). Solo se usan
# los que admiten todos los ssh del Mac.
readonly -a ORDEN_PQ=(mlkem1024nistp384-sha384 mlkem768x25519-sha256 mlkem768nistp256-sha256 sntrup761x25519-sha512 sntrup761x25519-sha512@openssh.com)
# Cifrado primero: AES-256-GCM (ENISA: AES-256 y GCM recomendados, ChaCha20 no está en su
# lista; CNSA 2.0 de la NSA: AES-256-GCM).
readonly ALG_CIFRADO='aes256-gcm@openssh.com'
readonly HOST_PRUEBA='comprobacion-postcuantico.invalid'   # nunca se conecta: solo para ssh -G

# ---------- idioma ----------

# --sin-informe (--no-report) puede ir en cualquier lugar: se quita antes de leer el resto.
typeset -g INFORME=1
{ typeset -a _resto=(); typeset _a
  for _a in "$@"; do
    case $_a in --sin-informe|--no-report) INFORME=0 ;; *) _resto+=("$_a") ;; esac
  done
  set -- "${_resto[@]}"; unset _resto _a; }

typeset -g IDIOMA=''
if [[ ${1:-} == --lang ]]; then
  case ${2:-} in
    es|en) IDIOMA=$2; shift 2 ;;
    *) print -u2 "ERROR: --lang es | --lang en"; exit 3 ;;
  esac
fi
# Idioma: 1) --lang; 2) LC_ALL o LC_MESSAGES, si alguien los ha puesto a propósito;
# 3) el idioma de macOS (Ajustes del Sistema > General > Idioma y región); 4) LANG.
# LANG va después porque Terminal lo pone según el formato de la región, no según el
# idioma de macOS (por ejemplo, en_US.UTF-8 en un Mac en español).
if [[ -z $IDIOMA ]]; then
  typeset _loc=${LC_ALL:-${LC_MESSAGES:-}}
  if [[ -z $_loc || $_loc == (C|POSIX)* ]] && [[ -x /usr/bin/defaults ]]; then
    _loc=$(/usr/bin/defaults read -g AppleLanguages 2>/dev/null | awk -F'"' 'NF>1{print $2; exit} /^ *[a-zA-Z]/{gsub(/[ ,]/,""); print; exit}')
  fi
  [[ -z $_loc ]] && _loc=${LANG:-}
  if [[ $_loc == es* ]]; then IDIOMA=es; else IDIOMA=en; fi
  unset _loc
fi
readonly IDIOMA

L() { if [[ $IDIOMA == en ]]; then print -r -- "$2"; else print -r -- "$1"; fi }   # L "español" "English"

# Opciones en español y en inglés; internamente se usan los nombres en español.
modo=${1:-guiado}; FORMATO=detalle
case $modo in
  --help|-h)        modo=--ayuda ;;
  --check)          modo=--comprobar ;;
  --detalle|--verbose)   modo=--comprobar; FORMATO=detalle ;;
  --resumen|--summary)   modo=--comprobar; FORMATO=resumen ;;
  --pasos|--remediation) modo=--comprobar; FORMATO=pasos ;;
  --breve|--short)  modo=--comprobar; FORMATO=breve ;;
  --json)           modo=--comprobar; FORMATO=json ;;
  --servers)        modo=--servidores ;;
  --keys)           modo=--claves ;;
  --undo)           modo=--deshacer ;;
  --updates)        modo=--actualizaciones ;;
esac

# ---------- salida ----------

typeset -g OPCION_TXT=''      # opción usada
typeset -g ESTADO=''          # estado final, en una frase
typeset -g QUE_CAMBIO=''      # cambios en el Mac
typeset -g SIGUIENTE=''       # siguiente paso (puede tener varias líneas)
typeset -gi SIN_FIN=0         # 1 = error o interrupción: no se dice "Siguiente paso: ninguno"
typeset -gi FIN_GUIADO=0      # 1 = al salir, tras el Resultado, van los pasos que quedan
typeset -g ETQ_ESTADO=$(L Estado Status)   # etiqueta de la línea de estado

# Escribe texto ajustado a 80 columnas. Las líneas siguientes llevan la sangría de la
# primera (más 2 si empieza por "- "). Los códigos de color no cuentan en el ancho.
envolver() {   # envolver prefijo sangría_siguiente texto
  setopt local_options extended_glob
  local pre=$1 cont=$2 t=$3 p linea largo lp tz
  local vis=${pre//$'\e'\[[0-9;]#m/}
  local -a w=() trozos
  local -i primera=1 pegado k
  largo=${#vis}; linea=$pre
  for p in ${(s: :)t}; do   # las listas largas de métodos se parten por las comas
    if (( ${#p} > 40 )) && [[ $p == *,* ]]; then
      trozos=("${(@s:,:)p}")
      for (( k = 1; k <= ${#trozos}; k++ )); do
        tz=${trozos[k]}; (( k < ${#trozos} )) && tz+=','
        if (( k == 1 )); then w+=("$tz"); else w+=($'\x01'"$tz"); fi
      done
    else w+=("$p"); fi
  done
  for p in $w; do
    pegado=0; [[ $p == $'\x01'* ]] && { pegado=1; p=${p#$'\x01'} }
    lp=${#${p//$'\e'\[[0-9;]#m/}}
    if (( ! primera && largo + 1 - pegado + lp > 80 )); then
      print -r -- "$linea"
      if (( pegado )); then linea="$cont  $p"; largo=$(( ${#cont} + 2 + lp )); else linea="$cont$p"; largo=$(( ${#cont} + lp )); fi
    elif (( primera )); then
      linea+=$p; largo=$(( largo + lp )); primera=0
    elif (( pegado )); then
      linea+=$p; largo=$(( largo + lp ))
    else
      linea+=" $p"; largo=$(( largo + 1 + lp ))
    fi
  done
  print -r -- "$linea"
}
di() {
  setopt local_options extended_glob
  local t="$*" sang resto
  if (( ${#${t//$'\e'\[[0-9;]#m/}} <= 80 )); then print -r -- "$t"; return 0; fi
  sang=${t%%[^ ]*}; resto=${t#$sang}
  if [[ $resto == '- '* ]]; then envolver "$sang- " "$sang  " "${resto#- }"
  else envolver "$sang" "$sang" "$resto"; fi
}
# Línea con estado: "OK   texto", con la etiqueta en color. Las siguientes, con sangría 5.
est() { envolver "$(color_est "$1" "${(r:4:)1}") " '     ' "$2" }
d2()     { di "$(L "$1" "$2")" }
# Colores: solo en Terminal (no al guardar o copiar la salida a un fichero), y no con
# NO_COLOR (https://no-color.org) ni con TERM=dumb. El texto dice lo mismo sin color.
typeset -g C_OK='' C_WARN='' C_FAIL='' C_NEG='' C_FIN=''
# En la ejecución que guarda el informe, la salida va por "tee": _SSHPQ_COLOR dice si la
# Terminal admite colores (el informe se guarda sin ellos).
if [[ ( -t 1 || ${_SSHPQ_COLOR:-} == 1 ) && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
  C_OK=$'\e[32m'; C_WARN=$'\e[33m'; C_FAIL=$'\e[31m'; C_NEG=$'\e[1m'; C_FIN=$'\e[0m'
fi
color_est() {   # color_est estado texto -> texto con el color del estado (OK, WARN, FAIL, ERR)
  local c=''
  case $1 in OK) c=$C_OK ;; WARN) c=$C_WARN ;; FAIL|ERR) c=$C_FAIL ;; esac
  print -rn -- "${c}$2${c:+$C_FIN}"
}
titulo() { print; print -r -- "${C_NEG}== $* ==${C_FIN}"; }

# Ajusta texto a 80 columnas. Las líneas siguientes mantienen la sangría (y la de "- ").
ajustar() {
  awk -v w=80 '{
    match($0, /^ *(- )?/); sang = substr($0, 1, RLENGTH); cont = sang; gsub(/-/, " ", cont)
    resto = substr($0, RLENGTH + 1); n = split(resto, p, / +/); linea = sang; largo = length(sang); vacia = 1
    for (i = 1; i <= n; i++) {
      if (!vacia && largo + 1 + length(p[i]) > w) { print linea; linea = cont p[i]; largo = length(cont) + length(p[i]); continue }
      if (vacia) { linea = linea p[i]; largo += length(p[i]); vacia = 0 } else { linea = linea " " p[i]; largo += 1 + length(p[i]) }
    }
    print linea }'
}

resultado() {
  [[ -n $OPCION_TXT && $FORMATO != json ]] || return 0
  print
  di "${C_NEG}== $(L Resultado Result) ==${C_FIN}"
  di "$(L 'Opción' 'Option'): $OPCION_TXT"
  if [[ -n $ESTADO ]]; then
    local c=''
    if [[ $ESTADO == post-cuántico* || $ESTADO == post-quantum* ]]; then c=$C_OK
    elif [[ $ESTADO == 'no post-cuántico'* || $ESTADO == 'not post-quantum'* ]]; then c=$C_WARN
    elif [[ $ESTADO == error* ]]; then c=$C_FAIL; fi
    di "$ETQ_ESTADO: ${c}$ESTADO${c:+$C_FIN}"
  fi
  di "$(L 'Cambios en el Mac' 'Changes on the Mac'): ${QUE_CAMBIO:-$(L ninguno. none.)}"
  local l
  for l in ${(f)SIGUIENTE}; do di "$l"; done
  if (( FIN_GUIADO )); then bloque_pasos primero
  elif [[ -z $SIGUIENTE ]] && (( ! SIN_FIN )); then di "$(L 'Siguiente paso: ninguno.' 'Next step: none.')"; fi
  return 0
}

# ---------- estado actual y siguientes pasos ----------
# Cada comprobación apunta aquí su resultado (control) y, si hay algo que hacer, su paso.
# Con eso se escriben los dos bloques de la salida: cómo está este Mac y qué hay que hacer.
# Esta parte es igual en los scripts de Mac y de Linux.
#   control tema estado etiqueta valor [frase]   OK, WARN, FAIL, SKIP, EXT (depende de
#                                                otros) o INFO; la frase explica el problema
#                                                (en INFO, es un comando opcional)
#   paso tema peso título texto                  peso: del 10 (lo más urgente) al 90
# El texto de un paso son líneas: texto, "1. ..." o comandos ("> ").
readonly SEP=$'\x1f'
CONTROLES=(); PASOS=()
control() { CONTROLES+=("$1$SEP$2$SEP$3$SEP$4$SEP${5:-}"); }
paso() { PASOS+=("$1$SEP$2$SEP$3$SEP$4"); }
campo() {   # campo número registro
  local n=$1 r=$2$SEP
  while (( n > 1 )); do r=${r#*"$SEP"}; n=$(( n - 1 )); done
  printf '%s' "${r%%"$SEP"*}"
}
quitar_tema() {   # quita los controles y los pasos de un tema
  local x; local -a c=() p=()
  for x in "${CONTROLES[@]}"; do [[ $(campo 1 "$x") == "$1" ]] || c+=("$x"); done
  for x in "${PASOS[@]}"; do [[ $(campo 1 "$x") == "$1" ]] || p+=("$x"); done
  CONTROLES=("${c[@]}"); PASOS=("${p[@]}")
}
contar() {   # contar estado
  local x n=0
  for x in "${CONTROLES[@]}"; do [[ $(campo 2 "$x") == "$1" ]] && n=$(( n + 1 )); done
  printf '%s' "$n"
}
ordenar_pasos() {   # por peso; con el mismo peso, en el orden en que se apuntaron
  local w x; local -a p=()
  for (( w = 10; w <= 90; w++ )); do
    for x in "${PASOS[@]}"; do [[ $(campo 2 "$x") == "$w" ]] && p+=("$x"); done
  done
  PASOS=("${p[@]}")
}

RES_COD=0; RES_TXT=''; RES_ID=''; N_FAIL=0; N_WARN=0; N_SKIP=0
evaluar() {   # resultado global y código de salida
  ordenar_pasos
  N_FAIL=$(contar FAIL); N_WARN=$(contar WARN); N_SKIP=$(contar SKIP)
  if (( N_FAIL )); then RES_COD=2; RES_ID=serious_problems; RES_TXT=$(L 'HAY PROBLEMAS GRAVES' 'SERIOUS PROBLEMS')
  elif (( N_WARN )); then RES_COD=1; RES_ID=improvements_needed; RES_TXT=$(L 'HAY COSAS QUE MEJORAR' 'IMPROVEMENTS NEEDED')
  elif (( N_SKIP )); then RES_COD=3; RES_ID=incomplete; RES_TXT=$(L INCOMPLETO INCOMPLETE)   # sin saberlo todo, no se dice que esté bien
  else RES_COD=0; RES_ID=ok; RES_TXT=$(L CORRECTO GOOD); fi
}

nombre_metodo() {   # nombre corto de un intercambio de claves
  case $1 in
    mlkem1024*) printf 'ML-KEM-1024' ;;
    mlkem768nistp256*) printf 'ML-KEM-768 (P-256)' ;;
    mlkem768*) printf 'ML-KEM-768' ;;
    sntrup761*) printf 'SNTRUP761' ;;
    *) printf '%s' "$1" ;;
  esac
}
ahora() { date '+%Y-%m-%d %H:%M %Z'; }   # siempre igual, con la zona horaria
num_paso() {   # num_paso tema: el número de su paso, si tiene
  local x k=0
  for x in "${PASOS[@]}"; do
    k=$(( k + 1 )); [[ $(campo 1 "$x") == "$1" ]] && { printf '%s' "$k"; return 0; }
  done
  [[ $1 == cifrado ]] && num_paso kex   # la mejora arregla las dos cosas en un paso
  return 0
}

cabecera_estado() {
  local sis="ssh-postcuantico-mac.sh $VERSION ($(fecha_version))"
  if (( ${#sis} + ${#1} + 3 <= 80 )); then di "$sis | $1"; else di "$sis"; di "$1"; fi
  if [[ $modo == guiado ]]; then di "$(ahora) | $(L 'Pide permiso antes de cambiar nada' 'It asks before changing anything')"
  else di "$(ahora) | $(L 'Solo lectura' 'Read only')"; fi
}
recuento() {   # "1 grave, 2 por mejorar, 9 correctas": solo lo que hay
  local n r=''
  if (( N_FAIL == 1 )); then r="1 $(L grave serious)"; elif (( N_FAIL )); then r="$N_FAIL $(L graves serious)"; fi
  (( N_WARN )) && r="${r:+$r, }$N_WARN $(L 'por mejorar' 'to improve')"
  (( N_SKIP )) && r="${r:+$r, }$N_SKIP $(L 'sin comprobar' 'not checked')"
  n=$(contar OK)
  if (( n == 1 )); then r="${r:+$r, }1 $(L correcta good)"; elif (( n )); then r="${r:+$r, }$n $(L correctas good)"; fi
  printf '%s' "$r"
}
bloque_estado() {   # el estado con su recuento, lo más urgente y lo post-cuántico
  local x p tema='' frase='' peor=WARN t='' r='' pq=''
  t="$(L 'ESTADO ACTUAL' 'CURRENT STATE'): $RES_TXT"; r=$(recuento)
  # Si no cabe en 80 columnas, el recuento va en la línea siguiente.
  if [[ -z $r ]]; then titulo "$t"
  elif (( ${#t} + ${#r} + 9 <= 80 )); then titulo "$t ($r)"
  else titulo "$t"; di "$r."; fi
  # La frase es la del primer paso; si hay algo grave, la del primer paso de algo grave.
  (( N_FAIL )) && peor=FAIL
  for p in "${PASOS[@]}"; do
    tema=$(campo 1 "$p")
    for x in "${CONTROLES[@]}"; do
      [[ -z $frase && $(campo 1 "$x") == "$tema" && $(campo 2 "$x") == "$peor" ]] && frase=$(campo 5 "$x")
    done
  done
  [[ -n $frase ]] && di "$frase"
  (( N_FAIL + N_WARN + N_SKIP )) || di "$(L 'No tienes que hacer nada.' 'You do not have to do anything.')"
  if (( ! ESTADO_OK )); then pq=$(L 'no, ssh empieza por un método que no la tiene.' 'no, ssh starts with a method that does not have it.')
  elif [[ -n $SIN_PQ_TXT ]]; then pq=$(L "sí, salvo en $SIN_PQ_TXT." "yes, except on $SIN_PQ_TXT.")
  else pq=$(L 'sí, con los servidores que la admitan.' 'yes, with the servers that support it.'); fi
  di "$(L 'Protección frente a ordenadores cuánticos:' 'Protection against quantum computers:') $pq"
}
grupo() {   # grupo estado título: los controles con ese estado, si hay
  local n x e etq v k
  n=$(contar "$1"); (( n )) || return 0
  printf '\n%s (%s)\n' "$2" "$n"
  for x in "${CONTROLES[@]}"; do
    e=$(campo 2 "$x"); [[ $e == "$1" ]] || continue
    etq=$(campo 3 "$x"); v=$(campo 4 "$x")
    if [[ $e == FAIL || $e == WARN ]]; then   # dónde está su solución
      k=$(num_paso "$(campo 1 "$x")"); [[ -n $k ]] && v="$v ($(L paso step)"$'\x1e'"$k)"
    fi
    envolver "$(color_est "$e" "$(printf '%s%*s' "$e" $(( 5 - ${#e} )) '')") $etq$(printf '%*s' $(( 19 - ${#etq} )) '')" '                         ' "$v" | tr '\036' ' '   # "(paso 1)" no se parte
    [[ $e == INFO && -n $(campo 5 "$x") ]] && printf '         %s\n' "$(campo 5 "$x")"
  done
  return 0
}
grupos() {   # lo que hay que arreglar va al final, junto a los siguientes pasos
  grupo OK "$(L Correcto Good)"
  grupo EXT "$(L 'Depende de otros: no tienes que hacer nada' 'Depends on others: you do not have to do anything')"
  grupo INFO "$(L Información Information)"
  grupo SKIP "$(L 'Sin comprobar' 'Not checked')"
  grupo WARN "$(L 'Conviene mejorarlo' 'You should improve it')"
  grupo FAIL "$(L 'Grave: corrígelo ya' 'Serious: fix it now')"
}
grupos_mal() {   # después de la explicación: solo lo que hay que arreglar, junto a los pasos
  grupo SKIP "$(L 'Sin comprobar' 'Not checked')"
  grupo WARN "$(L 'Conviene mejorarlo' 'You should improve it')"
  grupo FAIL "$(L 'Grave: corrígelo ya' 'Serious: fix it now')"
}
texto_paso() {   # las líneas de un paso; los comandos no se parten
  local l
  while IFS= read -r l; do
    case $l in
      '') ;;
      '> '*) printf '         %s\n' "${l#> }" ;;
      [0-9]'. '*) envolver '   ' '      ' "$l" ;;
      *) envolver '   ' '   ' "$l" ;;
    esac
  done <<< "$1"
}
bloque_pasos() {   # bloque_pasos primero|todos|ninguno: qué pasos salen completos
  local x k=0 n=${#PASOS[@]}
  if (( n == 0 && N_SKIP )); then
    titulo "$(L 'SIGUIENTES PASOS (1)' 'NEXT STEPS (1)')"
    di "$(L 'Paso 1: Mira por qué hay controles sin comprobar.' 'Step 1: See why some controls were not checked.')"
    if [[ $FORMATO == detalle ]]; then di "$(L 'El motivo está en la explicación de arriba.' 'The reason is in the explanation above.')"
    else printf '         %s\n' "zsh ${SCRIPT:t} $(L --detalle --verbose)"; fi
    return 0
  elif (( n == 0 )); then
    titulo "$(L 'SIGUIENTES PASOS: ninguno' 'NEXT STEPS: none')"
    di "$(L 'Repite la comprobación cuando actualices el sistema o cambies ~/.ssh/config.' 'Run the check again when you update the system or change ~/.ssh/config.')"
    return 0
  fi
  titulo "$(L 'SIGUIENTES PASOS' 'NEXT STEPS') ($n)"
  for x in "${PASOS[@]}"; do
    k=$(( k + 1 ))
    (( k > 1 )) && [[ $1 == todos || ( $1 == primero && $k == 2 ) ]] && printf '\n'
    envolver "$(L Paso Step) $k: " '   ' "$(campo 3 "$x")"
    if [[ $1 == todos || ( $1 == primero && $k == 1 ) ]]; then texto_paso "$(campo 4 "$x")"; fi
  done
  printf '\n'
  if [[ $1 == ninguno || ( $1 == primero && $n != 1 ) ]]; then
    di "$(L 'Para ver todos los pasos completos:' 'To see all the steps in full:')"
    printf '   %s\n' "zsh ${SCRIPT:t} $(L --pasos --remediation)"
  fi
  [[ $1 != ninguno ]] && di "$(L 'Al terminar, ejecuta otra vez este script para comprobarlo.' 'When you finish, run this script again to check it.')"
  return 0
}
salida_breve() {   # seis líneas o menos: solo los nombres de los controles
  local e x l sig=''
  di "ssh-postcuantico-mac.sh $VERSION | $RES_TXT"
  for e in FAIL WARN SKIP OK; do
    l=''
    for x in "${CONTROLES[@]}"; do [[ $(campo 2 "$x") == "$e" ]] && l="${l:+$l | }$(campo 3 "$x")"; done
    [[ -n $l ]] && envolver "$(color_est "$e" "$e"): " '  ' "$l"
  done
  for x in "${PASOS[@]}"; do sig=$(campo 3 "$x"); break; done
  if [[ -z $sig ]]; then
    if (( N_SKIP )); then sig=$(L 'mira por qué hay controles sin comprobar (--detalle).' 'see why some controls were not checked (--verbose).')
    else sig=$(L 'nada que hacer.' 'nothing to do.'); fi
  fi
  envolver "$(L 'SIGUIENTE: ' 'NEXT: ')" '  ' "$sig"
}
json_txt() {   # json_txt texto -> cadena JSON entre comillas
  # Sin awk: el de macOS falla con las tildes si se mira el texto carácter a carácter.
  local s=$1 b='\' c='"'
  s=${s//"$b"/"$b$b"}; s=${s//"$c"/"$b$c"}
  s=${s//$'\n'/"${b}n"}; s=${s//$'\t'/"${b}t"}; s=${s//[[:cntrl:]]/}
  printf '"%s"' "$s"
}
salida_json() {
  local e x s='' k z
  z=$(date '+%z')   # +0100 -> +01:00
  printf '{\n  "tool": %s,\n  "version": %s,\n  "version_date": %s,\n' "$(json_txt "ssh-postcuantico-mac.sh")" "$(json_txt "$VERSION")" "$(json_txt "$FECHA_VERSION")"
  printf '  "date": %s,\n  "read_only": true,\n  "language": %s,\n' "$(json_txt "$(date '+%Y-%m-%dT%H:%M')${z%??}:${z#???}")" "$(json_txt "$IDIOMA")"
  printf '  "profile": "NSA CNSA 2.0 / NIST / ENISA (stricter)",\n  "result": %s,\n  "exit_code": %s,\n  "counts": {' "$(json_txt "$RES_ID")" "$RES_COD"
  for e in OK WARN FAIL SKIP EXT INFO; do printf '%s"%s": %s' "$s" "$e" "$(contar "$e")"; s=', '; done
  printf '},\n  "controls": ['; s=''
  for x in "${CONTROLES[@]}"; do
    k=''; [[ $(campo 2 "$x") == FAIL || $(campo 2 "$x") == WARN ]] && k=$(num_paso "$(campo 1 "$x")")
    printf '%s\n    {"topic": %s, "state": %s, "label": %s, "value": %s, "step": %s}' "$s" "$(json_txt "$(campo 1 "$x")")" "$(json_txt "$(campo 2 "$x")")" "$(json_txt "$(campo 3 "$x")")" "$(json_txt "$(campo 4 "$x")")" "${k:-null}"; s=,
  done
  printf '\n  ],\n  "key_calendar": ['; s=''
  for x in "${CAL[@]}"; do
    cal_fechas "${x#*"|"}" || continue
    printf '%s\n    {"type": %s, "count": %s, "nist_status": "%s", "deprecated_from": %s, "disallowed_from": %s}' "$s" "$(json_txt "${x#*"|"}")" "${x%%"|"*}" "$(cal_estado "$ANO")" "$CAL_D" "$CAL_X"; s=,
  done
  printf '\n  ],\n  "steps": ['; s=''
  for x in "${PASOS[@]}"; do
    printf '%s\n    {"topic": %s, "title": %s, "text": %s}' "$s" "$(json_txt "$(campo 1 "$x")")" "$(json_txt "$(campo 3 "$x")")" "$(json_txt "$(campo 4 "$x")")"; s=,
  done
  printf '\n  ]\n}\n'
}

# Mientras se hacen las comprobaciones, su explicación completa va a un fichero temporal.
# --detalle la muestra, y el informe la guarda siempre al final.
DESVIADA=0
desviar_salida() { exec 3>&1 1> "$TMPD/detalle"; DESVIADA=1; }
volver_salida() { (( DESVIADA )) || return 0; exec 1>&3 3>&-; DESVIADA=0; }
detalle_al_informe() {   # el proceso que guarda el informe añade este fichero al final
  [[ -n ${_SSHPQ_INFORME:-} && -f $_SSHPQ_INFORME ]] || return 0
  [[ $FORMATO == detalle && ${#PASOS[@]} -lt 2 ]] && return 0
  ( umask 077
    { [[ $FORMATO == detalle ]] || { titulo "$(L DETALLE DETAIL)"; cat -- "$TMPD/detalle"; }; bloque_pasos todos; } > "$_SSHPQ_INFORME.detalle" ) 2>/dev/null
  return 0
}

error() {   # error "causa" ["qué hacer"]
  print -u2
  print -u2 -r -- "ERROR: $1"
  (( $# > 1 )) && print -u2 -r -- "$2"
  volver_salida; ETQ_ESTADO=$(L Estado Status)
  SIN_FIN=1; ESTADO=$(L 'no completado.' 'not completed.')
  exit 3
}

# ---------- limpieza y señales ----------

typeset -a TEMPORALES=()
typeset -g BAK_EN_CURSO=''   # copia hecha para un cambio que aún no se ha escrito
typeset -g TMPD=''           # carpeta temporal propia: se borra entera al salir
typeset -g SU_PID=''         # proceso de softwareupdate (se detiene al salir)
limpiar() {
  local cortado=0
  # Si termina en mitad de las comprobaciones, no se sabe cómo está el equipo: es un error.
  if (( DESVIADA && ! SIN_FIN )); then cortado=1; SIN_FIN=1; ESTADO=$(L 'no completado.' 'not completed.'); fi
  volver_salida
  [[ -n ${SU_PID:-} ]] && kill $SU_PID 2>/dev/null
  local f; for f in $TEMPORALES; do [[ -e $f ]] && rm -f -- "$f"; done
  [[ -n $TMPD && -d $TMPD && ${TMPD:t} == postcuantico.* ]] && rm -rf -- "$TMPD"
  resultado
  (( cortado )) && exit 3
  return 0
}
trap limpiar EXIT
# Ctrl-C (o cierre de la ventana): dice la verdad sobre los cambios. BAK_EN_CURSO es la
# copia de un cambio sin terminar: si ~/.ssh/config sigue igual que ella, no hay cambios.
interrumpido() {
  trap '' INT TERM HUP
  volver_salida
  print; SIN_FIN=1; ESTADO=$(L "interrumpido." "interrupted.")
  if [[ -n $BAK_EN_CURSO ]]; then
    if cmp -s -- "$BAK_EN_CURSO" "$CFG" || [[ $BAK_EN_CURSO == *-noexistia-* && ! -e $CFG ]]; then
      rm -f -- "$BAK_EN_CURSO"; QUE_CAMBIO=''
    else
      QUE_CAMBIO=$(L '~/.ssh/config ya ha cambiado, pero sin terminar de verificarlo.' '~/.ssh/config has already changed, but the check did not finish.')
      SIGUIENTE="$(L 'Copia' 'Copy'): ~/.ssh/${BAK_EN_CURSO:t}"$'\n'"$(L 'Para ver cómo ha quedado' 'To see the result'): zsh ${SCRIPT:t} $(L --comprobar --check)"
    fi
    BAK_EN_CURSO=''
  fi
  if [[ -n $QUE_CAMBIO ]]; then print -u2 -r -- "$(L "Interrumpido. Mira los cambios en el Resultado." "Interrupted. See the changes in the Result.")"
  else print -u2 -r -- "$(L "Interrumpido. No hay cambios." "Interrupted. No changes.")"; fi
  exit 3
}
trap interrumpido INT TERM HUP

es_pq() { [[ $1 == (mlkem|sntrup)* ]] }   # cualquier método post-cuántico (híbrido) de OpenSSH
estado_kex() { if (( ESTADO_OK )); then L 'post-cuántico.' 'post-quantum.'; else L 'no post-cuántico.' 'not post-quantum.'; fi }
tipo()  { if es_pq "$1"; then L 'post-cuántico' 'post-quantum'; else L 'no post-cuántico' 'not post-quantum'; fi }

preguntar_si() {   # 0 si la respuesta empieza por s/S/y/Y
  local r
  [[ -t 0 ]] || error "$(L 'no hay una Terminal para responder.' 'there is no Terminal to answer.')" \
                      "$(L 'Ejecuta el script en Terminal. Para solo leer, usa --comprobar.' 'Run the script in Terminal. To only read, use --check.')"
  leer r "$1 $(L '[s/N]' '[y/N]') " || return 1
  [[ $r == [sSyY]* ]]
}

uso() {
  if [[ $IDIOMA == en ]]; then
    sed -n -e '/^# ==== ENGLISH HELP ====$/,/^$/p' -- "$SCRIPT" | sed -e '1d' -e 's/^# \{0,1\}//'
  else
    sed -n -e '2,/^$/p' -- "$SCRIPT" | sed 's/^# \{0,1\}//'
  fi
}

# ---------- carpeta personal y entorno ----------

[[ $EUID -eq 0 ]] && error "$(L 'no uses sudo.' 'do not use sudo.')" "$(L 'Ejecuta el script con tu usuario.' 'Run the script as your own user.')"

# ssh lee ~/.ssh/config de la carpeta personal registrada en el sistema, no de $HOME.
readonly CASA=$(print -r -- ${~:-~$USERNAME} 2>/dev/null)
[[ $CASA == /* && -d $CASA ]] || error "$(L 'no se encuentra tu carpeta personal.' 'your home folder was not found.')"
[[ ${CASA:A} == ${HOME:A} ]] || error "$(L 'HOME no coincide con tu carpeta personal.' 'HOME does not match your home folder.')" \
  "$(L 'Abre una ventana nueva de Terminal. No cambies HOME.' 'Open a new Terminal window. Do not change HOME.')"
readonly DIR_SSH="$CASA/.ssh"
readonly CFG="$DIR_SSH/config"

# ---------- informe ----------
# Cada ejecución guarda su salida, sin colores, en un fichero de texto con la versión, el
# día y la hora. Carpeta: ~/Library/Logs/ssh-postcuantico, solo para tu usuario (700) y
# fuera de iCloud. --sin-informe no lo guarda. Para guardarlo, el script se ejecuta otra
# vez a sí mismo con la salida por "tee". En esa ejecución, _SSHPQ_INFORME es el fichero en
# curso: anotar añade lo que escribes al responder (la Terminal lo muestra, pero no pasa
# por la salida del script).
readonly DIR_INFORMES="$CASA/Library/Logs/ssh-postcuantico"
anotar() {   # anotar "pregunta" "respuesta"
  [[ -n ${_SSHPQ_INFORME:-} && -f $_SSHPQ_INFORME && ! -L $_SSHPQ_INFORME ]] || return 0
  # La pregunta llega al informe por tee. Si la respuesta llega muy rápido (por ejemplo,
  # al pegar varias líneas), espera hasta 1 segundo a que esté escrita: así el informe
  # no se desordena.
  local n i
  n=$(print -rn -- "$1" | wc -c); n=${n//[[:space:]]/}
  for i in {1..20}; do
    [[ $(tail -c $n -- "$_SSHPQ_INFORME" 2>/dev/null) == "$1" ]] && break
    sleep 0.05
  done
  print -r -- "$2" >> $_SSHPQ_INFORME 2>/dev/null
  return 0
}
leer() {   # leer variable "pregunta": lee la respuesta y la añade al informe
  read -r "$1?$2" || return 1
  anotar "$2" "${(P)1}"
}
[[ ${1:-} == (--ayuda|--help|-h) ]] && INFORME=0
[[ $FORMATO == json ]] && INFORME=0   # solo el JSON en la salida
if (( INFORME )) && [[ -z ${_SSHPQ_INFORME:-} ]]; then
  typeset _tmp='' _fin='' _sello='' _col=0 _rc=0
  [[ -n $C_FIN ]] && _col=1
  _sello=$(date '+%Y%m%d-%H%M%S')
  [[ -e $DIR_INFORMES || -L $DIR_INFORMES ]] || mkdir -p -m 700 -- "$DIR_INFORMES" 2>/dev/null
  if [[ -d $DIR_INFORMES && ! -L $DIR_INFORMES && -O $DIR_INFORMES ]] \
     && chmod 700 "$DIR_INFORMES" 2>/dev/null \
     && _tmp=$(mktemp "$DIR_INFORMES/.en-curso.XXXXXX" 2>/dev/null) && [[ -n $_tmp ]]; then
    { print -r -- "$(L 'Informe de' 'Report of') ssh-postcuantico-mac.sh $VERSION ($(fecha_version))"
      print -r -- "$(L 'Fecha del informe' 'Report date'): $(date '+%Y-%m-%d %H:%M:%S %z')"
      print; } >> $_tmp
    # Este proceso solo espera y guarda: sin el Resultado al salir. Ctrl-C llega también
    # a la ejecución hija, que lo trata; tee -i lo ignora para no perder el final.
    trap - EXIT
    trap ':' INT TERM HUP
    _SSHPQ_INFORME=$_tmp _SSHPQ_COLOR=$_col /bin/zsh -- "$SCRIPT" --lang $IDIOMA "$@" 2>&1 | tee -i -a -- "$_tmp"
    _rc=${pipestatus[1]}
    _fin="$DIR_INFORMES/$(L informe report)-$_sello.txt"
    typeset -i _n=2
    while [[ -e $_fin || -L $_fin ]]; do _fin="$DIR_INFORMES/$(L informe report)-$_sello-$_n.txt"; _n+=1; done
    if [[ -s $_tmp.detalle ]]; then cat -- "$_tmp.detalle" >> "$_tmp"; fi
    rm -f -- "$_tmp.detalle"
    if ( umask 077; sed -e $'s/\e\\[[0-9;]*m//g' < "$_tmp" > "$_fin" ) 2>/dev/null; then
      rm -f -- "$_tmp"
      print -r -- "$(L 'Informe guardado' 'Report saved'): ~${_fin#$CASA}"
    else
      rm -f -- "$_tmp" "$_fin"
      print -u2 -r -- "$(L 'AVISO: no se ha podido guardar el informe.' 'WARNING: the report could not be saved.')"
    fi
    exit $_rc
  fi
  print -u2 -r -- "$(L 'AVISO: no se puede crear la carpeta del informe' 'WARNING: the report folder cannot be created'):"
  print -u2 -r -- "  ~${DIR_INFORMES#$CASA}. $(L 'El script sigue sin informe.' 'The script continues without a report.')"
  unset _tmp _fin _sello _col _rc
fi

# Todos los ssh del Mac: los del PATH (el primero es el que se usa al escribir "ssh"), el
# de Apple y los de Homebrew y MacPorts aunque no estén en el PATH.
typeset -aU CLIENTES=()
typeset -g SSH_POR_DEFECTO=''
{ typeset p def=$(whence -p ssh 2>/dev/null)
  for p in ${(f)"$(whence -ap ssh 2>/dev/null)"} /usr/bin/ssh /opt/homebrew/bin/ssh /usr/local/bin/ssh /opt/local/bin/ssh; do
    [[ -n $p && -f $p && -x $p ]] || continue
    [[ -z $SSH_POR_DEFECTO ]] && [[ $p == $def ]] && SSH_POR_DEFECTO=${p:A}
    CLIENTES+=("${p:A}")
  done
}
(( ${#CLIENTES} )) || error "$(L 'no hay ningún ssh en este Mac.' 'there is no ssh on this Mac.')"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/postcuantico.XXXXXX") || error "$(L 'no se puede crear una carpeta temporal.' 'a temporary folder cannot be created.')"

# ---------- consultas a ssh (solo lectura) ----------

lista_kex() {   # métodos en el orden en que los ofrece un ssh
  local bin=$1; shift
  "$bin" "$@" -G "$HOST_PRUEBA" 2>/dev/null | awk 'tolower($1)=="kexalgorithms"{print $2; exit}'
}

pq_admitidos() { "$1" -Q kex 2>/dev/null | grep -xF -e${^ORDEN_PQ} }

primer_cifrado() {   # primer cifrado que ofrece un ssh
  local bin=$1; shift
  "$bin" "$@" -G "$HOST_PRUEBA" 2>/dev/null | awk 'tolower($1)=="ciphers"{split($2, a, ","); print a[1]; exit}'
}
cifrado_admitido() { "$1" -Q cipher 2>/dev/null | grep -qxF -- "$ALG_CIFRADO" }

cifrado_con() {   # primer cifrado con ese fichero como ~/.ssh/config (más la config del sistema)
  local f=$1 bin=${2:-${CLIENTES[1]}} tmp
  tmp=$(mktemp "$TMPD/t.XXXXXX") || return 1
  { [[ -s $f ]] && cat -- "$f"; print; print 'Match all'; print 'Include /etc/ssh/ssh_config' } > "$tmp"
  primer_cifrado "$bin" -F "$tmp"
}

efectivo_con() {   # orden con ese fichero como ~/.ssh/config (más la config del sistema)
  local f=$1 bin=${2:-${CLIENTES[1]}} tmp
  tmp=$(mktemp "$TMPD/t.XXXXXX") || return 1
  { [[ -s $f ]] && cat -- "$f"; print; print 'Match all'; print 'Include /etc/ssh/ssh_config' } > "$tmp"
  lista_kex "$bin" -F "$tmp"
}

# ---------- ~/.ssh/config ----------

comprobar_fichero_config() {
  if [[ -e $DIR_SSH || -L $DIR_SSH ]]; then
    [[ -L $DIR_SSH ]] && error "$(L '~/.ssh es un enlace a otra carpeta. El script no lo cambia.' '~/.ssh is a link to another folder. The script does not change it.')" \
      "$(L 'Para aplicar la mejora, añade la línea a mano en la carpeta original.' 'To apply the improvement, add the line by hand in the original folder.')"
    [[ -d $DIR_SSH ]] || error "$(L '~/.ssh no es una carpeta.' '~/.ssh is not a folder.')"
    [[ -O $DIR_SSH ]] || error "$(L '~/.ssh no pertenece a tu usuario.' '~/.ssh does not belong to your user.')"
  fi
  if [[ -e $CFG || -L $CFG ]]; then
    [[ -L $CFG ]] && error "$(L '~/.ssh/config es un enlace a otro fichero. El script no lo cambia.' '~/.ssh/config is a link to another file. The script does not change it.')" \
      "$(L 'Para aplicar la mejora, añade la línea a mano en el fichero original.' 'To apply the improvement, add the line by hand in the original file.')"
    [[ -f $CFG ]] || error "$(L '~/.ssh/config no es un fichero normal.' '~/.ssh/config is not a regular file.')"
    [[ -O $CFG ]] || error "$(L '~/.ssh/config no pertenece a tu usuario.' '~/.ssh/config does not belong to your user.')"
    [[ -r $CFG && -w $CFG ]] || error "$(L 'no hay permiso para leer o escribir ~/.ssh/config.' 'there is no permission to read or write ~/.ssh/config.')"
  fi
}

es_marca() { [[ $1 == ($MARCA|$MARCA_ANTIGUA|$MARCA_LINUX) ]] }
tiene_marca() { [[ -f $1 ]] && grep -Fqx -e "$MARCA" -e "$MARCA_ANTIGUA" -e "$MARCA_LINUX" -- "$1" }
ya_aplicado() { tiene_marca "$CFG" }

escribir_atomico() {   # contenido de $2 en $1, de una vez (temporal + mv), permisos 600
  local destino=$1 contenido_fichero=$2 tmp
  tmp=$(mktemp "$DIR_SSH/.config.postcuantico.XXXXXX") || return 1
  TEMPORALES+=("$tmp")
  chmod 600 "$tmp" && cat -- "$contenido_fichero" > "$tmp" && mv -f -- "$tmp" "$destino"
}

copia_seguridad() {   # copia del estado anterior (vacía y marcada "noexistia" si no había config)
  local bak sufijo=''
  [[ -f $CFG ]] || sufijo='-noexistia'
  # El nombre lleva la fecha y la hora, que dan el orden del historial: si ya hay una copia
  # de este mismo segundo, espera al siguiente.
  local sello; local -a hay
  sello=$(date +%Y%m%d-%H%M%S); hay=("$DIR_SSH/$PREFIJO_BAK$sello"*(N))
  while (( ${#hay} )); do sleep 1; sello=$(date +%Y%m%d-%H%M%S); hay=("$DIR_SSH/$PREFIJO_BAK$sello"*(N)); done
  bak=$(mktemp "$DIR_SSH/$PREFIJO_BAK$sello${sufijo}-XXXX") || return 1
  if [[ -f $CFG ]]; then
    cp -p -- "$CFG" "$bak" || { rm -f -- "$bak"; return 1 }
  else
    chmod 600 "$bak" || { rm -f -- "$bak"; return 1 }
  fi
  print -r -- "$bak"
}

falla_sin_cambios() {   # fallo después de la copia: se borra la copia (no hubo cambio)
  [[ -n ${bak:-} ]] && rm -f -- "$bak"
  BAK_EN_CURSO=''
  error "$1" "$(L '~/.ssh/config no tiene cambios.' '~/.ssh/config has no changes.')"
}

# Análisis de las líneas KexAlgorithms de un fichero de config.
# Para cada línea: número, texto, origen (script/manual), ámbito (global/servidor) y si
# tiene efecto. ssh usa el primer valor que encuentra: una línea general (fuera de bloques,
# o en "Host *" o "Match all") anula las que vienen después, generales o por servidor.
# KX_DUDA: número de la línea del bloque (Host o Match) si la línea KexAlgorithms parece
# general (sin sangría, en un bloque cuyas líneas sí la tienen) pero ssh la aplica solo a
# ese bloque. Pasa, por ejemplo, al añadir bloques Host encima de una línea general.
typeset -ga KX_N KX_TXT KX_ORIGEN KX_GLOBAL KX_EFECTO KX_DUDA KX_BLOQUE
analizar_kex() {
  setopt local_options extended_glob
  local f=$1 linea i=0 cabecera='' global ant1='' ant2='' primer_global=0 t n_cab=0 cab_txt=''
  local -i con_sangria=0
  KX_N=(); KX_TXT=(); KX_ORIGEN=(); KX_GLOBAL=(); KX_EFECTO=(); KX_DUDA=(); KX_BLOQUE=()
  [[ -f $f ]] || return 0
  while IFS= read -r linea || [[ -n $linea ]]; do
    i=$(( i + 1 ))
    t=${linea##[[:space:]]#}
    if [[ ${(L)t} == (host|match)([[:space:]=]*) ]]; then
      cabecera=${(L)${t//[[:space:]]##/ }}
      n_cab=$i; cab_txt=$t; con_sangria=0
    elif [[ ${(L)t} == kexalgorithms([[:space:]=]*) ]]; then
      if [[ -z $cabecera || $cabecera == ('host *'|'host=*'|'match all'|'match=all') ]]; then global=1; else global=0; fi
      KX_N+=($i); KX_TXT+=("$t"); KX_GLOBAL+=($global); KX_BLOQUE+=("$cab_txt")
      if (( ! global && con_sangria )) && [[ $linea == $t ]]; then KX_DUDA+=($n_cab); else KX_DUDA+=(0); fi
      if es_marca "$ant1" || { [[ ${(L)${ant1##[[:space:]]#}} == 'match all' ]] && es_marca "$ant2" }; then KX_ORIGEN+=(script); else KX_ORIGEN+=(manual); fi
      KX_EFECTO+=($primer_global)
      (( global && ! primer_global )) && primer_global=$i
    fi
    [[ -n $t && $t != \#* && $linea != $t ]] && con_sangria=1
    ant2=$ant1; ant1=$linea
  done < "$f"
}

# ---------- 1. Mac ----------

paso_mac() {
  titulo "1. Mac"
  if command -v sw_vers >/dev/null 2>&1; then di "macOS $(sw_vers -productVersion)"; fi
  local bin nota ver
  local -a pq
  for bin in $CLIENTES; do
    nota=''
    (( ${#CLIENTES} > 1 )) && [[ $bin == $SSH_POR_DEFECTO ]] && nota=" ($(L 'el del comando ssh' 'the one of the ssh command'))"
    ver=$("$bin" -V 2>&1); ver=${${ver%%,*}#OpenSSH_}; ver=${ver%% *}
    di "$bin: OpenSSH ${ver}$nota"
    pq=( ${(f)"$("$bin" -Q kex 2>/dev/null | grep -E -e '^(mlkem|sntrup)')"} )
    if (( ${#pq} )); then
      di "  $(L 'Post-cuánticos' 'Post-quantum'): ${(j:, :)pq}"
    elif [[ $bin == /usr/bin/ssh ]]; then
      est FAIL "$(L 'Sin métodos post-cuánticos. Actualiza macOS.' 'No post-quantum methods. Update macOS.')"
    else
      est FAIL "$(L 'Sin métodos post-cuánticos. Actualiza este ssh (brew upgrade openssh).' 'No post-quantum methods. Update this ssh (brew upgrade openssh).')"
    fi
  done
}

# ---------- 2. Primer método ----------

typeset -g SIN_PQ_TXT=''    # bloques Host que dejan fuera el post-cuántico
typeset -g ESTADO_OK=0     # 1 = todos los ssh ofrecen primero un intercambio post-cuántico
typeset -g CIFRADO_OK=1   # 1 = todos los ssh que admiten AES-256-GCM lo ofrecen primero

paso_orden() {
  titulo "2. $(L 'Primer método' 'First method')"
  local bin lista primero motivo cual=''
  ESTADO_OK=1; CIFRADO_OK=1; HAY_SNTRUP=0
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -z $lista ]]; then
      motivo=$("$bin" -G "$HOST_PRUEBA" 2>&1 >/dev/null | head -2)
      motivo=${motivo//$CASA/\~}            # nunca mostrar la ruta de la carpeta personal
      error "$bin $(L 'no puede leer su configuración. Mensaje de ssh:' 'cannot read its configuration. ssh says:')" "  ${motivo:-$(L '(sin mensaje)' '(no message)')}"
    fi
    primero=${lista%%,*}
    (( ${#CLIENTES} > 1 )) && cual=" ($bin)"
    if es_pq "$primero"; then
      est OK "$bin: $primero"
      control kex OK "$(L 'Intercambio claves' 'Key exchange')" "$(L "Post-cuántico: $(nombre_metodo "$primero")$cual" "Post-quantum: $(nombre_metodo "$primero")$cual")"
      [[ $primero == sntrup* ]] && HAY_SNTRUP=1
    else
      est WARN "$bin: $primero ($(tipo "$primero"))"
      if [[ -z $(pq_admitidos "$bin") ]]; then
        control kex-viejo FAIL "$(L 'Intercambio claves' 'Key exchange')" "$(L "Este ssh no tiene métodos post-cuánticos$cual" "This ssh has no post-quantum methods$cual")" "$(L 'Lo que envías hoy por SSH se podría descifrar en el futuro.' 'What you send today over SSH could be decrypted in the future.')"
        paso kex-viejo 19 "$(L 'Actualiza el programa ssh.' 'Update the ssh program.')" "$(L "Este ssh no tiene métodos post-cuánticos: $bin. Si es el de Apple, actualiza macOS en Ajustes del Sistema > General. Si es de Homebrew:" "This ssh has no post-quantum methods: $bin. If it is the Apple one, update macOS in System Settings > General. If it is from Homebrew:")"$'\n'"> brew upgrade openssh"
      else
        control kex WARN "$(L 'Intercambio claves' 'Key exchange')" "$(L "$primero, no post-cuántico$cual" "$primero, not post-quantum$cual")" "$(L 'Lo que envías hoy por SSH se podría descifrar en el futuro.' 'What you send today over SSH could be decrypted in the future.')"
      fi
      ESTADO_OK=0
    fi
    # Cifrado: AES-256-GCM primero, si este ssh lo admite
    if cifrado_admitido "$bin"; then
      primero=$(primer_cifrado "$bin")
      if [[ $primero == $ALG_CIFRADO ]]; then est OK "$bin, $(L cifrado cipher): $primero"; control cifrado OK "$(L 'Cifrado' 'Cipher')" "AES-256-GCM$cual"
      else
        est WARN "$bin, $(L cifrado cipher): ${primero:-$(L 'sin dato' 'no data')} ($(L 'mejor' 'better'): $ALG_CIFRADO)"; CIFRADO_OK=0
        control cifrado WARN "$(L 'Cifrado' 'Cipher')" "$(L "${primero%%@*} va primero; mejor AES-256-GCM$cual" "${primero%%@*} goes first; AES-256-GCM is better$cual")" "$(L 'El cifrado que usa ssh se puede mejorar.' 'The cipher that ssh uses can be improved.')"
      fi
    fi
  done
}

# ---------- 3. Por qué ----------

typeset -g HAY_SNTRUP=0             # 1 = algún ssh empieza por sntrup761, que no es un estándar de NIST
typeset -g POLITICA_RESTRICTIVA=0   # 1 = el sistema solo permite una lista cerrada (p. ej. FIPS)
typeset -g POLITICA_NOMBRE=''
typeset -g HAY_SIN_EFECTO=0         # 1 = alguna línea por servidor de ~/.ssh/config no tiene efecto
typeset -g LINEA_DUDA=''            # línea KexAlgorithms que parece general pero está dentro de un bloque

paso_porque() {
  titulo "3. $(L 'Por qué' 'Why')"
  POLITICA_RESTRICTIVA=0; POLITICA_NOMBRE=''
  politica_ficheros
  politica_efecto
  paso_origen
}

politica_ficheros() {
  setopt local_options extended_glob   # para (#i) y [[:space:]]#
  local cc=/etc/ssh/crypto.conf destino='' ruta='' incluye_d=0 incluye_cc='' f l valor
  local ajuste="$(L 'Ajuste de Apple' 'Apple setting')"

  if [[ ! -e $cc && ! -L $cc ]]; then
    di "$ajuste: $(L 'no hay. ssh usa su orden de fábrica.' 'none. ssh uses its default order.')"
    return 0
  fi
  if [[ -L $cc ]]; then
    destino=$(readlink -- "$cc" 2>/dev/null)
    if [[ $destino == /* ]]; then ruta=$destino; else ruta="/etc/ssh/$destino"; fi
    POLITICA_NOMBRE=${${destino:t}%.conf}
    if [[ ! -e $cc ]]; then
      di "$ajuste: $(L "enlace a $ruta. El fichero no existe. Sin efecto." "link to $ruta. The file does not exist. No effect.")"
      return 0
    fi
  else
    POLITICA_NOMBRE=$(L personalizado custom)
    ruta=$cc
  fi
  if [[ ! -r $cc ]]; then
    di "$ajuste: $POLITICA_NOMBRE ($ruta). $(L 'Sin permiso de lectura.' 'No read permission.')"
    return 0
  fi

  [[ -r /etc/ssh/ssh_config ]] && grep -qiE -e '^[[:space:]]*include[[:space:]=]+[^#]*ssh_config\.d' -- /etc/ssh/ssh_config && incluye_d=1
  for f in /etc/ssh/ssh_config.d/*(N.); do
    grep -qiE -e '^[[:space:]]*include[[:space:]=]+[^#]*crypto\.conf' -- "$f" 2>/dev/null && { incluye_cc=${f:t}; break }
  done
  if (( incluye_d )) && [[ -n $incluye_cc ]]; then
    di "$ajuste: ${ruta:t} ($(L 'en uso' 'in use'))."
  else
    di "$ajuste: ${ruta:t} ($(L 'ssh no lo carga' 'ssh does not load it'))."
  fi

  l=$(grep -iE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$cc" | head -1)
  if [[ -z $l ]]; then
    d2 "  No cambia el intercambio de claves." "  It does not change the key exchange."
    return 0
  fi
  valor=${${l#*(#i)kexalgorithms}//[[:space:]=]/}
  l=${l##[[:space:]]#}
  # Sin ^, + ni -, la línea sustituye la lista entera: es una lista cerrada (como fips.conf).
  if [[ $valor != [\^+-]* || $POLITICA_NOMBRE == (#i)*fips* ]]; then
    POLITICA_RESTRICTIVA=1
    di "  $l"
    d2 "  Lista cerrada: solo permite estos métodos." "  Closed list: it only allows these methods."
  elif [[ $valor == \^* ]]; then
    local p1=${${valor#\^}%%,*}
    di "  $(L 'Pide primero' 'Asks first for'): $p1 ($(tipo $p1))."
  else
    di "  $l"
    d2 "  Añade o quita métodos. No cambia el primero." "  It adds or removes methods. It does not change the first one."
  fi
}

# Comprobación por el efecto real, venga de donde venga.
politica_efecto() {
  local apple=/usr/bin/ssh sin
  (( POLITICA_RESTRICTIVA )) && return 0
  (( ${CLIENTES[(Ie)$apple]} )) && [[ -r /etc/ssh/ssh_config ]] || return 0
  [[ -n $(pq_admitidos "$apple") ]] || return 0
  sin=$(efectivo_con /dev/null "$apple") || sin=''
  if [[ -n $sin && ",$sin," != *,(mlkem|sntrup)* ]]; then
    POLITICA_RESTRICTIVA=1
    POLITICA_NOMBRE=$(L 'configuración del sistema' 'system configuration')
    d2 "La configuración del sistema es una lista cerrada: no permite métodos post-cuánticos." \
       "The system configuration is a closed list: it allows no post-quantum methods."
  fi
}

paso_origen() {
  local i n texto amb ef org
  HAY_SIN_EFECTO=0; LINEA_DUDA=''

  local tu="$(L 'Tu ~/.ssh/config' 'Your ~/.ssh/config')"
  if [[ ! -f $CFG ]]; then
    di "$tu: $(L 'no existe.' 'does not exist.')"
  else
    analizar_kex "$CFG"
    if (( ${#KX_N} == 0 )); then
      di "$tu: $(L 'sin líneas KexAlgorithms.' 'no KexAlgorithms lines.')"
    fi
    for (( i = 1; i <= ${#KX_N}; i++ )); do
      n=${KX_N[i]}; texto=${KX_TXT[i]}; ef=${KX_EFECTO[i]}
      if (( ${#tu} + ${#n} + ${#texto} + 10 > 80 )); then   # si no cabe, el contenido en otra línea
        di "$tu, $(L línea line) $n:"; di "  $texto"
      else di "$tu, $(L línea line) $n: $texto"; fi
      if (( KX_GLOBAL[i] )); then amb=$(L 'todas las conexiones' 'all connections')
      else amb=$(L 'un bloque Host o Match' 'a Host or Match block'); fi
      if [[ ${KX_ORIGEN[i]} == script ]]; then org=$(L 'este script' 'this script'); else org=$(L manual manual); fi
      if (( ef )); then
        di "  $(L Origen Origin): $org. $(L Ámbito Scope): $amb. $(L "Sin efecto: la línea $ef ya decide el orden." "No effect: line $ef already decides the order.")"
        (( KX_GLOBAL[i] )) || HAY_SIN_EFECTO=1
      elif (( KX_GLOBAL[i] )); then
        di "  $(L Origen Origin): $org. $(L Ámbito Scope): $amb. $(L 'Manda sobre el sistema.' 'It wins over the system.')"
      else
        di "  $(L Origen Origin): $org. $(L Ámbito Scope): $amb."
      fi
      if (( KX_DUDA[i] )); then
        est WARN "$(L "Parece general, pero está en el bloque de la línea ${KX_DUDA[i]} (${KX_BLOQUE[i]}). Solo vale para ese bloque." "It looks general, but it is in the block of line ${KX_DUDA[i]} (${KX_BLOQUE[i]}). It applies only to that block.")"
        [[ -z $LINEA_DUDA ]] && LINEA_DUDA=$n
      fi
    done
    grep -qiE -e '^[[:space:]]*include([[:space:]]|=)' -- "$CFG" && \
      d2 "$tu carga otros ficheros (Include). Pueden cambiar el orden." "$tu loads other files (Include). They can change the order."
  fi

  # Con el ssh de Apple se compara con y sin tu config. Antes se comprueba que el cálculo
  # coincide con lo que dice ssh; si no coincide, no se afirma nada.
  local apple=/usr/bin/ssh real rec sin
  (( ${CLIENTES[(Ie)$apple]} )) && [[ -r /etc/ssh/ssh_config ]] || return 0
  real=$(lista_kex "$apple") || real=''
  rec=$(efectivo_con "$CFG" "$apple") || rec=''   # sin ~/.ssh/config, igual que con /dev/null
  sin=$(efectivo_con /dev/null "$apple") || sin=''
  if [[ -z $real || $real != $rec || -z $sin ]]; then
    d2 "No se puede verificar el origen del orden." "The origin of the order cannot be verified."
    return 0
  fi
  if [[ ${real%%,*} == ${sin%%,*} ]]; then
    di "$(L 'El primer método viene del sistema' 'The first method comes from the system'): ${sin%%,*} ($(tipo "${sin%%,*}"))."
  else
    di "$(L 'Sin ~/.ssh/config' 'Without ~/.ssh/config'): ${sin%%,*} ($(tipo "${sin%%,*}"))."
  fi
}

# ---------- 4. Claves SSH ----------

# Calendario de NIST (30 de diciembre de 2026) para firmar o crear claves nuevas:
# https://csrc.nist.gov/projects/crypto-transitions/timelines
#   P-256 y Ed25519: desaconsejadas ya; retiradas desde 2028.
#   P-384, P-521 y RSA de 2048 bits o más: desaconsejadas desde 2029; retiradas desde 2033
#   (previsto). Este script es más estricto con RSA: pide 3072 bits o más.
#   ML-DSA: sin fecha. Un híbrido vale si una de sus dos partes está aprobada.
ANO=$(date +%Y); [[ $ANO == 2[0-9][0-9][0-9] ]] || ANO=2027
(( ANO < 2026 )) && ANO=2026        # reloj del equipo atrasado
SIN_256=0; (( ANO > 2027 )) && SIN_256=1
SIN_384=0; (( ANO > 2028 )) && SIN_384=1; (( ANO > 2032 )) && SIN_384=2
CAL=()                              # "cuántas|tipo" de las claves de ~/.ssh
CAL_D=null; CAL_X=null              # desaconsejada desde, retirada desde (null: sin fecha)
cal_fechas() {   # cal_fechas tipo -> CAL_D y CAL_X; falla si NIST no da fechas para ese tipo
  CAL_D=null; CAL_X=null
  case $1 in
    Ed25519*|'ECDSA P-256'*) CAL_D=2026; CAL_X=2028 ;;
    'ECDSA P-384'*|'ECDSA P-521'*) CAL_D=2029; CAL_X=2033 ;;
    'RSA '[0-9]*) if (( ${1#RSA } >= 2048 )); then CAL_D=2029; CAL_X=2033; else CAL_X=2026; fi ;;
    DSA*) CAL_X=2026 ;;             # retiradas antes de este calendario
    'ML-DSA exp.') return 1 ;;
    ML-DSA*) ;;
    *) return 1 ;;
  esac
}
cal_estado() {   # cal_estado año: estado ese año, con las fechas de cal_fechas
  if [[ $CAL_X != null ]] && (( $1 >= CAL_X )); then printf disallowed
  elif [[ $CAL_D != null ]] && (( $1 >= CAL_D )); then printf deprecated
  else printf acceptable; fi
}
cal_plazo() {   # " (sin cambios hasta 2029)", si alguna clave correcta tiene fecha
  (( SIN_384 )) && return 0
  local x
  for x in "${CAL[@]}"; do
    cal_fechas "${x#*"|"}" && [[ $CAL_D == 2029 ]] && { L ' (sin cambios hasta 2029)' ' (no change until 2029)'; return 0; }
  done
  return 0
}
dibuja_calendario() {   # el gráfico de NIST, solo con los tipos de clave de ~/.ssh
  local x a fila filas='' fin=2033 cab sig='' pq=0 corta=0 b
  (( ANO > fin )) && fin=$ANO
  for x in "${CAL[@]}" "0|ML-DSA"; do
    cal_fechas "${x#*"|"}" || continue
    b=${x#*"|"}; [[ $b == ML-DSA-* ]] && pq=1
    if [[ $b == ML-DSA ]]; then (( pq )) && continue; else b="$b (${x%%"|"*})"; fi
    case $b in 'RSA '*) a=${x#*"|RSA "}; (( a >= 2048 && a < 3072 )) && corta=1 ;; esac
    fila=$(printf '%-18s' "$b"); a=$ANO
    while (( a <= fin )); do
      case $(cal_estado "$a") in acceptable) fila="$fila $(color_est OK '====')" ;; deprecated) fila="$fila $(color_est WARN '----')" ;; *) fila="$fila $(color_est FAIL XXXX)" ;; esac
      a=$(( a + 1 ))
    done
    for a in "$CAL_D" "$CAL_X"; do
      [[ $a != null ]] && (( a > ANO )) && { [[ -z $sig ]] || (( a < sig )); } && sig=$a
    done
    filas="$filas     $fila"$'\n'
  done
  cab=$(printf '%-18s' "$(L Clave Key)"); a=$ANO
  while (( a <= fin )); do cab="$cab $a"; a=$(( a + 1 )); done
  printf '\n'
  d2 'Tus claves en el calendario de NIST (30 de diciembre de 2026):' 'Your keys in the NIST timeline (30 December 2026):'
  printf '     %s\n%s     %18s %s\n' "$cab" "$filas" '' "$(L hoy now)"
  printf '     %s %s   %s %s   %s %s\n' "$(color_est OK '====')" "$(L 'se puede usar' 'can be used')" "$(color_est WARN '----')" "$(L desaconsejada 'advised against')" "$(color_est FAIL XXXX)" "$(L 'retirada (2033: previsto)' 'withdrawn (2033: planned)')"
  case $sig in
    2028) d2 'Siguiente cambio: en 2028, NIST retira Ed25519 y P-256. Cámbialas antes.' 'Next change: in 2028, NIST withdraws Ed25519 and P-256. Replace them before.' ;;
    2029) d2 'Siguiente cambio: en 2029, NIST desaconseja P-384, P-521 y RSA. Pasa a ML-DSA cuando tus servidores la acepten.' 'Next change: in 2029, NIST advises against P-384, P-521 and RSA. Change to ML-DSA when your servers accept it.' ;;
    2033) d2 'Siguiente cambio: en 2033, NIST prevé retirar P-384, P-521 y RSA. Pasa a ML-DSA antes.' 'Next change: in 2033, NIST plans to withdraw P-384, P-521 and RSA. Change to ML-DSA before.' ;;
  esac
  d2 'Las fechas son para iniciar sesión y firmar. Lo que ya está firmado se puede seguir verificando.' 'The dates are for login and for signing. You can still verify what is already signed.'
  (( corta )) && d2 'RSA de menos de 3072 bits: NIST la admite hasta acabar 2028, pero este script es más estricto y pide cambiarla ya.' 'RSA under 3072 bits: NIST accepts it until the end of 2028, but this script is stricter and asks you to replace it now.'
  return 0
}
renovar_claves() {   # claves P-384, P-521 o RSA cuando NIST las desaconseja (2029) o las retira (2033)
  local e=WARN p=66 x l=''
  (( SIN_384 > 1 )) && { e=FAIL; p=17; }
  for x in "$@"; do l="${l:+$l, }$x"; done
  if [[ $e == WARN ]]; then
    control renovar WARN "$(L 'Claves a renovar' 'Keys to renew')" "$l" "$(L 'Tienes claves de un tipo que NIST desaconseja desde 2029.' 'You have keys of a type that NIST advises against from 2029.')"
  else
    control renovar FAIL "$(L 'Claves a renovar' 'Keys to renew')" "$l" "$(L 'Tienes claves de un tipo que NIST retira desde 2033.' 'You have keys of a type that NIST withdraws from 2033.')"
  fi
  paso renovar $p "$(L 'Cambia tus claves P-384, P-521 y RSA por claves ML-DSA-87.' 'Replace your P-384, P-521 and RSA keys with ML-DSA-87 keys.')" \
    "$(L 'Necesitas OpenSSH 10.7 o posterior en tu equipo y en cada servidor. Crea la clave nueva y no borres la antigua hasta que la nueva funcione:' 'You need OpenSSH 10.7 or later on your computer and on each server. Create the new key, and do not delete the old key until the new key works:')"$'\n'"> ssh-keygen -t mldsa87-p384 -f ~/.ssh/id_mldsa87"
}

# Tipo de una clave pública: solo se lee el primer campo (el tipo). El comentario, que
# suele llevar un correo, no se lee ni se muestra.
typeset -g CL_DESC='' CL_NIVEL=''
clasificar_pub() {   # clasificar_pub fichero.pub -> CL_DESC y CL_NIVEL (revisar|debil|temporal|pq|experimental|otro)
  local f=$1 t='' base bits
  [[ -f $f && -r $f ]] || return 1
  read -r t _ < "$f" 2>/dev/null   # falla sin \n final, pero t ya tiene el tipo
  [[ -n $t ]] || return 1
  base=${t%-cert-v01@openssh.com}
  base=${base%-cert}   # certificados de los tipos ML-DSA definitivos (ssh-mldsa44-ed25519-cert)
  case $base in
    ssh-ed25519|sk-ssh-ed25519@openssh.com) CL_DESC='Ed25519'; CL_NIVEL=revisar ;;
    ecdsa-sha2-nistp256|sk-ecdsa-sha2-nistp256@openssh.com) CL_DESC='ECDSA P-256'; CL_NIVEL=revisar ;;
    ecdsa-sha2-nistp384|sk-ecdsa-sha2-nistp384@openssh.com) CL_DESC='ECDSA P-384'; CL_NIVEL=temporal ;;
    ecdsa-sha2-nistp521) CL_DESC='ECDSA P-521'; CL_NIVEL=temporal ;;
    ssh-rsa)
      bits=$(ssh-keygen -l -f "$f" 2>/dev/null | awk '{print $1}')
      CL_DESC="RSA ${bits:-?} bits"
      if [[ $bits == <-> ]] && (( bits >= 3072 )); then CL_NIVEL=temporal; else CL_NIVEL=debil; fi ;;
    ssh-dss) CL_DESC='DSA'; CL_NIVEL=debil ;;
    ssh-mldsa87-p384) CL_DESC='ML-DSA-87 + P-384'; CL_NIVEL=pq ;;
    ssh-mldsa44-ed25519) CL_DESC='ML-DSA-44 + Ed25519'; CL_NIVEL=pq ;;
    *mldsa*@openssh.com) CL_DESC='ML-DSA experimental'; CL_NIVEL=experimental ;;
    *) CL_DESC=$base; CL_NIVEL=otro ;;
  esac
  [[ $t != $base ]] && CL_DESC+=" ($(L certificado certificate))"
  return 0
}

# Clave de firma de git en formato ssh: ruta del .pub, o nada.
typeset -g FIRMA_PUB=''
firma_pub() {
  FIRMA_PUB=''
  command -v git >/dev/null 2>&1 || return 0
  local formato clave
  formato=$(git config --get gpg.format 2>/dev/null)
  [[ $formato == ssh ]] || return 0
  clave=$(git config --get user.signingkey 2>/dev/null) || return 0
  [[ -n $clave && $clave != key::* ]] || return 0
  [[ $clave == \~/* ]] && clave="$CASA/${clave#\~/}"
  [[ $clave != *.pub && -f $clave.pub ]] && clave=$clave.pub
  [[ -f $clave ]] && FIRMA_PUB=$clave
  return 0
}

# IdentityFile de los bloques que no tienen un nombre de servidor: líneas antes del primer
# Host, bloques Host solo con comodines ("Host *") y bloques Match. -> "bloque<TAB>ruta"
idfiles_generales() {
  [[ -f $CFG ]] || return 0
  awk -v lin="$(L línea line)" 'BEGIN { etq = "Host *" }
{ l=$0; sub(/^[ \t]+/, "", l); sub(/[ \t]*#.*/, "", l); k=tolower(l)
  if (k ~ /^host([ \t=]|$)/) { r=l; sub(/^[^ \t=]+[ \t=]+/, "", r); n=split(r, a, /[ \t]+/); con=0
    for (i = 1; i <= n; i++) if (a[i] != "" && a[i] !~ /[*?!]/) con=1
    etq = con ? "" : "Host " r; next }
  if (k ~ /^match([ \t=]|$)/) { etq = "Match (" lin " " NR ")"; next }
  if (k ~ /^identityfile([ \t=]|$)/ && etq != "") { r=l; sub(/^[^ \t=]+[ \t=]+/, "", r); gsub(/"/, "", r); print etq "\t" r } }' "$CFG"
}

# Para qué se usa cada clave: los bloques Host de ~/.ssh/config que la eligen.
typeset -gA USO_HOSTS=()   # ruta del .pub -> "host1, host2"
usos_claves() {
  USO_HOSTS=()
  local x h pub
  for x in ${(f)"$(hosts_config)"}; do
    h=${x%%$'\t'*}
    claves_para "${x#*$'\t'}" "" > "$TMPD/usos"   # sin subshell: CLAVES_DEFECTO se conserva
    (( CLAVES_DEFECTO )) && continue
    for pub in ${(f)"$(<"$TMPD/usos")"}; do USO_HOSTS[$pub]+="${USO_HOSTS[$pub]:+, }$h"; done
  done
  local f
  for x in ${(f)"$(idfiles_generales)"}; do
    h=${x%%$'\t'*}; f=${x#*$'\t'}
    [[ $f == \~/* ]] && f="$CASA/${f#\~/}"
    [[ $f == %d/* ]] && f="$CASA/${f#%d/}"
    pub="$f.pub"
    [[ -f $pub ]] || continue
    [[ ", ${USO_HOSTS[$pub]-}, " == *", $h, "* ]] || USO_HOSTS[$pub]+="${USO_HOSTS[$pub]:+, }$h"
  done
  return 0
}

tipo_corto() {   # tipo de CL_DESC para la tabla (11 caracteres como máximo)
  case $CL_DESC in
    'RSA '*' bits'*) print -r -- "RSA ${${CL_DESC#RSA }%% bits*}" ;;
    'ML-DSA-87'*) print -r -- 'ML-DSA-87' ;;
    'ML-DSA-44'*) print -r -- 'ML-DSA-44' ;;
    'ML-DSA experimental'*) print -r -- 'ML-DSA exp.' ;;
    *) print -r -- "${CL_DESC[1,11]}" ;;
  esac
}

# Fila de la tabla: el uso se parte por las comas si no cabe en 80 columnas.
fila_clave() {   # fila_clave ancho_visible_del_prefijo prefijo uso
  local cont linea=$2 item
  local -i largo=$1 primera=1
  cont=$(printf '%*s' "$1" '')
  for item in "${(@s:, :)3}"; do
    if (( ! primera && largo + 2 + ${#item} > 80 )); then
      print -r -- "$linea,"; linea="$cont$item"; largo=$(( $1 + ${#item} ))
    elif (( primera )); then linea+=$item; largo+=${#item}; primera=0
    else linea+=", $item"; largo+=$(( 2 + ${#item} )); fi
  done
  print -r -- "$linea"
}

typeset -g CLAVE_DESTINO=''   # clave P-384 (o válida) que sustituye a las demás: ~/.ssh/nombre
plural() { if (( $1 == 1 )); then print -r -- "1 $2"; else print -r -- "$1 $3"; fi }

paso_claves() {
  setopt local_options extended_glob
  titulo "4. $(L 'Claves SSH' 'SSH keys')"
  local f nom uso acc e
  local -a F=() N=() T=() E=() A=() U=()
  local -i ancho=5 i bien=0 cambiar=0 hay_def=0
  local def=$(L 'por defecto' 'default') firma=$(L 'firma de git' 'git signing')
  local -a r_ok=() r_warn=() r_fail=() r_cal=() r_otras=()
  firma_pub; usos_claves
  for f in "$DIR_SSH"/*.pub(N.); do
    [[ ${f:t} == *-cert.pub ]] && continue   # un certificado va con su clave
    clasificar_pub "$f" || continue
    nom=${${f:t}%.pub}
    uso=${USO_HOSTS[$f]-}
    [[ -n $FIRMA_PUB && $f == $FIRMA_PUB ]] && uso+="${uso:+, }$firma"
    if [[ ${f:t} == id_(rsa|ecdsa|ecdsa_sk|ed25519|ed25519_sk|dsa).pub ]]; then uso+="${uso:+, }$def"; hay_def=1; fi
    acc='-'
    case $CL_NIVEL in
      pq) e=OK; bien+=1 ;;
      temporal) case $SIN_384 in 0) e=OK; bien+=1 ;; 1) e=WARN; acc=$(L Renovar Renew) ;; *) e=FAIL; acc=$(L Renovar Renew) ;; esac ;;
      revisar) if (( SIN_256 )); then e=FAIL; else e=WARN; fi ;;
      experimental) e=WARN ;;
      debil) e=FAIL ;;
      *) e='' ;;
    esac
    if [[ $e == (WARN|FAIL) && $CL_NIVEL != temporal ]]; then
      cambiar+=1
      if [[ -n ${USO_HOSTS[$f]-} || ( -n $FIRMA_PUB && $f == $FIRMA_PUB ) ]]; then acc=$(L Sustituir Replace)
      elif [[ $uso == *$def* ]]; then acc=$(L Revisar Check)
      else acc=$(L Retirar Retire); fi
    fi
    F+=("$f"); N+=("$nom"); T+=("$(tipo_corto)"); E+=("$e"); A+=("$acc"); U+=("${uso:-$(L "no está en ~/.ssh/config" "not in ~/.ssh/config")}")
    case $e in
      OK) r_ok+=("$(tipo_corto)") ;;
      WARN|FAIL) if [[ $CL_NIVEL == temporal ]]; then r_cal+=("$nom ($(tipo_corto))")
        elif [[ $e == WARN ]]; then r_warn+=("$nom ($(tipo_corto))")
        else r_fail+=("$nom ($(tipo_corto))"); fi ;;
      *) r_otras+=("$nom") ;;
    esac
    (( ${#nom} > ancho )) && ancho=${#nom}
  done
  if (( ${#F} == 0 )); then
    d2 "No hay claves públicas (.pub) en ~/.ssh." "There are no public keys (.pub) in ~/.ssh."
    control claves INFO "$(L 'Claves SSH' 'SSH keys')" "$(L 'Ningún .pub en ~/.ssh' 'No .pub in ~/.ssh')"
    return 0
  fi
  CAL=(); (( ${#T[@]} )) && while read -r i nom; do CAL+=("$i|$nom"); done <<< "$(printf '%s\n' "${T[@]}" | sort | uniq -c)"
  (( ${#r_fail} )) && control claves FAIL "$(L 'Claves a cambiar' 'Keys to replace')" "$(L "${(j:, :)r_fail}" "${(j:, :)r_fail}")" "$(L 'Tienes claves débiles, o que NIST ya ha retirado.' 'You have weak keys, or keys that NIST has withdrawn.')"
  (( ${#r_warn} )) && control claves WARN "$(L 'Claves a cambiar' 'Keys to replace')" "$(L "${(j:, :)r_warn}" "${(j:, :)r_warn}")" "$(L 'Tienes claves de un tipo que NIST desaconseja y retira al acabar 2027.' 'You have keys of a type that NIST advises against and withdraws at the end of 2027.')"
  (( ${#r_cal[@]} )) && renovar_claves "${r_cal[@]}"
  (( ${#r_ok} )) && control claves OK "$(L 'Claves SSH' 'SSH keys')" "$(printf '%s\n' "${r_ok[@]}" | sort | uniq -c | awk '{ n = $1; $1 = ""; s = s (s == "" ? "" : ", ") n " x" $0 } END { print s }')$(cal_plazo)"
  (( ${#r_otras} )) && control claves INFO "$(L 'Claves SSH' 'SSH keys')" "$(L "De un tipo que este script no conoce: ${(j:, :)r_otras}" "Of a type that this script does not know: ${(j:, :)r_otras}")"
  d2 "Objetivo: claves ECDSA P-384 ahora. ML-DSA cuando tus servidores las acepten. NIST retira Ed25519 y P-256 al acabar 2027, y desaconseja P-384 y RSA desde 2029." \
     "Goal: ECDSA P-384 keys now. ML-DSA when your servers accept them. NIST withdraws Ed25519 and P-256 at the end of 2027, and advises against P-384 and RSA from 2029."
  print
  local -i ini=$(( 5 + ancho + 2 + 11 + 2 + 9 + 2 ))
  print -r -- "     ${(r:$ancho:)$(L CLAVE KEY)}  ${(r:11:)$(L TIPO TYPE)}  ${(r:9:)$(L 'QUÉ HACER' ACTION)}  $(L USO USE)"
  for (( i = 1; i <= ${#F}; i++ )); do
    fila_clave $ini "$(color_est "${E[i]}" "${(r:4:)E[i]}") ${(r:$ancho:)N[i]}  ${(r:11:)T[i]}  ${(r:9:)A[i]}  " "${U[i]}"
  done
  if (( hay_def && cambiar )); then
    print
    d2 "Por defecto: ssh prueba la clave en los servidores que no tienen una clave elegida en ~/.ssh/config." \
       "Default: ssh tries the key on servers that have no key chosen in ~/.ssh/config."
  fi

  dibuja_calendario

  # ML-DSA-44 con Ed25519 vale, pero ML-DSA-87 con P-384 es más fuerte (NSA y ENISA). Se
  # avisa solo si algún ssh del equipo ya la admite.
  local con87='' kg b n44=''
  for b in "${CLIENTES[@]}"; do "$b" -Q key 2>/dev/null | grep -qxF ssh-mldsa87-p384 && { con87=$b; break }; done
  if [[ -n $con87 ]]; then
    for (( i = 1; i <= ${#F}; i++ )); do [[ ${T[i]} == ML-DSA-44 ]] && n44+="${n44:+, }${N[i]}"; done
  fi
  if [[ -n $n44 ]]; then
    kg="${con87:h}/ssh-keygen"
    [[ $(command -v ssh-keygen) == $kg ]] && kg=ssh-keygen
    print
    est WARN "$(L "ML-DSA-44 + Ed25519 ($n44): tu ssh ya admite ML-DSA-87 + P-384, más fuerte (NSA y ENISA)." "ML-DSA-44 + Ed25519 ($n44): your ssh already supports ML-DSA-87 + P-384, which is stronger (NSA and ENISA).")"
    control mldsa WARN "$(L 'Claves ML-DSA' 'ML-DSA keys')" "$(L "$n44: tu ssh ya admite ML-DSA-87, más fuerte" "$n44: your ssh already supports ML-DSA-87, which is stronger")" "$(L 'Ya puedes usar una clave post-cuántica más fuerte.' 'You can already use a stronger post-quantum key.')"
    paso mldsa 70 "$(L 'Prepara una clave ML-DSA-87.' 'Prepare an ML-DSA-87 key.')" "$(L "Cuando tus servidores acepten ML-DSA-87 + P-384 (--servidores lo dice), crea una clave nueva y úsala en lugar de $n44:" "When your servers accept ML-DSA-87 + P-384 (--servers tells you), create a new key and use it instead of $n44:")"$'\n'"> $kg -t mldsa87-p384 -f ~/.ssh/id_mldsa87_p384"
  fi

  # Clave que sustituye a las demás: una válida que ya tienes o una nueva.
  CLAVE_DESTINO=''
  local crear='' t tipo_dest=''
  for t in 'ECDSA P-384' 'ECDSA P-521' 'RSA'; do
    for (( i = 1; i <= ${#F}; i++ )); do
      [[ ${E[i]} == (OK|WARN) && ${T[i]} == $t* ]] && { CLAVE_DESTINO="~/.ssh/${N[i]}"; tipo_dest=${T[i]}; break 2 }
    done
  done
  if [[ -z $CLAVE_DESTINO ]]; then
    crear=id_ecdsa
    if [[ -e $DIR_SSH/$crear || -e $DIR_SSH/$crear.pub ]]; then
      crear=id_ecdsa_p384; i=2
      while [[ -e $DIR_SSH/$crear || -e $DIR_SSH/$crear.pub ]]; do crear="id_ecdsa_p384_$i"; i+=1; done
    fi
    CLAVE_DESTINO="~/.ssh/$crear"
  fi
  (( cambiar )) || return 0
  local pk=40; (( ${#r_fail} )) && pk=18

  local nb=''
  (( bien )) && nb="$(plural $bien "$(L correcta valid)" "$(L correctas valid)"), "
  local d=$CLAVE_DESTINO h paso tit hs donde dondes
  local -i n k
  local -a sust=() revisar=() retirar=() hl hn
  for (( i = 1; i <= ${#F}; i++ )); do
    case ${A[i]} in
      Sustituir|Replace) sust+=($i) ;;
      Revisar|Check) revisar+=($i) ;;
      Retirar|Retire) retirar+=($i) ;;
    esac
  done
  local -i con_hosts=0
  for i in $sust; do [[ -n ${USO_HOSTS[${F[i]}]-} ]] && con_hosts+=1; done
  if (( con_hosts )) && [[ -n $(hosts_config) ]]; then
    paso claves $pk "$(L 'Mira qué tipo de clave acepta cada servidor.' 'See which key type each server accepts.')" "$(L 'Este comando pregunta a tus servidores, sin iniciar sesión:' 'This command asks your servers, without logging in:')"$'\n'"> zsh ${SCRIPT:t} $(L --claves --keys)"
  fi
  if [[ -n $crear ]] && (( con_hosts + ${#revisar} )); then
    paso claves $pk "$(L 'Crea una clave ECDSA P-384.' 'Create an ECDSA P-384 key.')" "$(L 'Pon una contraseña cuando la pida. Si pregunta "Overwrite", responde n: ya la tienes.' 'Set a passphrase when it asks. If it asks "Overwrite", answer n: you already have it.')"$'\n'"> ssh-keygen -t ecdsa -b 384 -f $d"
  fi
  for i in $sust; do
    if [[ -n $crear ]]; then tit="$(L "Sustituye ${N[i]} por ${d:t}." "Replace ${N[i]} with ${d:t}.")"
    else tit="$(L "Sustituye ${N[i]} por ${d:t} ($tipo_dest, ya la tienes)." "Replace ${N[i]} with ${d:t} ($tipo_dest, you already have it).")"; fi
    n=0; paso=''
    hs=${USO_HOSTS[${F[i]}]-}
    if [[ -n $hs ]]; then
      hl=("${(@s:, :)hs}")
      hn=(${hl:#* *})   # bloques con nombre de servidor (sin "Host *", "Match…", "Host (línea N)")
      if (( ${#hn} == 0 )); then dondes=$(L "los servidores donde usas ${N[i]}" "the servers where you use ${N[i]}")
      elif (( ${#hn} < ${#hl} )); then dondes="$(lista_nombres $hn) $(L "y los demás servidores donde usas ${N[i]}" "and the other servers where you use ${N[i]}")"
      else dondes=$(lista_nombres $hn); fi
      n+=1; paso+=$'\n'"$n. $(L "Añade $d.pub a $dondes. En GitHub, GitLab y similares, se hace en su web, en el apartado de claves SSH." "Add $d.pub to $dondes. On GitHub, GitLab and similar, you do it on their website, in the SSH keys section.")"
      if (( ${#hl} == 1 )); then
        n+=1; paso+=$'\n'"$n. $(L "En ~/.ssh/config, en el bloque de $hs, cambia la línea IdentityFile por:" "In ~/.ssh/config, in the block of $hs, change the IdentityFile line to:")"$'\n'"> IdentityFile $d"
      else
        n+=1; paso+=$'\n'"$n. $(L "En ~/.ssh/config, en los bloques de $hs, cambia la línea IdentityFile por:" "In ~/.ssh/config, in the blocks of $hs, change the IdentityFile line to:")"$'\n'"> IdentityFile $d"
      fi
      # Prueba con el nombre de cada bloque. Un bloque sin nombre (solo direcciones) no
      # se muestra: el script nunca escribe sus direcciones.
      n+=1
      if (( ${#hn} == 0 )); then
        paso+=$'\n'"$n. $(L 'Prueba que entra, con la dirección del bloque:' 'Test that it connects, with the address of the block:')"$'\n'"> ssh -o IdentitiesOnly=yes -i $d <$(L dirección address)>"
      else
        paso+=$'\n'"$n. $(L 'Prueba que entra:' 'Test that it connects:')"
        for (( k = 1; k <= ${#hn} && k <= 3; k++ )); do paso+=$'\n'"> ssh -o IdentitiesOnly=yes -i $d ${hn[k]}"; done
      fi
    fi
    # La firma de git va en su propio paso (paso_firma_git): necesita otra clave.
    (( n )) && paso claves $pk "$tit" "${paso#$'\n'}"
  done
  if (( ${#revisar} )); then
    local -a rn=(); for i in $revisar; do rn+=("${N[i]}"); done
    paso claves $pk "$(L "Decide qué hacer con ${(j:, :)rn}." "Decide what to do with ${(j:, :)rn}.")" "$(L "$(lista_nombres $rn): ssh la prueba en los servidores sin clave elegida (\"por defecto\"). Si la usas en alguno, sustitúyela allí por ${d:t}. Si no la usas, retírala." "$(lista_nombres $rn): ssh tries it on servers without a chosen key (\"default\"). If you use it on one, replace it there with ${d:t}. If you do not use it, retire it.")"
  fi
  local -a ret=($sust $revisar $retirar)
  if (( ${#ret} )); then
    paso="$(L 'Hazlo cuando no necesites ninguna de ellas. Se guardan en ~/.ssh/retiradas, no se borran:' 'Do it when you need none of them. They go to ~/.ssh/retired, they are not deleted:')"
    local carpeta=$(L retiradas retired)
    paso+=$'\n'"> cd ~/.ssh"$'\n'"> mkdir -p $carpeta"
    for i in ${(on)ret}; do
      if [[ -e ${F[i]%.pub} ]]; then paso+=$'\n'"> mv ${N[i]} ${N[i]}.pub $carpeta/"
      else paso+=$'\n'"> mv ${N[i]}.pub $carpeta/"; fi
    done
    # El último: antes, las demás claves y la firma de git cambian. Si solo hay que retirar, no
    # espera a nada.
    local pr=90; (( ${#sust} + ${#revisar} )) || pr=$pk
    paso claves $pr "$(L 'Retira las claves que ya no uses.' 'Retire the keys that you no longer use.')" "$paso"
  fi
  return 0
}

# ---------- 4b. Firma de commits de git ----------
# Qué clave usa git para firmar. Si es una clave de ~/.ssh, la tabla del paso 4 ya dice
# su tipo y qué hacer; aquí solo van los avisos propios de la firma. Solo lee la
# configuración de git, las claves públicas y la lista de claves del agente.

git_valor() {   # git_valor opción -> "ámbito<TAB>valor" (ámbito: system, global, local…)
  local r
  r=$(git config --show-scope --get "$1" 2>/dev/null) && { print -r -- "$r"; return 0 }
  r=$(git config --get "$1" 2>/dev/null) || return 1   # git anterior a 2.26: sin ámbito
  print -r -- "?"$'\t'"$r"
}

typeset -g FG_DESC='' FG_NIVEL=''
firma_gpg() {   # firma_gpg [id] -> FG_DESC y FG_NIVEL de la clave secreta de GPG
  FG_DESC=''; FG_NIVEL=otro
  local prog lin
  local -a c
  prog=$(git config --get gpg.program 2>/dev/null); prog=${prog:-gpg}
  [[ $prog == \~/* ]] && prog="$CASA/${prog#\~/}"
  command -v -- "$prog" >/dev/null 2>&1 || return 1
  lin=$("$prog" --batch --with-colons --list-secret-keys ${1:+"$1"} 2>/dev/null | awk -F: '$1=="sec"{print; exit}')
  [[ -n $lin ]] || return 1
  c=("${(@s/:/)lin}")
  (( ${#c} >= 17 )) || return 1
  local bits=${c[3]} algo=${c[4]} curva=${(L)c[17]}
  case $algo:$curva in
    22:ed25519) FG_DESC='EdDSA Ed25519'; FG_NIVEL=revisar ;;
    22:ed448)   FG_DESC='EdDSA Ed448' ;;
    19:nistp256) FG_DESC='ECDSA P-256'; FG_NIVEL=revisar ;;
    19:nistp384) FG_DESC='ECDSA P-384'; FG_NIVEL=temporal ;;
    19:nistp521) FG_DESC='ECDSA P-521'; FG_NIVEL=temporal ;;
    1:*|3:*)
      FG_DESC="RSA $bits bits"
      if [[ $bits == <-> ]] && (( bits >= 3072 )); then FG_NIVEL=temporal; else FG_NIVEL=debil; fi ;;
    17:*) FG_DESC='DSA'; FG_NIVEL=debil ;;
    *) FG_DESC="$(L algoritmo algorithm) $algo${curva:+ ($curva)}" ;;
  esac
  return 0
}

paso_firma_git() {
  setopt local_options extended_glob
  command -v git >/dev/null 2>&1 || return 0
  local v firma='' formato='' clave='' amb_clave='' pub='' nombre='' blob='' asf='' donde='--global ' e
  local d=${CLAVE_DESTINO:-"~/.ssh/id_ecdsa"}
  if v=$(git_valor commit.gpgsign); then firma=${v#*$'\t'}; fi
  if v=$(git_valor gpg.format); then formato=${v#*$'\t'}; fi
  if v=$(git_valor user.signingkey); then clave=${v#*$'\t'}; amb_clave=${v%%$'\t'*}; fi
  formato=${formato:-openpgp}
  [[ $amb_clave == (local|worktree) ]] && donde=''
  print
  if [[ ${(L)firma} != true && -z $clave ]]; then
    d2 "Firma de git: no firmas los commits." "git signing: you do not sign commits."
    return 0
  fi
  # Clave solo para firmar: ENISA (ACM v3, nota 82) pide pares de claves distintos para
  # entrar en servidores y para firmar.
  local fk=id_ecdsa_firma fkd paso_clave
  if [[ -e $DIR_SSH/$fk.pub ]] && clasificar_pub "$DIR_SSH/$fk.pub" && [[ $CL_NIVEL == temporal && -z ${USO_HOSTS[$DIR_SSH/$fk.pub]-} ]]; then
    paso_clave="$(L "Usa $fk, tu clave solo para firmar:" "Use $fk, your key only for signing:")"
  else
    local -i k=2
    while [[ -e $DIR_SSH/$fk || -e $DIR_SSH/$fk.pub ]]; do fk="id_ecdsa_firma_$k"; k+=1; done
    paso_clave="$(L 'Crea una clave solo para firmar (ENISA pide no usar la misma para entrar en servidores). Pon una contraseña cuando la pida:' 'Create a key only for signing (ENISA asks not to use the same one to log in to servers). Set a passphrase when it asks:')"$'\n'"> ssh-keygen -t ecdsa -b 384 -f ~/.ssh/$fk"
  fi
  fkd="~/.ssh/$fk"
  paso_clave+=$'\n'"> git config ${donde}user.signingkey $fkd.pub"$'\n'"$(L 'Súbela a GitHub como "Signing Key". Si GitHub tiene la anterior como "Signing Key", déjala: comprueba los commits antiguos.' 'Upload it to GitHub as "Signing Key". If GitHub has the old one as "Signing Key", keep it: it checks the old commits.')"
  case $formato in
    ssh)
      if [[ -z $clave ]]; then
        est WARN "$(L 'Firma de git: no tiene una clave elegida. git usa la primera clave del agente.' 'git signing: no key is chosen. git uses the first key of the agent.')"
        control firma WARN "$(L 'Firma de git' 'Git signing')" "$(L 'Sin clave elegida' 'No key chosen')" "$(L 'Tu firma de los commits de git se puede mejorar.' 'Your git commit signature can be improved.')"
        paso firma 60 "$(L 'Firma los commits con una clave solo para firmar.' 'Sign your commits with a key only for signing.')" "$paso_clave"
        return 0
      fi
      if [[ $clave == key::* ]]; then
        pub="$TMPD/firma.pub"; print -r -- "${clave#key::}" > "$pub"; nombre=$(L 'clave escrita en la configuración de git' 'key written in the git configuration')
      else
        pub=$clave
        [[ $pub == \~/* ]] && pub="$CASA/${pub#\~/}"
        [[ $pub != *.pub && -f $pub.pub ]] && pub=$pub.pub
        nombre=${pub:t}
      fi
      if [[ ! -e $pub ]]; then
        est FAIL "$(L "Firma de git: la clave $nombre no existe. git no puede hacer commits." "git signing: the key $nombre does not exist. git cannot make commits.")"
        control firma FAIL "$(L 'Firma de git' 'Git signing')" "$(L "La clave $nombre no existe" "The key $nombre does not exist")" "$(L 'Git no puede firmar: la clave que tiene configurada no existe.' 'Git cannot sign: the key in its configuration does not exist.')"
        paso firma 15 "$(L 'Firma los commits con una clave solo para firmar.' 'Sign your commits with a key only for signing.')" "$paso_clave"
        return 0
      fi
      if [[ $pub != *.pub && $clave != key::* ]]; then
        d2 "Firma de git: con $nombre (sin .pub; el script no lee claves privadas)." "git signing: with $nombre (no .pub; the script does not read private keys)."
        return 0
      fi
      clasificar_pub "$pub" || { d2 "Firma de git: $nombre no se puede leer." "git signing: $nombre cannot be read."; return 0 }
      if [[ $pub == $FIRMA_PUB && ${pub:h} == $DIR_SSH ]]; then
        local corto=${${pub:t}%.pub} entra=0
        [[ -n ${USO_HOSTS[$pub]-} || ${pub:t} == id_(rsa|ecdsa|ecdsa_sk|ed25519|ed25519_sk|dsa).pub ]] && entra=1
        if (( entra )); then
          est WARN "$(L "Firma de git: con $corto, la misma clave con la que entras en servidores." "git signing: with $corto, the same key that you use to log in to servers.")"
          control firma WARN "$(L 'Firma de git' 'Git signing')" "$(L "$corto también sirve para entrar en servidores" "$corto is also used to log in to servers")" "$(L 'Tu firma de los commits de git se puede mejorar.' 'Your git commit signature can be improved.')"
          paso firma 60 "$(L 'Firma los commits con una clave solo para firmar.' 'Sign your commits with a key only for signing.')" "$paso_clave"
        elif [[ $CL_NIVEL == (revisar|debil|experimental) ]]; then
          est WARN "$(L "Firma de git: con $corto, $CL_DESC (ver la tabla)." "git signing: with $corto, $CL_DESC (see the table).")"
          control firma WARN "$(L 'Firma de git' 'Git signing')" "$(L "$corto es $CL_DESC" "$corto is $CL_DESC")" "$(L 'Tu firma de los commits de git se puede mejorar.' 'Your git commit signature can be improved.')"
          paso firma 60 "$(L 'Firma los commits con una clave solo para firmar.' 'Sign your commits with a key only for signing.')" "$paso_clave"
        else
          est OK "$(L "Firma de git: con $corto, una clave solo para firmar." "git signing: with $corto, a key only for signing.")"
          control firma OK "$(L 'Firma de git' 'Git signing')" "$(L "$corto, solo para firmar" "$corto, only for signing")"
        fi
      else
        case $CL_NIVEL in
          revisar) e=WARN ;; debil|experimental) e=FAIL ;; temporal|pq) e=OK ;; *) e='' ;;
        esac
        est "$e" "$(L 'Firma de git' 'git signing'): $nombre, $CL_DESC."
        control firma "${e:-INFO}" "$(L 'Firma de git' 'Git signing')" "$nombre, $CL_DESC" "$(L 'Tu firma de los commits de git se puede mejorar.' 'Your git commit signature can be improved.')"
        if [[ $e == (WARN|FAIL) ]]; then
          paso firma 60 "$(L 'Firma los commits con una clave solo para firmar.' 'Sign your commits with a key only for signing.')" "$paso_clave"
        fi
      fi
      blob=$(awk '{print $2; exit}' "$pub" 2>/dev/null)
      asf=$(git config --get gpg.ssh.allowedSignersFile 2>/dev/null)
      # allowed_signers: la lista con la que git comprueba las firmas en este Mac. El paso
      # añade la clave pública (tipo y clave, sin el comentario) con tu user.email.
      local asf_ver='~/.ssh/allowed_signers' falta_as=0 pub_ver="~${pub#$CASA}"
      if [[ -z $asf ]]; then
        d2 "  Opcional: para comprobar tus firmas en este Mac, git necesita el fichero allowed_signers." "  Optional: to check your signatures on this Mac, git needs the allowed_signers file."
        falta_as=2
      else
        [[ $asf == \~/* ]] && asf="$CASA/${asf#\~/}"
        [[ $asf == $CASA/* ]] && asf_ver="~${asf#$CASA}" || asf_ver=$asf
        if [[ ! -r $asf ]]; then d2 "  El fichero allowed_signers no existe: git no puede comprobar tus firmas." "  The allowed_signers file does not exist: git cannot check your signatures."; falta_as=1
        elif [[ -n $blob ]] && ! grep -qF -e "$blob" -- "$asf"; then d2 "  La clave no está en allowed_signers: git no puede comprobar tus firmas." "  The key is not in allowed_signers: git cannot check your signatures."; falta_as=1; fi
      fi
      if (( falta_as )) && [[ $pub == $CASA/* ]]; then
        local paso_as
        paso_as="$(L 'Para que git compruebe tus firmas en este Mac (git log --show-signature), añade tu clave de firma a allowed_signers:' 'For git to check your signatures on this Mac (git log --show-signature), add your signing key to allowed_signers:')"
        paso_as+=$'\n'"> correo=\$(git config --get user.email)"$'\n'"> clave=\$(cut -d' ' -f1,2 $pub_ver)"$'\n'"> echo \"\$correo namespaces=\\\"git\\\" \$clave\" >> $asf_ver"
        (( falta_as == 2 )) && paso_as+=$'\n'"> git config --global gpg.ssh.allowedSignersFile $asf_ver"
        if (( falta_as == 1 )); then
          control allowed WARN "$(L 'Comprobar firmas' 'Check signatures')" "$(L 'Git no puede comprobar tus firmas (allowed_signers)' 'Git cannot check your signatures (allowed_signers)')" "$(L 'Git firma tus commits, pero no puede comprobar tus firmas.' 'Git signs your commits, but it cannot check your signatures.')"
          paso allowed 62 "$(L 'Añade tu clave de firma a allowed_signers.' 'Add your signing key to allowed_signers.')" "$paso_as"
        else
          control allowed INFO "$(L 'Comprobar firmas' 'Check signatures')" "$(L 'Sin configurar en git (opcional; mira --detalle)' 'Not configured in git (optional; see --verbose)')"
          texto_paso "$paso_as"
        fi
      fi
      # ssh-keygen -Y sign no lee ~/.ssh/config: si la clave tiene contraseña y no está en
      # el agente, la firma la pide o se queda parada sin Terminal.
      if [[ -n $blob && -n ${SSH_AUTH_SOCK:-} ]] && command -v ssh-add >/dev/null 2>&1; then
        local agente rc_ag
        agente=$(ssh-add -L 2>/dev/null); rc_ag=$?
        if (( rc_ag <= 1 )) && [[ $agente != *"$blob"* ]]; then   # 0: hay claves; 1: agente sin claves; 2: sin agente
          d2 "  La clave no está cargada: git puede pararse al firmar desde apps sin Terminal." "  The key is not loaded: git can stop when it signs from apps without Terminal."
          control agente-firma INFO "$(L 'Agente (git)' 'Agent (git)')" "$(L 'Clave sin cargar: git pide su contraseña en Terminal, pero puede fallar desde otras apps. Para cargarla:' 'Key not loaded: git asks for its passphrase in Terminal, but it can fail from other apps. To load it:')" "ssh-add --apple-use-keychain ~${${pub%.pub}#$CASA}"
          texto_paso "> ssh-add --apple-use-keychain ~${${pub%.pub}#$CASA}"
        fi
      fi
      ;;
    openpgp)
      if firma_gpg "$clave"; then
        case $FG_NIVEL in revisar) e=WARN ;; debil) e=FAIL ;; temporal|pq) e=OK ;; *) e='' ;; esac
        est "$e" "$(L 'Firma de git' 'git signing'): GPG, $FG_DESC."
        control firma "${e:-INFO}" "$(L 'Firma de git' 'Git signing')" "GPG, $FG_DESC" "$(L 'Tu firma de los commits de git se puede mejorar.' 'Your git commit signature can be improved.')"
        if [[ $e == (WARN|FAIL) ]]; then
          paso firma 60 "$(L 'Firma los commits con una clave GPG P-384.' 'Sign your commits with a GPG P-384 key.')" "$(L 'Crea una clave GPG P-384 y pon su identificador en user.signingkey:' 'Create a GPG P-384 key and put its ID in user.signingkey:')"$'\n'"> gpg --quick-gen-key \"$(L 'Nombre <correo>' 'Name <email>')\" nistp384 sign 2y"
        fi
      else
        est WARN "$(L 'Firma de git: GPG, no se encuentra la clave o el programa gpg.' 'git signing: GPG, the key or the gpg program is not found.')"
        control firma WARN "$(L 'Firma de git' 'Git signing')" "$(L 'GPG: no se encuentra la clave o el programa gpg' 'GPG: the key or the gpg program is not found')" "$(L 'Git está configurado para firmar con GPG, pero no puede.' 'Git is configured to sign with GPG, but it cannot.')"
        paso firma 60 "$(L 'Arregla la firma de git.' 'Repair git signing.')" "$(L 'Mira qué clave usa git y si gpg la tiene. Si ya no firmas con GPG, quita user.signingkey:' 'See which key git uses and whether gpg has it. If you no longer sign with GPG, remove user.signingkey:')"$'\n'"> git config --get user.signingkey"$'\n'"> gpg --list-secret-keys"
      fi
      ;;
    *)
      d2 "Firma de git: formato $formato. El script no lo revisa." "git signing: format $formato. The script does not check it."
      ;;
  esac
  return 0
}

# ---------- 4c. Algoritmos antiguos ----------
# Revisa la configuración que ssh usa de verdad (ssh -G: no se conecta a nada) para la
# configuración general y para cada bloque Host. Avisa si obliga a firmar con RSA SHA-1
# (ssh-rsa) o a usar solo intercambios de claves antiguos. GitHub deja de aceptarlos el
# 13 de enero de 2027. Una lista sin "+" sustituye la de OpenSSH: es el error típico.
readonly KEX_ANTIGUOS=',diffie-hellman-group-exchange-sha256,diffie-hellman-group-exchange-sha1,diffie-hellman-group14-sha256,diffie-hellman-group14-sha1,diffie-hellman-group1-sha1,'
solo_sha1() {   # solo_sha1 lista -> 0 si tiene ssh-rsa y no tiene rsa-sha2-256 ni rsa-sha2-512
  [[ ",$1," == *,ssh-rsa,* && ",$1," != *,rsa-sha2-256,* && ",$1," != *,rsa-sha2-512,* ]]
}
solo_kex_antiguos() {   # solo_kex_antiguos lista -> 0 si todos los métodos son antiguos
  local m
  [[ -n $1 ]] || return 1
  for m in ${(s:,:)1}; do [[ $KEX_ANTIGUOS == *,$m,* ]] || return 1; done
  return 0
}
ficheros_config() {   # ~/.ssh/config y los ficheros de sus Include (100 como máximo)
  local f p x
  local -a cola=("$CFG")
  local -A leidos=()
  while (( ${#cola} && ${#leidos} < 100 )); do
    f=${cola[1]}; shift cola
    [[ -f $f && -r $f && -z ${leidos[$f]-} ]] || continue
    leidos[$f]=1; print -r -- "$f"
    for p in ${(f)"$(awk '{ l = $0; sub(/^[ \t]+/, "", l); if (tolower(l) !~ /^include[ \t=]/) next
          sub(/^[^ \t=]+[ \t=]+/, "", l); sub(/[ \t\r]+$/, "", l); gsub(/"/, "", l); n = split(l, a, /[ \t]+/)
          for (i = 1; i <= n; i++) if (a[i] != "") print a[i] }' "$f")"}; do
      [[ $p == \~/* ]] && p="$CASA/${p#\~/}"
      [[ $p == /* ]] || p="$DIR_SSH/$p"
      for x in ${~p}(N); do cola+=("$x"); done
    done
  done
}

# Lo que "ssh -G nombre" no puede decir: los bloques con comodines (Host *.lab), los Match y
# los ficheros de Include no tienen un nombre que preguntar. Se leen sus líneas y se da por
# malo lo que lo es, aunque otra línea anterior pudiera anularlo: mejor avisar de más.
opciones_bloques() {   # -> "opción<TAB>bloque<TAB>valor" (nunca una dirección IP)
  local f fich
  for f in ${(f)"$(ficheros_config)"}; do
    [[ $f == $CFG ]] && fich='' || fich=${f:t}
    awk -v fich="$fich" -v lin="$(L línea line)" '
    function limpia(s) { sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
    function sale(q) { print q "\t" nom "\t" v }
    BEGIN { ignora = (fich == ""); nom = fich }
    { l = limpia($0); if (l == "" || l ~ /^#/) next
      k = l; sub(/[ \t=].*/, "", k); r = substr(l, length(k) + 1); sub(/^[ \t]*=?[ \t]*/, "", r); gsub(/"/, "", r)
      k = tolower(k); v = r; sub(/[ \t].*/, "", v); vl = tolower(v) }
    k == "host" {
      n = split(r, a, /[ \t]+/); todo = 0; concreto = 0; nom = ""
      for (i = 1; i <= n; i++) {
        if (a[i] == "*") todo = 1
        if (a[i] !~ /[*?!]/) concreto = 1
        if (nom == "" && a[i] !~ /^!/ && a[i] !~ /^[0-9.*?]+$/ && a[i] !~ /:/) nom = a[i]
      }
      if (nom == "") nom = "Host"
      if (nom == "Host" || fich != "") nom = nom " (" (fich != "" ? fich ", " : "") lin " " NR ")"
      ignora = todo || (fich == "" && concreto); next }
    k == "match" { nom = "Match (" (fich != "" ? fich ", " : "") lin " " NR ")"; ignora = (tolower(r) == "all"); next }
    ignora { next }
    k == "stricthostkeychecking" && vl ~ /^(no|off|false)$/ { sale("shk") }
    k == "userknownhostsfile" && (" " r " ") ~ / \/dev\/null / { sale("shk") }
    k == "forwardagent" && vl != "no" { sale("fwd") }
    k == "forwardx11" && vl == "yes" { sale("fwd") }
    k == "addkeystoagent" && vl ~ /^(yes|ask|true)$/ { sale("akt") }
    v ~ /^[-+^]/ { next }
    k == "kexalgorithms" { sale("kex") }
    k == "pubkeyacceptedalgorithms" || k == "pubkeyacceptedkeytypes" { sale("sig") }
    k == "hostkeyalgorithms" { sale("hk") }' "$f"
  done
}

revisar_antiguos() {
  local x h dest g sig hk kex
  local -a fallos=() destinos=("$(L 'Configuración general' 'General configuration')"$'\t'"ssh-postcuantico.invalid")
  local -A visto=()
  for x in ${(f)"$(hosts_config)"}; do destinos+=("$x"); done
  for x in $destinos; do
    h=${x%%$'\t'*}; dest=${x#*$'\t'}
    [[ -n ${visto[$h]-} ]] && continue
    visto[$h]=1
    g=$("${CLIENTES[1]}" -G -o ProxyJump=none -o ProxyCommand=none "$dest" 2>/dev/null) || continue
    sig=$(print -r -- "$g" | awk 'tolower($1)=="pubkeyacceptedalgorithms"{print $2; exit}')
    hk=$(print -r -- "$g" | awk 'tolower($1)=="hostkeyalgorithms"{print $2; exit}')
    kex=$(print -r -- "$g" | awk 'tolower($1)=="kexalgorithms"{print $2; exit}')
    solo_sha1 "$sig" && fallos+=("$h: $(L 'con una clave RSA, solo firma con SHA-1 (ssh-rsa).' 'with an RSA key, it signs only with SHA-1 (ssh-rsa).')")
    solo_sha1 "$hk" && fallos+=("$h: $(L 'solo acepta la clave RSA del servidor con SHA-1.' 'it accepts the RSA key of the server only with SHA-1.')")
    solo_kex_antiguos "$kex" && fallos+=("$h: $(L 'solo acepta intercambios de claves antiguos.' 'it accepts only old key exchanges.')")
  done
  local op resto
  for x in ${(f)"$(opciones_bloques)"}; do
    op=${x%%$'\t'*}; resto=${x#*$'\t'}; h=${resto%%$'\t'*}; g=${resto#*$'\t'}
    case $op in
      sig) solo_sha1 "$g" && fallos+=("$h: $(L 'con una clave RSA, solo firma con SHA-1 (ssh-rsa).' 'with an RSA key, it signs only with SHA-1 (ssh-rsa).')") ;;
      hk) solo_sha1 "$g" && fallos+=("$h: $(L 'solo acepta la clave RSA del servidor con SHA-1.' 'it accepts the RSA key of the server only with SHA-1.')") ;;
      kex) solo_kex_antiguos "$g" && fallos+=("$h: $(L 'solo acepta intercambios de claves antiguos.' 'it accepts only old key exchanges.')") ;;
    esac
  done
  print
  if (( ${#fallos} == 0 )); then
    est OK "$(L 'Algoritmos antiguos: tu configuración no obliga a usarlos.' 'Old algorithms: your configuration does not force them.')"
    control antiguos OK "$(L 'Métodos antiguos' 'Old methods')" "$(L 'Tu configuración no obliga a usarlos' 'Your configuration does not force them')"
    return 0
  fi
  for x in $fallos; do est FAIL "$x"; done
  for x in $fallos; do control antiguos FAIL "$(L 'Métodos antiguos' 'Old methods')" "$x" "$(L 'Tu configuración obliga a usar métodos antiguos e inseguros.' 'Your configuration forces old, insecure methods.')"; done
  d2 "  GitHub los rechaza desde el 13 de enero de 2027. Una lista sin \"+\" sustituye la de OpenSSH." \
     "  GitHub rejects them from 13 January 2027. A list without \"+\" replaces the OpenSSH list."
  paso antiguos 16 "$(L 'Quita los métodos antiguos de tu configuración.' 'Remove the old methods from your configuration.')" "$(L 'Quita la línea que los obliga, o pon "+" delante de su lista para añadir en vez de sustituir. Para encontrarla:' 'Remove the line that forces them, or put "+" before its list to add instead of replace. To find it:')"$'\n'"> grep -niE 'ssh-rsa|group-exchange|group1-|group14-sha1' ~/.ssh/config"$'\n'"$(L 'Si no sale nada, está en /etc/ssh/ssh_config o en /etc/ssh/ssh_config.d (pide ayuda al administrador del Mac).' 'If nothing comes out, it is in /etc/ssh/ssh_config or in /etc/ssh/ssh_config.d (ask the administrator of the Mac for help).')"
  return 0
}

# ---------- 4b. Otros ajustes de seguridad ----------
# Solo lectura. Comprueba lo que más a menudo deja una puerta abierta:
# - la comprobación de la clave del servidor (sin ella, un intermediario se hace pasar por él);
# - el reenvío del agente y de X11 (un servidor comprometido podría usar tus claves);
# - las claves que se quedan en el agente sin límite de tiempo (AddKeysToAgent yes);
# - los permisos de ~/.ssh, de ~/.ssh/config, de las claves privadas y de allowed_signers;
# - las claves privadas sin contraseña o con el formato antiguo (contraseña protegida con MD5);
# - si este Mac acepta conexiones SSH (Sesión remota).
# Nunca muestra ni guarda el contenido de una clave privada: ssh-keygen solo dice si se
# puede abrir sin contraseña, y de la clave solo se lee la primera línea (el formato).

modo_octal() {   # permisos de un fichero, en octal (600); vacío si no existe
  local -a m
  zmodload -F zsh/stat b:zstat 2>/dev/null || return 0
  zstat -L -A m -o +mode -- "$1" 2>/dev/null || return 0
  print -r -- ${m[1][-3,-1]}
}
uid_de() {
  local -a u
  zmodload -F zsh/stat b:zstat 2>/dev/null || return 0
  zstat -L -A u +uid -- "$1" 2>/dev/null || return 0
  print -r -- ${u[1]}
}

# Claves privadas: los ficheros de ~/.ssh que lo son por su primera línea o porque tienen
# su .pub al lado (también enlaces) y las que eligen las líneas IdentityFile, estén donde estén.
claves_privadas() {
  local p l
  local -A vistas=()
  { print -rl -- $DIR_SSH/*(N^/)
    for p in ${(f)"$(ficheros_config)"}; do
      awk '{ l = $0; sub(/^[ \t]+/, "", l); if (tolower(l) !~ /^identityfile[ \t=]/) next
             sub(/^[^ \t=]+[ \t=]+/, "", l); sub(/[ \t\r]+$/, "", l); gsub(/"/, "", l); print l }' "$p"
    done } | while IFS= read -r p; do
    [[ $p == \~/* ]] && p="$CASA/${p#\~/}"
    [[ $p == %d/* ]] && p="$CASA/${p#%d/}"
    [[ $p == *.pub || ! -f $p || ! -r $p || -n ${vistas[${p:A}]-} ]] && continue
    l=''; IFS= read -r l < "$p" 2>/dev/null
    [[ $l == '-----BEGIN '*'PRIVATE KEY-----'* || -f $p.pub ]] || continue
    vistas[${p:A}]=1; print -r -- "$p"
  done
}
nombre_clave() { if [[ ${1:h} == $DIR_SSH ]]; then print -r -- "${1:t}"; else print -r -- "~${1#$CASA}"; fi }
ruta_cmd() {   # ruta para un comando que se puede copiar: ~/... con los espacios escapados
  local r=$1 pre=''
  [[ $r == $CASA/* ]] && { pre='~'; r=${r#$CASA} }
  print -r -- "$pre$(print -r -- "$r" | sed "s/[][ \"\$\`\\\\&|;<>()*?!#{}'^]/\\\\&/g")"
}

revisar_ajustes() {
  local x h dest g v akta=''
  local -a destinos=() akt_h=() shk_g=() shk_h=() fwd_g=() fwd_h=() sinpq=() sug=()
  local -A visto=()
  local gen=$(L 'Configuración general' 'General configuration')
  # El mejor post-cuántico que admiten todos los ssh del equipo, para los bloques Host que
  # lo dejan fuera.
  local pq1='' a bin
  local -a adm
  for a in $ORDEN_PQ; do
    for bin in $CLIENTES; do adm=(${(f)"$(pq_admitidos "$bin")"}); (( ${adm[(Ie)$a]} )) || continue 2; done
    pq1=$a; break
  done
  destinos=("$gen"$'\t'"ssh-postcuantico.invalid")
  for x in ${(f)"$(hosts_config)"}; do destinos+=("$x"); done
  for x in $destinos; do
    h=${x%%$'\t'*}; dest=${x#*$'\t'}
    [[ -n ${visto[$h]-} ]] && continue
    visto[$h]=1
    g=$("${CLIENTES[1]}" -G -o ProxyJump=none -o ProxyCommand=none "$dest" 2>/dev/null) || continue
    v=$(print -r -- "$g" | awk 'tolower($1)=="addkeystoagent"{print tolower($2); exit}')
    if [[ $h == $gen ]]; then akta=$v; elif [[ $v == (yes|true|ask) ]]; then akt_h+=("$h"); fi
    v=$(print -r -- "$g" | awk 'tolower($1)=="stricthostkeychecking"{print tolower($2); exit}')
    if [[ $v == (no|false|off) ]] || print -r -- "$g" | awk 'tolower($1)=="userknownhostsfile"{for(i=2;i<=NF;i++) if($i=="/dev/null") f=1} END{exit !f}'; then
      if [[ $h == $gen ]]; then shk_g+=($h); else shk_h+=($h); fi
    fi
    if [[ $h != $gen && -n $pq1 ]]; then
      v=$(print -r -- "$g" | awk 'tolower($1)=="kexalgorithms"{print $2; exit}')
      if [[ -n $v && ,$v, != *,(mlkem|sntrup)* ]]; then sinpq+=("$h"); sug+=("KexAlgorithms $pq1,$v"); fi
    fi
    v=$(print -r -- "$g" | awk 'tolower($1)=="forwardagent"{a=tolower($2)} tolower($1)=="forwardx11"{x=tolower($2)} END{s=""; if(a!="" && a!="no") s="agente"; if(x=="yes") s=s (s?",":"") "x11"; print s}')
    if [[ -n $v ]]; then
      if [[ $h == $gen ]]; then fwd_g+=("$v"); else fwd_h+=("$h"); fi
    fi
  done
  for x in ${(f)"$(opciones_bloques)"}; do
    v=${x%%$'\t'*}; g=${x#*$'\t'}; h=${g%%$'\t'*}; g=${g#*$'\t'}
    case $v in
      shk) (( ${shk_h[(Ie)$h]} )) || shk_h+=("$h") ;;
      fwd) (( ${fwd_h[(Ie)$h]} )) || fwd_h+=("$h") ;;
      akt) (( ${akt_h[(Ie)$h]} )) || akt_h+=("$h") ;;
      kex) [[ -n $pq1 && ,$g, != *,(mlkem|sntrup)* ]] && { sinpq+=("$h"); sug+=("KexAlgorithms $pq1,$g") } ;;
    esac
  done

  # Bloques Host cuya línea KexAlgorithms deja fuera los post-cuánticos
  if (( ${#sinpq} )); then
    est WARN "$(L "Sin intercambio post-cuántico en ${(j:, :)sinpq}: su línea KexAlgorithms lo deja fuera, aunque el servidor lo admita." "No post-quantum key exchange on ${(j:, :)sinpq}: its KexAlgorithms line leaves it out, even if the server supports it.")"
    control bloques WARN "$(L 'Bloques Host' 'Host blocks')" "$(L "Sin post-cuántico: ${(j:, :)sinpq}" "No post-quantum: ${(j:, :)sinpq}")" "$(L 'Con algunos servidores, tu configuración deja fuera la protección post-cuántica.' 'With some servers, your configuration leaves out the post-quantum protection.')"
    SIN_PQ_TXT="${(j:, :)sinpq}"
    local paso_pq i
    paso_pq="$(L 'En ~/.ssh/config, cambia su línea KexAlgorithms por esta, con un método post-cuántico delante. Si el servidor no lo admite, ssh usa el siguiente de la lista:' 'In ~/.ssh/config, change their KexAlgorithms line to this one, with a post-quantum method first. If the server does not support it, ssh uses the next one in the list:')"
    for (( i = 1; i <= ${#sinpq}; i++ )); do paso_pq+=$'\n'"${sinpq[i]}:"$'\n'">   ${sug[i]}"; done
    paso bloques 22 "$(L 'Añade un método post-cuántico a los bloques Host que no lo tienen.' 'Add a post-quantum method to the Host blocks that do not have one.')" "$paso_pq"
  else
    est OK "$(L 'Bloques Host: ninguno deja fuera el intercambio post-cuántico.' 'Host blocks: none leaves out the post-quantum key exchange.')"
    control bloques OK "$(L 'Bloques Host' 'Host blocks')" "$(L 'Ninguno deja fuera el post-cuántico' 'None leaves out post-quantum')"
  fi

  # Comprobación de la clave del servidor
  if (( ${#shk_g} )); then
    est FAIL "$(L 'Clave del servidor: no se comprueba en ninguna conexión (StrictHostKeyChecking no o UserKnownHostsFile /dev/null). Un intermediario se puede hacer pasar por el servidor.' 'Server key: it is not checked on any connection (StrictHostKeyChecking no or UserKnownHostsFile /dev/null). A man in the middle can pretend to be the server.')"
    control servidor FAIL "$(L 'Clave de servidor' 'Server key')" "$(L 'No se comprueba en ninguna conexión' 'Not checked on any connection')" "$(L 'Alguien se puede hacer pasar por tus servidores, y ssh no te avisaría.' 'Someone can pretend to be your servers, and ssh would not warn you.')"
    paso servidor 12 "$(L 'Haz que ssh compruebe la clave de los servidores.' 'Make ssh check the key of the servers.')" "$(L 'Quita "StrictHostKeyChecking no" y "UserKnownHostsFile /dev/null" de la parte general de ~/.ssh/config. Para encontrarlas:' 'Remove "StrictHostKeyChecking no" and "UserKnownHostsFile /dev/null" from the general part of ~/.ssh/config. To find them:')"$'\n'"> grep -niE 'stricthostkeychecking|userknownhostsfile' ~/.ssh/config"
  elif (( ${#shk_h} )); then
    est WARN "$(L "Clave del servidor: no se comprueba en ${(j:, :)shk_h}. Hazlo solo con equipos de pruebas que cambian de clave." "Server key: it is not checked on ${(j:, :)shk_h}. Do it only with test machines that change their key.")"
    control servidor WARN "$(L 'Clave de servidor' 'Server key')" "$(L "No se comprueba en ${(j:, :)shk_h}" "Not checked on ${(j:, :)shk_h}")" "$(L 'Alguien se puede hacer pasar por alguno de tus servidores, y ssh no te avisaría.' 'Someone can pretend to be one of your servers, and ssh would not warn you.')"
    paso servidor 24 "$(L "Haz que ssh compruebe la clave de ${(j:, :)shk_h}." "Make ssh check the key of ${(j:, :)shk_h}.")" "$(L "Si ${(j:, :)shk_h} no es un equipo de pruebas, quita \"StrictHostKeyChecking no\" y \"UserKnownHostsFile /dev/null\" de su bloque. Para encontrarlas:" "If ${(j:, :)shk_h} is not a test machine, remove \"StrictHostKeyChecking no\" and \"UserKnownHostsFile /dev/null\" from its block. To find them:")"$'\n'"> grep -niE 'stricthostkeychecking|userknownhostsfile' ~/.ssh/config"
  else
    est OK "$(L 'Clave del servidor: se comprueba en todas las conexiones.' 'Server key: it is checked on all connections.')"
    control servidor OK "$(L 'Clave de servidor' 'Server key')" "$(L 'Se comprueba siempre (StrictHostKeyChecking)' 'Always checked (StrictHostKeyChecking)')"
  fi

  # Reenvío del agente y de X11
  if (( ${#fwd_g} )); then
    est FAIL "$(L 'Reenvío: el agente o X11 van a todos los servidores (ForwardAgent o ForwardX11). Un servidor comprometido podría usar tus claves o tu pantalla.' 'Forwarding: the agent or X11 go to all servers (ForwardAgent or ForwardX11). A compromised server could use your keys or your screen.')"
    control reenvio FAIL "$(L 'Reenvío' 'Forwarding')" "$(L 'Agente o X11, a todos los servidores' 'Agent or X11, to all servers')" "$(L 'Cualquier servidor en el que entres podría usar tus claves o tu pantalla.' 'Any server you log in to could use your keys or your screen.')"
    paso reenvio 14 "$(L 'Desactiva el reenvío del agente y de X11.' 'Turn off agent and X11 forwarding.')" "$(L 'Quita ForwardAgent y ForwardX11 de la parte general de ~/.ssh/config. Si un servidor lo necesita, ponlo solo en su bloque Host. Para saltar a otro servidor, mejor ProxyJump. Para encontrarlas:' 'Remove ForwardAgent and ForwardX11 from the general part of ~/.ssh/config. If a server needs it, put it only in its Host block. To jump to another server, ProxyJump is better. To find them:')"$'\n'"> grep -niE 'forwardagent|forwardx11' ~/.ssh/config"
  elif (( ${#fwd_h} )); then
    est WARN "$(L "Reenvío del agente o de X11 en ${(j:, :)fwd_h}. Úsalo solo con servidores en los que confías; para saltar a otro servidor, mejor ProxyJump." "Agent or X11 forwarding on ${(j:, :)fwd_h}. Use it only with servers that you trust; to jump to another server, ProxyJump is better.")"
    control reenvio WARN "$(L 'Reenvío' 'Forwarding')" "$(L "Agente o X11 en ${(j:, :)fwd_h}" "Agent or X11 on ${(j:, :)fwd_h}")" "$(L 'Algunos servidores pueden usar tus claves o tu pantalla mientras estás conectado.' 'Some servers can use your keys or your screen while you are connected.')"
    paso reenvio 26 "$(L 'Desactiva el reenvío donde no lo necesites.' 'Turn off forwarding where you do not need it.')" "$(L "Si no lo necesitas en ${(j:, :)fwd_h}, quita ForwardAgent y ForwardX11 de su bloque. Para encontrarlas:" "If you do not need it on ${(j:, :)fwd_h}, remove ForwardAgent and ForwardX11 from its block. To find them:")"$'\n'"> grep -niE 'forwardagent|forwardx11' ~/.ssh/config"
  else
    est OK "$(L 'Reenvío del agente y de X11: desactivado.' 'Agent and X11 forwarding: off.')"
    control reenvio OK "$(L 'Reenvío' 'Forwarding')" "$(L 'Desactivado (ForwardAgent, ForwardX11)' 'Off (ForwardAgent, ForwardX11)')"
  fi

  # Claves en el agente sin límite de tiempo (AddKeysToAgent yes o ask; ssh -G dice "true" o "yes"). Mientras están,
  # cualquier programa de tu usuario puede pedirle al agente que firme con ellas. Con un
  # tiempo ("1h"), salen del agente al pasar; ssh -G lo muestra en segundos.
  if [[ $akta == (yes|true|ask) ]]; then
    est WARN "$(L 'Agente: las claves se quedan en el agente hasta que cierras la sesión (AddKeysToAgent yes). Mientras están, cualquier programa tuyo las puede usar sin preguntarte.' 'Agent: the keys stay in the agent until you log out (AddKeysToAgent yes). While they are there, any program of yours can use them without asking you.')"
    control agente WARN "$(L 'Agente' 'Agent')" "$(L 'Claves sin límite de tiempo' 'Keys with no time limit')" "$(L 'Tus claves quedan disponibles para cualquier programa hasta que cierras la sesión.' 'Your keys stay available to any program until you log out.')"
    paso agente 30 "$(L 'Pon un límite de una hora a las claves del agente.' 'Set a one-hour limit for the keys in the agent.')" "$(L 'En ~/.ssh/config, en la línea AddKeysToAgent, cambia yes por 1h. Pasada una hora, la clave sale del agente. Si su contraseña está en el llavero (UseKeychain yes), ssh la vuelve a cargar sin preguntarte. Para encontrar la línea:' 'In ~/.ssh/config, on the AddKeysToAgent line, change yes to 1h. After one hour, the key goes out of the agent. If its passphrase is in the keychain (UseKeychain yes), ssh loads it again without asking you. To find the line:')"$'\n'"> grep -ni addkeystoagent ~/.ssh/config"
  elif (( ${#akt_h} )); then
    est WARN "$(L "Agente: con ${(j:, :)akt_h}, la clave se queda en el agente hasta que cierras la sesión (AddKeysToAgent yes). Mientras está, cualquier programa tuyo la puede usar sin preguntarte." "Agent: with ${(j:, :)akt_h}, the key stays in the agent until you log out (AddKeysToAgent yes). While it is there, any program of yours can use it without asking you.")"
    control agente WARN "$(L 'Agente' 'Agent')" "$(L "Claves sin límite de tiempo: ${(j:, :)akt_h}" "Keys with no time limit: ${(j:, :)akt_h}")" "$(L 'Tus claves quedan disponibles para cualquier programa hasta que cierras la sesión.' 'Your keys stay available to any program until you log out.')"
    paso agente 30 "$(L 'Pon un límite de una hora a las claves del agente.' 'Set a one-hour limit for the keys in the agent.')" "$(L "En ~/.ssh/config, en la línea AddKeysToAgent de ${(j:, :)akt_h}, cambia yes por 1h. Pasada una hora, la clave sale del agente. Si su contraseña está en el llavero (UseKeychain yes), ssh la vuelve a cargar sin preguntarte. Para encontrar las líneas:" "In ~/.ssh/config, on the AddKeysToAgent line of ${(j:, :)akt_h}, change yes to 1h. After one hour, the key goes out of the agent. If its passphrase is in the keychain (UseKeychain yes), ssh loads it again without asking you. To find the lines:")"$'\n'"> grep -ni addkeystoagent ~/.ssh/config"
  fi

  # Permisos
  local yo=$(id -u) m u
  local abierta=0
  local -a perm=() ajenos=() privs=()
  privs=(${(f)"$(claves_privadas)"})
  for x in $DIR_SSH $CFG $privs; do
    [[ -e $x ]] || continue
    u=$(uid_de ${x:A}); m=$(modo_octal ${x:A})
    [[ -n $u && $u != $yo ]] && { ajenos+=("~${x#$CASA}"); continue }
    [[ -z $m ]] && continue
    if [[ $x == $DIR_SSH ]]; then
      (( (8#$m & 8#055) && ! (8#$m & 8#022) )) && abierta=1
      (( (8#$m & 8#022) )) && perm+=("chmod 700 ~/.ssh")
    elif [[ $x == $CFG ]]; then
      (( (8#$m & 8#022) )) && perm+=("chmod 600 ~/.ssh/config")
    else
      (( (8#$m & 8#077) )) && perm+=("chmod 600 $(ruta_cmd "$x")")
    fi
  done
  if (( ${#ajenos} )); then
    est FAIL "$(L "Permisos: el dueño no eres tú: ${(j:, :)ajenos}. Pide ayuda al administrador del Mac." "Permissions: you are not the owner: ${(j:, :)ajenos}. Ask the administrator of the Mac for help.")"
    control dueno FAIL "$(L 'Permisos' 'Permissions')" "$(L "No eres el dueño de ${(j:, :)ajenos}" "You are not the owner of ${(j:, :)ajenos}")" "$(L 'Otro usuario es dueño de ficheros de tu configuración de SSH.' 'Another user owns files of your SSH configuration.')"
    paso dueno 10 "$(L 'Recupera tus ficheros de ~/.ssh.' 'Get your ~/.ssh files back.')" "$(L 'Pide ayuda al administrador: hay que cambiar el dueño a tu usuario. Mira de quién son:' 'Ask the administrator for help: the owner must change to your user. See who owns them:')"$'\n'"> ls -la ~/.ssh"
  fi
  if (( ${#perm} )); then
    est FAIL "$(L 'Permisos: otros usuarios pueden leer tus claves o cambiar tu configuración. ssh puede negarse a usarlas.' 'Permissions: other users can read your keys or change your configuration. ssh can refuse to use them.')"
    control permisos FAIL "$(L 'Permisos' 'Permissions')" "$(L 'Otros usuarios pueden leer tus claves o cambiar tu configuración' 'Other users can read your keys or change your configuration')" "$(L 'Otros usuarios pueden leer tus claves o cambiar tu configuración.' 'Other users can read your keys or change your configuration.')"
    local cmd_p=''
    for x in $perm; do cmd_p+=$'\n'"> $x"; done
    paso permisos 10 "$(L 'Deja tus claves y tu configuración solo para ti.' 'Keep your keys and your configuration only for you.')" "$(L 'Ejecuta:' 'Run:')$cmd_p"
  elif (( abierta && ! ${#ajenos[@]} )); then
    est WARN "$(L 'Permisos: otros usuarios pueden abrir la carpeta ~/.ssh y ver qué claves y qué servidores tienes. Tus claves privadas no las pueden leer.' 'Permissions: other users can open the ~/.ssh folder and see which keys and servers you have. They cannot read your private keys.')"
    control permisos WARN "$(L 'Permisos' 'Permissions')" "$(L 'Otros usuarios pueden abrir ~/.ssh' 'Other users can open ~/.ssh')" "$(L 'Otros usuarios de este equipo pueden ver qué claves y qué servidores tienes.' 'Other users of this computer can see which keys and servers you have.')"
    paso permisos 34 "$(L 'Cierra la carpeta ~/.ssh a los demás usuarios.' 'Close the ~/.ssh folder to other users.')" "$(L 'Este comando no cambia tus claves:' 'This command does not change your keys:')"$'\n'"> chmod 700 ~/.ssh"
  elif (( ! ${#ajenos} )); then
    est OK "$(L 'Permisos de ~/.ssh, de ~/.ssh/config y de las claves privadas: solo para ti.' 'Permissions of ~/.ssh, ~/.ssh/config and the private keys: only for you.')"
    control permisos OK "$(L 'Permisos' 'Permissions')" "$(L 'Solo tú puedes abrir ~/.ssh' 'Only you can open ~/.ssh')"
  fi

  # allowed_signers: la lista con la que git comprueba las firmas en este Mac. Quien la
  # pueda cambiar puede hacer pasar su firma por tuya en este Mac (no cambia tu firma ni
  # lo que muestra GitHub): por eso es WARN. Si es un enlace, cuenta el fichero real.
  local asf='' asr asv
  command -v git >/dev/null 2>&1 && asf=$(git config --get gpg.ssh.allowedSignersFile 2>/dev/null)
  [[ $asf == \~/* ]] && asf="$CASA/${asf#\~/}"
  if [[ -n $asf && -f $asf ]]; then
    asr=${asf:A}
    [[ $asf == $CASA/* ]] && asv="~${asf#$CASA}" || asv=$asf
    u=$(uid_de $asr); m=$(modo_octal $asr)
    if [[ -n $u && $u != $yo ]]; then
      est WARN "$(L "Permisos: el dueño de $asv no eres tú. Es la lista con la que git comprueba tus firmas: otro usuario puede hacer pasar su firma por tuya en este Mac." "Permissions: you are not the owner of $asv. It is the list that git uses to check your signatures: another user can make their signature look like yours on this Mac.")"
      control signers WARN "$(L 'Fichero de firmas' 'Signers file')" "$(L "No eres el dueño de $asv" "You are not the owner of $asv")" "$(L 'Otro usuario puede hacer pasar su firma de git por tuya en este Mac.' 'Another user can make their git signature look like yours on this Mac.')"
      paso signers 34 "$(L 'Usa un allowed_signers tuyo.' 'Use an allowed_signers file of your own.')" "$(L 'Cópialo y dile a git dónde está:' 'Copy it and tell git where it is:')"$'\n'"> cp $asv ~/.ssh/allowed_signers.nuevo"$'\n'"> mv ~/.ssh/allowed_signers.nuevo ~/.ssh/allowed_signers"$'\n'"> git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed_signers"
    elif [[ -n $m ]] && (( (8#$m & 8#022) )); then
      est WARN "$(L "Permisos: otros usuarios pueden cambiar $asv. Es la lista con la que git comprueba tus firmas: podrían hacer pasar su firma por tuya en este Mac." "Permissions: other users can change $asv. It is the list that git uses to check your signatures: they could make their signature look like yours on this Mac.")"
      control signers WARN "$(L 'Fichero de firmas' 'Signers file')" "$(L "Otros usuarios pueden cambiar $asv" "Other users can change $asv")" "$(L 'Otro usuario puede hacer pasar su firma de git por tuya en este Mac.' 'Another user can make their git signature look like yours on this Mac.')"
      paso signers 34 "$(L 'Protege allowed_signers.' 'Protect allowed_signers.')" "$(L 'Así solo tú lo puedes cambiar:' 'With this, only you can change it:')"$'\n'"> chmod 644 $asv"
    fi
  fi

  # Contraseña y formato de las claves privadas
  local cab err
  local -a sin=() viejo=() nocomp=() cambiar=()
  for x in $privs; do
    cab=$(head -n 1 -- "$x" 2>/dev/null)
    if [[ $cab == '-----BEGIN '(RSA|DSA|EC)' PRIVATE KEY-----' ]] && grep -q -e '^Proc-Type: 4,ENCRYPTED' -- "$x" 2>/dev/null; then
      viejo+=("$(nombre_clave "$x")"); cambiar+=("$x"); continue
    fi
    # Sin contraseña, ssh-keygen la abre. Con contraseña, dice "incorrect passphrase". Con
    # otro error (permisos, un tipo que no conoce), no se sabe: no se afirma nada. Una clave
    # de llave física (sk-) sin contraseña sigue necesitando la llave: no se avisa.
    if cab=$(SSH_ASKPASS_REQUIRE=never ssh-keygen -y -P '' -f "$x" </dev/null 2>"$TMPD/err-clave"); then
      [[ $cab == sk-* ]] || { sin+=("$(nombre_clave "$x")"); cambiar+=("$x") }
    else
      err=$(<"$TMPD/err-clave"); [[ $err == *passphrase* ]] || nocomp+=("$(nombre_clave "$x")")
    fi
  done
  if (( ${#sin} + ${#viejo} )); then
    (( ${#sin} )) && est WARN "$(L "Claves sin contraseña: ${(j:, :)sin}. Quien copie el fichero (una copia de seguridad, un robo) puede usarla." "Keys without a passphrase: ${(j:, :)sin}. Anyone who copies the file (a backup, a theft) can use it.")"
    (( ${#viejo} )) && est WARN "$(L "Claves con formato antiguo: ${(j:, :)viejo}. Su contraseña está protegida con MD5, fácil de atacar." "Keys in the old format: ${(j:, :)viejo}. Their passphrase is protected with MD5, which is easy to attack.")"
    (( ${#sin} )) && control contrasena WARN "$(L 'Claves privadas' 'Private keys')" "$(L "Sin contraseña: ${(j:, :)sin}" "No passphrase: ${(j:, :)sin}")" "$(L 'Quien copie el fichero de una clave puede usarla o atacar su contraseña.' 'Anyone who copies a key file can use it or attack its passphrase.')"
    (( ${#viejo} )) && control contrasena WARN "$(L 'Claves privadas' 'Private keys')" "$(L "Con formato antiguo: ${(j:, :)viejo}" "In the old format: ${(j:, :)viejo}")" "$(L 'Quien copie el fichero de una clave puede usarla o atacar su contraseña.' 'Anyone who copies a key file can use it or attack its passphrase.')"
    local cmds='' k
    for k in $cambiar; do cmds+=$'\n'"> ssh-keygen -p -f $(ruta_cmd "$k")"; done
    paso contrasena 32 "$(L 'Pon contraseña a tus claves.' 'Set a passphrase on your keys.')" "$(L 'Pon una (o la misma, para pasar al formato nuevo). La clave no cambia y los servidores no notan nada:' 'Set one (or the same one, to move to the new format). The key does not change and the servers notice nothing:')$cmds"
    paso contrasena 32 "$(L 'Evita escribir la contraseña cada vez (opcional).' 'Avoid typing the passphrase each time (optional).')" "$(L 'Deja que la guarde el llavero de macOS. La clave está en el agente una hora; luego ssh la vuelve a cargar sin preguntarte. Añade estas líneas al principio de ~/.ssh/config (IgnoreUnknown evita un error en el ssh de Homebrew, que no conoce UseKeychain):' 'Let the macOS keychain keep them. The key stays in the agent for one hour; then ssh loads it again without asking you. Add these lines at the start of ~/.ssh/config (IgnoreUnknown avoids an error in the Homebrew ssh, which does not know UseKeychain):')"$'\n'"> Host *"$'\n'">   IgnoreUnknown UseKeychain"$'\n'">   UseKeychain yes"$'\n'">   AddKeysToAgent 1h"
  elif (( ${#privs} > ${#nocomp} )); then
    est OK "$(L 'Claves privadas: tienen contraseña y el formato nuevo.' 'Private keys: they have a passphrase and the new format.')"
    control contrasena OK "$(L 'Claves privadas' 'Private keys')" "$(L 'Con contraseña y formato nuevo' 'With a passphrase and the new format')"
  fi
  (( ${#nocomp} )) && d2 "     Sin comprobar (ssh-keygen no las puede abrir): ${(j:, :)nocomp}." "     Not checked (ssh-keygen cannot open them): ${(j:, :)nocomp}."
  (( ${#nocomp} )) && control sin-abrir SKIP "$(L 'Claves privadas' 'Private keys')" "$(L "No se pueden abrir: ${(j:, :)nocomp}" "They cannot be opened: ${(j:, :)nocomp}")"

  # Claves privadas sin su .pub (o con uno vacío): el tipo se lee del .pub, así que no salen
  # en la tabla ni en el calendario. Las que ssh-keygen no puede abrir ya están dichas arriba.
  local -a spub=(); local cpub='' z
  for x in $privs; do
    clasificar_pub "$x.pub" && continue
    z=$(nombre_clave "$x")
    [[ $'\n'"$(printf '%s\n' "${nocomp[@]}")"$'\n' == *$'\n'"$z"$'\n'* ]] && continue
    spub+=("$z"); cpub+=$'\n'"> ssh-keygen -y -f $(ruta_cmd "$x") > $(ruta_cmd "$x.pub") || rm $(ruta_cmd "$x.pub")"
  done
  if (( ${#spub[@]} )); then
    est WARN "$(L "Claves sin su fichero .pub: ${(j:, :)spub}. El script lee el tipo en el .pub: no sabe si son débiles, y no salen en la tabla ni en el calendario." "Keys without their .pub file: ${(j:, :)spub}. The script reads the type in the .pub: it does not know if they are weak, and they are not in the table or in the timeline.")"
    control sinpub WARN "$(L 'Claves sin .pub' 'Keys without .pub')" "$(L "No se sabe su tipo: ${(j:, :)spub}" "Unknown type: ${(j:, :)spub}")" "$(L 'Tienes claves de las que no se sabe el tipo: podrían ser débiles.' 'You have keys of an unknown type: they could be weak.')"
    paso sinpub 58 "$(L 'Crea el fichero .pub de las claves que no lo tienen.' 'Create the .pub file of the keys that do not have it.')" "$(L 'La clave no cambia. Si tiene contraseña, el comando la pide. Después, este script puede decir su tipo:' 'The key does not change. If it has a passphrase, the command asks for it. After that, this script can tell its type:')$cpub"
  fi

  # ¿Este Mac acepta conexiones SSH? Sin sudo: se intenta abrir el puerto 22 local.
  # Siempre deja constancia, esté activada o no.
  local abierto=0 nak=0 rl
  if zmodload zsh/net/tcp 2>/dev/null && ztcp 127.0.0.1 22 2>/dev/null; then
    abierto=1; ztcp -c $REPLY 2>/dev/null
  fi
  # ¿Sesión remota? launchctl lo dice sin sudo: "enabled" o "disabled" (en versiones
  # antiguas, "false" = no desactivada, "true" = desactivada). Si no lo dice, no se afirma.
  rl=$(launchctl print-disabled system 2>/dev/null | awk -F'=>' '/"com\.openssh\.sshd"/{gsub(/[ \t]/, "", $2); print $2; exit}')
  if (( abierto )); then
    [[ -f $DIR_SSH/authorized_keys ]] && nak=$(grep -cvE -e '^[[:space:]]*(#|$)' -- "$DIR_SSH/authorized_keys" 2>/dev/null)
    if [[ $rl == (enabled|false) ]]; then
      est WARN "$(L 'Este Mac acepta conexiones SSH (Sesión remota activada).' 'This Mac accepts SSH connections (Remote Login on).')"
      control remota WARN "$(L 'Sesión remota' 'Remote Login')" "$(L 'Activada' 'On')" "$(L 'Este Mac acepta conexiones SSH desde otros equipos.' 'This Mac accepts SSH connections from other computers.')"
      local mayor
      mayor=$(sw_vers -productVersion 2>/dev/null); mayor=${mayor%%.*}
      [[ $mayor == <-> ]] && (( mayor >= 27 )) && d2 "     En macOS 27, su servidor SSH funciona sin aislamiento (sandbox): CVE-2026-106588, gravedad baja." "     On macOS 27, its SSH server runs without isolation (sandbox): CVE-2026-106588, low severity."
    else
      est WARN "$(L 'Hay un servidor SSH en el puerto 22 de este Mac, y no es la Sesión remota de macOS.' 'There is an SSH server on port 22 of this Mac, and it is not the macOS Remote Login.')"
      control remota WARN "$(L 'Puerto 22' 'Port 22')" "$(L 'Otro programa acepta conexiones SSH' 'Another program accepts SSH connections')" "$(L 'Este Mac acepta conexiones SSH desde otros equipos.' 'This Mac accepts SSH connections from other computers.')"
    fi
    (( nak )) && d2 "     Claves que pueden entrar con tu usuario: $nak (~/.ssh/authorized_keys)." "     Keys that can log in as your user: $nak (~/.ssh/authorized_keys)."
    if [[ $rl == (enabled|false) ]]; then
      paso remota 34 "$(L 'Desactiva la Sesión remota, salvo que la uses.' 'Turn off Remote Login, unless you use it.')" "$(L 'Si no necesitas entrar en este Mac desde otro equipo, desactívala en Ajustes del Sistema > General > Compartir. Si la necesitas, revisa que conoces todas las claves de ~/.ssh/authorized_keys y mantén macOS al día.' 'If you do not need to log in to this Mac from another computer, turn it off in System Settings > General > Sharing. If you need it, check that you know all the keys in ~/.ssh/authorized_keys and keep macOS up to date.')"
    else
      paso remota 34 "$(L 'Mira qué programa usa el puerto 22.' 'See which program uses port 22.')" "$(L 'Puede ser una máquina virtual o un contenedor. Si no lo necesitas, ciérralo o quítale ese puerto:' 'It can be a virtual machine or a container. If you do not need it, close it or remove that port from it:')"$'\n'"> lsof -nP -iTCP:22 -sTCP:LISTEN"
    fi
  elif [[ $rl == (enabled|false) ]]; then
    est WARN "$(L 'Sesión remota: activada en el sistema, pero no responde en el puerto 22. Si no la necesitas, desactívala.' 'Remote Login: on in the system, but it does not answer on port 22. If you do not need it, turn it off.')"
    control remota WARN "$(L 'Sesión remota' 'Remote Login')" "$(L 'Activada, pero no responde' 'On, but it does not answer')" "$(L 'La Sesión remota está activada en este Mac.' 'Remote Login is on on this Mac.')"
    paso remota 34 "$(L 'Desactiva la Sesión remota, salvo que la uses.' 'Turn off Remote Login, unless you use it.')" "$(L 'Si no necesitas entrar en este Mac desde otro equipo, desactívala en Ajustes del Sistema > General > Compartir.' 'If you do not need to log in to this Mac from another computer, turn it off in System Settings > General > Sharing.')"
  else
    if [[ $rl == (disabled|true) ]]; then
      est OK "$(L 'Este Mac no acepta conexiones SSH (Sesión remota desactivada).' 'This Mac does not accept SSH connections (Remote Login off).')"
      control remota OK "$(L 'Sesión remota' 'Remote Login')" "$(L 'Desactivada (servidor sshd)' 'Off (sshd server)')"
    else
      est OK "$(L 'Este Mac no acepta conexiones SSH (puerto 22 cerrado).' 'This Mac does not accept SSH connections (port 22 closed).')"
      control remota OK "$(L 'Sesión remota' 'Remote Login')" "$(L 'No acepta conexiones (puerto 22 cerrado)' 'It accepts no connections (port 22 closed)')"
    fi
  fi
  return 0
}

# ---------- 5. Historial ----------

lineas_kex() {   # líneas KexAlgorithms de un fichero, con número (solo nombres de métodos)
  [[ -s $1 ]] || return 0
  grep -niE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$1" | sed "s/^\([0-9]*\):[[:space:]]*/     $(L línea line) \1: /"
}

# El fichero sin las líneas de este script (marca, Match all, KexAlgorithms y Ciphers que
# siguen) y sin líneas en blanco. Si dos copias dan lo mismo, nadie más cambió el fichero.
sin_lineas_script() {
  [[ -f $1 ]] || return 0
  awk -v m1="$MARCA" -v m2="$MARCA_ANTIGUA" -v m3="$MARCA_LINUX" '
    $0==m1 || $0==m2 || $0==m3 { dentro=1; next }
    dentro { t=$0; gsub(/^[ \t]+|[ \t]+$/, "", t); l=tolower(t)
             if (l == "match all" || l ~ /^(kexalgorithms|ciphers)([ \t=]|$)/) next
             dentro=0 }
    /^[ \t]*$/ { next }
    { print }' "$1"
}
# Solo las líneas de este script (sin la marca).
lineas_script() {
  [[ -f $1 ]] || return 0
  awk -v m1="$MARCA" -v m2="$MARCA_ANTIGUA" -v m3="$MARCA_LINUX" '
    $0==m1 || $0==m2 || $0==m3 { dentro=1; next }
    dentro { t=$0; gsub(/^[ \t]+|[ \t]+$/, "", t); l=tolower(t)
             if (l == "match all" || l ~ /^(kexalgorithms|ciphers)([ \t=]|$)/) { print t; next }
             dentro=0 }' "$1"
}

paso_historial() {
  titulo "5. $(L Historial History)"
  local c
  local -a copias con_fecha=()
  for c in "$DIR_SSH/$PREFIJO_BAK"*(N.) "$DIR_SSH/$PREFIJO_BAK_ANTIGUO"*(N.); do
    [[ ${c:t} =~ '([0-9]{8}-[0-9]{6})' ]] && con_fecha+=("${match[1]}|$c")
  done
  copias=( ${${(o)con_fecha}#*|} )   # en orden de fecha
  if (( ${#copias} == 0 )); then
    d2 "Este script no ha hecho cambios en tu usuario." "This script has made no changes for your user."
    return 0
  fi
  d2 "Cambios que este script hizo en tu ~/.ssh/config con tu permiso, del más antiguo al más reciente. Antes de cada cambio, guarda una copia." \
     "Changes that this script made in your ~/.ssh/config with your permission, oldest first. Before each change, it saves a copy."

  local fiable=0 actual_real actual_rec
  actual_real=$(lista_kex "${CLIENTES[1]}") || actual_real=''
  actual_rec=$(efectivo_con "$CFG") || actual_rec=''
  [[ -n $actual_real && $actual_real == $actual_rec ]] && fiable=1

  local i antes despues fecha nombre otras ef_a ef_d que_paso lin cuantas
  for (( i = 1; i <= ${#copias}; i++ )); do
    antes=${copias[i]}
    if (( i < ${#copias} )); then despues=${copias[i+1]}; else despues=$CFG; fi
    nombre=${antes:t}
    fecha=''
    [[ $nombre =~ '([0-9]{8}-[0-9]{6})' ]] && fecha=${match[1]}
    if [[ $IDIOMA == en ]]; then fecha="${fecha[1,4]}-${fecha[5,6]}-${fecha[7,8]} ${fecha[10,11]}:${fecha[12,13]}"
    else fecha="${fecha[7,8]}/${fecha[5,6]}/${fecha[1,4]} ${fecha[10,11]}:${fecha[12,13]}"; fi

    if ! tiene_marca "$antes" && tiene_marca "$despues"; then que_paso=$(L 'Mejora aplicada.' 'Improvement applied.')
    elif tiene_marca "$antes" && ! tiene_marca "$despues"; then que_paso=$(L 'Mejora deshecha.' 'Improvement undone.')
    elif [[ $(lineas_script "$antes") != "$(lineas_script "$despues")" ]]; then que_paso=$(L 'Líneas de la mejora actualizadas.' 'Improvement lines updated.')
    else que_paso=$(L 'Copia sin cambios en las líneas de la mejora.' 'Copy without changes in the improvement lines.'); fi
    [[ $nombre == *-noexistia-* ]] && que_paso+=" $(L 'Antes no había ~/.ssh/config.' 'There was no ~/.ssh/config before.')"

    di "$i. $fecha. $que_paso"
    if (( fiable )); then
      ef_a=$(efectivo_con "$antes") || ef_a=''
      if [[ $despues == $CFG ]]; then ef_d=$actual_real; else ef_d=$(efectivo_con "$despues") || ef_d=''; fi
      di "   $(L 'Primer método antes:  ' 'First method before: ') ${ef_a%%,*} ($(tipo "${ef_a%%,*}"))"
      di "   $(L 'Primer método después:' 'First method after:  ') ${ef_d%%,*} ($(tipo "${ef_d%%,*}"))"
    else
      di "   $(L 'Líneas KexAlgorithms antes' 'KexAlgorithms lines before'):"
      lin=$(lineas_kex "$antes"); if [[ -n $lin ]]; then print -r -- "$lin"; else di "     $(L '(ninguna)' '(none)')"; fi
      di "   $(L 'Líneas KexAlgorithms después' 'KexAlgorithms lines after'):"
      if [[ -f $despues ]]; then lin=$(lineas_kex "$despues"); else lin=''; fi
      if [[ -n $lin ]]; then print -r -- "$lin"; else di "     $(L '(ninguna)' '(none)')"; fi
    fi
    if [[ $nombre == *-noexistia-* ]]; then di "   $(L Registro Record): ~/.ssh/$nombre"
    else di "   $(L 'Copia de antes' 'Copy from before'): ~/.ssh/$nombre"; fi
    # Lo que cambió en el fichero fuera de este script, entre este cambio y el siguiente
    # (o hasta hoy). Las líneas del script y las líneas en blanco no cuentan.
    if [[ -f $despues ]]; then
      otras=$(diff <(sin_lineas_script "$antes") <(sin_lineas_script "$despues") 2>/dev/null | grep -cE '^[<>]')
      if (( otras > 0 )); then
        if (( otras == 1 )); then cuantas=$(L '1 línea cambiada por ti o por otro programa' '1 line changed by you or by another program')
        else cuantas=$(L "$otras líneas cambiadas por ti o por otro programa" "$otras lines changed by you or by another program"); fi
        if [[ $despues == $CFG ]]; then
          di "   $(L 'Desde entonces' 'Since then'): $cuantas."
        else
          di "   $(L "Después, hasta el cambio $(( i + 1 ))" "Then, until change $(( i + 1 ))"): $cuantas."
        fi
      fi
    fi
  done
}

# ---------- aplicar la mejora ----------

construir_linea() {   # línea KexAlgorithms: los post-cuánticos que admiten todos los ssh, en ORDEN_PQ
  local bin a
  local -a algs=() adm
  for a in $ORDEN_PQ; do
    [[ $a == $ALG_SNTRUP_OLD ]] && (( ${algs[(Ie)$ALG_SNTRUP]} )) && continue   # el mismo, con su nombre antiguo
    for bin in $CLIENTES; do
      adm=(${(f)"$(pq_admitidos "$bin")"})
      (( ${adm[(Ie)$a]} )) || continue 2
    done
    algs+=("$a")
  done
  (( ${#algs} )) || return 1
  print -r -- "KexAlgorithms ^${(j:,:)algs}"
}

construir_cifrado() {   # línea Ciphers, si todos los ssh admiten AES-256-GCM
  local bin
  for bin in $CLIENTES; do cifrado_admitido "$bin" || return 1; done
  print -r -- "Ciphers ^$ALG_CIFRADO"
}

construir_bloque() {   # líneas que el script pone bajo "Match all", una por línea
  local l
  l=$(construir_linea) || return 1
  print -r -- "$l"
  construir_cifrado || true
}

bloque_actual() {   # líneas que el script puso bajo su marca en ~/.ssh/config
  [[ -f $CFG ]] || return 0
  awk -v m1="$MARCA" -v m2="$MARCA_ANTIGUA" -v m3="$MARCA_LINUX" '
    $0==m1 || $0==m2 || $0==m3 { dentro=1; next }
    dentro { t=$0; gsub(/^[ \t]+|[ \t]+$/, "", t); l=tolower(t)
             if (l == "match all") next
             if (l ~ /^(kexalgorithms|ciphers)([ \t=]|$)/) { print t; next }
             dentro=0 }' "$CFG"
}

preparar_nuevo() {   # preparar_nuevo destino lineas existia -> config actual + bloque al final
  local destino=$1 linea=$2 existia=$3 l
  {
    if (( existia )); then
      cat -- "$CFG"
      if [[ -s $CFG ]]; then   # línea en blanco de separación, solo si el fichero tiene algo
        [[ $(tail -c 1 -- "$CFG" | od -An -c | tr -d ' ') != '\n' ]] && print
        print
      fi
    fi
    print -r -- "$MARCA"
    print -r -- 'Match all'
    for l in ${(f)linea}; do print -r -- "  $l"; done
  } > "$destino"
}

validar_nuevo() {   # prueba el fichero nuevo completo (con la config del sistema) con cada ssh
  local f=$1 quiere_cifrado=$2 bin lista
  for bin in $CLIENTES; do
    lista=$(efectivo_con "$f" "$bin") || return 1
    es_pq "${lista%%,*}" || return 1
    (( quiere_cifrado )) && { [[ $(cifrado_con "$f" "$bin") == $ALG_CIFRADO ]] || return 1 }
  done
  return 0
}

aplicar() {
  local linea l quiere_cifrado=0
  linea=$(construir_bloque) || return 1
  [[ $linea == *$'\n'Ciphers* ]] && quiere_cifrado=1
  titulo "$(L Mejora Improvement)"
  d2 "Líneas para el final de ~/.ssh/config:" "Lines for the end of ~/.ssh/config:"
  di "  Match all"
  for l in ${(f)linea}; do di "    $l"; done
  if (( quiere_cifrado )); then
    d2 "Efecto: primero, los intercambios de claves post-cuánticos y el cifrado AES-256-GCM. Los demás siguen disponibles." \
       "Effect: first, the post-quantum key exchanges and the AES-256-GCM cipher. The others stay available."
  else
    d2 "Efecto: los post-cuánticos van primero. Los demás siguen disponibles." \
       "Effect: post-quantum methods go first. The others stay available."
  fi
  d2 "Los bloques Host anteriores siguen mandando para sus servidores." "Earlier Host blocks still decide for their servers."
  if [[ -f $CFG ]]; then d2 "Antes del cambio, el script guarda una copia de ~/.ssh/config." "Before the change, the script saves a copy of ~/.ssh/config."
  else d2 "No hay ~/.ssh/config. El script lo crea con estas líneas." "There is no ~/.ssh/config. The script creates it with these lines."; fi

  local existia=0 prueba
  [[ -f $CFG ]] && existia=1
  prueba=$(mktemp "$TMPD/t.XXXXXX") || error "$(L 'no se puede crear un fichero temporal.' 'a temporary file cannot be created.')"
  preparar_nuevo "$prueba" "$linea" $existia
  if ! validar_nuevo "$prueba" $quiere_cifrado; then
    est FAIL "$(L 'Prueba previa (en un fichero aparte).' 'Test before the change (in a separate file).')"
    analizar_kex "$CFG"
    local i
    for (( i = 1; i <= ${#KX_N}; i++ )); do
      if (( KX_GLOBAL[i] && ! KX_EFECTO[i] )); then
        di "$(L "La línea ${KX_N[i]} de tu ~/.ssh/config es general y manda sobre la nueva:" "Line ${KX_N[i]} of your ~/.ssh/config is general and wins over the new one:")"
        di "  ${KX_TXT[i]}"
        SIGUIENTE=$(L "Siguiente paso: quita o cambia esa línea y ejecuta el script otra vez." "Next step: remove or change that line and run the script again.")
        break
      fi
    done
    ESTADO="$(estado_kex) $(L 'La prueba previa no es correcta. No hay cambios.' 'The test before the change is not correct. No changes.')"
    return 1
  fi
  est OK "$(L 'Prueba previa (en un fichero aparte).' 'Test before the change (in a separate file).')"

  if (( POLITICA_RESTRICTIVA )); then
    print
    est WARN "$(L "El Mac usa una lista cerrada de métodos ($POLITICA_NOMBRE)." "The Mac uses a closed list of methods ($POLITICA_NOMBRE).")"
    d2 "Normalmente la define la empresa, por ejemplo para cumplir FIPS 140." "Usually the company sets it, for example to comply with FIPS 140."
    d2 "La mejora anula esta lista para tu usuario. Consulta antes al administrador del Mac." \
       "The improvement overrides this list for your user. Ask the Mac administrator first."
    local r clave=$(L ANULAR OVERRIDE)
    [[ -t 0 ]] || error "$(L 'no hay una Terminal para responder.' 'there is no Terminal to answer.')" "$(L 'Ejecuta el script en Terminal.' 'Run the script in Terminal.')"
    leer r "$(L "Para continuar, escribe $clave. Para cancelar, pulsa Intro: " "To continue, type $clave. To cancel, press Return: ")" || r=''
    [[ $r == $clave ]] || { ESTADO="$(estado_kex) $(L 'Mejora cancelada.' 'Improvement cancelled.')"; return 1 }
  fi

  print
  preguntar_si "$(L '¿Aplicar la mejora?' 'Apply the improvement?')" || { ESTADO="$(estado_kex) $(L 'Mejora cancelada.' 'Improvement cancelled.')"; SIGUIENTE=''; return 1 }

  local creo_dir=0
  if [[ ! -d $DIR_SSH ]]; then
    mkdir -m 700 -- "$DIR_SSH" || error "$(L 'no se puede crear ~/.ssh.' '~/.ssh cannot be created.')"
    creo_dir=1
  fi

  local bak nuevo
  bak=$(copia_seguridad) || error "$(L 'no se puede guardar la copia.' 'the copy cannot be saved.')" "$(L '~/.ssh/config no tiene cambios.' '~/.ssh/config has no changes.')"
  BAK_EN_CURSO=$bak
  nuevo=$(mktemp "$TMPD/t.XXXXXX") || falla_sin_cambios "$(L 'no se puede crear un fichero temporal.' 'a temporary file cannot be created.')"
  preparar_nuevo "$nuevo" "$linea" $existia || falla_sin_cambios "$(L 'no se puede preparar el fichero nuevo.' 'the new file cannot be prepared.')"
  escribir_atomico "$CFG" "$nuevo" || falla_sin_cambios "$(L 'no se puede escribir ~/.ssh/config.' '~/.ssh/config cannot be written.')"
  if (( existia )); then
    QUE_CAMBIO=$(L 'líneas añadidas al final de ~/.ssh/config.' 'lines added at the end of ~/.ssh/config.')
    SIGUIENTE="$(L 'Copia' 'Copy'): ~/.ssh/${bak:t}"$'\n'
  else
    QUE_CAMBIO=$(L '~/.ssh/config creado con las líneas de la mejora.' '~/.ssh/config created with the improvement lines.')
    SIGUIENTE="$(L Registro Record): ~/.ssh/${bak:t}"$'\n'
  fi
  SIGUIENTE+="$(L 'Para deshacer' 'To undo'): zsh ${SCRIPT:t} $(L --deshacer --undo)"$'\n'
  SIGUIENTE+=$(L 'Solo cambia tu usuario. En otras cuentas, ejecuta el script otra vez.' 'Only your user changes. On other accounts, run the script again.')

  titulo "$(L Verificación Verification)"
  local bin lista fallo=0
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -n $lista ]] && es_pq "${lista%%,*}"; then
      est OK "$bin: ${lista%%,*}"
    else
      est FAIL "$bin: ${${lista%%,*}:-$(L 'sin dato' 'no data')}"; fallo=1
    fi
    if (( quiere_cifrado )); then
      l=$(primer_cifrado "$bin")
      if [[ $l == $ALG_CIFRADO ]]; then est OK "$bin, $(L cifrado cipher): $l"
      else est FAIL "$bin, $(L cifrado cipher): ${l:-$(L 'sin dato' 'no data')}"; fallo=1; fi
    fi
  done

  BAK_EN_CURSO=''

  if (( fallo )); then
    if (( existia )); then
      escribir_atomico "$CFG" "$bak" && rm -f -- "$bak"
    else
      rm -f -- "$CFG" && rm -f -- "$bak"   # el registro solo se borra si se borró el fichero
    fi
    if { (( existia )) && cmp -s -- "$CFG" "$nuevo" } || { (( ! existia )) && [[ -e $CFG ]] }; then
      ESTADO=$(L 'error. La verificación falló y no se pudo restaurar ~/.ssh/config.' 'error. The verification failed and ~/.ssh/config could not be restored.')
      QUE_CAMBIO=$(L 'líneas añadidas (sin verificar).' 'lines added (not verified).')
      SIGUIENTE="$(L 'Revisa ~/.ssh/config. Copia' 'Check ~/.ssh/config. Copy'): ~/.ssh/${bak:t}"
      return 3
    else
      ESTADO="$(estado_kex) $(L 'La verificación falló.' 'The verification failed.')"
      QUE_CAMBIO=$(L 'ninguno. El script restauró el estado anterior.' 'none. The script restored the previous state.')
      (( creo_dir )) && QUE_CAMBIO+=" $(L 'Queda la carpeta ~/.ssh vacía.' 'The empty ~/.ssh folder remains.')"
      SIGUIENTE=''
    fi
    return 1
  fi
  ESTADO=$(L 'post-cuántico. Mejora aplicada y verificada.' 'post-quantum. Improvement applied and verified.')
  return 0
}

# ---------- deshacer ----------

deshacer() {
  comprobar_fichero_config
  if ! ya_aplicado; then
    d2 "~/.ssh/config no tiene la línea de este script." "~/.ssh/config does not have the line of this script."
    d2 "El script no quita líneas manuales." "The script does not remove manual lines."
    ESTADO=$(L 'sin cambios que deshacer.' 'no changes to undo.')
    return 0
  fi
  d2 "El script quita sus líneas de ~/.ssh/config. El resto no cambia." "The script removes its lines from ~/.ssh/config. The rest does not change."
  d2 "Antes del cambio, el script guarda una copia." "Before the change, the script saves a copy."
  preguntar_si "$(L '¿Quitar las líneas?' 'Remove the lines?')" || { ESTADO=$(L 'cancelado.' 'cancelled.'); return 1 }
  local bak nuevo
  bak=$(copia_seguridad) || error "$(L 'no se puede guardar la copia.' 'the copy cannot be saved.')" "$(L '~/.ssh/config no tiene cambios.' '~/.ssh/config has no changes.')"
  BAK_EN_CURSO=$bak
  nuevo=$(mktemp "$TMPD/t.XXXXXX") || falla_sin_cambios "$(L 'no se puede crear un fichero temporal.' 'a temporary file cannot be created.')"
  # Quita la marca, el "Match all" de detrás y una línea KexAlgorithms y otra Ciphers: las
  # que puso el script. Si el usuario ha escrito otras debajo, son suyas y se quedan.
  # También quita la línea en blanco que el script deja justo antes de la marca.
  awk -v m1="$MARCA" -v m2="$MARCA_ANTIGUA" -v m3="$MARCA_LINUX" '
    function vaciar() { while (blancos > 0) { print ""; blancos-- } }
    function soltar(  i) { for (i = 1; i <= n; i++) print esp[i]; n = 0 }
    $0==m1 || $0==m2 || $0==m3 {
      if (salta == 2) { if (n > 0 && esp[n] ~ /^[ \t]*$/) n--; soltar() }
      if (blancos > 0) blancos--
      vaciar(); salta = 1; general = kex = cif = 0; next }
    salta == 1 { t = tolower($0); gsub(/^[ \t]+|[ \t]+$/, "", t)
      if (t == "match all" && !general) { general = 1; next }
      if (t ~ /^kexalgorithms[ \t=]/ && !kex) { kex = 1; next }
      if (t ~ /^ciphers[ \t=]+\^?aes256-gcm@openssh\.com/ && !cif) { cif = 1; next }
      salta = 2 }
    # Líneas del usuario debajo: si son opciones sueltas, valían para todos los servidores
    # gracias a "Match all". Se deja esa línea para que sigan valiendo igual.
    salta == 2 { t = tolower($1)
      if (t == "" || t ~ /^#/) { esp[++n] = $0; next }
      if (general && t !~ /^(host|match)([=]|$)/) print "Match all"
      soltar(); salta = 0 }
    /^[ \t]*$/ { blancos++; next }
    { vaciar(); print }
    END { vaciar(); soltar() }' "$CFG" > "$nuevo" || falla_sin_cambios "$(L 'no se puede preparar el fichero.' 'the file cannot be prepared.')"
  escribir_atomico "$CFG" "$nuevo" || falla_sin_cambios "$(L 'no se puede escribir ~/.ssh/config.' '~/.ssh/config cannot be written.')"
  QUE_CAMBIO=$(L 'líneas del script quitadas de ~/.ssh/config.' 'script lines removed from ~/.ssh/config.')
  SIGUIENTE="$(L 'Copia' 'Copy'): ~/.ssh/${bak:t}"$'\n'"$(L 'Para aplicar la mejora otra vez' 'To apply the improvement again'): zsh ${SCRIPT:t}"
  BAK_EN_CURSO=''
  local primero=${$(lista_kex "${CLIENTES[1]}")%%,*}
  ESTADO="$(L 'mejora deshecha. Primer método' 'improvement undone. First method'): ${primero:-$(L 'sin dato' 'no data')} ($(tipo "$primero"))."
}

# ---------- servidores ----------

typeset -gi N_INVALIDA=0
# Servidores por estado (solo el nombre que eligió el usuario)
typeset -ga S_CORRECTO S_MAC_PQ S_MAC_HOST S_TEMPORAL S_REVISAR S_SIN_CONEXION K_CAMBIAR K_SERVIDOR S_SHA1 S_FALLO_SHA1 S_WARN_A_FAIL

# Una sola conexión, sin iniciar sesión:
# - sin ningún método de autenticación (no se ofrece ninguna clave ni contraseña);
# - sin leer ni escribir la lista de servidores conocidos (known_hosts);
# - sin pasar por otros servidores (ProxyJump o ProxyCommand), donde sí habría que entrar;
# - con -vv, para leer lo que admite el servidor (su propuesta KEXINIT y server-sig-algs).
sondear() {   # sondear destino puerto -> salida de ssh -vv
  local destino=$1 puerto=$2
  local -a opp=()
  [[ -n $puerto ]] && opp=(-p "$puerto")   # sin puerto: manda ~/.ssh/config (o el 22)
  # ConnectTimeout no cubre a un servidor que acepta y luego calla: a los 20 s se corta.
  "${CLIENTES[1]}" -vv $opp \
      -o BatchMode=yes -o ConnectTimeout=5 -o ControlPath=none -o UpdateHostKeys=no \
      -o ClearAllForwardings=yes -o PermitLocalCommand=no \
      -o PubkeyAuthentication=no -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
      -o HostbasedAuthentication=no -o GSSAPIAuthentication=no -o IdentityAgent=none \
      -o UserKnownHostsFile=/dev/null -o GlobalKnownHostsFile=/dev/null \
      -o StrictHostKeyChecking=no -o CheckHostIP=no -o VerifyHostKeyDNS=no \
      -o ProxyJump=none -o ProxyCommand=none \
      "$destino" true > "$TMPD/sondeo" 2>&1 </dev/null &
  local pid=$! i
  for i in {1..200}; do kill -0 $pid 2>/dev/null || break; sleep 0.1; done
  kill $pid 2>/dev/null && print -r -- 'Connection timed out' >> "$TMPD/sondeo"
  wait $pid 2>/dev/null
  tr -d '\r' < "$TMPD/sondeo"   # ssh puede terminar líneas con \r
}

# Orden de preferencia (de mejor a peor) para elegir el máximo que admite el servidor.
readonly -a RANGO_KEX=(mlkem768x25519-sha256 sntrup761x25519-sha512 sntrup761x25519-sha512@openssh.com
  mlkem1024nistp384-sha384 mlkem768nistp256-sha256 ecdh-sha2-nistp521 ecdh-sha2-nistp384
  diffie-hellman-group18-sha512 diffie-hellman-group16-sha512 curve25519-sha256 curve25519-sha256@libssh.org
  ecdh-sha2-nistp256 diffie-hellman-group-exchange-sha256 diffie-hellman-group14-sha256)
readonly -a RANGO_FIRMA=(ssh-mldsa87-p384 ssh-mldsa44-ed25519 ecdsa-sha2-nistp521 ecdsa-sha2-nistp384
  rsa-sha2-512 rsa-sha2-256 ssh-ed25519 ecdsa-sha2-nistp256 sk-ssh-ed25519@openssh.com
  sk-ecdsa-sha2-nistp384@openssh.com sk-ecdsa-sha2-nistp256@openssh.com ssh-rsa)

mejor_de() {   # mejor_de "lista,del,servidor" "lista,admitida,por,el,cliente" rango... -> mejor común
  local srv=",$1," cli=",$2," a; shift 2
  for a in "$@"; do
    [[ $srv == *,$a,* ]] || continue
    [[ $cli == ,, || $cli == *,$a,* ]] && { print -r -- "$a"; return 0 }
  done
  return 1
}

# Nombres cortos para la tabla
corto_clave() {   # corto_clave tipo [bits_rsa]
  case $1 in
    ssh-mldsa44-ed25519) print -r -- 'MLDSA44+Ed' ;;
    ssh-mldsa87-p384)    print -r -- 'MLDSA87+P384' ;;
    ecdsa-sha2-nistp521) print -r -- 'ECDSA-P521' ;;
    ecdsa-sha2-nistp384) print -r -- 'ECDSA-P384' ;;
    ecdsa-sha2-nistp256|sk-ecdsa-sha2-nistp256@openssh.com) print -r -- 'ECDSA-P256' ;;
    ssh-ed25519|sk-ssh-ed25519@openssh.com) print -r -- 'Ed25519' ;;
    rsa-sha2-*|ssh-rsa)
      if [[ ${2:-} == <-> ]]; then
        if (( $2 >= 3072 )); then print -r -- 'RSA-3072+'; else print -r -- "RSA-$2"; fi
      else print -r -- 'RSA-?'; fi ;;
    '') print -r -- '-' ;;
    *)  print -r -- "$1" ;;
  esac
}
corto_kex() {   # nombre corto (15 caracteres como máximo) para la tabla
  case $1 in
    mlkem768x25519-sha256) print -r -- 'mlkem768x25519' ;;
    mlkem768nistp256-sha256) print -r -- 'mlkem768p256' ;;
    mlkem1024nistp384-sha384) print -r -- 'mlkem1024p384' ;;
    sntrup761x25519-sha512*) print -r -- 'sntrup761x25519' ;;
    curve25519-sha256*) print -r -- 'curve25519' ;;
    ecdh-sha2-nistp*) print -r -- "ecdh-${1#ecdh-sha2-}" ;;
    diffie-hellman-group-exchange-*) print -r -- "dh-gex-${1##*-}" ;;
    diffie-hellman-group*-*) local g=${1#diffie-hellman-group}; print -r -- "dh-group${g%%-*}" ;;
    '') print -r -- '-' ;;
    *) print -r -- "${1[1,15]}" ;;
  esac
}
es_temporal_kex() { [[ $1 == (ecdh-sha2-nistp384|ecdh-sha2-nistp521|diffie-hellman-group16-sha512|diffie-hellman-group18-sha512) ]] }

# Claves que usa ssh con un servidor: las IdentityFile de "ssh -G" que existen en el Mac.
# CLAVES_DEFECTO=1 si ~/.ssh/config no elige ninguna clave para ese servidor (ssh ofrece las
# de siempre: id_rsa, id_ecdsa, id_ed25519...).
typeset -g CLAVES_DEFECTO=0
claves_para() {   # claves_para destino puerto -> rutas de *.pub, una por línea
  local destino=$1 puerto=$2 f con sin
  local -a opp=()
  [[ -n $puerto ]] && opp=(-p "$puerto")
  con=$("${CLIENTES[1]}" -G $opp -o ProxyJump=none -o ProxyCommand=none "$destino" 2>/dev/null | awk 'tolower($1)=="identityfile"{ $1=""; sub(/^ /,""); print }')
  sin=$("${CLIENTES[1]}" -F /dev/null -G $opp "$destino" 2>/dev/null | awk 'tolower($1)=="identityfile"{ $1=""; sub(/^ /,""); print }')
  if [[ $con == $sin ]]; then CLAVES_DEFECTO=1; else CLAVES_DEFECTO=0; fi
  for f in ${(f)con}; do
    [[ $f == \~/* ]] && f="$CASA/${f#\~/}"
    [[ -f "$f.pub" && ! -L "$f.pub" ]] && print -r -- "$f.pub"
  done
}

# Tamaño de la clave RSA del servidor: ssh-keyscan (sin autenticación, no escribe nada).
bits_rsa_servidor() {   # bits_rsa_servidor destino puerto -> bits o nada
  local destino=$1 puerto=$2 host port kscan
  kscan=${CLIENTES[1]:h}/ssh-keyscan
  [[ -x $kscan ]] || kscan=$(whence -p ssh-keyscan 2>/dev/null) || return 0
  local -a opp=()
  [[ -n $puerto ]] && opp=(-p "$puerto")
  read -r host port <<< "$("${CLIENTES[1]}" -G $opp "$destino" 2>/dev/null | awk 'tolower($1)=="hostname"{h=$2} tolower($1)=="port"{p=$2} END{print h, p}')"
  [[ -n $host && $port == <1-65535> ]] || return 0
  "$kscan" -T 5 -t rsa -p "$port" -- "$host" 2>/dev/null | ssh-keygen -l -f - 2>/dev/null | awk 'NR==1{print $1}'
}

# Fila de la tabla. Columnas: nombre, estado, método, clave del servidor, tipos de clave tuya
# que acepta y nota.
typeset -gi ANCHO=10
fila() {   # fila nombre est kex hk ak nota1 [nota2...]: una nota por línea, en su columna
  local n=$1 e=$2 k=$3 h=$4 a=$5; shift 5
  printf "%-${ANCHO}s %s %-15s %-12s %-12s %s\n" "$n" "$(color_est "$e" "${(r:4:)e}")" "$k" "$h" "$a" "${1:--}"
  (( $# > 1 )) && shift && for n in "$@"; do printf "%-$(( ANCHO + 47 ))s %s\n" '' "$n"; done
  return 0
}
cabecera_tabla() {
  print
  printf "%-${ANCHO}s %-4s %-15s %-12s %-12s %s\n" "$(L SERVIDOR SERVER)" "$(L EST STAT)" KEX HOST-KEY AUTH-KEY "$(L NOTA NOTE)"
}

typeset -g CLI_KEX='' CLI_FIRMA=''
probar_uno() {   # solo muestra el nombre elegido, nunca la dirección
  local etiqueta=$1 destino=$2 puerto=$3 salida kex motivo srv_kex srv_hk srv_sig m_kex m_hk m_sig
  local -a notas=()
  if [[ -z $destino || $destino == -* ]]; then fila "$etiqueta" ERR - - - "$(L 'Dirección no válida' 'Address not valid')"; N_INVALIDA+=1; return; fi
  if [[ -n $puerto && $puerto != <1-65535> ]]; then fila "$etiqueta" ERR - - - "$(L 'Puerto no válido' 'Port not valid')"; N_INVALIDA+=1; return; fi
  if [[ -z $CLI_KEX ]]; then   # una vez por ejecución
    CLI_KEX=${(j:,:)${(f)"$("${CLIENTES[1]}" -Q kex 2>/dev/null)"}}
    CLI_FIRMA=${(j:,:)${(f)"$("${CLIENTES[1]}" -Q key-sig 2>/dev/null || "${CLIENTES[1]}" -Q key 2>/dev/null)"}}
  fi
  salida=$(sondear "$destino" "$puerto")
  kex=$(print -r -- "$salida" | grep -m1 -e 'kex: algorithm:' | sed 's/.*kex: algorithm: //')
  [[ $kex == '(no match)' ]] && kex=''
  # Propuesta del servidor: las líneas que siguen a "peer server KEXINIT proposal".
  local kexinit=$(print -r -- "$salida" | sed -n -e '/peer server KEXINIT proposal/,/first_kex_follows/p')
  srv_kex=$(print -r -- "$kexinit" | sed -n -e 's/^debug2: KEX algorithms: //p' | head -1)
  srv_hk=$(print -r -- "$kexinit" | sed -n -e 's/^debug2: host key algorithms: //p' | head -1)
  srv_sig=$(print -r -- "$salida" | sed -n -e 's/.*server-sig-algs=<\([^>]*\)>.*/\1/p' | head -1)

  if [[ -z $kex ]]; then
    motivo=$(print -r -- "$salida" | grep -oE -e 'no matching key exchange method|Connection refused|Connection timed out|Operation timed out|No route to host|Could not resolve hostname|Connection closed|Connection reset' | head -1)
    fila "$etiqueta" ERR - - - "$(causa_corta "$motivo")"
    S_SIN_CONEXION+=("$etiqueta")
    return
  fi
  m_kex=''; m_hk=''; m_sig=''
  [[ -n $srv_kex ]] && { m_kex=$(mejor_de "$srv_kex" "$CLI_KEX" $RANGO_KEX) || m_kex='' }
  [[ -n $srv_hk ]]  && { m_hk=$(mejor_de "$srv_hk" "" $RANGO_FIRMA) || m_hk='' }
  [[ -n $srv_sig ]] && { m_sig=$(mejor_de "$srv_sig" "" $RANGO_FIRMA) || m_sig='' }

  # Conexión (intercambio de claves)
  local est
  if es_pq "$kex"; then
    est=OK; S_CORRECTO+=("$etiqueta")
  elif [[ -n $m_kex ]] && es_pq "$m_kex"; then
    est=WARN; S_MAC_PQ+=("$etiqueta")
    notas+=("$(L 'Aplica la mejora' 'Apply the improvement')")
  elif [[ -n $m_kex && $m_kex != $kex ]] && es_temporal_kex "$m_kex"; then
    est=WARN; S_MAC_HOST+=("$etiqueta")
    notas+=("$(L "Pide $(corto_kex $m_kex)" "Ask for $(corto_kex $m_kex)")")
  elif es_temporal_kex "$kex"; then
    est=WARN; S_TEMPORAL+=("$etiqueta")
    notas+=("$(L 'Máximo del servidor' 'Server maximum')")
  else
    est=FAIL; S_REVISAR+=("$etiqueta")
    notas+=("$(L 'Limita el acceso' 'Limit the access')")
  fi
  [[ -z $srv_kex ]] && notas+=("$(L 'Máximo desconocido' 'Maximum unknown')")

  # Tu clave para este servidor (solo si ~/.ssh/config elige una)
  local tmp_claves="$TMPD/claves.txt" pub peor='' tipo_tuya=''
  claves_para "$destino" "$puerto" > "$tmp_claves"
  local -a pubs=(${(f)"$(<$tmp_claves)"})
  for pub in $pubs; do
    clasificar_pub "$pub" || continue
    case $CL_NIVEL in
      revisar|debil|experimental) peor=cambiar; tipo_tuya=$CL_DESC ;;
    esac
  done
  if [[ $peor == cambiar ]] && (( ! CLAVES_DEFECTO )); then
    # Firmas que no son post-cuánticas, P-384/P-521 ni RSA: solo quedan curvas de 256 bits.
    if [[ -n $m_sig && $m_sig != (ssh-mldsa*|ecdsa-sha2-nistp384|ecdsa-sha2-nistp521|rsa-sha2-*|ssh-rsa) ]]; then
      notas+=("$(L 'Claves: solo 256 bits' 'Keys: 256 bits only')"); K_SERVIDOR+=("$etiqueta")
    else
      local nueva='ECDSA-P384'
      [[ $m_sig == rsa-sha2-* ]] && nueva='RSA-4096'
      [[ $m_sig == ssh-mldsa* && ",$CLI_FIRMA," == *,$m_sig,* ]] && nueva=$(corto_clave $m_sig)
      notas+=("$(L "Crea $nueva" "Create $nueva")"); K_CAMBIAR+=("$etiqueta")
    fi
  fi
  if [[ $m_sig == ssh-mldsa87* && ",$CLI_FIRMA," != *,$m_sig,* ]]; then
    notas+=("$(L 'ML-DSA: falta 10.7' 'ML-DSA: needs 10.7')")
  elif [[ $m_sig == ssh-mldsa* && ",$CLI_FIRMA," != *,$m_sig,* ]]; then
    notas+=("$(L 'ML-DSA: falta 10.6' 'ML-DSA: needs 10.6')")
  fi

  # Clave del servidor; si es RSA, se mide el tamaño.
  local hk_txt ak_txt bits=''
  [[ $m_hk == (rsa-sha2-*|ssh-rsa) ]] && bits=$(bits_rsa_servidor "$destino" "$puerto")
  hk_txt=$(corto_clave "$m_hk" "$bits")
  if [[ $m_sig == rsa-sha2-* ]]; then ak_txt='RSA-3072+'
  elif [[ $m_sig == ssh-rsa ]]; then ak_txt='RSA-SHA1'
  elif [[ -n $m_sig ]]; then ak_txt=$(corto_clave "$m_sig")
  else ak_txt='?'; fi
  [[ $m_hk == ssh-rsa ]] && hk_txt='RSA-SHA1'
  # Firma RSA solo con SHA-1 (ssh-rsa): GitHub la retira el 13 de enero de 2027 y es
  # débil. Pasa a FAIL; sale en el resumen como un fallo y en "Depende del servidor".
  if [[ $m_sig == ssh-rsa || $m_hk == ssh-rsa ]]; then
    notas+=("$(L 'Solo firma SHA-1' 'SHA-1 signing only')")
    S_SHA1+=("$etiqueta")
    if [[ $est == OK ]]; then S_CORRECTO=(${S_CORRECTO:#${(b)etiqueta}}); S_FALLO_SHA1+=("$etiqueta")
    elif [[ $est == WARN ]]; then S_WARN_A_FAIL+=("$etiqueta"); fi   # sigue en su lista: sus pasos valen
    est=FAIL
  fi

  fila "$etiqueta" "$est" "$(corto_kex $kex)" "$hk_txt" "$ak_txt" $notas
}

lista_nombres() { print -r -- "${(j:, :)@}" }

causa_corta() {   # causa de "sin conexión", en pocas palabras, para la tabla
  case $1 in
    *no\ matching*)   L 'Sin métodos comunes' 'No common method' ;;
    *refused*)        L 'Puerto cerrado' 'Port closed' ;;
    *timed\ out*)     L 'No responde' 'No answer' ;;
    *No\ route*)      L 'Fuera de la red' 'Not on the network' ;;
    *resolve*)        L 'Nombre desconocido' 'Unknown name' ;;
    *closed*|*reset*) L 'Cierra la conexión' 'Closes connection' ;;
    *)                L 'Causa desconocida' 'Unknown cause' ;;
  esac
}

leyenda_tabla() {
  print
  d2 "EST: OK, post-cuántico. WARN, se puede mejorar o es temporal. FAIL, revisar." \
     "STAT: OK, post-quantum. WARN, it can be improved or it is temporary. FAIL, review."
  d2 "ERR, sin conexión. KEX: método acordado. HOST-KEY: clave del servidor." \
     "ERR, no connection. KEX: agreed method. HOST-KEY: key of the server."
  d2 "AUTH-KEY: el mejor tipo de clave tuya que acepta. NOTA: qué hacer." \
     "AUTH-KEY: the best type of your keys that it accepts. NOTE: what to do."
}

resumen_servidores() {
  leyenda_tabla
  local -i total=$(( ${#S_CORRECTO} + ${#S_MAC_PQ} + ${#S_MAC_HOST} + ${#S_TEMPORAL} + ${#S_REVISAR} + ${#S_FALLO_SHA1} + ${#S_SIN_CONEXION} + N_INVALIDA ))
  local -a partes=() pasos=()
  (( ${#S_CORRECTO} ))     && partes+=("OK: ${#S_CORRECTO}")
  local -i warn=$(( ${#S_MAC_PQ} + ${#S_MAC_HOST} + ${#S_TEMPORAL} - ${#S_WARN_A_FAIL} ))
  (( warn ))               && partes+=("WARN: $warn")
  local -i fail=$(( ${#S_REVISAR} + ${#S_FALLO_SHA1} + ${#S_WARN_A_FAIL} ))
  (( fail ))               && partes+=("FAIL: $fail")
  (( ${#S_SIN_CONEXION} + N_INVALIDA )) && partes+=("ERR: $(( ${#S_SIN_CONEXION} + N_INVALIDA ))")
  (( ${#K_CAMBIAR} ))      && partes+=("$(L 'Claves para cambiar' 'Keys to replace'): ${#K_CAMBIAR}")
  local resumen
  if (( total == 1 )); then resumen=$(L "1 servidor" "1 server"); else resumen=$(L "$total servidores" "$total servers"); fi
  (( ${#partes} )) && resumen+=". ${(j:. :)partes}"
  resumen+="."
  if [[ $modo != --servidores ]]; then   # con --servidores, el resumen va en el Resultado
    print
    di "$(L Resumen Summary): $resumen"
  fi

  # Siguientes pasos, separados por quién los hace.
  local -a tu=() otros=()
  (( ${#S_MAC_PQ} ))   && tu+=("$(L "Aplica la mejora (zsh ${SCRIPT:t}): $(lista_nombres $S_MAC_PQ)." "Apply the improvement (zsh ${SCRIPT:t}): $(lista_nombres $S_MAC_PQ).")")
  (( ${#S_MAC_HOST} )) && tu+=("$(L "Si los usas, añade un bloque Host con el método de la nota: $(lista_nombres $S_MAC_HOST). Ver --ayuda, \"Ajustes por servidor\"." "If you use them, add a Host block with the method of the note: $(lista_nombres $S_MAC_HOST). See --help, \"Per-server settings\".")")
  (( ${#K_CAMBIAR} ))  && tu+=("$(L "Crea la clave nueva de la nota para: $(lista_nombres $K_CAMBIAR). No borres la antigua hasta que la nueva funcione." "Create the new key of the note for: $(lista_nombres $K_CAMBIAR). Do not delete the old one until the new one works.")")
  (( ${#S_REVISAR} ))  && tu+=("$(L "Si son tuyos, limita el acceso a tu red local o a una VPN: $(lista_nombres $S_REVISAR)." "If they are yours, limit the access to your local network or a VPN: $(lista_nombres $S_REVISAR).")")
  (( ${#S_SIN_CONEXION} )) && tu+=("$(L "Comprueba la dirección y el puerto: $(lista_nombres $S_SIN_CONEXION). El script no usa ProxyJump." "Check the address and the port: $(lista_nombres $S_SIN_CONEXION). The script does not use ProxyJump.")")
  (( N_INVALIDA ))     && tu+=("$(L 'Corrige las líneas no válidas de la lista.' 'Fix the lines of the list that are not valid.')")
  local -a srv=($S_REVISAR $S_TEMPORAL)
  (( ${#srv} )) && otros+=("$(L "Hace falta OpenSSH 9.0 o posterior en: $(lista_nombres $srv). Instala las actualizaciones." "OpenSSH 9.0 or later is necessary on: $(lista_nombres $srv). Install the updates.")")
  (( ${#K_SERVIDOR} )) && otros+=("$(L "Solo aceptan claves de 256 bits: $(lista_nombres $K_SERVIDOR)." "They accept only 256-bit keys: $(lista_nombres $K_SERVIDOR).")")
  (( ${#S_SHA1} )) && otros+=("$(L "Solo firman con RSA SHA-1, que es débil y GitHub retira el 13 de enero de 2027: $(lista_nombres $S_SHA1). Hace falta OpenSSH 7.2 o posterior en el servidor." "They sign only with RSA SHA-1, which is weak and GitHub removes on 13 January 2027: $(lista_nombres $S_SHA1). OpenSSH 7.2 or later is necessary on the server.")")
  local p
  if (( ${#tu} )); then
    pasos+=("$(L 'Lo haces tú:' 'You do it:')")
    for p in $tu; do pasos+=("  - $p"); done
  elif (( ${#otros} )); then
    pasos+=("$(L 'Lo haces tú: nada.' 'You do it: nothing.')")
  fi
  if (( ${#otros} )); then
    pasos+=("$(L 'Depende del fabricante o del administrador:' 'It depends on the manufacturer or the administrator:')")
    for p in $otros; do pasos+=("  - $p"); done
  fi

  if [[ $modo == --servidores ]]; then
    ESTADO=$resumen
    if (( ${#pasos} == 0 )); then
      SIGUIENTE=$(L 'Siguiente paso: ninguno.' 'Next step: none.')
    else
      SIGUIENTE="$(L 'Siguiente paso' 'Next step'):"
      for p in $pasos; do SIGUIENTE+=$'\n'"  $p"; done
    fi
  fi
  return 0
}

probar_servidores() {
  titulo "$(L Servidores Servers)"
  d2 "Conexión sin autenticación: no inicia sesión y no envía claves." "Connection without authentication: no session starts and no key is sent."
  d2 "La tabla muestra el nombre, no la dirección." "The table shows the name, not the address."
  est WARN "$(L 'Lo que escribes queda en la pantalla y en el informe. Quítalo antes de compartirlos.' 'What you type stays on the screen and in the report. Remove it before you share them.')"
  [[ -t 0 ]] || error "$(L 'no hay una Terminal para responder.' 'there is no Terminal to answer.')" "$(L 'Para una lista, usa: --servidores lista.txt' 'For a list, use: --servers list.txt')"
  local etiqueta destino puerto
  while true; do
    print
    leer etiqueta "$(L 'Nombre (Intro para terminar): ' 'Name (Return to finish): ')" || break    # Ctrl-D también termina
    [[ -z $etiqueta || $etiqueta == (s|S|salir|SALIR|q|Q|quit|exit) ]] && break
    leer destino "$(L 'Dirección: ' 'Address: ')" || break
    [[ -z $destino ]] && break
    leer puerto "$(L 'Puerto (Intro: el de ~/.ssh/config o el 22)' 'Port (Return: the one in ~/.ssh/config, or 22)'): " || break
    (( ${#etiqueta} > ANCHO )) && ANCHO=${#etiqueta}
    cabecera_tabla
    probar_uno "$etiqueta" "$destino" "$puerto"
  done
  resumen_servidores
}

probar_fichero() {   # una línea por servidor: "nombre dirección [puerto]" o solo "dirección"
  setopt local_options extended_glob
  local f=$1
  [[ -L $f ]] && error "$(L 'la lista es un enlace.' 'the list is a link.')" "$(L 'Usa el fichero original.' 'Use the original file.')"
  [[ -f $f && -r $f ]] || error "$(L "no se puede leer la lista (${f:t})." "the list cannot be read (${f:t}).")"
  titulo "$(L Servidores Servers) (${f:t})"
  d2 "Conexión sin autenticación: no inicia sesión y no envía claves." "Connection without authentication: no session starts and no key is sent."
  # Primero se lee la lista entera, para saber el ancho de la primera columna.
  local linea
  local -i n=0 i
  local -a campos L_ET L_DE L_PU L_MAL
  while IFS= read -r linea || [[ -n $linea ]]; do
    n+=1
    linea=${linea%%$'\r'}
    (( n == 1 )) && linea=${linea#$'\xef\xbb\xbf'}   # marca BOM de algunos editores
    linea=${${linea%%\#*}##[[:space:]]#}
    [[ -z ${linea//[[:space:]]/} ]] && continue
    campos=(${=linea})
    case ${#campos} in
      1) L_ET+=("${campos[1]}"); L_DE+=("${campos[1]}"); L_PU+=(''); L_MAL+=(0) ;;
      2) L_ET+=("${campos[1]}"); L_DE+=("${campos[2]}"); L_PU+=(''); L_MAL+=(0) ;;
      3) L_ET+=("${campos[1]}"); L_DE+=("${campos[2]}"); L_PU+=("${campos[3]}"); L_MAL+=(0) ;;
      *) L_ET+=("$(L "Línea $n" "Line $n")"); L_DE+=(''); L_PU+=(''); L_MAL+=(1) ;;
    esac
    (( ${#L_ET[-1]} > ANCHO )) && ANCHO=${#L_ET[-1]}
  done < "$f"
  cabecera_tabla
  for (( i = 1; i <= ${#L_ET}; i++ )); do
    if (( L_MAL[i] )); then
      fila "${L_ET[i]}" ERR - - - "$(L 'Formato no válido' 'Format not valid')"
      N_INVALIDA+=1
    else
      probar_uno "${L_ET[i]}" "${L_DE[i]}" "${L_PU[i]}"
    fi
  done
  resumen_servidores
}

# ---------- claves y servidores (--claves) ----------

# Bloques Host de ~/.ssh/config con nombres concretos (sin comodines). Una línea por
# bloque: el primer nombre que no es una dirección IP (si no hay, "Host (línea N)") y el
# destino para ssh. Solo el fichero principal: los ficheros de Include no se leen.
hosts_config() {   # -> "nombre<TAB>destino" por bloque Host (nunca una dirección IP como nombre)
  [[ -f $CFG ]] || return 0
  awk '{ l=$0; sub(/^[ \t]+/, "", l)
         if (tolower(l) !~ /^host([ \t=]|$)/) next
         sub(/^[^ \t=]+[ \t=]+/, "", l); sub(/[ \t]*#.*/, "", l)
         n = split(l, a, /[ \t]+/); destino = ""; nombre = ""
         for (i = 1; i <= n; i++) {
           if (a[i] == "" || a[i] ~ /[*?!"]/) continue
           if (destino == "") destino = a[i]
           if (nombre == "" && a[i] !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ && a[i] !~ /:/) nombre = a[i]
         }
         if (destino == "") next
         if (nombre == "") nombre = "Host (" etq " " NR ")"
         if (!(destino in visto)) { visto[destino] = 1; print nombre "\t" destino } }' etq="$(L 'línea' 'line')" "$CFG"
}

# Qué clave nueva crear, según la lista de firmas que acepta el servidor.
# -> RC_ACEPTA (mejor tipo que acepta), RC_NUEVA (clave que crear) y RC_TIPO
#    (pq|p384|p521|rsa|solo256|desconocido)
typeset -g RC_ACEPTA='' RC_NUEVA='' RC_TIPO=''
recomendar_clave() {
  local sig=",$1," m
  RC_ACEPTA='?'; RC_NUEVA=''; RC_TIPO=desconocido
  [[ $sig == ,, ]] && return 0
  m=$(mejor_de "$1" "" $RANGO_FIRMA) || m=''
  RC_ACEPTA=$(corto_clave "$m")
  [[ $m == (rsa-sha2-*|ssh-rsa) ]] && RC_ACEPTA='RSA'
  if [[ $m == ssh-mldsa* && ",$CLI_FIRMA," == *,$m,* ]]; then RC_TIPO=pq; RC_NUEVA=$(corto_clave $m)
  elif [[ $sig == *,ecdsa-sha2-nistp384,* ]]; then RC_TIPO=p384; RC_NUEVA='ECDSA-P384'
  elif [[ $sig == *,ecdsa-sha2-nistp521,* ]]; then RC_TIPO=p521; RC_NUEVA='ECDSA-P521'
  elif [[ $sig == *,rsa-sha2-512,* || $sig == *,rsa-sha2-256,* ]]; then RC_TIPO=rsa; RC_NUEVA='RSA-4096'
  else RC_TIPO=solo256; fi
  return 0
}

probar_claves() {
  setopt local_options extended_glob
  titulo "$(L 'Claves y servidores' 'Keys and servers')"
  d2 "La clave que usa ssh con cada bloque Host de ~/.ssh/config." \
     "The key that ssh uses with each Host block of ~/.ssh/config."
  d2 "Si hay que cambiarla, el script consulta al servidor sin autenticación." \
     "If it must be replaced, the script asks the server without authentication."
  local -a hs=(${(f)"$(hosts_config)"})
  local -A destino_de=()
  local x
  for x in $hs; do destino_de[${x%%$'\t'*}]=${x#*$'\t'}; done
  hs=(${hs%%$'\t'*})
  if (( ${#hs} == 0 )); then
    d2 "~/.ssh/config no tiene bloques Host con un nombre concreto." "~/.ssh/config has no Host blocks with a specific name."
    ESTADO=$(L 'sin servidores en ~/.ssh/config.' 'no servers in ~/.ssh/config.')
    SIGUIENTE=$(L "Siguiente paso: para comprobar otros servidores, usa --servidores." "Next step: to check other servers, use --servers.")
    return 0
  fi
  [[ -z $CLI_FIRMA ]] && CLI_FIRMA=${(j:,:)${(f)"$("${CLIENTES[1]}" -Q key-sig 2>/dev/null || "${CLIENTES[1]}" -Q key 2>/dev/null)"}}

  local h pub salida kex srv_sig cambiar nota est
  local -a R_SV=() R_EST=() R_CL=() R_AC=() R_NO=() pubs
  local -a S_CAMBIAR=() S_FAB=() S_ERR=() S_OK=() S_SIN=() F_CAMBIAR=()
  local -A usada
  local -i ancho=8 i
  for h in $hs; do
    pubs=(${(f)"$(claves_para "${destino_de[$h]}" "")"})
    if (( ${#pubs} == 0 )); then
      R_SV+=("$h"); R_EST+=('-'); R_CL+=('-'); R_AC+=('-'); R_NO+=("$(L 'Sin clave en ~/.ssh' 'No key in ~/.ssh')")
      S_SIN+=("$h"); continue
    fi
    cambiar=''
    for pub in $pubs; do
      usada[$pub]=1
      clasificar_pub "$pub" || continue
      [[ $CL_NIVEL == (revisar|debil|experimental) ]] && cambiar=1
    done
    if [[ -n $cambiar ]]; then   # una conexión por servidor, sin autenticación
      salida=$(sondear "${destino_de[$h]}" "")
      kex=$(print -r -- "$salida" | grep -m1 -e 'kex: algorithm:' | sed 's/.*kex: algorithm: //')
      [[ $kex == '(no match)' ]] && kex=''
      srv_sig=$(print -r -- "$salida" | sed -n -e 's/.*server-sig-algs=<\([^>]*\)>.*/\1/p' | head -1)
    fi
    for pub in $pubs; do
      clasificar_pub "$pub" || continue
      R_SV+=("$h"); R_CL+=("$(corto_desc "$CL_DESC")")
      if [[ $CL_NIVEL != (revisar|debil|experimental) ]]; then
        R_EST+=(OK); R_AC+=('-'); R_NO+=("${${pub:t}%.pub}"); S_OK+=("$h"); continue
      fi
      if [[ -z $kex ]]; then
        R_EST+=(ERR); R_AC+=('-'); R_NO+=("$(L 'Sin conexión' 'No connection')"); S_ERR+=("$h"); continue
      fi
      recomendar_clave "$srv_sig"
      R_AC+=("$RC_ACEPTA")
      case $RC_TIPO in
        solo256)     est=FAIL; nota=$(L 'Depende del fabricante' 'Depends on the manufacturer'); S_FAB+=("$h") ;;
        desconocido) est=WARN; nota=$(L 'Prueba con ECDSA-P384' 'Try ECDSA-P384'); S_CAMBIAR+=("$h") ;;
        *)           est=WARN; nota=$(L "Clave nueva: $RC_NUEVA" "New key: $RC_NUEVA"); S_CAMBIAR+=("$h") ;;
      esac
      R_EST+=($est); R_NO+=("$nota")
      [[ $est == WARN ]] && F_CAMBIAR+=("${pub:t} ($h)")
    done
  done
  for x in $R_SV; do (( ${#x} > ancho )) && ancho=${#x}; done
  print
  printf "%-${ancho}s %-4s %-12s %-12s %s\n" "$(L SERVIDOR SERVER)" "$(L EST STAT)" "$(L 'TU CLAVE' 'YOUR KEY')" "$(L ACEPTA ACCEPTS)" "$(L NOTA NOTE)"
  for (( i = 1; i <= ${#R_SV}; i++ )); do
    printf "%-${ancho}s %s %-12s %-12s %s\n" "${R_SV[i]}" "$(color_est "${R_EST[i]}" "${(r:4:)R_EST[i]}")" "${R_CL[i]}" "${R_AC[i]}" "${R_NO[i]}"
  done
  print
  d2 "EST: OK, clave válida. WARN, cámbiala. FAIL, el servidor solo acepta 256 bits." \
     "STAT: OK, valid key. WARN, replace it. FAIL, the server accepts only 256 bits."
  d2 "ACEPTA: el mejor tipo que acepta el servidor. No dice si ya tiene tu clave." \
     "ACCEPTS: the best type that the server accepts. Not whether it has your key."
  d2 "NOTA: con OK, el fichero de la clave. Con WARN o FAIL, qué hacer." \
     "NOTE: with OK, the file of the key. With WARN or FAIL, what to do."

  # Claves para cambiar que ningún bloque Host usa.
  local -a sin_uso=() por_defecto=()
  local f
  for f in "$DIR_SSH"/*.pub(N.); do
    (( ${+usada[$f]} )) && continue
    clasificar_pub "$f" || continue
    [[ $CL_NIVEL == (revisar|debil|experimental) ]] || continue
    if [[ ${f:t} == id_(rsa|ecdsa|ecdsa_sk|ed25519|ed25519_sk|dsa).pub ]]; then por_defecto+=("${f:t}"); else sin_uso+=("${f:t}"); fi
  done

  # Resultado
  local -a partes=() tu=() otros=()
  (( ${#S_OK} ))     && partes+=("OK: ${#S_OK}")
  (( ${#S_CAMBIAR} )) && partes+=("WARN: ${#S_CAMBIAR}")
  (( ${#S_FAB} ))    && partes+=("FAIL: ${#S_FAB}")
  (( ${#S_ERR} ))    && partes+=("ERR: ${#S_ERR}")
  (( ${#S_SIN} ))    && partes+=("$(L 'Sin clave' 'No key'): ${#S_SIN}")
  if (( ${#hs} == 1 )); then ESTADO=$(L '1 servidor' '1 server'); else ESTADO="${#hs} $(L servidores servers)"; fi
  (( ${#partes} )) && ESTADO+=". ${(j:. :)partes}"
  ESTADO+='.'
  if (( ${#F_CAMBIAR} )); then
    tu+=("$(L "Cambia: $(lista_nombres $F_CAMBIAR)." "Replace: $(lista_nombres $F_CAMBIAR).")")
    tu+=("$(L 'Crea la clave nueva de la nota. Por ejemplo: ssh-keygen -t ecdsa -b 384' 'Create the new key of the note. For example: ssh-keygen -t ecdsa -b 384')")
    tu+=("$(L 'Añade la clave nueva al servidor. Cambia IdentityFile en su bloque Host.' 'Add the new key to the server. Change IdentityFile in its Host block.')")
    tu+=("$(L 'Prueba solo con la nueva: ssh -o IdentitiesOnly=yes -i <clave> <servidor>' 'Test only with the new one: ssh -o IdentitiesOnly=yes -i <key> <server>')")
  fi
  (( ${#S_ERR} )) && tu+=("$(L "Sin conexión: $(lista_nombres $S_ERR). Comprueba la red o la VPN." "No connection: $(lista_nombres $S_ERR). Check the network or the VPN.")")
  (( ${#por_defecto} )) && tu+=("$(L "Cambia también $(lista_nombres $por_defecto): ssh la ofrece a los servidores sin bloque Host." "Also replace $(lista_nombres $por_defecto): ssh offers it to servers without a Host block.")")
  (( ${#sin_uso} )) && tu+=("$(L "Ningún bloque Host usa $(lista_nombres $sin_uso). Si no la usas, retírala." "No Host block uses $(lista_nombres $sin_uso). If you do not use it, retire it.")")
  (( ${#S_FAB} )) && otros+=("$(L "Solo aceptan claves de 256 bits: $(lista_nombres $S_FAB)." "They accept only 256-bit keys: $(lista_nombres $S_FAB).")")
  if (( ${#tu} + ${#otros} == 0 )); then
    SIGUIENTE=$(L 'Siguiente paso: ninguno.' 'Next step: none.')
  else
    SIGUIENTE="$(L 'Siguiente paso' 'Next step'):"
    local p
    if (( ${#tu} )); then SIGUIENTE+=$'\n'"  $(L 'Lo haces tú:' 'You do it:')"; for p in $tu; do SIGUIENTE+=$'\n'"    - $p"; done; fi
    if (( ${#otros} )); then SIGUIENTE+=$'\n'"  $(L 'Depende del fabricante:' 'It depends on the manufacturer:')"; for p in $otros; do SIGUIENTE+=$'\n'"    - $p"; done; fi
  fi
  return 0
}

# Tipo de clave corto para la tabla ("ECDSA P-384" -> "ECDSA-P384").
corto_desc() {
  case $1 in
    'ECDSA P-'*) print -r -- "ECDSA-P${1#ECDSA P-}" ;;
    'RSA '*' bits') print -r -- "RSA-${${1#RSA }% bits}" ;;
    *'(post-cuántica)'*|*'(post-quantum)'*) print -r -- 'ML-DSA' ;;
    *) print -r -- "${1[1,12]}" ;;
  esac
}

# ---------- actualizaciones de macOS ----------

consultar_actualizaciones() {
  setopt local_options extended_glob
  local su=/usr/sbin/softwareupdate salida linea nombre_act version reinicio
  local -i i=0 n=0
  titulo "$(L 'Actualizaciones de macOS' 'macOS updates')"
  [[ -x $su ]] || error "$(L 'no hay softwareupdate en este Mac.' 'there is no softwareupdate on this Mac.')"
  d2 "Consulta a Apple. Puede tardar hasta 90 segundos. No instala nada." "It asks Apple. It can take up to 90 seconds. It installs nothing."
  salida="$TMPD/softwareupdate.txt"
  "$su" --list > "$salida" 2>&1 < /dev/null &
  SU_PID=$!
  while kill -0 $SU_PID 2>/dev/null; do
    if (( i++ >= 180 )); then
      kill $SU_PID 2>/dev/null; SU_PID=''
      ESTADO=$(L 'sin respuesta de Apple en 90 segundos.' 'no answer from Apple in 90 seconds.')
      SIGUIENTE=$(L 'Siguiente paso: comprueba la conexión a Internet y ejecuta la opción otra vez.' 'Next step: check the Internet connection and run the option again.')
      return 1
    fi
    sleep 0.5
  done
  wait $SU_PID; SU_PID=''

  if grep -qi -e 'No new software available' -- "$salida"; then
    d2 "No hay actualizaciones pendientes." "There are no pending updates."
    ESTADO=$(L 'macOS al día.' 'macOS up to date.')
    return 0
  fi
  while IFS= read -r linea; do
    [[ $linea == *Title:* ]] || continue
    nombre_act=${${${linea#*Title:}%%,*}##[[:space:]]#}
    version=''; [[ $linea == *Version:* ]] && version=${${${linea#*Version:}%%,*}##[[:space:]]#}
    reinicio=''; [[ $linea == *(#i)action:[[:space:]]#restart* ]] && reinicio=" $(L 'Necesita reiniciar.' 'Needs a restart.')"
    di "- ${nombre_act}${version:+. $(L Versión Version) $version}.$reinicio"
    n+=1
  done < "$salida"
  if (( n > 0 )); then
    if (( n == 1 )); then ESTADO=$(L '1 actualización pendiente.' '1 pending update.'); else ESTADO=$(L "$n actualizaciones pendientes." "$n pending updates."); fi
    SIGUIENTE=$(L 'Siguiente paso: instálalas en Ajustes del Sistema > General > Actualización de software.' 'Next step: install them in System Settings > General > Software Update.')
    return 0
  fi
  d2 "Apple no da una respuesta clara. Mensaje de softwareupdate:" "Apple does not give a clear answer. softwareupdate says:"
  grep -v -e '^[[:space:]]*$' -e 'Software Update Tool' -e 'Finding available software' -- "$salida" | head -3 | sed 's/^/  /'
  ESTADO=$(L 'consulta no completada.' 'check not completed.')
  SIGUIENTE=$(L 'Siguiente paso: comprueba la conexión a Internet o abre Ajustes del Sistema > General > Actualización de software.' 'Next step: check the Internet connection or open System Settings > General > Software Update.')
  return 1
}

# ---------- principal ----------

cabecera() {
  di "ssh-postcuantico-mac.sh $VERSION ($(fecha_version))"
  di "$(L Opción Option): $OPCION_TXT"
  di "$(L 'Para ver qué significa cada paso' 'To see what each step means'): zsh ${SCRIPT:t} $(L --ayuda --help)"
}

case $modo in
  --ayuda)
    (( $# > 1 )) && { uso; exit 3 }
    uso; exit 0 ;;
  --servidores)
    (( $# > 2 )) && { uso; exit 3 }
    OPCION_TXT="$(L '--servidores (solo lectura)' '--servers (read only)')"
    cabecera
    if (( $# == 2 )); then probar_fichero "$2"; else probar_servidores; fi
    exit 0 ;;
  --claves)
    (( $# > 1 )) && { uso; exit 3 }
    OPCION_TXT="$(L '--claves (solo lectura)' '--keys (read only)')"
    cabecera
    comprobar_fichero_config
    probar_claves; exit 0 ;;
  --deshacer)
    (( $# > 1 )) && { uso; exit 3 }
    OPCION_TXT="$(L '--deshacer (pide permiso)' '--undo (asks first)')"
    cabecera
    print
    deshacer; exit $? ;;
  --actualizaciones)
    (( $# > 1 )) && { uso; exit 3 }
    OPCION_TXT="$(L '--actualizaciones (consulta a Apple; no instala nada)' '--updates (asks Apple; installs nothing)')"
    cabecera
    consultar_actualizaciones; exit $? ;;
  --comprobar)
    (( $# > 1 )) && { uso; exit 3 }
    OPCION_TXT="$(L '--comprobar (solo lectura)' '--check (read only)')" ;;
  guiado)
    OPCION_TXT="$(L 'modo guiado (pide permiso)' 'guided mode (asks first)')" ;;
  *)
    print -u2 -r -- "ERROR: $(L "la opción \"$modo\" no existe." "the option \"$modo\" does not exist.")"
    print -u2 -r -- "$(L 'Para ver las opciones' 'To see the options'): zsh ${SCRIPT:t} $(L --ayuda --help)"
    exit 3 ;;
esac

versiones_ssh() {   # "OpenSSH 10.6p1", una vez por versión
  local bin ver
  for bin in "${CLIENTES[@]}"; do
    ver=$("$bin" -V 2>&1); ver=${ver%%,*}; ver=${ver%% *}; printf '%s\n' "${ver/_/ }"
  done | awk '!v[$0]++ { s = s (s ? " + " : "") $0 } END { print s }'
}

# La mejora de este script: si se puede aplicar (PUEDE_MEJORAR), si está al día y si hay
# líneas de ~/.ssh/config que no hacen lo que parece.
PUEDE_MEJORAR=0
revisar_mejora() {
  local vieja=0 nuevo_bloque=''
  if ya_aplicado; then
    nuevo_bloque=$(construir_bloque 2>/dev/null) || nuevo_bloque=''
    [[ -n $nuevo_bloque && $(bloque_actual) != $nuevo_bloque ]] && vieja=1
    if (( vieja )); then
      control mejora WARN "$(L 'Mejora' 'Improvement')" "$(L 'Aplicada, pero hay que actualizarla' 'Applied, but it needs an update')" "$(L 'La mejora de este script está aplicada, pero se puede poner al día.' 'The improvement of this script is applied, but it can be updated.')"
      paso mejora 20 "$(L 'Actualiza la mejora de este script.' 'Update the improvement of this script.')" "$(L 'Las líneas que añadió este script no son las que añadiría esta versión. Ejecuta los dos comandos:' 'The lines that this script added are not the ones that this version would add. Run the two commands:')"$'\n'"> zsh ${SCRIPT:t} $(L --deshacer --undo)"$'\n'"> zsh ${SCRIPT:t}"
    elif (( ! ESTADO_OK )); then
      paso kex 20 "$(L 'Vuelve a aplicar la mejora: ahora no funciona.' 'Apply the improvement again: it does not work now.')" "$(L 'Ejecuta los dos comandos:' 'Run the two commands:')"$'\n'"> zsh ${SCRIPT:t} $(L --deshacer --undo)"$'\n'"> zsh ${SCRIPT:t}"
    else
      control mejora INFO "$(L 'Mejora' 'Improvement')" "$(L 'Aplicada en ~/.ssh/config' 'Applied in ~/.ssh/config')"
    fi
    if (( ! CIFRADO_OK && ! vieja )); then
      paso cifrado 21 "$(L 'Revisa las líneas Ciphers de ~/.ssh/config.' 'Check the Ciphers lines of ~/.ssh/config.')" "$(L 'Una línea anterior manda sobre la de este script. Quítala o pon aes256-gcm@openssh.com delante. Para encontrarla:' 'An earlier line wins over the one of this script. Remove it, or put aes256-gcm@openssh.com first. To find it:')"$'\n'"> grep -ni ciphers ~/.ssh/config"
    fi
  elif (( ! ESTADO_OK || ! CIFRADO_OK )); then
    local tema=kex; (( ESTADO_OK )) && tema=cifrado
    if ! construir_bloque >/dev/null 2>&1; then :   # falta un ssh con métodos post-cuánticos: ya tiene su paso
    elif (( POLITICA_RESTRICTIVA )); then
      PUEDE_MEJORAR=1
      paso $tema 20 "$(L 'Consulta al administrador antes de aplicar la mejora.' 'Ask the administrator before you apply the improvement.')" "$(L "El sistema usa una lista cerrada de métodos ($POLITICA_NOMBRE), normalmente por una norma de la empresa. Si te da permiso:" "The system uses a closed list of methods ($POLITICA_NOMBRE), usually because of a company rule. If you get permission:")"$'\n'"> zsh ${SCRIPT:t}"
    else
      PUEDE_MEJORAR=1
      paso $tema 20 "$(L 'Aplica la mejora de este script.' 'Apply the improvement of this script.')" "$(L 'Añade unas líneas al final de tu ~/.ssh/config. Antes las enseña, pide permiso y guarda una copia:' 'It adds some lines at the end of your ~/.ssh/config. First it shows them, asks for permission and saves a copy:')"$'\n'"> zsh ${SCRIPT:t}"
    fi
  fi
  if [[ -n $LINEA_DUDA ]]; then
    control linea WARN '~/.ssh/config' "$(L "La línea $LINEA_DUDA parece general, pero solo vale para un bloque" "Line $LINEA_DUDA looks general, but it applies only to one block")" "$(L 'Una línea de tu ~/.ssh/config no hace lo que parece.' 'A line of your ~/.ssh/config does not do what it seems.')"
    if ya_aplicado; then paso linea 75 "$(L "Revisa la línea $LINEA_DUDA de ~/.ssh/config." "Check line $LINEA_DUDA of ~/.ssh/config.")" "$(L 'Está dentro de un bloque Host o Match. Si la querías para todas las conexiones, puedes quitarla: la línea de este script ya lo cubre.' 'It is inside a Host or Match block. If you meant it for all connections, you can remove it: the line of this script already covers that.')"
    else paso linea 75 "$(L "Revisa la línea $LINEA_DUDA de ~/.ssh/config." "Check line $LINEA_DUDA of ~/.ssh/config.")" "$(L 'Está dentro de un bloque Host o Match. Si debe valer para todas las conexiones, quítala y aplica la mejora: añade la línea general al final.' 'It is inside a Host or Match block. If it must apply to all connections, remove it and apply the improvement: it adds the general line at the end.')"; fi
  fi
  if (( HAY_SIN_EFECTO )); then
    control sin-efecto WARN '~/.ssh/config' "$(L 'Hay líneas KexAlgorithms por servidor sin efecto' 'There are per-server KexAlgorithms lines with no effect')" "$(L 'Unas líneas de tu ~/.ssh/config no tienen efecto: una general anterior manda.' 'Some lines of your ~/.ssh/config have no effect: an earlier general one wins.')"
    if ya_aplicado; then paso sin-efecto 76 "$(L 'Mueve al final la línea general KexAlgorithms.' 'Move the general KexAlgorithms line to the end.')" "$(L 'Si es de este script (versión anterior a 2.0), estos comandos la mueven:' 'If it is from this script (version before 2.0), these commands move it:')"$'\n'"> zsh ${SCRIPT:t} $(L --deshacer --undo)"$'\n'"> zsh ${SCRIPT:t}"
    else paso sin-efecto 76 "$(L 'Mueve al final la línea general KexAlgorithms.' 'Move the general KexAlgorithms line to the end.')" "$(L 'En ~/.ssh/config, ssh usa la primera que encuentra. Para verlas:' 'In ~/.ssh/config, ssh uses the first one that it finds. To see them:')"$'\n'"> grep -ni kexalgorithms ~/.ssh/config"; fi
  fi
  if (( HAY_SNTRUP )); then
    control sntrup INFO SNTRUP761 "$(L 'Es post-cuántico, pero no un estándar de NIST; ML-KEM sí (OpenSSH 9.9 o posterior)' 'It is post-quantum, but not a NIST standard; ML-KEM is (OpenSSH 9.9 or later)')"
  fi
  # Claves ML-DSA: depende de la versión de ssh y de los servidores
  local bin mldsa=0 x
  for bin in "${CLIENTES[@]}"; do "$bin" -Q key 2>/dev/null | grep -q -e '^ssh-mldsa[0-9]*-[a-z0-9]*$' && mldsa=1; done
  for x in "$DIR_SSH"/*.pub(N.); do   # si ya hay una, no hace falta decirlo
    [[ -f $x ]] && clasificar_pub "$x" && [[ $CL_NIVEL == pq ]] && return 0
  done
  if (( mldsa )); then control ext-mldsa EXT "$(L 'Claves ML-DSA' 'ML-DSA keys')" "$(L 'Tu ssh las admite; falta que las acepten tus servidores' 'Your ssh supports them; your servers must accept them')"
  else control ext-mldsa EXT "$(L 'Claves ML-DSA' 'ML-DSA keys')" "$(L 'Tu ssh aún no las admite (hace falta OpenSSH 10.6 o posterior)' 'Your ssh does not support them yet (it needs OpenSSH 10.6 or later)')"; fi
  return 0
}

ETQ_ESTADO=$(L 'Intercambio de claves' 'Key exchange')
[[ $FORMATO == json || $FORMATO == breve ]] || cabecera_estado "macOS $(sw_vers -productVersion 2>/dev/null) | $(versiones_ssh)"
comprobar_fichero_config
desviar_salida
paso_mac
paso_orden
paso_porque
paso_claves
paso_firma_git
revisar_antiguos
revisar_ajustes
revisar_mejora
[[ $modo == --comprobar ]] && paso_historial
volver_salida
evaluar

if [[ $modo == guiado ]] && (( PUEDE_MEJORAR )); then
  bloque_estado
  if [[ $FORMATO == detalle ]]; then cat -- "$TMPD/detalle"; grupos_mal; else grupos; fi
  rc=0
  aplicar || rc=$?
  if (( rc == 0 )); then
    quitar_tema kex; quitar_tema cifrado; ESTADO_OK=1
    evaluar
  fi
  detalle_al_informe
  if (( rc == 0 )) && [[ -t 0 ]]; then
    printf '\n'
    preguntar_si "$(L '¿Comprobar servidores?' 'Check servers?')" && probar_servidores
  fi
  FIN_GUIADO=1   # al salir: Resultado y pasos que quedan
  (( rc == 3 )) && exit 3
  exit $RES_COD
fi

case $FORMATO in
  json) salida_json ;;
  breve) salida_breve ;;
  detalle) bloque_estado; cat -- "$TMPD/detalle"; grupos_mal; bloque_pasos primero ;;
  pasos) bloque_estado; bloque_pasos todos ;;
  *) bloque_estado; grupos; bloque_pasos primero ;;
esac
detalle_al_informe
OPCION_TXT=''   # el resultado ya está escrito
if [[ $modo == guiado && -t 0 ]]; then
  printf '\n'
  preguntar_si "$(L '¿Comprobar servidores?' 'Check servers?')" && probar_servidores
fi
exit $RES_COD
