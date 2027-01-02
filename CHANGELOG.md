# Cambios

## 3.1.1 (2027-01-02)

- Claves privadas sin su fichero `.pub`: WARN, con el comando para crearlo. El script lee el tipo de una clave en su `.pub`; sin él, no salía en la tabla ni en el calendario de NIST, y no lo decía.
- README: por qué no usar RSA-4096 y olvidarse.

## 3.1.0 (2027-01-01)

Mac, Linux, Windows y router. El script sigue el [calendario de NIST](https://csrc.nist.gov/projects/crypto-transitions/timelines) del 30 de diciembre de 2026 para todas las claves.

- **La explicación de cada comprobación sale por defecto.** Después van lo que hay que arreglar y los siguientes pasos. Para la salida corta de la 3.0.0: `--resumen` (`--summary`). `--detalle` sigue valiendo y hace lo mismo que `--comprobar`.
- El script dibuja el calendario de NIST, año a año, con los tipos de clave que tienes y ML-DSA como destino.
- La salida normal dice hasta cuándo valen tus claves: "3 x ECDSA P-384 (sin cambios hasta 2029)".
- Claves P-384, P-521 y RSA de 3072 bits o más: WARN desde 2029 y FAIL desde 2033 (NIST da 2033 como previsto). Antes salían OK sin fecha. Ahora no cambia nada.
- RSA de menos de 3072 bits: sigue en FAIL. La explicación dice que es un criterio de este script, más estricto que el de NIST.
- `--json` añade `key_calendar`: por cada tipo de clave, su estado y desde qué año la desaconseja y la retira NIST.

## 3.0.0 (2026-12-31)

Mac, Linux y Windows. Salida nueva, con dos bloques: cómo está tu equipo y qué hacer después.

**Atención, cambian los códigos de salida** de `--comprobar` y del modo guiado (en Windows, de cada ejecución): 0 nada que hacer, 1 cosas que mejorar, 2 problemas graves, 3 error o algo sin comprobar. Antes, el 2 era un error. Revisa los programas que los usen.

- La comprobación (`--comprobar` en Mac y Linux): la primera línea del estado dice el resultado y el recuento. Los controles van en grupos, y lo que hay que arreglar sale al final, junto a los siguientes pasos y con el número del suyo. Los pasos van en orden; el primero sale completo.
- Opciones nuevas, de solo lectura: `--pasos`, `--detalle` (la explicación de antes, con el historial), `--breve` y `--json`.
- La fecha sale siempre como 2026-12-31 18:44, con la zona horaria.
- Permisos: WARN si otros usuarios pueden abrir `~/.ssh` (por ejemplo, con permisos 755; en Windows, también si pueden leer `~/.ssh/config`). Antes salía "solo para ti" y no era cierto.
- El informe guarda siempre la explicación completa, aunque en pantalla salga el resumen.
- Lo que no se puede comprobar sale como SKIP y el resultado es "INCOMPLETO". Antes, una clave privada que no se podía abrir solo salía en una nota.
- Si el script se corta a mitad de las comprobaciones, dice "no completado" y sale con 3.
- Fechas de NIST (30 de diciembre de 2026): Ed25519 y P-256 siguen en WARN, y pasan a FAIL en 2028.
- `sntrup761`: se sigue dando por bueno, pero el script avisa de que no es un estándar de NIST.
- OpenSSH 10.7: probado con él; reconoce las claves de llave física ECDSA P-384 (`sk-ecdsa-sha2-nistp384@openssh.com`), y los textos dicen que `ssh-mldsa87-p384` necesita la 10.7.
- Firma de git (Mac y Linux): una clave de firma sin cargar en el agente sale como información, con su comando, y ya no como WARN. Pasaba después de cada reinicio y no es un problema de seguridad.
- Windows: corregido un fallo que podía cambiar el nombre del script en los comandos de los pasos por el de una de tus claves, y estropear los colores.

## 2.19.0 (2026-12-22)

Mac, Linux y Windows. Revisión completa con pruebas que buscan errores.

Resultados que parecían buenos y no lo eran:

- Ajustes de seguridad (paso 4): ahora cuentan también los bloques con comodines (`Host *.lab`), los bloques `Match` y los ficheros de `Include`. Antes, un `StrictHostKeyChecking no`, un `ForwardAgent yes` o una línea `KexAlgorithms` sin post-cuántico en ellos no se veía, y el script decía que todo estaba bien. Lo mismo con los algoritmos antiguos y con `AddKeysToAgent yes` dentro de un bloque.
- Claves privadas sin contraseña: ahora se comprueban también las que no tienen su `.pub` al lado, las que son un enlace y las que eligen las líneas `IdentityFile` fuera de `~/.ssh`. En Windows, una clave `id_*` sin `.pub` salía como protegida sin haberla comprobado.
- Los avisos de un bloque (agente, reenvío y clave del servidor) tienen ahora su paso en el Resultado, con el comando para encontrar la línea.

Aplicar y deshacer:

- `--deshacer` ya no borra una línea `Ciphers` o `KexAlgorithms` tuya escrita debajo de las del script. Si debajo hay opciones sueltas, deja `Match all` para que sigan valiendo para todos los servidores.
- Ctrl-C después de escribir `~/.ssh/config` ya no dice "No hay cambios": dice que el fichero ha cambiado, dónde está la copia y cómo comprobarlo.

Servidores y salida:

- `--servidores`: un servidor que acepta la conexión y no contesta se corta a los 20 segundos. Antes, el script se quedaba esperando.
- La lista de servidores puede empezar con la marca BOM de algunos editores.
- Los comandos para cambiar la contraseña de una clave valen también con espacios en el nombre.
- Linux: una línea enorme en `~/.ssh/config` ya no lo deja parado.

## 2.17.0 (2026-12-15)

Mac, Linux y Windows.

- Agente (Mac y Linux): WARN si `AddKeysToAgent yes` deja las claves en el agente hasta que cierras la sesión. Mientras están, cualquier programa de tu usuario las puede usar sin preguntarte. El paso propone `AddKeysToAgent 1h`. En el Mac, con la contraseña en el llavero (`UseKeychain yes`), ssh vuelve a cargar la clave sin preguntar; en Linux, la pide otra vez. El paso de las claves sin contraseña propone también `AddKeysToAgent 1h`.
- Firma de git: WARN si otros usuarios pueden cambiar el fichero `allowed_signers` (el de `gpg.ssh.allowedSignersFile`) o si su dueño no eres tú. Con él podrían hacer pasar su firma por tuya en este equipo; no cambia tu firma ni lo que muestra GitHub. Si es un enlace, se comprueba el fichero real.

## 2.16.0 (2026-12-15)

Mac, Linux y Windows.

- El Resultado dice siempre si el equipo acepta conexiones SSH, esté activado o no: en el Mac, "Sesión remota: activada" o "desactivada"; en Linux y Windows, "Servidor SSH en este equipo: sí" o "no". Así el informe deja constancia de cómo estaba.
- Mac: la Sesión remota se comprueba también con `launchctl` (sin `sudo`), aunque el puerto 22 esté cerrado. Si está activada en el sistema pero no responde, el script lo dice.

## 2.15.0 (2026-12-15)

Mac y Linux. Windows: sin cambios (solo el número de versión).

- Paso 4: aviso si un bloque Host tiene una línea `KexAlgorithms` sin ningún método post-cuántico. El paso da la línea corregida, con el mejor post-cuántico que admiten todos tus ssh delante; si el servidor no lo admite, ssh usa el siguiente.
- Servidor SSH en el propio equipo: en el Mac, el script solo dice "Sesión remota" si `launchctl` lo confirma (sin `sudo`); si no, dice que hay un servidor en el puerto 22 y cómo ver qué programa es. En macOS 27, añade que su servidor SSH funciona sin aislamiento (CVE-2026-106588, gravedad baja). En Linux, distingue el servicio `sshd`/`ssh` (también `ssh.socket` de Ubuntu) de otros programas.
- Firma de git: si tu clave de firma no está en `allowed_signers`, el paso da los comandos para añadirla (con tu `user.email`) y, si hace falta, para configurar `gpg.ssh.allowedSignersFile`.
- Resultado más claro: "Ajustes de seguridad" dice ahora qué hay que revisar, por su nombre (por ejemplo, "Sesión remota"), en vez de "se pueden mejorar". Cada paso empieza por ese mismo nombre ("Sesión remota: …", "Firma de git: …"), para saber a qué se refiere.
- Firma de git en el Mac: para cargar la clave en el agente, el paso dice ahora `ssh-add --apple-use-keychain ~/.ssh/<clave>`, que guarda la contraseña en el llavero. Antes decía `ssh-add --apple-load-keychain`, que no carga nada si la contraseña no está ya en el llavero.

## 2.14.0 (2026-12-15)

Mac, Linux y Windows.

- Paso 4 (Mac y Linux), nuevos ajustes de seguridad (Windows ya comprobaba los tres primeros):
  - Clave del servidor: FAIL si no se comprueba en ninguna conexión (`StrictHostKeyChecking no` o `UserKnownHostsFile /dev/null` en la parte general); WARN si solo en algunos bloques Host.
  - Reenvío: FAIL si `ForwardAgent` o `ForwardX11` van a todos los servidores; WARN si solo a algunos.
  - Permisos de `~/.ssh`, de `~/.ssh/config` y de las claves privadas, con los comandos `chmod` para corregirlos.
- Claves privadas sin contraseña o con el formato antiguo (contraseña protegida con MD5): WARN y el comando `ssh-keygen -p` para corregirlo. En el Mac, también cómo guardar la contraseña en el llavero. `ssh-keygen` solo comprueba si la clave se abre sin contraseña; el script nunca muestra ni guarda su contenido. Las claves de llave física (`sk-`) no se avisan.
- Servidor SSH en el propio equipo: WARN si acepta conexiones (Mac: Sesión remota; Linux: sshd; Windows: servicio OpenSSH SSH Server), con cuántas claves pueden entrar con tu usuario y cómo desactivarlo si no lo necesitas. Sin `sudo`.
- Publicación: `SHA256SUMS` va firmado (`SHA256SUMS.sig`). El README explica cómo comprobar la firma con la clave que GitHub publica en la cuenta del autor.

## 2.13.0 (2026-12-15)

- Número de versión único: desde esta versión, los scripts de Mac, Linux y Windows llevan el mismo número y la misma fecha. Linux (antes 0.15.0) y Windows (antes 0.8.0) pasan a la 2.13.0.
- Claves ML-DSA: la recomendada es ML-DSA-87 con P-384 (`ssh-keygen -t mldsa87-p384`), la que piden la NSA (CNSA 2.0) y ENISA. OpenSSH la añadió el 5 de diciembre de 2026 y llega en una versión posterior a la 10.6. Mientras tanto, ML-DSA-44 con Ed25519 necesita OpenSSH 10.6.
- Paso 4: la tabla distingue ML-DSA-87 y ML-DSA-44. Si tienes una clave ML-DSA-44 con Ed25519 y algún ssh del equipo ya admite ML-DSA-87 con P-384, sale WARN y el paso para crear la clave nueva cuando tus servidores la acepten.

## 2.12.1 (2026-12-14)

- La primera línea de la salida (nombre, versión y fecha) ya no se parte en dos con las opciones largas, como `--actualizaciones`: la opción va ahora en su propia línea.

## 2.12.0 (2026-12-14)

- La primera línea de la salida y el informe dicen la fecha de la versión, además del número: `ssh-postcuantico-mac.sh 2.12.0 (14/12/2026)`. También la ayuda (`--ayuda`). En el informe, la fecha de la ejecución se llama ahora "Fecha del informe".

## 2.11.0 (2026-12-14)

- Historial (`--comprobar`, paso 5) más claro. Dice que son los cambios que el script hizo con tu permiso y que "Antes" y "Después" son el primer método. Ya no suma a la mejora las líneas que cambiaste tú en `~/.ssh/config`: las cuenta aparte ("Después, hasta el cambio 2: 3 líneas cambiadas por ti o por otro programa"). Las líneas `Ciphers` del script ya no cuentan como otras líneas.
- Corregido: dos cambios en el mismo segundo podían salir en el historial en orden equivocado. Ahora el script espera al segundo siguiente antes de guardar la copia.

## 2.10.0 (2026-12-14)

- Informe: cada ejecución guarda la salida, sin colores, en un fichero de texto con la versión del script, el día y la hora, en `~/Library/Logs/ssh-postcuantico` (carpeta solo para tu usuario, fuera de iCloud). El informe también tiene lo que respondes a las preguntas. Al final, el script dice el nombre del fichero. `--sin-informe` (`--no-report`) no lo guarda. Con `--ayuda` no se guarda.
- Corregido (2.9.0): al responder que no a "¿Aplicar la mejora?", salía `command not found: Mejora` y el Resultado no tenía la línea "Intercambio de claves". Pasaba lo mismo si la prueba previa o la verificación fallaban.

## 2.9.0 (2026-12-14)

Criterio nuevo: entre la NSA (CNSA 2.0) y ENISA (ACM v3, diciembre de 2026), el script sigue el más estricto.

- Mejora: también pone primero el cifrado AES-256-GCM (`Ciphers ^aes256-gcm@openssh.com`). Los demás cifrados siguen disponibles. El paso 2 dice el primer cifrado de cada ssh.
- Mejora: si tu ssh admite `mlkem1024nistp384-sha384` (ML-KEM-1024 con P-384), va el primero, antes de `mlkem768x25519-sha256`. El script lo mira con `ssh -Q kex`.
- Si la mejora de una versión anterior está aplicada, el script lo dice y da los comandos para ponerla al día (`--deshacer` y el modo guiado).
- Firma de git: ENISA pide claves distintas para entrar en servidores y para firmar. Si git firma con una clave con la que también entras en servidores, el paso 4 sale WARN y el Resultado dice cómo crear `~/.ssh/id_ecdsa_firma` (ECDSA P-384) solo para firmar. Si ya la tienes, la usa.
- Paso 4: `diffie-hellman-group14-sha256` (2048 bits) cuenta como algoritmo antiguo, porque ENISA ya no lo acepta.
- El paso para retirar las claves antiguas va siempre el último, después de cambiar la clave de firma.
- `--deshacer` quita también la línea `Ciphers` del script.

## 2.8.0 (2026-12-08)

- Paso 4: comprueba si tu configuración obliga a algoritmos que GitHub retira el 13 de enero de 2027: firma RSA solo con SHA-1 (`ssh-rsa`, por ejemplo con `PubkeyAcceptedKeyTypes ssh-rsa` sin `+`) o solo intercambios de claves antiguos (`diffie-hellman-group-exchange-sha256`). Lo mira con `ssh -G` (no se conecta a nada) en la configuración general y en cada bloque `Host`, así que también ve los `Include` y los ficheros del sistema. Si hay algo, sale FAIL y el Resultado dice cómo encontrar la línea.
- `--servidores`: los servidores que solo firman con RSA SHA-1 salen como FAIL, con "RSA-SHA1" en la tabla y la nota "Solo firma SHA-1".
- README: pregunta sobre el cambio de GitHub de enero de 2027.

## 2.7.0 (2026-12-07)

- Paso 4 más sencillo, para personas que no son expertas en criptografía. Una tabla con una fila por clave: estado, tipo, qué hacer (Sustituir, Retirar o Revisar) y para qué la usas (los bloques `Host` de `~/.ssh/config` que la eligen, la firma de git, o "por defecto" si ssh la prueba en cualquier servidor).
- El Resultado da los pasos con el nombre de cada clave y los comandos exactos, sin huecos para rellenar: qué clave usar en su lugar (una ECDSA P-384 que ya tienes o una nueva), dónde añadirla, qué línea cambiar en `~/.ssh/config`, cómo probarla y cómo retirar las claves antiguas a `~/.ssh/retiradas` sin borrarlas.
- La columna de uso también reconoce las claves elegidas en un bloque `Host *`, en un bloque `Match` o antes del primer `Host`, para no proponer retirar una clave que sí se usa.
- La firma de git ya no repite el tipo de la clave si está en la tabla. Los avisos de `allowed_signers` y del agente usan frases sencillas.
- Corregido: un bloque `Host` con solo direcciones IP salía con la dirección como nombre en algunas versiones de awk. Ahora sale "Host (línea N)".

## 2.6.0 (2026-12-07)

- Opción nueva `--claves` (`--keys`). Para cada bloque `Host` de `~/.ssh/config`, dice qué clave usa ssh. Si hay que cambiarla, se conecta a ese servidor sin autenticación, igual que `--servidores`, y dice qué tipo de clave acepta: ECDSA P-384, P-521, RSA o, si el servidor solo acepta claves de 256 bits, que depende del fabricante. Solo se conecta a los servidores cuya clave hay que cambiar.
- Una fila por bloque `Host`, con el primer nombre que no es una dirección IP. Si el bloque solo tiene direcciones, sale "Host, línea N": la salida no muestra direcciones IP.
- `--claves` también dice qué claves para cambiar no usa ningún bloque `Host`, y si ssh las ofrece por defecto.
- Salida para 80 columnas: la tabla de `--claves` tiene 5 columnas cortas (SERVIDOR, EST, TU CLAVE, ACEPTA, NOTA) y el bloque Resultado ajusta las líneas largas en todas las opciones.
- Colores en Terminal: OK en verde, WARN en amarillo, FAIL y ERR en rojo, y los títulos en negrita. No hay colores al guardar la salida en un fichero ni con `NO_COLOR=1`.
- Salida rediseñada en todas las opciones, para 80 columnas y con frases cortas (ASD-STE100):
  - Cada línea evaluada empieza por su estado (OK, WARN, FAIL), como en las tablas.
  - Los pasos dicen el estado; el Resultado dice qué hacer. Cada comando va en su propia línea, para copiarlo entero.
  - La versión de cada ssh sale en forma corta (`OpenSSH 10.5p1`), y el historial muestra el antes y el después en dos líneas.
  - `--servidores`: la columna KEX usa nombres cortos (`mlkem768x25519`) y las notas tienen 22 caracteres como máximo. Si hay varias, cada una va en una línea.
  - La ayuda (`--ayuda`) cabe en 80 columnas.
- El paso 4 ya no dice "Comprueba antes que el servidor la acepta": indica cómo comprobarlo con `--claves`.

## 2.5.0 (2026-12-07)

- El paso 4 revisa también la clave con la que git firma los commits, que es un ajuste distinto de la clave de SSH. Dice su tipo (con la misma valoración que las demás claves), si el fichero existe (si no existe, git no puede hacer commits), si está en `allowed_signers` y si está cargada en el agente SSH. Si firmas con GPG, dice el tipo de la clave secreta. Solo lee la configuración de git y las claves públicas.
- Si un repositorio tiene su propia clave de firma, el script lo dice y el siguiente paso usa el comando sin `--global`.
- `--servidores`: si un servidor acepta los dos tipos de clave post-cuántica, AUTH-KEY muestra `MLDSA87+P384` antes que `MLDSA44+Ed`, porque sus dos partes evitan las curvas de 256 bits.
- El paso 4 reconoce los certificados de los tipos ML-DSA definitivos (`ssh-mldsa87-p384-cert`, `ssh-mldsa44-ed25519-cert`).

## 2.4.2 (2026-12-05)

- Corrección: si antes no había `~/.ssh/config` y la verificación después del cambio fallaba, el script podía decir que había restaurado el estado anterior aunque no pudiera borrar el fichero nuevo. Además borraba el registro de la copia. Ahora informa del error y conserva el registro.
- Limpieza interna: menos código sin usar y menos llamadas repetidas a `ssh`. La salida no cambia.

## 2.4.1 (2026-12-04)

- `--servidores`: si no se puede medir el tamaño de una clave RSA del servidor, sale `RSA-?` en lugar de `RSA`.
- El paso de añadir un bloque `Host` dice "Si los usas", porque la lista puede incluir servidores que no usas.

## 2.4.0 (2026-12-04)

- `--servidores` muestra una tabla, una fila por servidor: estado (OK, WARN, FAIL, ERR), método (KEX), clave del servidor (HOST-KEY), mejor tipo de clave tuya que acepta (AUTH-KEY) y una nota con qué hacer. Debajo, una leyenda de dos líneas y el Resultado con los siguientes pasos.
- HOST-KEY indica el tamaño de las claves RSA del servidor (por ejemplo, RSA-3072+). Para saberlo, el script usa `ssh-keyscan`, sin autenticación.

## 2.3.0 (2026-12-04)

- `--servidores` separa la conexión de tu clave. Para cada servidor dice: "Conexión" (el método que acuerda con tu Mac), "Tu clave" (la clave que usa ssh con ese servidor, según `~/.ssh/config`) y "Clave del servidor" (la elige el servidor). Antes, un servidor con conexión post-cuántica salía como "correcto" aunque tu clave fuera Ed25519.
- Si tu clave es de 256 bits y el servidor acepta algo mejor, propone el tipo de clave nueva y el comando para crearla. Si el servidor solo acepta claves de 256 bits, lo pone en "Depende del fabricante o de quien administra el servidor".
- Si `~/.ssh/config` no elige ninguna clave para un servidor, el script lo dice y no lo cuenta como clave para cambiar.

## 2.2.0 (2026-12-04)

- `--servidores`, salida más clara. Cada servidor tiene un estado y un siguiente paso: "correcto", "se puede mejorar en tu Mac", "solución temporal", "revisar" o "sin conexión".
- El Resultado resume cuántos servidores hay en cada estado y separa el siguiente paso según quién lo hace: "Lo haces tú" (en tu Mac o en tu lista) y "Depende del fabricante o de quien administra el servidor". Cada paso nombra los servidores a los que afecta.
- Las claves salen con nombres legibles (por ejemplo, "ECDSA P-521" en lugar de `ecdsa-sha2-nistp521`).

## 2.1.1 (2026-12-04)

- `--servidores`: si el máximo del servidor es un grupo Diffie-Hellman grande (`diffie-hellman-group16-sha512` o `group18-sha512`), propone un bloque `Host`, igual que con P-384 o P-521. Antes recomendaba limitar el acceso al servidor, un consejo que no sirve para servicios públicos como Azure DevOps.
- El consejo de limitar el acceso a la red local o a una VPN solo sale cuando el servidor no admite nada mejor, y dice "si el servidor es tuyo".

## 2.1.0 (2026-12-04)

- `--servidores` muestra el máximo que admite cada servidor: intercambio de claves, clave del servidor y tipos de clave de usuario que acepta. Con eso dice qué hacer: aplicar la mejora, añadir un bloque `Host` o limitar el acceso al servidor.
- Corrección de seguridad en `--servidores`. Hasta la versión 2.0.1, si el servidor estaba en tu lista de servidores conocidos y aceptaba tu clave, el script iniciaba sesión y ejecutaba `true`, aunque la salida decía que no se iniciaba sesión. Ahora cada comprobación es una conexión sin ningún método de autenticación: no se ofrece ninguna clave ni contraseña.
- `--servidores` no lee ni cambia tu lista de servidores conocidos (`known_hosts`) y no pasa por otros servidores (`ProxyJump` o `ProxyCommand`).
- Una sola conexión por servidor (antes, dos en algunos casos).

## 2.0.1 (2026-12-04)

- Paso 3: avisa si una línea `KexAlgorithms` parece general pero ha quedado dentro de un bloque `Host` o `Match`. Pasa, por ejemplo, al añadir bloques `Host` encima de una línea general. ssh solo la usa para ese bloque. El resultado explica qué hacer.
- Resultado: separa el intercambio de claves de las claves SSH ("Intercambio de claves" y "Claves SSH") y da el siguiente paso para las claves.
- `--servidores`: las líneas mal escritas, las direcciones y los puertos no válidos cuentan como "no válidos", no como "sin conexión".
- Si `~/.ssh/config` existe pero está vacío, el script ya no deja una línea en blanco al principio.

## 2.0.0 (2026-12-04)

- Español e inglés en el mismo script. Usa el idioma de macOS; `--lang es` o `--lang en` lo elige. Las opciones en inglés (`--check`, `--servers`, `--undo`, `--updates`, `--help`) también funcionan.
- La línea va al final de `~/.ssh/config`, dentro de `Match all`. Así los bloques `Host` anteriores siguen mandando para sus servidores. Antes iba al principio y anulaba los `KexAlgorithms` de esos bloques.
- La prueba previa usa el fichero completo. Si una línea general anterior manda sobre la nueva, el script lo dice y no cambia nada. Ya no pregunta "¿Continuar?".
- Paso 3: marca "Sin efecto" las líneas `KexAlgorithms` que no cuentan porque otra anterior manda. Si la causa es la línea de una versión anterior, el resultado explica cómo moverla.
- Paso 4 nuevo, "Claves SSH": el tipo de cada clave pública de `~/.ssh` y qué hacer con las de 256 bits o débiles. Solo lee el tipo; no crea ni cambia claves. El historial pasa a ser el paso 5.
- `--servidores`: si un servidor acuerda una curva de 256 bits, comprueba si admite P-384 o P-521. Sin puerto, usa el de `~/.ssh/config` (o el 22). Explica el caso "sin métodos en común".
- `--deshacer` quita también el `Match all` y la línea en blanco que añade el script.
- Textos: los métodos no post-cuánticos ya no se describen como "seguros hoy" (aviso de la NSA de diciembre de 2026).

## 1.5.0 (2026-12-03)

- El resultado va primero: el paso 2 muestra el primer método que ofrece el Mac.
- El paso 3 ("Por qué") junta las dos causas del orden: el ajuste de Apple, con lo que pide, y las líneas de `~/.ssh/config`, que tienen prioridad.
- Cuatro pasos en lugar de cinco.

## 1.4.1 (2026-12-03)

- Textos: "no post-cuántico" en lugar de "clásico" para los métodos sin protección post-cuántica.

## 1.4.0 (2026-12-03)

Primera versión pública.

- Revisa el Mac en cinco pasos: programas ssh y sus métodos post-cuánticos, ajuste de Apple, primer método, origen del orden e historial.
- Modo guiado: propone una línea para `~/.ssh/config`, la prueba antes de escribirla, pide permiso, guarda una copia y verifica el resultado. Si la verificación falla, restaura el estado anterior.
- `--deshacer`: quita solo la línea del script.
- `--servidores`: comprueba qué método acuerda el Mac con cada servidor, uno a uno o con una lista.
- `--actualizaciones`: pregunta a Apple si hay actualizaciones de macOS pendientes.
- Detecta listas cerradas de métodos (por ejemplo, FIPS) y pide una confirmación especial.
- Revisa todos los ssh del Mac (Apple, Homebrew, MacPorts).
