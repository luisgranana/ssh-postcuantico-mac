# ssh-postcuantico-mac

[Español](README.md)

A macOS script that checks whether your Mac uses a post-quantum key exchange for SSH connections and, if it does not, turns it on with your permission. It also checks your SSH keys. It works in English and Spanish.

## The problem

When your Mac connects over SSH (for example, `git` with GitHub or access to a NAS), it first agrees with the server on the secret key of the connection. Your Mac offers a list of methods in order and the server picks the first one that it also supports.

OpenSSH, the ssh program that comes with macOS, includes post-quantum methods: they combine a traditional method with one designed to resist future quantum computers. They also protect what you send today against anyone who records it to decrypt it later. No attack on the methods that are not post-quantum has been published, but in December 2026 the NSA recommended moving away from them as soon as possible.

On some Macs, an Apple setting (`/etc/ssh/crypto.conf`) puts a method that is not post-quantum first (`ecdh-sha2-nistp256`). Because almost all servers support it, the connection uses that method even when the server also supports a post-quantum one.

The setting appears, for example, on Macs that shipped with macOS 26. Some older Macs that were upgraded over time do not have it. The script tells you which case is yours.

## The fix

A few lines at the end of `~/.ssh/config`, which ssh reads before the Apple setting:

```
Match all
  KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512
```

The `^` puts those methods first. The others stay available, so old servers keep working. Because the lines go at the end, the `Host` blocks you have before them still decide for their servers (see "Per-server settings"). The script picks the line according to the methods your ssh supports, tests it before writing it and verifies the result.

## Installation

1. Download `ssh-postcuantico-mac.sh` (and, if you want, `servidores-ejemplo.txt`).
2. Check that the file is the original. In Terminal, in the download folder:

   ```zsh
   shasum -a 256 -c SHA256SUMS
   ```

   It must say `OK` for each file. If it does not, do not run the script.

You do not need to install anything else or use the administrator password.

## Usage

| Command | What it does | Does it change anything? |
|---|---|---|
| `zsh ssh-postcuantico-mac.sh --check` | Checks the Mac and shows the history of changes made by the script. | No |
| `zsh ssh-postcuantico-mac.sh` | Guided mode. If it can be improved, proposes the change and asks. | Only if you say yes |
| `zsh ssh-postcuantico-mac.sh --undo` | Removes the lines that the script added. | Only if you say yes |
| `zsh ssh-postcuantico-mac.sh --servers` | Checks which method your Mac agrees with the servers you type and the maximum each one supports. | No |
| `zsh ssh-postcuantico-mac.sh --servers servidores-ejemplo.txt` | The same, with a list of servers. | No |
| `zsh ssh-postcuantico-mac.sh --updates` | Asks Apple whether there are pending macOS updates. | No |
| `zsh ssh-postcuantico-mac.sh --help` | Explains each step and each result. | No |

Start with `--check`.

The script uses the macOS language (System Settings > General > Language & Region). To choose another one, add `--lang en` or `--lang es` first: `zsh ssh-postcuantico-mac.sh --lang en --check`. The Spanish option names (`--comprobar`, `--servidores`, `--deshacer`, `--actualizaciones`, `--ayuda`) also work.

### Example

```
== 1. Mac ==
macOS 27.2.1
ssh: /usr/bin/ssh (OpenSSH_10.5p1, LibreSSL 3.3.6).
  Post-quantum methods: mlkem768x25519-sha256, sntrup761x25519-sha512, sntrup761x25519-sha512@openssh.com. Correct.

== 2. First method ==
/usr/bin/ssh: ecdh-sha2-nistp256 (not post-quantum).

== 3. Why ==
Apple setting: apple (/etc/ssh/crypto/apple.conf). In use.
  KexAlgorithms ^ecdh-sha2-nistp256. It asks to put ecdh-sha2-nistp256 first (not post-quantum).
Your ~/.ssh/config: does not exist.
The first method comes from the system: ecdh-sha2-nistp256 (not post-quantum).

== 4. SSH keys ==
id_ed25519.pub: Ed25519. 256-bit curve: the NSA asks to review it.
Replace them without hurry. Options:
  - Post-quantum: ssh-keygen -t mldsa44-ed25519. It needs OpenSSH 10.6; your ssh does not support it yet.
  - Temporary: ssh-keygen -t ecdsa -b 384, or ssh-keygen -t rsa -b 4096. Check first that the server accepts it.
  Do not delete the old key until the new one works. The script creates and changes no keys.

== 5. History ==
This script has made no changes for your user.

== Result ==
Option: --check (read only)
Status: not post-quantum. It can be improved.
Changes on the Mac: none.
Keys: 1 to review (step 4).
Next step: run "zsh ssh-postcuantico-mac.sh". The script asks before changing anything.
```

### List of servers

One line per server: `name address [port]`. The result shows the name, not the address. Lines that start with `#` are ignored.

```
GitHub   git@github.com
NAS      192.168.1.11    22
```

If you write only the name of a `Host` block of your `~/.ssh/config`, without a port, the script uses the port and settings of that block.

For each server, the script shows the method it agrees with your Mac and the maximum that the server supports:

- Key exchange: the best method that the server and your ssh support.
- Server key: the best key type the server identifies itself with.
- User keys: the best type of your keys that it accepts. It helps you choose the type of your next key. Some servers do not say it.

If the server supports something better than what is used, the script says what to do. For example:

```
NAS1: it can be improved on your Mac.
  Method in use: curve25519-sha256. The server supports ecdh-sha2-nistp521 (temporary solution).
  Next step: add a Host block for this server (see --help, "Per-server settings").
  Keys: the server identifies itself with Ed25519 (the NSA asks to review it). It accepts your keys up to ECDSA P-521 (temporary solution).
```

Each server has one of these statuses: "correct" (it uses a post-quantum method), "it can be improved on your Mac", "temporary solution" (it uses P-384, P-521 or a large Diffie-Hellman group, and supports nothing better), "review" (it supports nothing better than a 256-bit curve) or "no connection". At the end, the Result splits the next step by who does it: "You do it" and "It depends on the manufacturer or on who manages the server".

Each check is one connection without authentication: no session starts and no password or key is sent. The script does not read or change your list of known hosts (`known_hosts`) and does not go through other servers (`ProxyJump` or `ProxyCommand`).

## Per-server settings

A NAS or a router with an old OpenSSH may not support post-quantum methods. If `--servers` says that it supports P-384 or P-521, ask it for that curve with a `Host` block in `~/.ssh/config`, above the script's lines:

```
Host nas
  HostName 192.168.1.11
  KexAlgorithms ecdh-sha2-nistp521,ecdh-sha2-nistp384
```

If it supports neither, limit its SSH access to your local network or a VPN.

Order matters: ssh uses the first value it finds for each option. `Host` blocks go first and the general line goes at the end, inside `Match all`, as the script puts it. A `KexAlgorithms` line without a block that ends up below a `Host` block becomes part of that block; step 3 warns about it.

If you applied a version earlier than 2.0, the script's line is at the beginning of `~/.ssh/config` and `Host` blocks with `KexAlgorithms` have no effect. Step 3 shows this with "No effect". To move the line to the end, run `--undo` and then guided mode.

## Safety

- Without your permission, the script changes nothing. With `--check`, `--servers` and `--updates`, never.
- It only changes your `~/.ssh/config`. It saves a copy in `~/.ssh/config.bak-postcuantico-*` first.
- It does not touch your keys, the list of known hosts or system files. It only reads the public part of your keys (`*.pub`): the type, not the comment.
- It does not need the administrator password and does not work with `sudo`.
- Only `--servers` and `--updates` use the network.
- The output does not show your user name, IP addresses or personal paths. It does show the file names of your public keys. What you type in `--servers` stays on the screen.
- If your Mac uses a closed list of methods (for example, a company FIPS policy), the script warns you and asks you to type `OVERRIDE` before it changes anything. Ask the Mac administrator first.

## To undo

```zsh
zsh ssh-postcuantico-mac.sh --undo
```

It removes only the script's lines and its mark. The rest of your `~/.ssh/config` does not change. If you added a similar line by hand, the script does not touch it.

## Frequently asked questions

**Does the change apply to the whole Mac?**
No. It applies to your user. Run the script on each account and on each Mac.

**Why does it not say whether my OpenSSH or LibreSSL is "the latest version"?**
Apple can fix bugs without changing the version number. LibreSSL shows an old version even on an up-to-date macOS, and the post-quantum methods of OpenSSH do not depend on LibreSSL. The script shows what matters: which post-quantum methods your ssh supports. To know whether the Mac is up to date, use `--updates`.

**I have OpenSSH from Homebrew. What happens?**
The script checks all the ssh programs on the Mac, because all of them read the same `~/.ssh/config`. The line only contains methods that all of them understand.

**A server shows as "not post-quantum".**
If your Mac already offers a post-quantum method first, the limit is on the server: it does not support those methods. OpenSSH supports them since version 9.0 (`sntrup761x25519-sha512`) and 9.9 (`mlkem768x25519-sha256`). See "Per-server settings".

**What about SSH keys?**
Step 4 shows the type of each public key in `~/.ssh`, but the script creates and changes no keys. Keys identify you to the server; the key exchange protects the data of the connection.

- Ed25519 and ECDSA P-256 use 256-bit curves, which the NSA asks to review. Replace them without hurry.
- A post-quantum key (`ssh-keygen -t mldsa44-ed25519`) needs OpenSSH 10.6 on your Mac and on the server. Keys of type `ssh-mldsa44-ed25519@openssh.com`, made with earlier test versions, must be created again with 10.6.
- Until then, an ECDSA P-384 key (`ssh-keygen -t ecdsa -b 384`) or an RSA key of 3072 bits or more works as a temporary solution. Check first that the server accepts it and do not delete the old key until the new one works.

## Compatibility

- macOS with zsh (it comes with macOS and is the default shell since macOS 10.15).
- It needs OpenSSH 9.0 or later to apply the improvement. With earlier versions, the script says so and changes nothing.

Tested on macOS 27.2.1 with OpenSSH 10.5p1 (version 2.0.0, except where noted):

- Mac with the Apple setting and with the line added by hand.
- Mac with the Apple setting: apply, check and undo.
- Language: an account in Spanish and an account in English.
- Check of public servers.
- With version 1.5.0: Mac without the Apple setting, local network servers and `--updates`.

## More information

- [OpenSSH: Post-Quantum Cryptography](https://www.openssh.com/pq.html)
- [OpenSSH 10.0 release notes](https://www.openssh.com/txt/release-10.0)
- [OpenSSH 10.6 release notes](https://www.openssh.com/txt/release-10.6)

## License

[MIT](LICENSE). Copyright (c) 2026 Luis Grañana ([luisgranana](https://github.com/luisgranana)).
