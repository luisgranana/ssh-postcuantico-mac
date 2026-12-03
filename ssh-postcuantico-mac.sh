#!/bin/zsh
# ssh-postcuantico-mac.sh, versión 1.5.0
#
# QUÉ HACE
#   Revisa cómo protege tu Mac las conexiones SSH: las que usan, por ejemplo, git con
#   GitHub o el acceso a un NAS. Si se puede mejorar, te propone un cambio y te pide
#   permiso antes de hacerlo.
#
#   El script se fija en el "intercambio de claves". Es el momento en que tu Mac y el
#   servidor acuerdan la clave secreta de la conexión. Hay dos tipos de método:
#   - No post-cuántico (también llamado clásico): es seguro hoy.
#   - Post-cuántico: combina uno de los de siempre con otro diseñado para resistir a los futuros
#     ordenadores cuánticos. Protege también lo que se transmite hoy frente a quien lo
#     grabe para descifrarlo en el futuro.
#   Tu Mac ofrece una lista de métodos en orden. El servidor elige el primero de la
#   lista que también admite. Por eso importa cuál va primero.
#
#   En algunos Mac, un ajuste de Apple (/etc/ssh/crypto.conf) pone primero un método
#   no post-cuántico. Ocurre, por ejemplo, en Mac que vienen de fábrica con macOS 26. Algunos Mac
#   antiguos que se han ido actualizando no tienen ese ajuste. Ejecuta --comprobar para
#   ver tu caso. La mejora es una sola línea al principio de tu ~/.ssh/config, que ssh
#   lee antes que el ajuste de Apple.
#
# CÓMO SE USA (en Terminal, en la carpeta del script)
#   zsh ssh-postcuantico-mac.sh
#       Modo guiado. Revisa el Mac. Si se puede mejorar, propone el cambio y pide permiso.
#   zsh ssh-postcuantico-mac.sh --comprobar
#       Solo lectura. Revisa el Mac y muestra el historial de cambios de este script.
#   zsh ssh-postcuantico-mac.sh --servidores
#       Comprueba qué método acuerda tu Mac con cada servidor que escribas.
#       Pulsa Intro sin escribir nada para terminar. No cambia nada.
#   zsh ssh-postcuantico-mac.sh --servidores lista.txt
#       Igual, con una lista. Una línea por servidor: "nombre dirección [puerto]".
#       Si escribes solo la dirección, la dirección aparece en el resultado.
#       Las líneas que empiezan por # no se leen.
#   zsh ssh-postcuantico-mac.sh --deshacer
#       Quita la línea que añadió este script. Pide permiso antes.
#   zsh ssh-postcuantico-mac.sh --actualizaciones
#       Pregunta a Apple si hay actualizaciones de macOS pendientes. Necesita Internet
#       y puede tardar hasta 90 segundos. No instala nada.
#   zsh ssh-postcuantico-mac.sh --ayuda
#       Muestra esta ayuda.
#
# QUÉ SIGNIFICA CADA PASO DEL RESULTADO
#   1. Mac: versión de macOS, programas ssh y métodos post-cuánticos que admite cada
#      uno. Si hay varios ssh (por ejemplo, uno de Homebrew), se revisan todos, porque
#      todos leen tu ~/.ssh/config.
#      OpenSSH admite sntrup761x25519-sha512 desde la versión 9.0 y mlkem768x25519-sha256
#      desde la 9.9. El script no juzga si una versión es "la última": Apple puede
#      corregir fallos sin cambiar el número de versión. Por eso LibreSSL aparece con una versión
#      antigua incluso en un macOS al día; además, los métodos post-cuánticos de OpenSSH
#      no dependen de LibreSSL. Para saber si tu Mac está al día, usa --actualizaciones.
#   2. Primer método: el método que tu Mac ofrece primero a los servidores. Es el
#      resultado que importa.
#   3. Por qué: las dos cosas que deciden el orden. Primero, el ajuste de Apple (si
#      existe, qué pide y si ssh lo usa). Después, las líneas de tu ~/.ssh/config, que
#      ssh lee antes y tienen prioridad. "Manual" significa que la línea no la puso este
#      script. Al final, cuál sería el primer método sin tu ~/.ssh/config.
#   4. Historial (solo con --comprobar): cada cambio de este script, con el antes y el
#      después.
#   Resultado: opción usada, estado, cambios en el Mac y siguiente paso.
#
# LISTA CERRADA DE MÉTODOS (FIPS)
#   Algunos Mac de empresa usan una lista cerrada de métodos, por ejemplo para cumplir
#   la norma FIPS 140. La mejora anularía esa lista para tu usuario. En ese caso, el
#   script te avisa y te pide que escribas ANULAR. Antes, consulta al administrador.
#
# SEGURIDAD
#   - Sin tu permiso, el script no cambia nada. Con --comprobar, --servidores y
#     --actualizaciones, nunca.
#   - Solo cambia tu ~/.ssh/config. Antes guarda una copia en ~/.ssh.
#   - No toca tus claves, la lista de servidores conocidos ni los ficheros del sistema.
#   - No necesita la contraseña de administrador. No funciona con sudo.
#   - La salida no muestra tu usuario, direcciones IP ni rutas personales. Puedes
#     copiarla para pedir ayuda. Excepción: lo que tú escribes en --servidores queda en
#     la pantalla. Quita esas líneas antes de compartir la salida.
#   - Al comprobar servidores, solo se acuerda el método. No se inicia sesión y no se
#     envía ninguna contraseña ni clave.
#   - Solo --servidores y --actualizaciones usan la red. El resto funciona sin Internet.
#
# LICENCIA
#   MIT. Copyright (c) 2026 Luis Grañana (luisgranana).
#   Código y documentación: https://github.com/luisgranana/ssh-postcuantico-mac

# --- Notas técnicas (no salen en la ayuda) -------------------------------------------
# Escribe solo en: ~/.ssh/config, ~/.ssh/config.bak-postcuantico-* (copias) y una carpeta
# temporal propia en $TMPDIR que se borra al salir.
# Códigos de salida: 0 correcto (aplicado, ya estaba o no hacía falta); 1 no aplicado o la
# verificación posterior falló (y se dejó todo como estaba); 2 error de uso o de entorno.
# Métodos: mlkem768x25519-sha256 (OpenSSH 10+) y sntrup761x25519-sha512 (OpenSSH 9+).
# Ajuste de Apple: /etc/ssh/ssh_config -> ssh_config.d/100-macos.conf -> /etc/ssh/crypto.conf
# (enlace a crypto/apple.conf o crypto/fips.conf).
# Textos de salida: reglas de ASD-STE100 adaptadas al español (frases cortas, una idea por
# frase, voz activa, imperativo en las instrucciones, un término para cada concepto).
# Herramientas: en macOS (BSD) las opciones van antes de los operandos; el patrón de grep y
# el guion de sed van con -e para que "--" se lea como fin de opciones.

emulate zsh
setopt no_unset pipe_fail

readonly SCRIPT=${0:A}
readonly VERSION='1.5.0'

# Marcas que deja en ~/.ssh/config (no cambiar: así se reconocen instalaciones anteriores)
readonly MARCA='# ssh-postcuantico-mac: línea añadida por ssh-postcuantico-mac.sh (no borrar esta marca a mano)'
readonly MARCA_ANTIGUA='# ssh-pq-kex: línea añadida por ssh-pq-kex.sh (no borrar esta marca a mano)'
readonly PREFIJO_BAK='config.bak-postcuantico-'
readonly PREFIJO_BAK_ANTIGUO='config.bak-pqkex-'
readonly ALG_MLKEM='mlkem768x25519-sha256'
readonly ALG_SNTRUP='sntrup761x25519-sha512'
readonly ALG_SNTRUP_OLD='sntrup761x25519-sha512@openssh.com'
readonly HOST_PRUEBA='comprobacion-postcuantico.invalid'   # nunca se conecta: solo para ssh -G

# ---------- salida ----------

typeset -g OPCION_TXT=''      # opción usada
typeset -g ESTADO=''          # estado final, en una frase
typeset -g QUE_CAMBIO=''      # cambios en el Mac
typeset -g SIGUIENTE=''       # siguiente paso (puede tener varias líneas)

di()     { print -r -- "$@" }
titulo() { print; print -r -- "== $* =="; }

# Resultado: sale siempre al terminar (también tras un error o una interrupción)
resultado() {
  [[ -n $OPCION_TXT ]] || return 0
  print
  di "== Resultado =="
  di "Opción: $OPCION_TXT"
  [[ -n $ESTADO ]] && di "Estado: $ESTADO"
  di "Cambios en el Mac: ${QUE_CAMBIO:-ninguno.}"
  [[ -n $SIGUIENTE ]] && di "$SIGUIENTE"
  return 0
}

error() {   # error "causa" ["qué hacer"]
  print -u2
  print -u2 -r -- "ERROR: $1"
  (( $# > 1 )) && print -u2 -r -- "$2"
  ESTADO='no completado.'
  exit 2
}

# ---------- limpieza y señales ----------

typeset -a TEMPORALES=()
typeset -g BAK_EN_CURSO=''   # copia hecha para un cambio que aún no se ha escrito
typeset -g TMPD=''           # carpeta temporal propia: se borra entera al salir
limpiar() {
  [[ -n ${SU_PID:-} ]] && kill $SU_PID 2>/dev/null
  local f; for f in $TEMPORALES; do [[ -e $f ]] && rm -f -- "$f"; done
  [[ -n $TMPD && -d $TMPD && ${TMPD:t} == postcuantico.* ]] && rm -rf -- "$TMPD"
  resultado
}
trap limpiar EXIT
trap 'print; [[ -n $BAK_EN_CURSO ]] && rm -f -- "$BAK_EN_CURSO"; BAK_EN_CURSO=""
      ESTADO="interrumpido."; print -u2 "Interrumpido. No hay cambios."; exit 2' INT TERM HUP

es_pq() { [[ $1 == (mlkem|sntrup)* ]] }   # cualquier método post-cuántico (híbrido) de OpenSSH
tipo()  { if es_pq "$1"; then print -r -- 'post-cuántico'; else print -r -- 'no post-cuántico'; fi }

preguntar_si() {   # 0 si la respuesta empieza por s o S
  local r
  [[ -t 0 ]] || error "no hay una Terminal para responder." "Ejecuta el script en Terminal. Para solo leer, usa --comprobar."
  read -r "r?$1 [s/N] "
  [[ $r == [sS]* ]]
}

uso() { sed -n -e '2,/^$/p' -- "$SCRIPT" | sed 's/^# \{0,1\}//'; }

# ---------- carpeta personal y entorno ----------

[[ $EUID -eq 0 ]] && error "no uses sudo." "Ejecuta el script con tu usuario."

# ssh lee ~/.ssh/config de la carpeta personal registrada en el sistema, no de $HOME.
readonly CASA=$(print -r -- ${~:-~$USERNAME} 2>/dev/null)
[[ $CASA == /* && -d $CASA ]] || error "no se encuentra tu carpeta personal."
[[ ${CASA:A} == ${HOME:A} ]] || error "HOME no coincide con tu carpeta personal." \
  "Abre una ventana nueva de Terminal. No cambies HOME."
readonly DIR_SSH="$CASA/.ssh"
readonly CFG="$DIR_SSH/config"

# Todos los ssh del Mac: los del PATH (el primero es el que se usa al escribir "ssh"), el
# de Apple y los de Homebrew y MacPorts aunque no estén en el PATH. Todos leen el mismo
# ~/.ssh/config, así que la línea solo lleva métodos que entienden todos.
typeset -aU CLIENTES=()
typeset -g SSH_POR_DEFECTO=''
{ typeset p
  for p in ${(f)"$(whence -ap ssh 2>/dev/null)"} /usr/bin/ssh /opt/homebrew/bin/ssh /usr/local/bin/ssh /opt/local/bin/ssh; do
    [[ -n $p && -f $p && -x $p ]] || continue
    [[ -z $SSH_POR_DEFECTO ]] && [[ $p == ${$(whence -p ssh 2>/dev/null)} ]] && SSH_POR_DEFECTO=${p:A}
    CLIENTES+=("${p:A}")
  done
}
(( ${#CLIENTES} )) || error "no hay ningún ssh en este Mac."
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/postcuantico.XXXXXX") || error "no se puede crear una carpeta temporal."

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
    [[ -L $DIR_SSH ]] && error "~/.ssh es un enlace a otra carpeta. El script no lo cambia." \
      "Para aplicar la mejora, añade la línea a mano en la carpeta original."
    [[ -d $DIR_SSH ]] || error "~/.ssh no es una carpeta."
    [[ -O $DIR_SSH ]] || error "~/.ssh no pertenece a tu usuario."
  fi
  if [[ -e $CFG || -L $CFG ]]; then
    [[ -L $CFG ]] && error "~/.ssh/config es un enlace a otro fichero. El script no lo cambia." \
      "Para aplicar la mejora, añade la línea a mano en el fichero original."
    [[ -f $CFG ]] || error "~/.ssh/config no es un fichero normal."
    [[ -O $CFG ]] || error "~/.ssh/config no pertenece a tu usuario."
    [[ -r $CFG && -w $CFG ]] || error "no hay permiso para leer o escribir ~/.ssh/config."
  fi
}

tiene_marca() { [[ -f $1 ]] && grep -Fqx -e "$MARCA" -e "$MARCA_ANTIGUA" -- "$1" }
ya_aplicado() { tiene_marca "$CFG" }

escribir_atomico() {   # contenido de $2 en $1, de una vez (temporal + mv), permisos 600
  local destino=$1 contenido_fichero=$2 tmp
  tmp=$(mktemp "$DIR_SSH/.config.postcuantico.XXXXXX") || return 1
  TEMPORALES+=("$tmp")
  chmod 600 "$tmp" && cat -- "$contenido_fichero" > "$tmp" && mv -f -- "$tmp" "$destino"
}

# Copia del estado anterior a cada cambio: sirve para volver atrás y como historial.
# Si no había ~/.ssh/config, deja una copia vacía con "noexistia" en el nombre.
copia_seguridad() {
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

# Fallo después de la copia: se borra la copia (no hubo cambio). Usa $bak de quien llama.
falla_sin_cambios() {
  [[ -n ${bak:-} ]] && rm -f -- "$bak"
  BAK_EN_CURSO=''
  error "$1" "~/.ssh/config no tiene cambios."
}

# ---------- 1. Mac ----------

paso_mac() {
  titulo "1. Mac"
  if command -v sw_vers >/dev/null 2>&1; then di "macOS $(sw_vers -productVersion)"; fi
  local bin nota
  local -a pq
  for bin in $CLIENTES; do
    nota=''
    (( ${#CLIENTES} > 1 )) && [[ $bin == $SSH_POR_DEFECTO ]] && nota=' Es el que se usa con el comando ssh.'
    di "ssh: $bin ($("$bin" -V 2>&1)).$nota"
    pq=( ${(f)"$("$bin" -Q kex 2>/dev/null | grep -E -e '^(mlkem|sntrup)')"} )
    if (( ${#pq} )); then
      di "  Métodos post-cuánticos: ${(j:, :)pq}. Correcto."
    elif [[ $bin == /usr/bin/ssh ]]; then
      di "  Métodos post-cuánticos: ninguno. Actualiza macOS."
    else
      di "  Métodos post-cuánticos: ninguno. Actualiza este ssh (Homebrew: brew upgrade openssh)."
    fi
  done
}

# ---------- 2. Ajuste de Apple ----------

typeset -g POLITICA_RESTRICTIVA=0   # 1 = el sistema solo permite una lista cerrada (p. ej. FIPS)
typeset -g POLITICA_NOMBRE=''

# 3. Por qué: primero el ajuste del sistema, después tu ~/.ssh/config
paso_porque() {
  titulo "3. Por qué"
  POLITICA_RESTRICTIVA=0; POLITICA_NOMBRE=''
  politica_ficheros
  politica_efecto
  paso_origen
}

politica_ficheros() {
  setopt local_options extended_glob   # para (#i) y [[:space:]]#
  local cc=/etc/ssh/crypto.conf destino='' ruta='' incluye_d=0 incluye_cc='' f l valor

  if [[ ! -e $cc && ! -L $cc ]]; then
    di "Ajuste de Apple: no hay. ssh usa su orden de fábrica."
    return 0
  fi
  if [[ -L $cc ]]; then
    destino=$(readlink -- "$cc" 2>/dev/null)
    if [[ $destino == /* ]]; then ruta=$destino; else ruta="/etc/ssh/$destino"; fi
    POLITICA_NOMBRE=${${destino:t}%.conf}
    if [[ ! -e $cc ]]; then
      di "Ajuste de Apple: enlace a $ruta. El fichero no existe. Sin efecto."
      return 0
    fi
  else
    POLITICA_NOMBRE='personalizado'
    ruta=$cc
  fi
  if [[ ! -r $cc ]]; then
    di "Ajuste de Apple: $POLITICA_NOMBRE ($ruta). Sin permiso de lectura."
    return 0
  fi

  [[ -r /etc/ssh/ssh_config ]] && grep -qiE -e '^[[:space:]]*include[[:space:]=]+[^#]*ssh_config\.d' -- /etc/ssh/ssh_config && incluye_d=1
  for f in /etc/ssh/ssh_config.d/*(N.); do
    grep -qiE -e '^[[:space:]]*include[[:space:]=]+[^#]*crypto\.conf' -- "$f" 2>/dev/null && { incluye_cc=${f:t}; break }
  done
  if (( incluye_d )) && [[ -n $incluye_cc ]]; then
    di "Ajuste de Apple: $POLITICA_NOMBRE ($ruta). En uso."
  else
    di "Ajuste de Apple: $POLITICA_NOMBRE ($ruta). No está en uso: ssh no lo carga."
  fi

  l=$(grep -iE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$cc" | head -1)
  if [[ -z $l ]]; then
    di "  No cambia el intercambio de claves."
    return 0
  fi
  valor=${${l#*(#i)kexalgorithms}//[[:space:]=]/}
  l=${l##[[:space:]]#}
  # Sin ^, + ni -, la línea sustituye la lista entera: es una lista cerrada (como fips.conf).
  # Aquí se dice lo que el ajuste pide; el resultado real está en el paso 2.
  if [[ $valor != [\^+-]* || $POLITICA_NOMBRE == (#i)*fips* ]]; then
    POLITICA_RESTRICTIVA=1
    di "  $l. Lista cerrada: solo permite estos métodos."
  elif [[ $valor == \^* ]]; then
    di "  $l. Pide poner primero ${${valor#\^}%%,*} ($(tipo "${${valor#\^}%%,*}"))."
  else
    di "  $l. Añade o quita métodos. No cambia el primero."
  fi
}

# Comprobación por el efecto real, venga de donde venga: con solo la config del sistema,
# ¿el ssh de Apple deja fuera todos los post-cuánticos aunque los entienda?
politica_efecto() {
  local apple=/usr/bin/ssh sin
  (( POLITICA_RESTRICTIVA )) && return 0
  (( ${CLIENTES[(Ie)$apple]} )) && [[ -r /etc/ssh/ssh_config ]] || return 0
  [[ -n $(pq_admitidos "$apple") ]] || return 0
  sin=$(efectivo_con /dev/null "$apple") || sin=''
  if [[ -n $sin && ",$sin," != *,(mlkem|sntrup)* ]]; then
    POLITICA_RESTRICTIVA=1
    POLITICA_NOMBRE='configuración del sistema'
    di "La configuración del sistema es una lista cerrada: no permite métodos post-cuánticos."
  fi
}

# ---------- 3. Primer método ----------

typeset -g ESTADO_OK=0

paso_orden() {
  titulo "2. Primer método"
  local bin lista primero motivo
  ESTADO_OK=1
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -z $lista ]]; then
      motivo=$("$bin" -G "$HOST_PRUEBA" 2>&1 >/dev/null | head -2)
      motivo=${motivo//$CASA/\~}            # nunca mostrar la ruta de la carpeta personal
      error "$bin no puede leer su configuración. Mensaje de ssh:" "  ${motivo:-(sin mensaje)}"
    fi
    primero=${lista%%,*}
    if es_pq "$primero"; then
      di "$bin: $primero (post-cuántico). Correcto."
    else
      di "$bin: $primero (no post-cuántico)."
      ESTADO_OK=0
    fi
  done
}

# ---------- 4. Origen ----------

paso_origen() {
  setopt local_options extended_glob   # para [[:space:]]#
  local -a lineas=()
  local primer_bloque='' l n texto anterior origen ambito
  if [[ -f $CFG ]]; then
    primer_bloque=$(grep -niE -e '^[[:space:]]*(host|match)([[:space:]]|=)' -- "$CFG" | head -1 | cut -d: -f1)
    lineas=( ${(f)"$(grep -niE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$CFG")"} )
  fi
  if [[ ! -f $CFG ]]; then
    di "Tu ~/.ssh/config: no existe."
  elif (( ${#lineas} == 0 )); then
    di "Tu ~/.ssh/config: sin líneas KexAlgorithms."
  else
    for l in $lineas; do
      n=${l%%:*}; texto=${${l#*:}##[[:space:]]#}
      anterior=''
      (( n > 1 )) && anterior=$(sed -n -e "$(( n - 1 ))p" -- "$CFG")
      if [[ $anterior == ($MARCA|$MARCA_ANTIGUA) ]]; then origen='este script'; else origen='manual'; fi
      if [[ -z $primer_bloque ]] || (( n < primer_bloque )); then ambito='todas las conexiones'
      else ambito='solo algunos servidores (bloque Host o Match)'; fi
      di "Tu ~/.ssh/config, línea $n: $texto"
      if [[ $ambito == 'todas las conexiones' ]]; then
        di "  Origen: $origen. Ámbito: $ambito. Tiene prioridad sobre la configuración del sistema."
      else
        di "  Origen: $origen. Ámbito: $ambito."
      fi
    done
  fi
  if [[ -f $CFG ]] && grep -qiE -e '^[[:space:]]*include([[:space:]]|=)' -- "$CFG"; then
    di "Tu ~/.ssh/config carga otros ficheros (Include). Pueden cambiar el orden."
  fi

  # Con el ssh de Apple se compara con y sin tu config. Antes se comprueba que el cálculo
  # coincide con lo que dice ssh; si no coincide, no se afirma nada.
  local apple=/usr/bin/ssh real rec sin
  (( ${CLIENTES[(Ie)$apple]} )) && [[ -r /etc/ssh/ssh_config ]] || return 0
  real=$(lista_kex "$apple") || real=''
  if [[ -f $CFG ]]; then rec=$(efectivo_con "$CFG" "$apple") || rec=''
  else rec=$(efectivo_con /dev/null "$apple") || rec=''; fi
  sin=$(efectivo_con /dev/null "$apple") || sin=''
  if [[ -z $real || $real != $rec || -z $sin ]]; then
    di "No se puede verificar el origen del orden."
    return 0
  fi
  if [[ ${real%%,*} == ${sin%%,*} ]]; then
    di "El primer método viene del sistema: ${sin%%,*} ($(tipo "${sin%%,*}"))."
  else
    di "Sin ~/.ssh/config, el primer método sería ${sin%%,*} ($(tipo "${sin%%,*}"))."
  fi
}

# ---------- 5. Historial ----------

lineas_kex() {   # líneas KexAlgorithms de un fichero, con número (solo nombres de métodos)
  [[ -s $1 ]] || return 0
  grep -niE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$1" | sed 's/^\([0-9]*\):[[:space:]]*/     línea \1: /'
}

paso_historial() {
  titulo "4. Historial"
  local c
  local -a copias con_fecha=()
  for c in "$DIR_SSH/$PREFIJO_BAK"*(N.) "$DIR_SSH/$PREFIJO_BAK_ANTIGUO"*(N.); do
    [[ ${c:t} =~ '([0-9]{8}-[0-9]{6})' ]] && con_fecha+=("${match[1]}|$c")
  done
  copias=( ${${(o)con_fecha}#*|} )   # en orden de fecha
  if (( ${#copias} == 0 )); then
    di "Este script no ha hecho cambios en tu usuario."
    return 0
  fi

  # ¿Se puede reconstruir el orden anterior con seguridad? Se comprueba con la config actual.
  local fiable=0 actual_real actual_rec
  actual_real=$(lista_kex "${CLIENTES[1]}") || actual_real=''
  if [[ -f $CFG ]]; then actual_rec=$(efectivo_con "$CFG") || actual_rec=''
  else actual_rec=$(efectivo_con /dev/null) || actual_rec=''; fi
  [[ -n $actual_real && $actual_real == $actual_rec ]] && fiable=1

  local i antes despues fecha nombre otras ef_a ef_d que_paso lin
  for (( i = 1; i <= ${#copias}; i++ )); do
    antes=${copias[i]}
    if (( i < ${#copias} )); then despues=${copias[i+1]}; else despues=$CFG; fi
    nombre=${antes:t}
    fecha=''
    [[ $nombre =~ '([0-9]{8}-[0-9]{6})' ]] && fecha=${match[1]}
    fecha="${fecha[7,8]}/${fecha[5,6]}/${fecha[1,4]} ${fecha[10,11]}:${fecha[12,13]}"

    if ! tiene_marca "$antes" && tiene_marca "$despues"; then que_paso='Mejora aplicada.'
    elif tiene_marca "$antes" && ! tiene_marca "$despues"; then que_paso='Mejora deshecha.'
    else que_paso='Cambio manual (sin la marca de este script).'; fi
    [[ $nombre == *-noexistia-* ]] && que_paso+=' Antes no había ~/.ssh/config.'

    di "$i. $fecha. $que_paso"
    if (( fiable )); then
      ef_a=$(efectivo_con "$antes") || ef_a=''
      if [[ $despues == $CFG ]]; then ef_d=$actual_real; else ef_d=$(efectivo_con "$despues") || ef_d=''; fi
      di "   Primer método antes: ${ef_a%%,*} ($(tipo "${ef_a%%,*}")). Después: ${ef_d%%,*} ($(tipo "${ef_d%%,*}"))."
    else
      di "   Líneas KexAlgorithms antes:"
      lin=$(lineas_kex "$antes"); if [[ -n $lin ]]; then print -r -- "$lin"; else di "     (ninguna)"; fi
      di "   Líneas KexAlgorithms después:"
      if [[ -f $despues ]]; then lin=$(lineas_kex "$despues"); else lin=''; fi
      if [[ -n $lin ]]; then print -r -- "$lin"; else di "     (ninguna)"; fi
    fi
    if [[ -f $despues ]]; then
      otras=$(diff -- "$antes" "$despues" 2>/dev/null | grep -E '^[<>]' \
              | grep -viE -e '^[<>][[:space:]]+(kexalgorithms([[:space:]]|=)|# (ssh-pq-kex|ssh-postcuantico-mac):)' | wc -l | tr -d ' ')
      (( otras > 0 )) && di "   Otras líneas cambiadas: $otras. No se muestran (pueden contener servidores o IPs)."
    fi
    if [[ $nombre == *-noexistia-* ]]; then di "   Registro: ~/.ssh/$nombre"
    else di "   Copia del estado anterior: ~/.ssh/$nombre"; fi
  done
}

# ---------- aplicar la mejora ----------

construir_linea() {
  local bin todos_mlkem=1 todos_sn=1 todos_sn_old=1 adm
  for bin in $CLIENTES; do
    adm=$(pq_admitidos "$bin")
    print -r -- "$adm" | grep -qx -e "$ALG_MLKEM"       || todos_mlkem=0
    print -r -- "$adm" | grep -qx -e "$ALG_SNTRUP"      || todos_sn=0
    print -r -- "$adm" | grep -qxF -e "$ALG_SNTRUP_OLD" || todos_sn_old=0
  done
  local -a algs=()
  (( todos_mlkem )) && algs+=("$ALG_MLKEM")
  if (( todos_sn )); then algs+=("$ALG_SNTRUP"); elif (( todos_sn_old )); then algs+=("$ALG_SNTRUP_OLD"); fi
  (( ${#algs} )) || return 1
  print -r -- "KexAlgorithms ^${(j:,:)algs}"
}

validar_linea() {   # prueba la línea en un fichero aparte con cada ssh
  local linea=$1 tmp bin lista
  tmp=$(mktemp "$TMPD/t.XXXXXX") || return 1
  print -r -- "$linea" > "$tmp"
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin" -F "$tmp") || return 1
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
      ESTADO='no post-cuántico. Esta versión de ssh no tiene métodos post-cuánticos.'
      SIGUIENTE='Siguiente paso: actualiza macOS y ejecuta el script otra vez.'
    else
      ESTADO='no post-cuántico. No todos los ssh del Mac tienen métodos post-cuánticos.'
      di "ssh sin métodos post-cuánticos:"
      for bin in $sin_pq; do di "  $bin ($("$bin" -V 2>&1))"; done
      SIGUIENTE="Siguiente paso: actualiza ese ssh (Homebrew: brew upgrade openssh) y ejecuta el script otra vez."
    fi
    return 1
  }

  titulo "4. Mejora"
  di "Línea para el principio de ~/.ssh/config:"
  di "  $linea"
  di "Efecto: los métodos post-cuánticos van primero. Los demás siguen disponibles para servidores antiguos."
  if [[ -f $CFG ]]; then di "Antes del cambio, el script guarda una copia de ~/.ssh/config."
  else di "No hay ~/.ssh/config. El script lo crea con esta línea."; fi

  validar_linea "$linea" || {
    di "Prueba previa: error."
    ESTADO='no post-cuántico. La prueba previa de la línea no es correcta.'
    return 1
  }
  di "Prueba previa (en un fichero aparte): correcta."

  if [[ -f $CFG ]]; then
    local otras
    otras=$(grep -niE -e '^[[:space:]]*kexalgorithms([[:space:]]|=)' -- "$CFG")
    if [[ -n $otras ]]; then
      print
      di "ATENCIÓN: ~/.ssh/config ya tiene líneas KexAlgorithms:"
      print -r -- "$otras" | sed 's/^\([0-9]*\):[[:space:]]*/  línea \1: /'
      di "La línea nueva tiene prioridad. Un servidor antiguo puede dejar de conectar."
      di "Si ocurre, ejecuta el script con --deshacer."
      preguntar_si "¿Continuar?" || { ESTADO='no post-cuántico. Mejora cancelada.'; return 1 }
    fi
  fi

  if (( POLITICA_RESTRICTIVA )); then
    print
    di "ATENCIÓN: el Mac usa una lista cerrada de métodos ($POLITICA_NOMBRE)."
    di "Normalmente la define la empresa, por ejemplo para cumplir FIPS 140."
    di "La mejora anula esta lista para tu usuario. Consulta antes al administrador del Mac."
    local r
    [[ -t 0 ]] || error "no hay una Terminal para responder." "Ejecuta el script en Terminal."
    read -r "r?Para continuar, escribe ANULAR. Para cancelar, pulsa Intro: "
    [[ $r == ANULAR ]] || { ESTADO='no post-cuántico. Mejora cancelada.'; return 1 }
  fi

  print
  preguntar_si "¿Aplicar la mejora?" || { ESTADO='no post-cuántico. Mejora cancelada.'; SIGUIENTE=''; return 1 }

  local creo_dir=0
  if [[ ! -d $DIR_SSH ]]; then
    mkdir -m 700 -- "$DIR_SSH" || error "no se puede crear ~/.ssh."
    creo_dir=1
  fi

  local bak nuevo existia=0
  [[ -f $CFG ]] && existia=1
  bak=$(copia_seguridad) || error "no se puede guardar la copia." "~/.ssh/config no tiene cambios."
  BAK_EN_CURSO=$bak
  nuevo=$(mktemp "$TMPD/t.XXXXXX") || falla_sin_cambios "no se puede crear un fichero temporal."
  { print -r -- "$MARCA"; print -r -- "$linea"; if (( existia )); then cat -- "$CFG"; fi } > "$nuevo" \
    || falla_sin_cambios "no se puede preparar el fichero nuevo."
  escribir_atomico "$CFG" "$nuevo" || falla_sin_cambios "no se puede escribir ~/.ssh/config."
  if (( existia )); then
    QUE_CAMBIO='línea añadida al principio de ~/.ssh/config.'
    SIGUIENTE="Copia del estado anterior: ~/.ssh/${bak:t}"$'\n'
  else
    QUE_CAMBIO='~/.ssh/config creado con la línea de la mejora.'
    SIGUIENTE="Registro: ~/.ssh/${bak:t}"$'\n'
  fi
  SIGUIENTE+="Para deshacer: zsh ${SCRIPT:t} --deshacer"$'\n'
  SIGUIENTE+="El cambio es solo para tu usuario. En otras cuentas u otros Mac, ejecuta el script otra vez."
  BAK_EN_CURSO=''

  titulo "5. Verificación"
  local bin lista fallo=0
  for bin in $CLIENTES; do
    lista=$(lista_kex "$bin") || lista=''
    if [[ -n $lista ]] && es_pq "${lista%%,*}"; then
      di "$bin: ${lista%%,*} (post-cuántico). Correcto."
    else
      di "$bin: ${${lista%%,*}:-sin dato}. Incorrecto."; fallo=1
    fi
  done

  if (( fallo )); then
    if (( existia )); then
      escribir_atomico "$CFG" "$bak" && rm -f -- "$bak"
    else
      rm -f -- "$CFG" "$bak"
    fi
    if (( existia )) && cmp -s -- "$CFG" "$nuevo"; then
      ESTADO='error. La verificación falló y no se pudo restaurar ~/.ssh/config.'
      QUE_CAMBIO='línea añadida (sin verificar).'
      SIGUIENTE="Revisa ~/.ssh/config. Copia del estado anterior: ~/.ssh/${bak:t}"
    else
      ESTADO='no post-cuántico. La verificación falló.'
      QUE_CAMBIO='ninguno. El script restauró el estado anterior.'
      (( creo_dir )) && QUE_CAMBIO+=' Queda la carpeta ~/.ssh vacía.'
      SIGUIENTE=''
    fi
    return 1
  fi
  ESTADO='post-cuántico. Mejora aplicada y verificada.'
  return 0
}

# ---------- deshacer ----------

deshacer() {
  comprobar_fichero_config
  if ! ya_aplicado; then
    di "~/.ssh/config no tiene la línea de este script."
    di "El script no quita líneas manuales."
    ESTADO='sin cambios que deshacer.'
    return 0
  fi
  di "El script quita su línea de ~/.ssh/config. El resto no cambia."
  di "Antes del cambio, el script guarda una copia."
  preguntar_si "¿Quitar la línea?" || { ESTADO='cancelado.'; return 1 }
  local bak nuevo
  bak=$(copia_seguridad) || error "no se puede guardar la copia." "~/.ssh/config no tiene cambios."
  BAK_EN_CURSO=$bak
  nuevo=$(mktemp "$TMPD/t.XXXXXX") || falla_sin_cambios "no se puede crear un fichero temporal."
  awk -v m="$MARCA" -v m2="$MARCA_ANTIGUA" '
    $0==m || $0==m2 { salta=1; next }
    salta==1 { salta=0; if (tolower($1) ~ /^kexalgorithms/) next }
    { print }' "$CFG" > "$nuevo" || falla_sin_cambios "no se puede preparar el fichero."
  escribir_atomico "$CFG" "$nuevo" || falla_sin_cambios "no se puede escribir ~/.ssh/config."
  QUE_CAMBIO='línea del script quitada de ~/.ssh/config.'
  SIGUIENTE="Copia del estado anterior: ~/.ssh/${bak:t}"$'\n'"Para aplicar la mejora otra vez: zsh ${SCRIPT:t}"
  BAK_EN_CURSO=''
  local primero=${$(lista_kex "${CLIENTES[1]}")%%,*}
  ESTADO="mejora deshecha. Primer método: ${primero:-sin dato} ($(tipo "$primero"))."
}

# ---------- servidores ----------

typeset -gi N_PQ=0 N_CLASICO=0 N_FALLO=0
typeset -g CLIENTE_PQ=''

explicar_fallo() {
  case $1 in
    *refused*)          print -r -- 'el servidor rechaza la conexión. Comprueba el puerto y que SSH está activo' ;;
    *timed\ out*)       print -r -- 'el servidor no responde. Comprueba la dirección' ;;
    *No\ route*)        print -r -- 'el servidor no está en la red' ;;
    *resolve*)          print -r -- 'el nombre no existe. Comprueba la dirección' ;;
    *closed*|*reset*)   print -r -- 'el servidor cierra la conexión' ;;
    *)                  print -r -- 'causa desconocida' ;;
  esac
}

probar_uno() {   # solo muestra el nombre elegido y el método acordado
  local etiqueta=$1 destino=$2 puerto=$3 salida kex motivo
  if [[ -z $destino || $destino == -* ]]; then di "$etiqueta: dirección no válida."; N_FALLO+=1; return; fi
  if [[ $puerto != <1-65535> ]]; then di "$etiqueta: puerto no válido. Usa un número de 1 a 65535."; N_FALLO+=1; return; fi
  if [[ -z $CLIENTE_PQ ]]; then
    if es_pq "${$(lista_kex "${CLIENTES[1]}")%%,*}"; then CLIENTE_PQ=si; else CLIENTE_PQ=no; fi
  fi
  salida=$("${CLIENTES[1]}" -v -p "$puerto" \
      -o BatchMode=yes -o ConnectTimeout=5 -o ControlPath=none -o UpdateHostKeys=no \
      -o ClearAllForwardings=yes -o PermitLocalCommand=no \
      "$destino" true 2>&1 </dev/null | tr -d '\r')   # ssh puede terminar líneas con \r
  kex=$(print -r -- "$salida" | grep -m1 -e 'kex: algorithm:' | sed 's/.*kex: algorithm: //')
  if [[ -z $kex ]]; then
    motivo=$(print -r -- "$salida" | grep -oE -e 'Connection refused|Connection timed out|Operation timed out|No route to host|Could not resolve hostname|Connection closed|Connection reset' | head -1)
    di "$etiqueta: sin conexión. Causa: $(explicar_fallo "$motivo")."; N_FALLO+=1
  elif es_pq "$kex"; then
    di "$etiqueta: $kex (post-cuántico)."; N_PQ+=1
  elif [[ $CLIENTE_PQ == no ]]; then
    di "$etiqueta: $kex (no post-cuántico). Tu Mac ofrece primero un método no post-cuántico. Aplica la mejora y comprueba otra vez."; N_CLASICO+=1
  else
    di "$etiqueta: $kex (no post-cuántico). El servidor no admite métodos post-cuánticos."; N_CLASICO+=1
  fi
}

resumen_servidores() {
  print
  di "Total: $N_PQ post-cuántico, $N_CLASICO no post-cuántico, $N_FALLO sin conexión."
  di "Nota: con ProxyJump, el resultado es el del primer servidor de la cadena."
  # En --servidores, el total es el estado. En el modo guiado, el estado del Mac no cambia.
  [[ $modo == --servidores ]] && ESTADO="$N_PQ post-cuántico, $N_CLASICO no post-cuántico, $N_FALLO sin conexión."
  return 0
}

probar_servidores() {
  titulo "Servidores"
  di "Solo se acuerda el método. No se inicia sesión. No se envían claves."
  di "El resultado muestra el nombre, no la dirección."
  di "ATENCIÓN: lo que escribes queda en la pantalla. Quita las direcciones antes de compartir la salida."
  [[ -t 0 ]] || error "no hay una Terminal para responder." "Para una lista, usa: --servidores lista.txt"
  local etiqueta destino puerto
  while true; do
    print
    read -r "etiqueta?Nombre (Intro para terminar): " || break    # Ctrl-D también termina
    [[ -z $etiqueta || $etiqueta == (s|S|salir|SALIR|q) ]] && break
    read -r "destino?Dirección: " || break
    [[ -z $destino ]] && break
    read -r "puerto?Puerto [22]: " || break
    probar_uno "$etiqueta" "$destino" "${puerto:-22}"
  done
  resumen_servidores
}

probar_fichero() {   # una línea por servidor: "nombre dirección [puerto]" o solo "dirección"
  setopt local_options extended_glob   # para [[:space:]]#
  local f=$1
  [[ -L $f ]] && error "la lista es un enlace." "Usa el fichero original."
  [[ -f $f && -r $f ]] || error "no se puede leer la lista (${f:t})."
  titulo "Servidores (${f:t})"
  di "Solo se acuerda el método. No se inicia sesión. No se envían claves."
  local linea etiqueta destino puerto
  local -i n=0
  local -a campos
  while IFS= read -r linea || [[ -n $linea ]]; do
    n+=1
    linea=${linea%%$'\r'}                       # finales de línea de Windows
    linea=${${linea%%\#*}##[[:space:]]#}        # sin comentarios ni espacios iniciales
    [[ -z ${linea//[[:space:]]/} ]] && continue
    campos=(${=linea})
    case ${#campos} in
      1) etiqueta=${campos[1]}; destino=${campos[1]}; puerto=22 ;;
      2) etiqueta=${campos[1]}; destino=${campos[2]}; puerto=22 ;;
      3) etiqueta=${campos[1]}; destino=${campos[2]}; puerto=${campos[3]} ;;
      *) di "Línea $n: formato no válido. Usa \"nombre dirección [puerto]\"."; N_FALLO+=1; continue ;;
    esac
    probar_uno "$etiqueta" "$destino" "$puerto"
  done < "$f"
  resumen_servidores
}

# ---------- actualizaciones de macOS ----------

typeset -g SU_PID=''   # proceso de softwareupdate (se detiene al salir)

consultar_actualizaciones() {
  setopt local_options extended_glob   # para [[:space:]]#
  local su=/usr/sbin/softwareupdate salida linea nombre_act version reinicio
  local -i i=0 rc=0 n=0
  titulo "Actualizaciones de macOS"
  [[ -x $su ]] || error "no hay softwareupdate en este Mac."
  di "Consulta a Apple. Puede tardar hasta 90 segundos. No instala nada."
  salida="$TMPD/softwareupdate.txt"
  "$su" --list > "$salida" 2>&1 < /dev/null &
  SU_PID=$!
  while kill -0 $SU_PID 2>/dev/null; do
    if (( i++ >= 180 )); then   # 90 s como máximo
      kill $SU_PID 2>/dev/null; SU_PID=''
      ESTADO='sin respuesta de Apple en 90 segundos.'
      SIGUIENTE='Siguiente paso: comprueba la conexión a Internet y ejecuta la opción otra vez.'
      return 1
    fi
    sleep 0.5
  done
  wait $SU_PID; rc=$?; SU_PID=''

  if grep -qi -e 'No new software available' -- "$salida"; then
    di "No hay actualizaciones pendientes."
    ESTADO='macOS al día.'
    return 0
  fi
  while IFS= read -r linea; do
    [[ $linea == *Title:* ]] || continue
    nombre_act=${${${linea#*Title:}%%,*}##[[:space:]]#}
    version=''; [[ $linea == *Version:* ]] && version=${${${linea#*Version:}%%,*}##[[:space:]]#}
    reinicio=''; [[ $linea == *(#i)action:[[:space:]]#restart* ]] && reinicio=' Necesita reiniciar.'
    di "- ${nombre_act}${version:+. Versión $version}.$reinicio"
    n+=1
  done < "$salida"
  if (( n > 0 )); then
    ESTADO="$n actualizaciones pendientes."
    (( n == 1 )) && ESTADO='1 actualización pendiente.'
    SIGUIENTE='Siguiente paso: instálalas en Ajustes del Sistema > General > Actualización de software.'
    return 0
  fi
  di "Apple no da una respuesta clara. Mensaje de softwareupdate:"
  grep -v -e '^[[:space:]]*$' -e 'Software Update Tool' -e 'Finding available software' -- "$salida" | head -3 | sed 's/^/  /'
  ESTADO='consulta no completada.'
  SIGUIENTE='Siguiente paso: comprueba la conexión a Internet o abre Ajustes del Sistema > General > Actualización de software.'
  return 1
}

# ---------- principal ----------

cabecera() { di "ssh-postcuantico-mac.sh $VERSION. Opción: $OPCION_TXT"; di "Para ver qué significa cada paso: zsh ${SCRIPT:t} --ayuda"; }

modo=${1:-guiado}
case $modo in
  --ayuda|-h|--help)
    (( $# > 1 )) && { uso; exit 2 }
    uso; exit 0 ;;
  --servidores)
    (( $# > 2 )) && { uso; exit 2 }
    OPCION_TXT='--servidores (solo lectura)'
    cabecera
    if (( $# == 2 )); then probar_fichero "$2"; else probar_servidores; fi
    exit 0 ;;
  --deshacer)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT='--deshacer (pide permiso)'
    cabecera
    print
    deshacer; exit $? ;;
  --actualizaciones)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT='--actualizaciones (consulta a Apple; no instala nada)'
    cabecera
    consultar_actualizaciones; exit $? ;;
  --comprobar)
    (( $# > 1 )) && { uso; exit 2 }
    OPCION_TXT='--comprobar (solo lectura)' ;;
  guiado)
    OPCION_TXT='modo guiado (pide permiso antes de cambiar)' ;;
  *)
    print -u2 -r -- "ERROR: la opción \"$modo\" no existe."
    print -u2 -r -- "Para ver las opciones: zsh ${SCRIPT:t} --ayuda"
    exit 2 ;;
esac

cabecera
comprobar_fichero_config
paso_mac
paso_orden
paso_porque
[[ $modo == --comprobar ]] && paso_historial

if ya_aplicado; then
  if (( ESTADO_OK )); then
    ESTADO='post-cuántico. La mejora de este script está aplicada.'
    exit 0
  fi
  ESTADO='no post-cuántico. La marca de este script está en ~/.ssh/config, pero la línea no funciona.'
  SIGUIENTE="Siguiente paso: ejecuta \"zsh ${SCRIPT:t} --deshacer\" y después \"zsh ${SCRIPT:t}\"."
  exit 1
fi

if (( ESTADO_OK )); then
  ESTADO='post-cuántico. No es necesario hacer cambios.'
  if [[ $modo == guiado && -t 0 ]]; then
    print
    preguntar_si "¿Comprobar servidores?" && probar_servidores
  fi
  exit 0
fi

if [[ $modo == --comprobar ]]; then
  if (( POLITICA_RESTRICTIVA )); then
    ESTADO="no post-cuántico. El Mac usa una lista cerrada de métodos ($POLITICA_NOMBRE)."
    SIGUIENTE="Siguiente paso: consulta al administrador del Mac antes de aplicar la mejora."
  else
    ESTADO='no post-cuántico. Se puede mejorar.'
    SIGUIENTE="Siguiente paso: ejecuta \"zsh ${SCRIPT:t}\". El script pide permiso antes de cambiar."
  fi
  exit 1
fi

aplicar; rc=$?
if (( rc == 0 )) && [[ -t 0 ]]; then
  print
  preguntar_si "¿Comprobar servidores?" && probar_servidores
fi
exit $rc
