# ssh-postcuantico-mac

Script para macOS que revisa si tu Mac usa un intercambio de claves post-cuántico en las conexiones SSH y, si no lo usa, lo activa con tu permiso.

## El problema

Cuando tu Mac se conecta por SSH (por ejemplo, `git` con GitHub o el acceso a un NAS), primero acuerda con el servidor la clave secreta de la conexión. Tu Mac ofrece una lista de métodos en orden y el servidor elige el primero que también admite.

OpenSSH, el programa ssh que trae macOS, incluye métodos post-cuánticos: combinan uno de los de siempre con otro diseñado para resistir a los futuros ordenadores cuánticos. Protegen también lo que se transmite hoy frente a quien lo grabe para descifrarlo más adelante.

En algunos Mac, un ajuste de Apple (`/etc/ssh/crypto.conf`) pone primero un método no post-cuántico (`ecdh-sha2-nistp256`). Como casi todos los servidores lo admiten, la conexión usa ese método aunque el servidor también admita uno post-cuántico.

El ajuste aparece, por ejemplo, en Mac que vienen de fábrica con macOS 26. Algunos Mac antiguos que se han ido actualizando no lo tienen. El script te dice cuál es tu caso.

## La solución

Una línea al principio de `~/.ssh/config`, que ssh lee antes que el ajuste de Apple:

```
KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512
```

El `^` pone esos métodos primero. Los demás siguen disponibles, así que los servidores antiguos siguen funcionando. El script elige la línea según los métodos que admite tu versión de ssh, la prueba antes de escribirla y verifica el resultado.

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
| `zsh ssh-postcuantico-mac.sh --servidores` | Comprueba qué método acuerda tu Mac con los servidores que escribas. | No |
| `zsh ssh-postcuantico-mac.sh --servidores servidores-ejemplo.txt` | Igual, con una lista de servidores. | No |
| `zsh ssh-postcuantico-mac.sh --actualizaciones` | Pregunta a Apple si hay actualizaciones de macOS pendientes. | No |
| `zsh ssh-postcuantico-mac.sh --ayuda` | Explica cada paso y cada resultado. | No |

Empieza por `--comprobar`.

### Ejemplo

```
== 1. Mac ==
macOS 27.2.1
ssh: /usr/bin/ssh (OpenSSH_10.5p1, LibreSSL 3.3.6).
  Métodos post-cuánticos: mlkem768x25519-sha256, sntrup761x25519-sha512, sntrup761x25519-sha512@openssh.com. Correcto.

== 2. Ajuste de Apple ==
Ajuste: apple (/etc/ssh/crypto/apple.conf). En uso.
KexAlgorithms ^ecdh-sha2-nistp256
Efecto: pone primero ecdh-sha2-nistp256 (no post-cuántico).

== 3. Primer método ==
/usr/bin/ssh: ecdh-sha2-nistp256 (no post-cuántico).

== 4. Origen ==
No hay ~/.ssh/config.
El primer método viene del sistema: ecdh-sha2-nistp256 (no post-cuántico).

== 5. Historial ==
Este script no ha hecho cambios en tu usuario.

== Resultado ==
Opción: --comprobar (solo lectura)
Estado: no post-cuántico. Se puede mejorar.
Cambios en el Mac: ninguno.
Siguiente paso: ejecuta "zsh ssh-postcuantico-mac.sh". El script pide permiso antes de cambiar.
```

### Lista de servidores

Una línea por servidor: `nombre dirección [puerto]`. El resultado muestra el nombre, no la dirección. Las líneas que empiezan por `#` no se leen.

```
GitHub   git@github.com
NAS      192.168.1.11    22
```

Solo se acuerda el método: no se inicia sesión y no se envía ninguna contraseña ni clave.

## Seguridad

- Sin tu permiso, el script no cambia nada. Con `--comprobar`, `--servidores` y `--actualizaciones`, nunca.
- Solo cambia tu `~/.ssh/config`. Antes guarda una copia en `~/.ssh/config.bak-postcuantico-*`.
- No toca tus claves, la lista de servidores conocidos ni los ficheros del sistema.
- No necesita la contraseña de administrador y no funciona con `sudo`.
- Solo `--servidores` y `--actualizaciones` usan la red.
- La salida no muestra tu usuario, direcciones IP ni rutas personales. Excepción: lo que escribes en `--servidores` queda en la pantalla.
- Si tu Mac usa una lista cerrada de métodos (por ejemplo, la política FIPS de una empresa), el script avisa y pide que escribas `ANULAR` antes de cambiar nada. Consulta antes al administrador del Mac.

## Para deshacer

```zsh
zsh ssh-postcuantico-mac.sh --deshacer
```

Quita solo la línea del script y su marca. El resto de tu `~/.ssh/config` no cambia. Si añadiste una línea parecida a mano, el script no la toca.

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
El script no las cambia. Solo trata el intercambio de claves, que protege los datos de la conexión. Las claves SSH sirven para identificarte ante el servidor. OpenSSH reciente permite crear claves post-cuánticas (`ssh-keygen -t mldsa44-ed25519`), pero el servidor también tiene que admitirlas, y muchos todavía no lo hacen.

## Compatibilidad

- macOS con zsh (viene en macOS y es la shell por defecto desde macOS 10.15).
- Necesita OpenSSH 9.0 o posterior para aplicar la mejora. Con versiones anteriores, el script lo indica y no cambia nada.

Probado en macOS 27.2.1 con OpenSSH 10.5p1:

- Mac con el ajuste de Apple y con la línea añadida a mano.
- Mac con el ajuste de Apple, sin `~/.ssh/config`: aplicar, comprobar y deshacer.
- Mac sin el ajuste de Apple.
- Comprobación de servidores públicos y de una red local.
- `--actualizaciones` en un Mac sin actualizaciones pendientes.

## Más información

- [OpenSSH: Post-Quantum Cryptography](https://www.openssh.com/pq.html)
- [Notas de OpenSSH 10.0](https://www.openssh.com/txt/release-10.0)

## Licencia

[MIT](LICENSE). Copyright (c) 2026 Luis Grañana ([luisgranana](https://github.com/luisgranana)).
