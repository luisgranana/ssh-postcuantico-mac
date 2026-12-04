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
```

El `^` pone esos métodos primero. Como van al final, los bloques `Host` que tengas antes siguen mandando para sus servidores (ver "Ajustes por servidor"). Los demás siguen disponibles, así que los servidores antiguos siguen funcionando. El script elige la línea según los métodos que admite tu versión de ssh, la prueba antes de escribirla y verifica el resultado.

## Instalación

1. Descarga `ssh-postcuantico-mac.sh` (y, si quieres, `servidores-ejemplo.txt`).
2. Comprueba que el fichero es el original. En Terminal, en la carpeta de descarga:

   ```zsh
   shasum -a 256 -c SHA256SUMS
   ```

   Debe decir `OK` para cada fichero. Si no lo dice, no ejecutes el script.

No hace falta instalar nada más ni usar la contraseña de administrador.

## Uso

| Orden | Qué hace | ¿Cambia algo? |
|---|---|---|
| `zsh ssh-postcuantico-mac.sh --comprobar` | Revisa el Mac y muestra el historial de cambios del script. | No |
| `zsh ssh-postcuantico-mac.sh` | Modo guiado. Si se puede mejorar, propone el cambio y pide permiso. | Solo si respondes que sí |
| `zsh ssh-postcuantico-mac.sh --deshacer` | Quita la línea que añadió el script. | Solo si respondes que sí |
| `zsh ssh-postcuantico-mac.sh --servidores` | Comprueba qué método acuerda tu Mac con los servidores que escribas y el máximo que admite cada uno. | No |
| `zsh ssh-postcuantico-mac.sh --servidores servidores-ejemplo.txt` | Igual, con una lista de servidores. | No |
| `zsh ssh-postcuantico-mac.sh --actualizaciones` | Pregunta a Apple si hay actualizaciones de macOS pendientes. | No |
| `zsh ssh-postcuantico-mac.sh --ayuda` | Explica cada paso y cada resultado. | No |

Empieza por `--comprobar`.

El script usa el idioma de macOS (Ajustes del Sistema > General > Idioma y región). Para elegir otro, añade `--lang es` o `--lang en` al principio: `zsh ssh-postcuantico-mac.sh --lang en --check`. Las opciones en inglés (`--check`, `--servers`, `--undo`, `--updates`, `--help`) también funcionan.

### Ejemplo

```
== 1. Mac ==
macOS 27.2.1
ssh: /usr/bin/ssh (OpenSSH_10.5p1, LibreSSL 3.3.6).
  Métodos post-cuánticos: mlkem768x25519-sha256, sntrup761x25519-sha512, sntrup761x25519-sha512@openssh.com. Correcto.

== 2. Primer método ==
/usr/bin/ssh: ecdh-sha2-nistp256 (no post-cuántico).

== 3. Por qué ==
Ajuste de Apple: apple (/etc/ssh/crypto/apple.conf). En uso.
  KexAlgorithms ^ecdh-sha2-nistp256. Pide poner primero ecdh-sha2-nistp256 (no post-cuántico).
Tu ~/.ssh/config: no existe.
El primer método viene del sistema: ecdh-sha2-nistp256 (no post-cuántico).

== 4. Claves SSH ==
id_ed25519.pub: Ed25519. Curva de 256 bits: la NSA pide revisarla.
Cámbialas sin prisa. Opciones:
  - Post-cuántica: ssh-keygen -t mldsa44-ed25519. Necesita OpenSSH 10.6; tu ssh aún no la admite.
  - Temporal: ssh-keygen -t ecdsa -b 384, o ssh-keygen -t rsa -b 4096. Comprueba antes que el servidor la acepta.
  No borres la clave antigua hasta que la nueva funcione. El script no crea ni cambia claves.

== 5. Historial ==
Este script no ha hecho cambios en tu usuario.

== Resultado ==
Opción: --comprobar (solo lectura)
Estado: no post-cuántico. Se puede mejorar.
Cambios en el Mac: ninguno.
Claves: 1 para revisar (paso 4).
Siguiente paso: ejecuta "zsh ssh-postcuantico-mac.sh". El script pide permiso antes de cambiar.
```

### Lista de servidores

Una línea por servidor: `nombre dirección [puerto]`. El resultado muestra el nombre, no la dirección. Las líneas que empiezan por `#` no se leen.

```
GitHub   git@github.com
NAS      192.168.1.11    22
```

Si escribes solo el nombre de un bloque `Host` de tu `~/.ssh/config`, sin puerto, el script usa el puerto y los ajustes de ese bloque.

Para cada servidor, el script muestra el método que acuerda con tu Mac y el máximo que admite el servidor:

- Intercambio de claves: el mejor método que admiten el servidor y tu ssh.
- Clave del servidor: el mejor tipo de clave con el que el servidor se identifica.
- Claves de usuario: el mejor tipo de clave tuya que acepta. Sirve para elegir el tipo de tu próxima clave. Algunos servidores no lo indican.

Si el servidor admite algo mejor que lo que se usa, el script dice qué hacer. Por ejemplo:

```
NAS1: se puede mejorar en tu Mac.
  Método en uso: curve25519-sha256. El servidor admite ecdh-sha2-nistp521 (solución temporal).
  Siguiente paso: añade un bloque Host para este servidor (ver --ayuda, "Ajustes por servidor").
  Claves: el servidor se identifica con Ed25519 (la NSA pide revisarla). Acepta tus claves hasta ECDSA P-521 (solución temporal).
```

Cada servidor tiene uno de estos estados: "correcto" (usa un método post-cuántico), "se puede mejorar en tu Mac", "solución temporal" (usa P-384, P-521 o un grupo Diffie-Hellman grande, y no admite nada mejor), "revisar" (no admite nada mejor que una curva de 256 bits) o "sin conexión". Al final, el Resultado separa el siguiente paso según quién lo hace: "Lo haces tú" y "Depende del fabricante o de quien administra el servidor".

Cada comprobación es una sola conexión sin autenticación: no se inicia sesión y no se envía ninguna contraseña ni clave. El script no lee ni cambia tu lista de servidores conocidos (`known_hosts`) y no pasa por otros servidores (`ProxyJump` o `ProxyCommand`).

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

- Sin tu permiso, el script no cambia nada. Con `--comprobar`, `--servidores` y `--actualizaciones`, nunca.
- Solo cambia tu `~/.ssh/config`. Antes guarda una copia en `~/.ssh/config.bak-postcuantico-*`.
- No toca tus claves, la lista de servidores conocidos ni los ficheros del sistema. De tus claves solo lee la parte pública (`*.pub`): el tipo, no el comentario.
- No necesita la contraseña de administrador y no funciona con `sudo`.
- Solo `--servidores` y `--actualizaciones` usan la red.
- La salida no muestra tu usuario, direcciones IP ni rutas personales. Sí muestra el nombre de los ficheros de tus claves públicas. Lo que escribes en `--servidores` queda en la pantalla.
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
El paso 4 indica el tipo de cada clave pública de `~/.ssh`, pero el script no crea ni cambia claves. Las claves sirven para identificarte ante el servidor; el intercambio de claves protege los datos de la conexión.

- Ed25519 y ECDSA P-256 usan curvas de 256 bits, que la NSA pide revisar. Cámbialas sin prisa.
- Una clave post-cuántica (`ssh-keygen -t mldsa44-ed25519`) necesita OpenSSH 10.6 en tu Mac y en el servidor. Las claves de tipo `ssh-mldsa44-ed25519@openssh.com`, creadas con versiones de prueba anteriores, hay que crearlas otra vez con la 10.6.
- Mientras tanto, una clave ECDSA P-384 (`ssh-keygen -t ecdsa -b 384`) o RSA de 3072 bits o más sirve como solución temporal. Comprueba antes que el servidor la acepta y no borres la clave antigua hasta que la nueva funcione.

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
