#!/bin/zsh
# ssh-postcuantico-mac.sh, versión 2.6.0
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
#   ajuste. Ejecuta --comprobar para ver tu caso. La mejora es una línea al final
#   de tu ~/.ssh/config.
#
# CÓMO SE USA (en Terminal, en la carpeta del script)
#   zsh ssh-postcuantico-mac.sh
#       Modo guiado. Revisa el Mac. Si se puede mejorar, propone el cambio y pide
#       permiso.
#   zsh ssh-postcuantico-mac.sh --comprobar
#       Solo lectura. Revisa el Mac y muestra el historial de cambios de este
#       script.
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
#   Idioma: el script usa el idioma de macOS. Para elegir otro, añade --lang es o
#   --lang en al principio (por ejemplo: zsh ssh-postcuantico-mac.sh --lang en
#   --comprobar).
#
# QUÉ SIGNIFICA CADA PASO DEL RESULTADO
#   1. Mac: versión de macOS, programas ssh y métodos post-cuánticos que admite
#      cada uno. Si hay varios ssh (por ejemplo, uno de Homebrew), se revisan
#      todos, porque todos leen tu ~/.ssh/config. OpenSSH admite
#      sntrup761x25519-sha512 desde la versión 9.0 y mlkem768x25519-sha256 desde
#      la 9.9. El script no juzga si una versión es "la última": Apple puede
#      corregir fallos sin cambiar el número de versión. Para saber si tu Mac está
#      al día, usa --actualizaciones.
#   2. Primer método: el método que tu Mac ofrece primero a los servidores. Es el
#      resultado que importa.
#   3. Por qué: las dos cosas que deciden el orden. Primero, el ajuste de Apple
#      (si existe, qué pide y si ssh lo usa). Después, las líneas de tu
#      ~/.ssh/config, que ssh lee antes. "Manual" significa que la línea no la
#      puso este script. "Sin efecto" significa que otra línea anterior manda. Al
#      final, cuál sería el primer método sin tu ~/.ssh/config.
#   4. Claves SSH: el tipo de cada clave pública de ~/.ssh. Ed25519 y ECDSA P-256
#      usan curvas de 256 bits, que la NSA pide revisar. El script no crea ni
#      cambia claves. También la clave con la que git firma los commits, que es un
#      ajuste distinto de la clave de SSH: tipo, que el fichero exista y que esté
#      en allowed_signers.
#   5. Historial (solo con --comprobar): cada cambio de este script, con el antes
#      y el después.
#   Resultado: opción usada, estado, cambios en el Mac y siguiente paso.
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
#   Una clave post-cuántica (ssh-keygen -t mldsa44-ed25519) necesita OpenSSH 10.6
#   en tu Mac y en el servidor. Las claves creadas con versiones anteriores (de
#   tipo ssh-mldsa44-ed25519@openssh.com) hay que crearlas otra vez con la 10.6.
#   Mientras el servidor no la acepte, una clave ECDSA P-384
#   (ssh-keygen -t ecdsa -b 384) o RSA de 3072 bits o más sirve como solución
#   temporal. --claves te dice qué tipo acepta cada servidor de tu ~/.ssh/config.
#   No borres la clave antigua hasta que la nueva funcione.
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
#   - Solo cambia tu ~/.ssh/config. Antes guarda una copia en ~/.ssh.
#   - No toca tus claves, la lista de servidores conocidos ni los ficheros del
#     sistema. De tus claves solo lee la parte pública (*.pub).
#   - No necesita la contraseña de administrador. No funciona con sudo.
#   - La salida no muestra tu usuario, direcciones IP ni rutas personales. Sí
#     muestra el nombre de los ficheros de tus claves públicas. Lo que escribes en
#     --servidores queda en la pantalla: quita esas líneas antes de compartir la
#     salida.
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
# ssh-postcuantico-mac.sh, version 2.6.0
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
#   setting. Run --check to see your case. The improvement is one line at the end
#   of ~/.ssh/config.
#
# HOW TO USE IT (in Terminal, in the script's folder)
#   zsh ssh-postcuantico-mac.sh
#       Guided mode. Checks the Mac. If it can be improved, proposes the change
#       and asks.
#   zsh ssh-postcuantico-mac.sh --check
#       Read only. Checks the Mac and shows the history of changes made by this
#       script.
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
#   Language: the script uses the macOS language. To choose another one, add
#   --lang en or --lang es first (for example:
#   zsh ssh-postcuantico-mac.sh --lang en --check). The Spanish option names
#   (--comprobar, --servidores, --claves, --deshacer, --actualizaciones, --ayuda)
#   also work.
#
# WHAT EACH STEP OF THE RESULT MEANS
#   1. Mac: macOS version, ssh programs and the post-quantum methods each one
#      supports. If there are several ssh programs (for example, one from
#      Homebrew), all of them are checked, because all of them read your
#      ~/.ssh/config. OpenSSH supports sntrup761x25519-sha512 since version 9.0
#      and mlkem768x25519-sha256 since 9.9. The script does not judge whether a
#      version is "the latest": Apple can fix bugs without changing the version
#      number. To know whether your Mac is up to date, use --updates.
#   2. First method: the method your Mac offers first to servers. This is the
#      result that matters.
#   3. Why: the two things that decide the order. First, the Apple setting
#      (whether it exists, what it asks for and whether ssh uses it). Then, the
#      lines of your ~/.ssh/config, which ssh reads first. "Manual" means that
#      this script did not add the line. "No effect" means that an earlier line
#      wins. At the end, which would be the first method without your
#      ~/.ssh/config.
#   4. SSH keys: the type of each public key in ~/.ssh. Ed25519 and ECDSA P-256
#      use 256-bit curves, which the NSA asks to review. The script creates and
#      changes no keys. Also the key that git uses to sign commits, which is a
#      setting separate from the SSH key: its type, that the file exists and that
#      it is in allowed_signers.
#   5. History (only with --check): each change made by this script, before and
#      after.
#   Result: option used, status, changes on the Mac and next step.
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
#   A post-quantum key (ssh-keygen -t mldsa44-ed25519) needs OpenSSH 10.6 on your
#   Mac and on the server. Keys made with earlier versions (type
#   ssh-mldsa44-ed25519@openssh.com) must be created again with 10.6. Until the
#   server accepts it, an ECDSA P-384 key (ssh-keygen -t ecdsa -b 384) or an RSA
#   key of 3072 bits or more works as a temporary solution. --keys tells you which
#   type each server of your ~/.ssh/config accepts. Do not delete the old key
#   until the new one works.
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
#   - It only changes your ~/.ssh/config. It saves a copy in ~/.ssh first.
#   - It does not touch your keys, the list of known hosts or system files. It
#     only reads the public part of your keys (*.pub).
#   - It does not need the administrator password. It does not work with sudo.
#   - The output does not show your user name, IP addresses or personal paths. It
#     does show the file names of your public keys. What you type in --servers
#     stays on the screen: remove those lines before you share the output.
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
# Escribe solo en: ~/.ssh/config, ~/.ssh/config.bak-postcuantico-* (copias) y una carpeta
# temporal propia en $TMPDIR que se borra al salir.
# Códigos de salida: 0 correcto (aplicado, ya estaba o no hacía falta); 1 no aplicado o la
# verificación posterior falló (y se dejó todo como estaba); 2 error de uso o de entorno.
# La línea se añade al final, dentro de "Match all": así los bloques Host anteriores
# siguen mandando (ssh usa el primer valor que encuentra para cada opción).
# Textos de salida: reglas de ASD-STE100 adaptadas al español; en inglés, ASD-STE100.
# Herramientas: en macOS (BSD) las opciones van antes de los operandos; el patrón de grep y
# el guion de sed van con -e para que "--" se lea como fin de opciones.

emulate zsh
setopt no_unset pipe_fail

readonly SCRIPT=${0:A}
readonly VERSION='2.6.0'

# Marcas que deja en ~/.ssh/config (no cambiar: así se reconocen instalaciones anteriores)
readonly MARCA='# ssh-postcuantico-mac: línea añadida por ssh-postcuantico-mac.sh (no borrar esta marca a mano)'
readonly MARCA_ANTIGUA='# ssh-pq-kex: línea añadida por ssh-pq-kex.sh (no borrar esta marca a mano)'
readonly MARCA_LINUX='# ssh-postcuantico-linux: línea añadida por ssh-postcuantico-linux.sh (no borrar esta marca a mano)'
readonly PREFIJO_BAK='config.bak-postcuantico-'
readonly PREFIJO_BAK_ANTIGUO='config.bak-pqkex-'
readonly ALG_MLKEM='mlkem768x25519-sha256'
readonly ALG_SNTRUP='sntrup761x25519-sha512'
readonly ALG_SNTRUP_OLD='sntrup761x25519-sha512@openssh.com'
readonly HOST_PRUEBA='comprobacion-postcuantico.invalid'   # nunca se conecta: solo para ssh -G

# ---------- idioma ----------

typeset -g IDIOMA=''
if [[ ${1:-} == --lang ]]; then
  case ${2:-} in
    es|en) IDIOMA=$2; shift 2 ;;
    *) print -u2 "ERROR: --lang es | --lang en"; exit 2 ;;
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

# ---------- salida ----------

typeset -g OPCION_TXT=''      # opción usada
typeset -g ESTADO=''          # estado final, en una frase
typeset -g QUE_CAMBIO=''      # cambios en el Mac
typeset -g SIGUIENTE=''       # siguiente paso (puede tener varias líneas)
typeset -g NOTA_CLAVES=''     # aviso de claves, si hay
typeset -g NOTA_FIRMA=''      # aviso de la clave de firma de git, si hay
typeset -ga PASOS_CLAVES=()   # pasos sobre claves (después del siguiente paso principal)
typeset -gi SIN_FIN=0         # 1 = error o interrupción: no se dice "Siguiente paso: ninguno"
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
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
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
  [[ -n $OPCION_TXT ]] || return 0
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
  [[ -n $NOTA_CLAVES ]] && di "$NOTA_CLAVES"
  [[ -n $NOTA_FIRMA ]] && di "$NOTA_FIRMA"
  di "$(L 'Cambios en el Mac' 'Changes on the Mac'): ${QUE_CAMBIO:-$(L ninguno. none.)}"
  local l
  for l in ${(f)SIGUIENTE}; do di "$l"; done
  [[ -z $SIGUIENTE ]] && (( ${#PASOS_CLAVES} == 0 && ! SIN_FIN )) && di "$(L 'Siguiente paso: ninguno.' 'Next step: none.')"
  if (( ${#PASOS_CLAVES} )); then
    if [[ -n $SIGUIENTE ]]; then di "$(L 'Después:' 'Then:')"; else di "$(L 'Siguiente paso:' 'Next step:')"; fi
    local -a partes
    for l in $PASOS_CLAVES; do   # un paso puede llevar un comando en la línea siguiente (tras \n)
      partes=("${(@f)l}")
      di "  - ${partes[1]}"
      (( ${#partes} > 1 )) && for l in ${partes[2,-1]}; do print -r -- "      $l"; done
    done
  fi
  return 0
}

error() {   # error "causa" ["qué hacer"]
  print -u2
  print -u2 -r -- "ERROR: $1"
  (( $# > 1 )) && print -u2 -r -- "$2"
  ETQ_ESTADO=$(L Estado Status)
  SIN_FIN=1; ESTADO=$(L 'no completado.' 'not completed.')
  exit 2
}

# ---------- limpieza y señales ----------

typeset -a TEMPORALES=()
typeset -g BAK_EN_CURSO=''   # copia hecha para un cambio que aún no se ha escrito
typeset -g TMPD=''           # carpeta temporal propia: se borra entera al salir
typeset -g SU_PID=''         # proceso de softwareupdate (se detiene al salir)
limpiar() {
  [[ -n ${SU_PID:-} ]] && kill $SU_PID 2>/dev/null
  local f; for f in $TEMPORALES; do [[ -e $f ]] && rm -f -- "$f"; done
  [[ -n $TMPD && -d $TMPD && ${TMPD:t} == postcuantico.* ]] && rm -rf -- "$TMPD"
  resultado
}
trap limpiar EXIT
trap 'print; [[ -n $BAK_EN_CURSO ]] && rm -f -- "$BAK_EN_CURSO"; BAK_EN_CURSO=""
      SIN_FIN=1; ESTADO=$(L "interrumpido." "interrupted."); print -u2 "$(L "Interrumpido. No hay cambios." "Interrupted. No changes.")"; exit 2' INT TERM HUP

es_pq() { [[ $1 == (mlkem|sntrup)* ]] }   # cualquier método post-cuántico (híbrido) de OpenSSH
tipo()  { if es_pq "$1"; then L 'post-cuántico' 'post-quantum'; else L 'no post-cuántico' 'not post-quantum'; fi }

preguntar_si() {   # 0 si la respuesta empieza por s/S/y/Y
  local r
  [[ -t 0 ]] || error "$(L 'no hay una Terminal para responder.' 'there is no Terminal to answer.')" \
                      "$(L 'Ejecuta el script en Terminal. Para solo leer, usa --comprobar.' 'Run the script in Terminal. To only read, use --check.')"
  read -r "r?$1 $(L '[s/N]' '[y/N]') " || return 1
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

pq_admitidos() { "$1" -Q kex 2>/dev/null | grep -xF -e "$ALG_MLKEM" -e "$ALG_SNTRUP" -e "$ALG_SNTRUP_OLD" }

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
  bak=$(mktemp "$DIR_SSH/$PREFIJO_BAK$(date +%Y%m%d-%H%M%S)${sufijo}-XXXX") || return 1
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

typeset -g ESTADO_OK=0

paso_orden() {
  titulo "2. $(L 'Primer método' 'First method')"
  local bin lista primero motivo
  ESTADO_OK=1
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -z $lista ]]; then
      motivo=$("$bin" -G "$HOST_PRUEBA" 2>&1 >/dev/null | head -2)
      motivo=${motivo//$CASA/\~}            # nunca mostrar la ruta de la carpeta personal
      error "$bin $(L 'no puede leer su configuración. Mensaje de ssh:' 'cannot read its configuration. ssh says:')" "  ${motivo:-$(L '(sin mensaje)' '(no message)')}"
    fi
    primero=${lista%%,*}
    if es_pq "$primero"; then
      est OK "$bin: $primero"
    else
      est WARN "$bin: $primero ($(tipo "$primero"))"
      ESTADO_OK=0
    fi
  done
}

# ---------- 3. Por qué ----------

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
    ecdsa-sha2-nistp384) CL_DESC='ECDSA P-384'; CL_NIVEL=temporal ;;
    ecdsa-sha2-nistp521) CL_DESC='ECDSA P-521'; CL_NIVEL=temporal ;;
    ssh-rsa)
      bits=$(ssh-keygen -l -f "$f" 2>/dev/null | awk '{print $1}')
      CL_DESC="RSA ${bits:-?} bits"
      if [[ $bits == <-> ]] && (( bits >= 3072 )); then CL_NIVEL=temporal; else CL_NIVEL=debil; fi ;;
    ssh-dss) CL_DESC='DSA'; CL_NIVEL=debil ;;
    ssh-mldsa44-ed25519|ssh-mldsa87-p384) CL_DESC=$(L 'ML-DSA (post-cuántica)' 'ML-DSA (post-quantum)'); CL_NIVEL=pq ;;
    *mldsa*@openssh.com) CL_DESC='ML-DSA experimental'; CL_NIVEL=experimental ;;
    *) CL_DESC=$base; CL_NIVEL=otro ;;
  esac
  [[ $t != $base ]] && CL_DESC+=" ($(L certificado certificate))"
  return 0
}

paso_claves() {
  setopt local_options extended_glob
  titulo "4. $(L 'Claves SSH' 'SSH keys')"
  local f
  local -i n=0 cambiar=0 pq_final=0
  "${CLIENTES[1]}" -Q key 2>/dev/null | grep -qx -e 'ssh-mldsa44-ed25519' && pq_final=1
  for f in "$DIR_SSH"/*.pub(N.); do
    clasificar_pub "$f" || continue
    n=$(( n + 1 ))
    case $CL_NIVEL in
      revisar)      est WARN "${f:t}: $CL_DESC ($(L 'curva de 256 bits' '256-bit curve'))"; cambiar+=1 ;;
      debil)        est FAIL "${f:t}: $CL_DESC ($(L 'débil' 'weak'))"; cambiar+=1 ;;
      temporal)     est OK "${f:t}: $CL_DESC ($(L 'temporal' 'temporary'))" ;;
      pq)           est OK "${f:t}: $CL_DESC" ;;
      experimental) est WARN "${f:t}: $CL_DESC ($(L 'créala otra vez con OpenSSH 10.6' 'create it again with OpenSSH 10.6'))"; cambiar+=1 ;;
      *)            est '' "${f:t}: $CL_DESC" ;;
    esac
  done
  if (( n == 0 )); then
    d2 "No hay claves públicas en ~/.ssh." "There are no public keys in ~/.ssh."
    return 0
  fi
  (( cambiar )) || return 0
  NOTA_CLAVES="$(L 'Claves SSH' 'SSH keys'): ${C_WARN}$cambiar $(L 'para cambiar' 'to replace')${C_FIN} ($(L 'paso 4' 'step 4'))."
  PASOS_CLAVES+=("$(L 'Cambia las claves con WARN o FAIL del paso 4, sin prisa. No borres las antiguas hasta que las nuevas funcionen.' 'Replace the keys with WARN or FAIL of step 4, without hurry. Do not delete the old ones until the new ones work.')")
  PASOS_CLAVES+=("$(L 'Qué tipo acepta cada servidor:' 'Which type each server accepts:')"$'\n'"zsh ${SCRIPT:t} $(L --claves --keys)")
  if (( pq_final )); then
    PASOS_CLAVES+=("$(L 'Clave post-cuántica, si el servidor la acepta:' 'Post-quantum key, if the server accepts it:')"$'\n'"ssh-keygen -t mldsa44-ed25519")
  fi
  PASOS_CLAVES+=("$(L 'Clave temporal:' 'Temporary key:')"$'\n'"ssh-keygen -t ecdsa -b 384")
}

# ---------- 4b. Firma de commits de git ----------
# Qué clave usa git para firmar (es un ajuste distinto de la clave de SSH). Solo lee la
# configuración de git, las claves públicas y la lista de claves del agente; nunca las
# claves privadas.

git_valor() {   # git_valor opción -> "ámbito<TAB>valor" (ámbito: system, global, local…)
  local r
  r=$(git config --show-scope --get "$1" 2>/dev/null) && { print -r -- "$r"; return 0 }
  r=$(git config --get "$1" 2>/dev/null) || return 1   # git anterior a 2.26: sin ámbito
  print -r -- "?"$'\t'"$r"
}
nombre_ambito() {
  case $1 in
    global) L 'global' 'global' ;;
    local|worktree) L 'este repositorio' 'this repository' ;;
    system) L 'sistema' 'system' ;;
    *) L 'git' 'git' ;;
  esac
}
nivel_txt() {   # nivel_txt nivel desc -> frase de estado
  case $1 in
    revisar)  L "$2. Curva de 256 bits: la NSA pide revisarla." "$2. 256-bit curve: the NSA asks to review it." ;;
    debil)    L "$2. Clave débil." "$2. Weak key." ;;
    temporal) L "$2. Válida como solución temporal." "$2. Valid as a temporary solution." ;;
    pq)       L "$2. Correcto." "$2. Correct." ;;
    *)        print -r -- "$2." ;;
  esac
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
  command -v git >/dev/null 2>&1 || return 0
  local v firma='' formato='' clave='' amb_clave='' pub='' nombre='' blob='' asf='' donde='--global ' e
  local -a det=()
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
  d2 "Firma de git (clave distinta de la de SSH):" "git signing (a key separate from the SSH key):"
  if [[ ${(L)firma} == true ]]; then det+=("$(L 'Firma automática' 'Automatic signing').")
  else det+=("$(L 'Solo con git commit -S' 'Only with git commit -S')."); fi
  local paso_nueva="$(L 'Firma de git con la clave nueva (súbela a GitHub como "Signing Key" y añádela a allowed_signers):' 'git signing with the new key (upload it to GitHub as "Signing Key" and add it to allowed_signers):')"$'\n'"git config ${donde}user.signingkey ~/.ssh/<$(L clave key)>.pub"
  case $formato in
    ssh)
      if [[ -z $clave ]]; then
        est WARN "$(L 'Sin user.signingkey: git usa la primera clave del agente.' 'No user.signingkey: git uses the first key of the agent.')"
        NOTA_FIRMA="$(L 'Firma de git' 'git signing'): ${C_WARN}$(L 'clave sin definir' 'key not set')${C_FIN} ($(L 'paso 4' 'step 4'))."
        PASOS_CLAVES+=("$(L 'Define la clave de firma:' 'Set the signing key:')"$'\n'"git config --global user.signingkey ~/.ssh/<$(L clave key)>.pub")
        return 0
      fi
      if [[ $clave == key::* ]]; then
        pub="$TMPD/firma.pub"; print -r -- "${clave#key::}" > "$pub"; nombre=$(L 'clave en la configuración' 'key in the configuration')
      else
        pub=$clave
        [[ $pub == \~/* ]] && pub="$CASA/${pub#\~/}"
        [[ $pub != *.pub && -f $pub.pub ]] && pub=$pub.pub
        nombre=${pub:t}
      fi
      if [[ ! -e $pub ]]; then
        est FAIL "$nombre: $(L 'no existe. git no puede hacer commits.' 'does not exist. git cannot make commits.')"
        NOTA_FIRMA="$(L 'Firma de git' 'git signing'): ${C_FAIL}$(L 'la clave no existe' 'the key does not exist')${C_FIN} ($(L 'paso 4' 'step 4'))."
        PASOS_CLAVES+=("$(L 'Corrige la clave de firma:' 'Correct the signing key:')"$'\n'"git config ${donde}user.signingkey ~/.ssh/<$(L clave key)>.pub")
        return 0
      fi
      if [[ $pub != *.pub && $clave != key::* ]]; then
        est '' "$nombre ($(nombre_ambito "$amb_clave")): $(L 'clave privada sin .pub; el script no la lee.' 'private key without .pub; the script does not read it.')"
        return 0
      fi
      clasificar_pub "$pub" || { est '' "$nombre: $(L 'no se puede leer.' 'cannot be read.')"; return 0 }
      case $CL_NIVEL in
        revisar) e=WARN ;; debil|experimental) e=FAIL ;; temporal|pq) e=OK ;; *) e='' ;;
      esac
      est "$e" "$nombre: $CL_DESC ($(nombre_ambito "$amb_clave"))"
      if [[ $e == (WARN|FAIL) ]]; then
        NOTA_FIRMA="$(L 'Firma de git' 'git signing'): ${C_WARN}$CL_DESC${C_FIN} ($(L 'paso 4' 'step 4'))."
        PASOS_CLAVES+=("$paso_nueva")
      fi
      blob=$(awk '{print $2; exit}' "$pub" 2>/dev/null)
      asf=$(git config --get gpg.ssh.allowedSignersFile 2>/dev/null)
      if [[ -z $asf ]]; then det+=("$(L 'allowed_signers: sin configurar (git log --show-signature no verifica).' 'allowed_signers: not set (git log --show-signature does not verify).')")
      else
        [[ $asf == \~/* ]] && asf="$CASA/${asf#\~/}"
        if [[ ! -r $asf ]]; then det+=("$(L 'allowed_signers: el fichero no existe.' 'allowed_signers: the file does not exist.')")
        elif [[ -n $blob ]] && grep -qF -e "$blob" -- "$asf"; then det+=("$(L 'allowed_signers: incluida.' 'allowed_signers: included.')")
        else det+=("$(L 'allowed_signers: no incluida.' 'allowed_signers: not included.')"); fi
      fi
      # ssh-keygen -Y sign no lee ~/.ssh/config: si la clave tiene contraseña y no está en
      # el agente, la firma la pide o se queda parada sin Terminal.
      if [[ -n $blob && -n ${SSH_AUTH_SOCK:-} ]] && command -v ssh-add >/dev/null 2>&1; then
        local agente rc_ag
        agente=$(ssh-add -L 2>/dev/null); rc_ag=$?
        if (( rc_ag <= 1 )); then   # 0: hay claves; 1: agente sin claves; 2: sin agente
          if [[ $agente == *"$blob"* ]]; then det+=("$(L 'Agente: cargada.' 'Agent: loaded.')")
          else
            det+=("$(L 'Agente: no cargada.' 'Agent: not loaded.')")
            PASOS_CLAVES+=("$(L 'Carga la clave de firma en el agente. Sin ella, la firma se para en las herramientas sin Terminal:' 'Load the signing key in the agent. Without it, signing stops in tools without a Terminal:')"$'\n'"ssh-add --apple-load-keychain")
          fi
        fi
      fi
      ;;
    openpgp)
      if firma_gpg "$clave"; then
        case $FG_NIVEL in revisar) e=WARN ;; debil) e=FAIL ;; temporal|pq) e=OK ;; *) e='' ;; esac
        est "$e" "GPG: $FG_DESC"
        if [[ $e == (WARN|FAIL) ]]; then
          NOTA_FIRMA="$(L 'Firma de git' 'git signing'): ${C_WARN}GPG $FG_DESC${C_FIN} ($(L 'paso 4' 'step 4'))."
          PASOS_CLAVES+=("$(L 'Crea una clave GPG nistp384 y pon su identificador en user.signingkey:' 'Create a nistp384 GPG key and put its ID in user.signingkey:')"$'\n'"gpg --quick-gen-key \"$(L 'Nombre <correo>' 'Name <email>')\" nistp384 sign 2y")
        fi
      else
        est WARN "$(L 'GPG: no se encuentra la clave secreta o el programa gpg.' 'GPG: the secret key or the gpg program is not found.')"
      fi
      ;;
    *)
      est '' "$(L 'Formato' 'Format') $formato: $(L 'el script no lo revisa.' 'the script does not check it.')"
      ;;
  esac
  (( ${#det} )) && est '' "${(j: :)det}"
}

# ---------- 5. Historial ----------

lineas_kex() {   # líneas KexAlgorithms de un fichero, con número (solo nombres de métodos)
  [[ -s $1 ]] || return 0
  grep -niE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$1" | sed "s/^\([0-9]*\):[[:space:]]*/     $(L línea line) \1: /"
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

  local fiable=0 actual_real actual_rec
  actual_real=$(lista_kex "${CLIENTES[1]}") || actual_real=''
  actual_rec=$(efectivo_con "$CFG") || actual_rec=''
  [[ -n $actual_real && $actual_real == $actual_rec ]] && fiable=1

  local i antes despues fecha nombre otras ef_a ef_d que_paso lin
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
    else que_paso=$(L 'Cambio manual (sin la marca de este script).' 'Manual change (without the mark of this script).'); fi
    [[ $nombre == *-noexistia-* ]] && que_paso+=" $(L 'Antes no había ~/.ssh/config.' 'There was no ~/.ssh/config before.')"

    di "$i. $fecha. $que_paso"
    if (( fiable )); then
      ef_a=$(efectivo_con "$antes") || ef_a=''
      if [[ $despues == $CFG ]]; then ef_d=$actual_real; else ef_d=$(efectivo_con "$despues") || ef_d=''; fi
      di "   $(L 'Antes:  ' 'Before: ') ${ef_a%%,*} ($(tipo "${ef_a%%,*}"))"
      di "   $(L 'Después:' 'After:  ') ${ef_d%%,*} ($(tipo "${ef_d%%,*}"))"
    else
      di "   $(L 'Líneas KexAlgorithms antes' 'KexAlgorithms lines before'):"
      lin=$(lineas_kex "$antes"); if [[ -n $lin ]]; then print -r -- "$lin"; else di "     $(L '(ninguna)' '(none)')"; fi
      di "   $(L 'Líneas KexAlgorithms después' 'KexAlgorithms lines after'):"
      if [[ -f $despues ]]; then lin=$(lineas_kex "$despues"); else lin=''; fi
      if [[ -n $lin ]]; then print -r -- "$lin"; else di "     $(L '(ninguna)' '(none)')"; fi
    fi
    if [[ -f $despues ]]; then
      otras=$(diff -- "$antes" "$despues" 2>/dev/null | grep -E '^[<>]' \
              | grep -viE -e '^[<>][[:space:]]+(kexalgorithms([[:space:]]|=)|match[[:space:]]+all[[:space:]]*$|# (ssh-pq-kex|ssh-postcuantico-mac|ssh-postcuantico-linux):|$)' | wc -l | tr -d ' ')
      (( otras > 0 )) && di "   $(L "Otras líneas cambiadas: $otras (no se muestran)." "Other changed lines: $otras (not shown).")"
    fi
    if [[ $nombre == *-noexistia-* ]]; then di "   $(L Registro Record): ~/.ssh/$nombre"
    else di "   $(L 'Copia' 'Copy'): ~/.ssh/$nombre"; fi
  done
}

# ---------- aplicar la mejora ----------

construir_linea() {
  local bin todos_mlkem=1 todos_sn=1 todos_sn_old=1
  local -a adm
  for bin in $CLIENTES; do
    adm=(${(f)"$(pq_admitidos "$bin")"})
    (( ${adm[(Ie)$ALG_MLKEM]} ))      || todos_mlkem=0
    (( ${adm[(Ie)$ALG_SNTRUP]} ))     || todos_sn=0
    (( ${adm[(Ie)$ALG_SNTRUP_OLD]} )) || todos_sn_old=0
  done
  local -a algs=()
  (( todos_mlkem )) && algs+=("$ALG_MLKEM")
  if (( todos_sn )); then algs+=("$ALG_SNTRUP"); elif (( todos_sn_old )); then algs+=("$ALG_SNTRUP_OLD"); fi
  (( ${#algs} )) || return 1
  print -r -- "KexAlgorithms ^${(j:,:)algs}"
}

preparar_nuevo() {   # preparar_nuevo destino linea existia -> config actual + bloque al final
  local destino=$1 linea=$2 existia=$3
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
    print -r -- "  $linea"
  } > "$destino"
}

validar_nuevo() {   # prueba el fichero nuevo completo (con la config del sistema) con cada ssh
  local f=$1 bin lista
  for bin in $CLIENTES; do
    lista=$(efectivo_con "$f" "$bin") || return 1
    es_pq "${lista%%,*}" || return 1
  done
}

aplicar() {
  local linea
  linea=$(construir_linea) || {
    local bin
    local -a sin_pq=()
    for bin in $CLIENTES; do [[ -z $(pq_admitidos "$bin") ]] && sin_pq+=("$bin"); done
    if (( ${#sin_pq} == ${#CLIENTES} )); then
      ESTADO=$(L 'no post-cuántico. Esta versión de ssh no tiene métodos post-cuánticos.' 'not post-quantum. This ssh version has no post-quantum methods.')
      SIGUIENTE=$(L 'Siguiente paso: actualiza macOS y ejecuta el script otra vez.' 'Next step: update macOS and run the script again.')
    else
      ESTADO=$(L 'no post-cuántico. No todos los ssh del Mac tienen métodos post-cuánticos.' 'not post-quantum. Not all ssh programs on the Mac have post-quantum methods.')
      d2 "ssh sin métodos post-cuánticos:" "ssh without post-quantum methods:"
      for bin in $sin_pq; do di "  $bin ($("$bin" -V 2>&1))"; done
      SIGUIENTE=$(L 'Siguiente paso: actualiza ese ssh (Homebrew: brew upgrade openssh) y ejecuta el script otra vez.' 'Next step: update that ssh (Homebrew: brew upgrade openssh) and run the script again.')
    fi
    return 1
  }

  titulo "5. $(L Mejora Improvement)"
  d2 "Líneas para el final de ~/.ssh/config:" "Lines for the end of ~/.ssh/config:"
  di "  Match all"
  di "    $linea"
  d2 "Efecto: los post-cuánticos van primero. Los demás siguen disponibles." \
     "Effect: post-quantum methods go first. The others stay available."
  d2 "Los bloques Host anteriores siguen mandando para sus servidores." "Earlier Host blocks still decide for their servers."
  if [[ -f $CFG ]]; then d2 "Antes del cambio, el script guarda una copia de ~/.ssh/config." "Before the change, the script saves a copy of ~/.ssh/config."
  else d2 "No hay ~/.ssh/config. El script lo crea con estas líneas." "There is no ~/.ssh/config. The script creates it with these lines."; fi

  local existia=0 prueba
  [[ -f $CFG ]] && existia=1
  prueba=$(mktemp "$TMPD/t.XXXXXX") || error "$(L 'no se puede crear un fichero temporal.' 'a temporary file cannot be created.')"
  preparar_nuevo "$prueba" "$linea" $existia
  if ! validar_nuevo "$prueba"; then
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
    ESTADO=$(L 'no post-cuántico. La prueba previa no es correcta. No hay cambios.' 'not post-quantum. The test before the change is not correct. No changes.')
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
    read -r "r?$(L "Para continuar, escribe $clave. Para cancelar, pulsa Intro: " "To continue, type $clave. To cancel, press Return: ")" || r=''
    [[ $r == $clave ]] || { ESTADO=$(L 'no post-cuántico. Mejora cancelada.' 'not post-quantum. Improvement cancelled.'); return 1 }
  fi

  print
  preguntar_si "$(L '¿Aplicar la mejora?' 'Apply the improvement?')" || { ESTADO=$(L 'no post-cuántico. Mejora cancelada.' 'not post-quantum. Improvement cancelled.'); SIGUIENTE=''; return 1 }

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
  BAK_EN_CURSO=''

  titulo "6. $(L Verificación Verification)"
  local bin lista fallo=0
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -n $lista ]] && es_pq "${lista%%,*}"; then
      est OK "$bin: ${lista%%,*}"
    else
      est FAIL "$bin: ${${lista%%,*}:-$(L 'sin dato' 'no data')}"; fallo=1
    fi
  done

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
    else
      ESTADO=$(L 'no post-cuántico. La verificación falló.' 'not post-quantum. The verification failed.')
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
  # Quita la marca, un "Match all" justo detrás (versión 2.0) y la línea KexAlgorithms.
  # También quita la línea en blanco que el script deja justo antes de la marca.
  awk -v m1="$MARCA" -v m2="$MARCA_ANTIGUA" -v m3="$MARCA_LINUX" '
    function vaciar() { while (blancos > 0) { print ""; blancos-- } }
    $0==m1 || $0==m2 || $0==m3 { if (blancos > 0) blancos--; vaciar(); salta=1; next }
    salta==1 { t=tolower($0); gsub(/^[ \t]+|[ \t]+$/, "", t)
               if (t == "match all") next
               salta=0; if (tolower($1) ~ /^kexalgorithms/) next }
    /^[ \t]*$/ { blancos++; next }
    { vaciar(); print }
    END { vaciar() }' "$CFG" > "$nuevo" || falla_sin_cambios "$(L 'no se puede preparar el fichero.' 'the file cannot be prepared.')"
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
typeset -ga S_CORRECTO S_MAC_PQ S_MAC_HOST S_TEMPORAL S_REVISAR S_SIN_CONEXION K_CAMBIAR K_SERVIDOR

# Una sola conexión, sin iniciar sesión:
# - sin ningún método de autenticación (no se ofrece ninguna clave ni contraseña);
# - sin leer ni escribir la lista de servidores conocidos (known_hosts);
# - sin pasar por otros servidores (ProxyJump o ProxyCommand), donde sí habría que entrar;
# - con -vv, para leer lo que admite el servidor (su propuesta KEXINIT y server-sig-algs).
sondear() {   # sondear destino puerto -> salida de ssh -vv
  local destino=$1 puerto=$2
  local -a opp=()
  [[ -n $puerto ]] && opp=(-p "$puerto")   # sin puerto: manda ~/.ssh/config (o el 22)
  "${CLIENTES[1]}" -vv $opp \
      -o BatchMode=yes -o ConnectTimeout=5 -o ControlPath=none -o UpdateHostKeys=no \
      -o ClearAllForwardings=yes -o PermitLocalCommand=no \
      -o PubkeyAuthentication=no -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
      -o HostbasedAuthentication=no -o GSSAPIAuthentication=no -o IdentityAgent=none \
      -o UserKnownHostsFile=/dev/null -o GlobalKnownHostsFile=/dev/null \
      -o StrictHostKeyChecking=no -o CheckHostIP=no -o VerifyHostKeyDNS=no \
      -o ProxyJump=none -o ProxyCommand=none \
      "$destino" true 2>&1 </dev/null | tr -d '\r'   # ssh puede terminar líneas con \r
}

# Orden de preferencia (de mejor a peor) para elegir el máximo que admite el servidor.
readonly -a RANGO_KEX=(mlkem768x25519-sha256 sntrup761x25519-sha512 sntrup761x25519-sha512@openssh.com
  mlkem1024nistp384-sha384 mlkem768nistp256-sha256 ecdh-sha2-nistp521 ecdh-sha2-nistp384
  diffie-hellman-group18-sha512 diffie-hellman-group16-sha512 curve25519-sha256 curve25519-sha256@libssh.org
  ecdh-sha2-nistp256 diffie-hellman-group-exchange-sha256 diffie-hellman-group14-sha256)
readonly -a RANGO_FIRMA=(ssh-mldsa87-p384 ssh-mldsa44-ed25519 ecdsa-sha2-nistp521 ecdsa-sha2-nistp384
  rsa-sha2-512 rsa-sha2-256 ssh-ed25519 ecdsa-sha2-nistp256 sk-ssh-ed25519@openssh.com
  sk-ecdsa-sha2-nistp256@openssh.com ssh-rsa)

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
  if [[ $m_sig == ssh-mldsa* && ",$CLI_FIRMA," != *,$m_sig,* ]]; then
    notas+=("$(L 'ML-DSA: falta 10.6' 'ML-DSA: needs 10.6')")
  fi

  # Clave del servidor; si es RSA, se mide el tamaño.
  local hk_txt ak_txt bits=''
  [[ $m_hk == (rsa-sha2-*|ssh-rsa) ]] && bits=$(bits_rsa_servidor "$destino" "$puerto")
  hk_txt=$(corto_clave "$m_hk" "$bits")
  if [[ $m_sig == (rsa-sha2-*|ssh-rsa) ]]; then ak_txt='RSA-3072+'
  elif [[ -n $m_sig ]]; then ak_txt=$(corto_clave "$m_sig")
  else ak_txt='?'; fi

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
  local -i total=$(( ${#S_CORRECTO} + ${#S_MAC_PQ} + ${#S_MAC_HOST} + ${#S_TEMPORAL} + ${#S_REVISAR} + ${#S_SIN_CONEXION} + N_INVALIDA ))
  local -a partes=() pasos=()
  (( ${#S_CORRECTO} ))     && partes+=("OK: ${#S_CORRECTO}")
  local -i warn=$(( ${#S_MAC_PQ} + ${#S_MAC_HOST} + ${#S_TEMPORAL} ))
  (( warn ))               && partes+=("WARN: $warn")
  (( ${#S_REVISAR} ))      && partes+=("FAIL: ${#S_REVISAR}")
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
  est WARN "$(L 'Lo que escribes queda en la pantalla. Quítalo antes de compartir la salida.' 'What you type stays on the screen. Remove it before you share the output.')"
  [[ -t 0 ]] || error "$(L 'no hay una Terminal para responder.' 'there is no Terminal to answer.')" "$(L 'Para una lista, usa: --servidores lista.txt' 'For a list, use: --servers list.txt')"
  local etiqueta destino puerto
  while true; do
    print
    read -r "etiqueta?$(L 'Nombre (Intro para terminar): ' 'Name (Return to finish): ')" || break    # Ctrl-D también termina
    [[ -z $etiqueta || $etiqueta == (s|S|salir|SALIR|q|Q|quit|exit) ]] && break
    read -r "destino?$(L 'Dirección: ' 'Address: ')" || break
    [[ -z $destino ]] && break
    read -r "puerto?$(L 'Puerto (Intro: el de ~/.ssh/config o el 22)' 'Port (Return: the one in ~/.ssh/config, or 22)'): " || break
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
# bloque: el primer nombre que no es una dirección IP (si no hay, "Host, línea N") y el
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
           if (nombre == "" && a[i] !~ /^[0-9]+(\.[0-9]+){3}$/ && a[i] !~ /:/) nombre = a[i]
         }
         if (destino == "") next
         if (nombre == "") nombre = etq " " NR
         if (!(destino in visto)) { visto[destino] = 1; print nombre "\t" destino } }' etq="$(L 'Host, línea' 'Host, line')" "$CFG"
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
  di "ssh-postcuantico-mac.sh $VERSION. $(L Opción Option): $OPCION_TXT"
  di "$(L 'Para ver qué significa cada paso' 'To see what each step means'): zsh ${SCRIPT:t} $(L --ayuda --help)"
}

# Opciones en español y en inglés; internamente se usan los nombres en español.
modo=${1:-guiado}
case $modo in
  --help|-h)        modo=--ayuda ;;
  --check)          modo=--comprobar ;;
  --servers)        modo=--servidores ;;
  --keys)           modo=--claves ;;
  --undo)           modo=--deshacer ;;
  --updates)        modo=--actualizaciones ;;
esac

case $modo in
  --ayuda)
    (( $# > 1 )) && { uso; exit 2 }
    uso; exit 0 ;;
  --servidores)
    (( $# > 2 )) && { uso; exit 2 }
    OPCION_TXT="$(L '--servidores (solo lectura)' '--servers (read only)')"
    cabecera
    if (( $# == 2 )); then probar_fichero "$2"; else probar_servidores; fi
    exit 0 ;;
  --claves)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT="$(L '--claves (solo lectura)' '--keys (read only)')"
    cabecera
    comprobar_fichero_config
    probar_claves; exit 0 ;;
  --deshacer)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT="$(L '--deshacer (pide permiso)' '--undo (asks first)')"
    cabecera
    print
    deshacer; exit $? ;;
  --actualizaciones)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT="$(L '--actualizaciones (consulta a Apple; no instala nada)' '--updates (asks Apple; installs nothing)')"
    cabecera
    consultar_actualizaciones; exit $? ;;
  --comprobar)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT="$(L '--comprobar (solo lectura)' '--check (read only)')" ;;
  guiado)
    OPCION_TXT="$(L 'modo guiado (pide permiso)' 'guided mode (asks first)')" ;;
  *)
    print -u2 -r -- "ERROR: $(L "la opción \"$modo\" no existe." "the option \"$modo\" does not exist.")"
    print -u2 -r -- "$(L 'Para ver las opciones' 'To see the options'): zsh ${SCRIPT:t} $(L --ayuda --help)"
    exit 2 ;;
esac

ETQ_ESTADO=$(L 'Intercambio de claves' 'Key exchange')
cabecera
comprobar_fichero_config
paso_mac
paso_orden
paso_porque
paso_claves
paso_firma_git
[[ $modo == --comprobar ]] && paso_historial

# Aviso: líneas por servidor que no tienen efecto (por ejemplo, con la línea de una
# versión anterior al principio del fichero).
anadir_siguiente() { SIGUIENTE+=${SIGUIENTE:+$'\n'}$1 }   # una línea más en "Siguiente paso"
nota_sin_efecto() {
  if [[ -n $LINEA_DUDA ]] && ya_aplicado; then
    anadir_siguiente "$(L "Revisa la línea $LINEA_DUDA de ~/.ssh/config (paso 3): está dentro de un bloque Host o Match. Si la querías para todas las conexiones, ya no hace falta: la línea de este script lo cubre. Puedes quitarla." "Check line $LINEA_DUDA of ~/.ssh/config (step 3): it is inside a Host or Match block. If you meant it for all connections, it is no longer necessary: the line of this script covers that. You can remove it.")"
  elif [[ -n $LINEA_DUDA ]]; then
    anadir_siguiente "$(L "Revisa la línea $LINEA_DUDA de ~/.ssh/config (paso 3): está dentro de un bloque Host o Match. Si debe valer para todas las conexiones, quítala y ejecuta \"zsh ${SCRIPT:t}\": el script añade la línea general al final, dentro de Match all." "Check line $LINEA_DUDA of ~/.ssh/config (step 3): it is inside a Host or Match block. If it must apply to all connections, remove it and run \"zsh ${SCRIPT:t}\": the script adds the general line at the end, inside Match all.")"
  fi
  (( HAY_SIN_EFECTO )) || return 0
  local t=$(L 'Hay líneas KexAlgorithms por servidor sin efecto: una línea general anterior manda (paso 3).' 'There are per-server KexAlgorithms lines with no effect: an earlier general line wins (step 3).')
  if ya_aplicado; then
    t+=$'\n'$(L "Si esa línea general es de este script (versión anterior a 2.0), ejecuta \"zsh ${SCRIPT:t} --deshacer\" y después \"zsh ${SCRIPT:t}\" para moverla al final." "If that general line is from this script (version before 2.0), run \"zsh ${SCRIPT:t} --undo\" and then \"zsh ${SCRIPT:t}\" to move it to the end.")
  fi
  anadir_siguiente "$t"
}

if ya_aplicado; then
  if (( ESTADO_OK )); then
    ESTADO=$(L 'post-cuántico. La mejora de este script está aplicada.' 'post-quantum. The improvement of this script is applied.')
    nota_sin_efecto
    exit 0
  fi
  ESTADO=$(L 'no post-cuántico. La línea de este script no funciona.' 'not post-quantum. The line of this script does not work.')
  SIGUIENTE=$(L "Siguiente paso: ejecuta \"zsh ${SCRIPT:t} --deshacer\" y después \"zsh ${SCRIPT:t}\"." "Next step: run \"zsh ${SCRIPT:t} --undo\" and then \"zsh ${SCRIPT:t}\".")
  exit 1
fi

if (( ESTADO_OK )); then
  ESTADO=$(L 'post-cuántico. No necesita cambios.' 'post-quantum. It needs no changes.')
  nota_sin_efecto
  if [[ $modo == guiado && -t 0 ]]; then
    print
    preguntar_si "$(L '¿Comprobar servidores?' 'Check servers?')" && probar_servidores
  fi
  exit 0
fi

if [[ $modo == --comprobar ]]; then
  if (( POLITICA_RESTRICTIVA )); then
    ESTADO=$(L "no post-cuántico. El Mac usa una lista cerrada de métodos ($POLITICA_NOMBRE)." "not post-quantum. The Mac uses a closed list of methods ($POLITICA_NOMBRE).")
    SIGUIENTE=$(L 'Siguiente paso: consulta al administrador del Mac antes de aplicar la mejora.' 'Next step: ask the Mac administrator before you apply the improvement.')
  else
    ESTADO=$(L 'no post-cuántico. Se puede mejorar.' 'not post-quantum. It can be improved.')
    SIGUIENTE=$(L "Siguiente paso: ejecuta \"zsh ${SCRIPT:t}\". El script pide permiso antes de cambiar." "Next step: run \"zsh ${SCRIPT:t}\". The script asks before changing anything.")
  fi
  nota_sin_efecto
  exit 1
fi

aplicar; rc=$?
nota_sin_efecto
if (( rc == 0 )) && [[ -t 0 ]]; then
  print
  preguntar_si "$(L '¿Comprobar servidores?' 'Check servers?')" && probar_servidores
fi
exit $rc
