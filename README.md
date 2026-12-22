# ssh-postcuantico-mac

[English](README.en.md)

Script para macOS que revisa si tu Mac usa un intercambio de claves post-cuántico en las conexiones SSH y, si no lo usa, lo activa con tu permiso. También revisa tus claves SSH. Funciona en español y en inglés.

## El problema

Cuando tu Mac se conecta por SSH (por ejemplo, `git` con GitHub o el acceso a un NAS), primero acuerda con el servidor la clave secreta de la conexión. Tu Mac ofrece una lista de métodos en orden y el servidor elige el primero que también admite.

OpenSSH, el programa ssh que trae macOS, incluye métodos post-cuánticos: combinan uno de los de siempre con otro diseñado para resistir a los futuros ordenadores cuánticos. Protegen también lo que se transmite hoy frente a quien lo grabe para descifrarlo más adelante. Los métodos no post-cuánticos no tienen ningún ataque publicado, pero en diciembre de 2026 la NSA recomendó dejar de usarlos cuanto antes.

En algunos Mac, un ajuste de Apple (`/etc/ssh/crypto.conf`) pone primero un método no post-cuántico (`ecdh-sha2-nistp256`). Como casi todos los servidores lo admiten, la conexión usa ese método aunque el servidor también admita uno post-cuántico.

El ajuste aparece, por ejemplo, en Mac que vienen de fábrica con macOS 26. Algunos Mac antiguos que se han ido actualizando no lo tienen. El script te dice cuál es tu caso.

## La solución

Unas líneas al final de `~/.ssh/config`, que ssh lee antes que el ajuste de Apple:

```
Match all
  KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512
  Ciphers ^aes256-gcm@openssh.com
```

El `^` pone esos métodos primero. Si tu ssh admite `mlkem1024nistp384-sha384` (ML-KEM-1024 con P-384), el script lo pone el primero. La segunda línea pone primero el cifrado AES-256-GCM. Criterio: el más estricto de la NSA (CNSA 2.0) y de ENISA (ACM v3). Como van al final, los bloques `Host` que tengas antes siguen mandando para sus servidores (ver "Ajustes por servidor"). Los demás siguen disponibles, así que los servidores antiguos siguen funcionando. El script elige la línea según los métodos que admite tu versión de ssh, la prueba antes de escribirla y verifica el resultado.

## Instalación

1. Descarga `ssh-postcuantico-mac.sh` (y, si quieres, `servidores-ejemplo.txt`).
2. Comprueba que el fichero es el original. En Terminal, en la carpeta de descarga:

   ```zsh
   shasum -a 256 -c SHA256SUMS
   ```

   Debe decir `OK` para cada fichero. Si no lo dice, no ejecutes el script.

3. Comprueba que la lista de sumas es mía. `SHA256SUMS` está firmada con mi clave de firma; la comparas con la que GitHub publica en mi cuenta, no con un fichero del repositorio:

   ```zsh
   curl -fsS https://api.github.com/users/luisgranana/ssh_signing_keys \
     | sed -n 's/.*"key": *"\([^"]*\)".*/luisgranana \1/p' > allowed_signers
   ssh-keygen -Y verify -f allowed_signers -I luisgranana -n file -s SHA256SUMS.sig < SHA256SUMS
   ```

   Debe decir `Good "file" signature for luisgranana`. Si no lo dice, no ejecutes el script.

No hace falta instalar nada más ni usar la contraseña de administrador.

## Uso

| Orden | Qué hace | ¿Cambia algo? |
|---|---|---|
| `zsh ssh-postcuantico-mac.sh --comprobar` | Revisa el Mac y muestra el historial de cambios del script. | No |
| `zsh ssh-postcuantico-mac.sh` | Modo guiado. Si se puede mejorar, propone el cambio y pide permiso. | Solo si respondes que sí |
| `zsh ssh-postcuantico-mac.sh --deshacer` | Quita la línea que añadió el script. | Solo si respondes que sí |
| `zsh ssh-postcuantico-mac.sh --servidores` | Comprueba los servidores que escribas: método, claves y qué hacer. | No |
| `zsh ssh-postcuantico-mac.sh --servidores servidores-ejemplo.txt` | Igual, con una lista de servidores. | No |
| `zsh ssh-postcuantico-mac.sh --claves` | Para cada servidor de tu `~/.ssh/config`: qué clave usa y, si hay que cambiarla, qué tipo acepta el servidor. | No |
| `zsh ssh-postcuantico-mac.sh --actualizaciones` | Pregunta a Apple si hay actualizaciones de macOS pendientes. | No |
| `zsh ssh-postcuantico-mac.sh --ayuda` | Explica cada paso y cada resultado. | No |

Empieza por `--comprobar`.

Cada vez que ejecutas el script, guarda la salida en un fichero de texto con la versión, el día y la hora, en `~/Library/Logs/ssh-postcuantico` (por ejemplo, `informe-20261214-163116.txt`). Solo lo puede leer tu usuario y no se sincroniza con iCloud. Al final, el script dice el nombre del fichero. Para no guardarlo, añade `--sin-informe` (`--no-report`): `zsh ssh-postcuantico-mac.sh --comprobar --sin-informe`.

En Terminal, el estado sale en color: OK en verde, WARN en amarillo, FAIL y ERR en rojo. El texto dice lo mismo sin color. Para quitar los colores: `NO_COLOR=1 zsh ssh-postcuantico-mac.sh`.

El script usa el idioma de macOS (Ajustes del Sistema > General > Idioma y región). Para elegir otro, añade `--lang es` o `--lang en` al principio: `zsh ssh-postcuantico-mac.sh --lang en --check`. Las opciones en inglés (`--check`, `--servers`, `--keys`, `--undo`, `--updates`, `--help`) también funcionan.

### Ejemplo

```
== 1. Mac ==
macOS 27.2.1
/usr/bin/ssh: OpenSSH 10.5p1
  Post-cuánticos: mlkem768x25519-sha256, sntrup761x25519-sha512,
  sntrup761x25519-sha512@openssh.com

== 2. Primer método ==
WARN /usr/bin/ssh: ecdh-sha2-nistp256 (no post-cuántico)
WARN /usr/bin/ssh, cifrado: chacha20-poly1305@openssh.com (mejor:
     aes256-gcm@openssh.com)

== 3. Por qué ==
Ajuste de Apple: apple.conf (en uso).
  Pide primero: ecdh-sha2-nistp256 (no post-cuántico).
Tu ~/.ssh/config: sin líneas KexAlgorithms.
El primer método viene del sistema: ecdh-sha2-nistp256 (no post-cuántico).

== 4. Claves SSH ==
Objetivo: claves ECDSA P-384 ahora. ML-DSA cuando tus servidores las acepten.

     CLAVE       TIPO         QUÉ HACER  USO
WARN id_ed25519  Ed25519      Sustituir  github.com, por defecto

Por defecto: ssh prueba la clave en los servidores que no tienen una clave
elegida en ~/.ssh/config.

Firma de git: no firmas los commits.

OK   Algoritmos antiguos: tu configuración no obliga a usarlos.

== 5. Historial ==
Este script no ha hecho cambios en tu usuario.

== Resultado ==
Opción: --comprobar (solo lectura)
Intercambio de claves: no post-cuántico. Se puede mejorar.
Claves SSH: 1 para cambiar (paso 4).
Cifrado: se puede mejorar (AES-256-GCM primero, paso 2).
Cambios en el Mac: ninguno.
Siguiente paso: ejecuta "zsh ssh-postcuantico-mac.sh". El script pide permiso
antes de cambiar.
Después: cambia las claves sin prisa. No borres ninguna hasta que la nueva
funcione.
  - Antes de empezar, mira qué tipo de clave acepta cada servidor:
        zsh ssh-postcuantico-mac.sh --claves
  - Crea una clave ECDSA P-384. Pon una contraseña cuando la pida:
        ssh-keygen -t ecdsa -b 384 -f ~/.ssh/id_ecdsa
  - Sustituye id_ed25519 por id_ecdsa:
      1. Añade ~/.ssh/id_ecdsa.pub a github.com. En GitHub, GitLab y similares,
         se hace en su web, en el apartado de claves SSH.
      2. En ~/.ssh/config, en el bloque de github.com, cambia la línea
         IdentityFile por:
           IdentityFile ~/.ssh/id_ecdsa
      3. Prueba que entra:
           ssh -o IdentitiesOnly=yes -i ~/.ssh/id_ecdsa github.com
  - Al final, retira las claves que ya no uses. Se guardan en ~/.ssh/retiradas,
    no se borran:
        cd ~/.ssh
        mkdir -p retiradas
        mv id_ed25519 id_ed25519.pub retiradas/
```

### Lista de servidores

Una línea por servidor: `nombre dirección [puerto]`. El resultado muestra el nombre, no la dirección. Las líneas que empiezan por `#` no se leen.

```
GitHub   git@github.com
NAS      192.168.1.11    22
```

Si escribes solo el nombre de un bloque `Host` de tu `~/.ssh/config`, sin puerto, el script usa el puerto y los ajustes de ese bloque.

El resultado es una tabla, una fila por servidor:

```
SERVIDOR     EST  KEX             HOST-KEY     AUTH-KEY     NOTA
GitHub       OK   mlkem768x25519  RSA-3072+    ECDSA-P521   Crea ECDSA-P384
Azure-DevOps WARN dh-gex-sha256   RSA-3072+    RSA-3072+    Pide dh-group18
Arch-AUR     OK   mlkem768x25519  MLDSA44+Ed   MLDSA44+Ed   ML-DSA: falta 10.6
NAS1         WARN ecdh-nistp521   RSA-3072+    ECDSA-P521   Máximo del servidor
```

- EST: OK, post-cuántico. WARN, se puede mejorar o es una solución temporal. FAIL, el servidor no admite nada mejor que una curva de 256 bits. ERR, sin conexión.
- KEX: el método que acuerda tu Mac con el servidor, en forma corta (`mlkem768x25519` es `mlkem768x25519-sha256`; `dh-gex-sha256`, `diffie-hellman-group-exchange-sha256`).
- HOST-KEY: la clave con la que se identifica el servidor. La elige el servidor.
- AUTH-KEY: el mejor tipo de clave tuya que acepta el servidor.
- NOTA: qué hacer, en pocas palabras. "Pide…": añade un bloque `Host` con ese método. "Crea…": la clave nueva para ese servidor, si `~/.ssh/config` elige una clave de 256 bits. Si hay varias notas, cada una va en una línea.

Al final, el Resultado separa el siguiente paso según quién lo hace: "Lo haces tú" y "Depende del fabricante o del administrador".

Cada comprobación es una conexión sin autenticación (y otra con `ssh-keyscan` si la clave del servidor es RSA, para saber su tamaño): no se inicia sesión y no se envía ninguna contraseña ni clave. El script no lee ni cambia tu lista de servidores conocidos (`known_hosts`) y no pasa por otros servidores (`ProxyJump` o `ProxyCommand`).

## Ajustes por servidor

Un NAS o un router con OpenSSH antiguo puede no admitir métodos post-cuánticos. Si `--servidores` dice que admite P-384 o P-521, pídele esa curva con un bloque `Host` en `~/.ssh/config`, por encima de las líneas del script:

```
Host nas
  HostName 192.168.1.11
  KexAlgorithms ecdh-sha2-nistp521,ecdh-sha2-nistp384
```

Si no admite ninguna de las dos, limita su acceso SSH a tu red local o a una VPN.

El orden importa: ssh usa el primer valor que encuentra para cada opción. Los bloques `Host` van antes y la línea general va al final, dentro de `Match all`, como la pone el script. Una línea `KexAlgorithms` sin bloque que quede debajo de un bloque `Host` pasa a formar parte de ese bloque; el paso 3 lo avisa.

Si aplicaste una versión anterior a la 2.0, la línea del script está al principio de `~/.ssh/config` y los bloques `Host` con `KexAlgorithms` no tienen efecto. El paso 3 lo indica con "Sin efecto". Para moverla al final, ejecuta `--deshacer` y después el modo guiado.

## Seguridad

- Sin tu permiso, el script no cambia nada. Con `--comprobar`, `--servidores`, `--claves` y `--actualizaciones`, nunca.
- Solo cambia tu `~/.ssh/config`. Antes guarda una copia en `~/.ssh/config.bak-postcuantico-*`. También escribe el informe en `~/Library/Logs/ssh-postcuantico`, salvo con `--sin-informe`.
- No toca tus claves, la lista de servidores conocidos ni los ficheros del sistema. De tus claves públicas (`*.pub`) lee el tipo, no el comentario. De las privadas, `ssh-keygen` solo comprueba si tienen contraseña, y el script lee su primera línea (el formato). Mira los ficheros de `~/.ssh` y los que eligen tus líneas `IdentityFile`. Nunca muestra ni guarda su contenido.
- No necesita la contraseña de administrador y no funciona con `sudo`.
- Solo `--servidores`, `--claves` y `--actualizaciones` usan la red. Para saber si este Mac acepta conexiones SSH, el script intenta abrir el puerto 22 del propio Mac (127.0.0.1), sin salir a la red.
- La salida no muestra tu usuario, direcciones IP ni rutas personales. Sí muestra el nombre de los ficheros de tus claves públicas. Lo que escribes en `--servidores` queda en la pantalla y en el informe.
- Si tu Mac usa una lista cerrada de métodos (por ejemplo, la política FIPS de una empresa), el script avisa y pide que escribas `ANULAR` antes de cambiar nada. Consulta antes al administrador del Mac.

## Para deshacer

```zsh
zsh ssh-postcuantico-mac.sh --deshacer
```

Quita solo las líneas del script y su marca. El resto de tu `~/.ssh/config` no cambia. Si añadiste una línea parecida a mano, el script no la toca.

## Preguntas frecuentes

**¿El cambio vale para todo el Mac?**
No. Vale para tu usuario. Ejecuta el script en cada cuenta y en cada Mac.

**¿Por qué no dice si mi OpenSSH o mi LibreSSL son "la última versión"?**
Apple puede corregir fallos sin cambiar el número de versión. LibreSSL aparece con una versión antigua incluso en un macOS al día, y los métodos post-cuánticos de OpenSSH no dependen de LibreSSL. El script indica lo que importa: qué métodos post-cuánticos admite tu ssh. Para saber si el Mac está al día, usa `--actualizaciones`.

**Tengo OpenSSH de Homebrew. ¿Qué pasa?**
El script revisa todos los ssh del Mac, porque todos leen el mismo `~/.ssh/config`. La línea solo lleva métodos que entienden todos.

**Un servidor sale como "no post-cuántico".**
Si tu Mac ya ofrece primero un método post-cuántico, el límite está en el servidor: no admite esos métodos. OpenSSH los admite desde la versión 9.0 (`sntrup761x25519-sha512`) y 9.9 (`mlkem768x25519-sha256`).

**¿Y las claves SSH?**
Las claves sirven para identificarte ante el servidor; el intercambio de claves protege los datos de la conexión. El script no crea ni cambia claves: el paso 4 te dice qué hacer con cada una y el Resultado te da los comandos.

- La tabla del paso 4 tiene una fila por clave de `~/.ssh`: su tipo, qué hacer y para qué la usas (los bloques de `~/.ssh/config` que la eligen, la firma de git, o "por defecto" si ssh la prueba en cualquier servidor).
- **Sustituir**: la usas y es de un tipo que conviene cambiar (Ed25519 y ECDSA P-256 usan curvas de 256 bits, que la NSA pide revisar; RSA de menos de 3072 bits es débil). El Resultado dice qué clave usar en su lugar, dónde añadirla, qué línea cambiar y cómo probarla.
- **Retirar**: no aparece en `~/.ssh/config`. Si no la usas, el Resultado dice cómo moverla a `~/.ssh/retiradas`, sin borrarla.
- **Revisar**: tiene un nombre estándar (`id_rsa`, `id_ed25519`…) y ssh la prueba en cualquier servidor, así que el script no puede saber si la usas.
- **Firma de git**: ENISA pide una clave para entrar en servidores y otra para firmar. Si git firma con una clave con la que también entras en servidores, el paso 4 sale WARN y el Resultado dice cómo crear `~/.ssh/id_ecdsa_firma` (ECDSA P-384) y usarla solo para firmar. Deja la clave anterior en GitHub como "Signing Key": GitHub la usa para comprobar los commits antiguos.
- La clave nueva es una ECDSA P-384, la solución temporal hasta que tus servidores acepten claves post-cuánticas ML-DSA. La mejor es ML-DSA-87 con P-384 (`ssh-keygen -t mldsa87-p384`), la que piden la NSA y ENISA: OpenSSH la añadió en diciembre de 2026 y llega en una versión posterior a la 10.6. Mientras tanto, ML-DSA-44 con Ed25519 necesita OpenSSH 10.6 en tu Mac y en el servidor. Si tienes una ML-DSA-44 y tu ssh ya admite ML-DSA-87, el paso 4 lo dice. `--claves` te dice qué tipo acepta cada servidor. No borres una clave hasta que la nueva funcione.

**¿Por qué AES-256-GCM y no ChaCha20-Poly1305?**
ChaCha20-Poly1305 no tiene ningún ataque publicado. Pero ENISA recomienda AES-256 con GCM y no incluye ChaCha20 en su lista, y la NSA (CNSA 2.0) pide AES-256-GCM. El script sigue el criterio más estricto. ChaCha20 sigue disponible para los servidores que no admiten AES-256-GCM.

**¿Me afecta el cambio de GitHub del 13 de enero de 2027?**
Ese día, GitHub deja de aceptar la firma RSA con SHA-1 (`ssh-rsa`) y el intercambio de claves `diffie-hellman-group-exchange-sha256`. El script también marca como antiguo `diffie-hellman-group14-sha256` (2048 bits), que ENISA ya no acepta. Tu clave RSA sigue sirviendo: lo que cuenta es cómo firma el programa. OpenSSH firma RSA con SHA-2 desde la versión 7.2, así que tu Mac está bien.

- El problema habitual es una línea de configuración que sustituye la lista de algoritmos en vez de añadir, por ejemplo `PubkeyAcceptedKeyTypes ssh-rsa`: así ssh solo firma con SHA-1. Con `+` delante (`PubkeyAcceptedAlgorithms +ssh-rsa`) solo añade y no rompe nada. El paso 4 lo comprueba en la configuración general y en cada bloque `Host`.
- `--servidores` marca con FAIL ("Solo firma SHA-1") los servidores que solo aceptan esa firma.
- El script no revisa la CI ni las librerías de SSH de otros programas (paramiko, JSch, ssh2, Go). Versiones mínimas según GitHub para RSA con SHA-2: OpenSSH 7.2, libssh2 1.11.0 y PuTTY 0.82. Si usas `https://` con git, no te afecta.

## Compatibilidad

- macOS con zsh (viene en macOS y es la shell por defecto desde macOS 10.15).
- Necesita OpenSSH 9.0 o posterior para aplicar la mejora. Con versiones anteriores, el script lo indica y no cambia nada.

Probado en macOS 27.2.1 con OpenSSH 10.5p1 (versión 2.0.0, salvo donde se indica):

- Mac con el ajuste de Apple y con la línea añadida a mano.
- Mac con el ajuste de Apple: aplicar, comprobar y deshacer.
- Idioma: cuenta en español y cuenta en inglés.
- Comprobación de servidores públicos.
- Con la versión 1.5.0: Mac sin el ajuste de Apple, servidores de una red local y `--actualizaciones`.

## Más información

- [OpenSSH: Post-Quantum Cryptography](https://www.openssh.com/pq.html)
- [Notas de OpenSSH 10.0](https://www.openssh.com/txt/release-10.0)
- [Notas de OpenSSH 10.6](https://www.openssh.com/txt/release-10.6)

## Licencia

[MIT](LICENSE). Copyright (c) 2026 Luis Grañana ([luisgranana](https://github.com/luisgranana)).
