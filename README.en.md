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
  Ciphers ^aes256-gcm@openssh.com
```

The `^` puts those methods first. If your ssh supports `mlkem1024nistp384-sha384` (ML-KEM-1024 with P-384), the script puts it first. The second line puts the AES-256-GCM cipher first. Criterion: the stricter of the NSA (CNSA 2.0) and ENISA (ACM v3). The others stay available, so old servers keep working. Because the lines go at the end, the `Host` blocks you have before them still decide for their servers (see "Per-server settings"). The script picks the line according to the methods your ssh supports, tests it before writing it and verifies the result.

## Installation

1. Download `ssh-postcuantico-mac.sh` (and, if you want, `servidores-ejemplo.txt`).
2. Check that the file is the original. In Terminal, in the download folder:

   ```zsh
   shasum -a 256 -c SHA256SUMS
   ```

   It must say `OK` for each file. If it does not, do not run the script.

3. Check that the list of checksums is mine. `SHA256SUMS` is signed with my signing key; you compare it with the one that GitHub publishes in my account, not with a file of the repository:

   ```zsh
   curl -fsS https://api.github.com/users/luisgranana/ssh_signing_keys \
     | sed -n 's/.*"key": *"\([^"]*\)".*/luisgranana \1/p' > allowed_signers
   ssh-keygen -Y verify -f allowed_signers -I luisgranana -n file -s SHA256SUMS.sig < SHA256SUMS
   ```

   It must say `Good "file" signature for luisgranana`. If it does not, do not run the script.

You do not need to install anything else or use the administrator password.

## Usage

| Command | What it does | Does it change anything? |
|---|---|---|
| `zsh ssh-postcuantico-mac.sh --check` | Says how the Mac is, explains each check and tells you what to do next. | No |
| `zsh ssh-postcuantico-mac.sh --summary` | The same, without the explanation: each control in one line. | No |
| `zsh ssh-postcuantico-mac.sh --remediation` | The same, with all the steps in full and their commands. | No |
| `zsh ssh-postcuantico-mac.sh` | Guided mode. If it can be improved, proposes the change and asks. | Only if you say yes |
| `zsh ssh-postcuantico-mac.sh --undo` | Removes the lines that the script added. | Only if you say yes |
| `zsh ssh-postcuantico-mac.sh --servers` | Checks the servers you type: method, keys and what to do. | No |
| `zsh ssh-postcuantico-mac.sh --servers servidores-ejemplo.txt` | The same, with a list of servers. | No |
| `zsh ssh-postcuantico-mac.sh --keys` | For each server of your `~/.ssh/config`: which key it uses and, if it must be replaced, which type the server accepts. | No |
| `zsh ssh-postcuantico-mac.sh --updates` | Asks Apple whether there are pending macOS updates. | No |
| `zsh ssh-postcuantico-mac.sh --help` | Explains each step and each result. | No |

Start with `--check`. The result has two blocks:

- **Current state:** the most urgent thing and the explanation of each check. Then, what you must repair, with the number of its step. With `--summary`, each control is in its group: good (OK), depends on others (EXT), information (INFO), not checked (SKIP), you should improve it (WARN) and serious (FAIL).
- **Next steps:** what to do, in order. The first one is shown in full; the others, with `--remediation`.

For automation: `--short` (six lines), `--json` and the exit code: 0 nothing to do, 1 things to improve, 2 serious problems, 3 error or something not checked.

Each time you run the script, it saves the output in a text file with the version, the date and the time, in `~/Library/Logs/ssh-postcuantico` (for example, `report-20261214-163116.txt`). Only your user can read it, and it is not synced with iCloud. It always has the explanation and all the steps in full. At the end, the script shows the file name. To not save it, add `--no-report` (`--sin-informe`): `zsh ssh-postcuantico-mac.sh --check --no-report`.

In Terminal, the status shows in color: OK in green, WARN in yellow, FAIL and ERR in red. The text says the same without color. To remove the colors: `NO_COLOR=1 zsh ssh-postcuantico-mac.sh`.

The script uses the macOS language (System Settings > General > Language & Region). To choose another one, add `--lang en` or `--lang es` first: `zsh ssh-postcuantico-mac.sh --lang en --check`. The Spanish option names (`--comprobar`, `--pasos`, `--resumen`, `--breve`, `--servidores`, `--claves`, `--deshacer`, `--actualizaciones`, `--ayuda`) also work.

### Example

With `--summary`. Without that option, the explanation of each check also appears between the two blocks.

```
ssh-postcuantico-mac.sh 3.1.1 (2027-01-02) | macOS 27.3.1 | OpenSSH 10.6p1
2026-12-31 20:04 CET | Read only

== CURRENT STATE: IMPROVEMENTS NEEDED (3 to improve, 7 good) ==
What you send today over SSH could be decrypted in the future.
Protection against quantum computers: no, ssh starts with a method that does not
have it.

Good (7)
OK    Old methods        Your configuration does not force them
OK    Host blocks        None leaves out post-quantum
OK    Server key         Always checked (StrictHostKeyChecking)
OK    Forwarding         Off (ForwardAgent, ForwardX11)
OK    Permissions        Only you can open ~/.ssh
OK    Private keys       With a passphrase and the new format
OK    Remote Login       Off (sshd server)

Depends on others: you do not have to do anything (1)
EXT   ML-DSA keys        Your ssh supports them; your servers must accept them

You should improve it (3)
WARN  Key exchange       ecdh-sha2-nistp256, not post-quantum (step 1)
WARN  Cipher             chacha20-poly1305 goes first; AES-256-GCM is better
                         (step 1)
WARN  Keys to replace    id_ed25519 (Ed25519) (step 2)

== NEXT STEPS (5) ==
Step 1: Apply the improvement of this script.
   It adds some lines at the end of your ~/.ssh/config. First it shows them,
   asks for permission and saves a copy:
         zsh ssh-postcuantico-mac.sh

Step 2: See which key type each server accepts.
Step 3: Create an ECDSA P-384 key.
Step 4: Replace id_ed25519 with id_ecdsa.
Step 5: Retire the keys that you no longer use.

To see all the steps in full:
   zsh ssh-postcuantico-mac.sh --remediation
When you finish, run this script again to check it.
```

### List of servers

One line per server: `name address [port]`. The result shows the name, not the address. Lines that start with `#` are ignored.

```
GitHub   git@github.com
NAS      192.168.1.11    22
```

If you write only the name of a `Host` block of your `~/.ssh/config`, without a port, the script uses the port and settings of that block.

The result is a table, one row per server:

```
SERVER       STAT KEX             HOST-KEY     AUTH-KEY     NOTE
GitHub       OK   mlkem768x25519  RSA-3072+    ECDSA-P521   Create ECDSA-P384
Azure-DevOps WARN dh-gex-sha256   RSA-3072+    RSA-3072+    Ask for dh-group18
Arch-AUR     OK   mlkem768x25519  MLDSA44+Ed   MLDSA44+Ed   ML-DSA: needs 10.6
NAS1         WARN ecdh-nistp521   RSA-3072+    ECDSA-P521   Server maximum
```

- STAT: OK, post-quantum. WARN, it can be improved or it is a temporary solution. FAIL, the server supports nothing better than a 256-bit curve. ERR, no connection.
- KEX: the method your Mac agrees with the server, in short form (`mlkem768x25519` is `mlkem768x25519-sha256`; `dh-gex-sha256`, `diffie-hellman-group-exchange-sha256`).
- HOST-KEY: the key the server identifies itself with. The server chooses it.
- AUTH-KEY: the best type of your keys that the server accepts.
- NOTE: what to do, in a few words. "Ask for…": add a `Host` block with that method. "Create…": the new key for that server, if `~/.ssh/config` chooses a 256-bit key. If there are several notes, each one goes on its own line.

At the end, the Result splits the next step by who does it: "You do it" and "It depends on the manufacturer or the administrator".

Each check is one connection without authentication (and another one with `ssh-keyscan` if the server key is RSA, to know its size): no session starts and no password or key is sent. The script does not read or change your list of known hosts (`known_hosts`) and does not go through other servers (`ProxyJump` or `ProxyCommand`).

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

- Without your permission, the script changes nothing. With `--check`, `--servers`, `--keys` and `--updates`, never.
- It only changes your `~/.ssh/config`. It saves a copy in `~/.ssh/config.bak-postcuantico-*` first. It also writes the report in `~/Library/Logs/ssh-postcuantico`, except with `--no-report`.
- It does not touch your keys, the list of known hosts or system files. Of your public keys (`*.pub`), it reads the type, not the comment. Of the private keys, `ssh-keygen` only checks if they have a passphrase, and the script reads their first line (the format). It looks at the files in `~/.ssh` and at those that your `IdentityFile` lines choose. It never shows or saves their content.
- It does not need the administrator password and does not work with `sudo`.
- Only `--servers`, `--keys` and `--updates` use the network. To know if this Mac accepts SSH connections, the script tries to open port 22 of the Mac itself (127.0.0.1), without going to the network.
- The output does not show your user name, IP addresses or personal paths. It does show the file names of your public keys. What you type in `--servers` stays on the screen and in the report.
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
Keys identify you to the server; the key exchange protects the data of the connection. The script creates and changes no keys: step 4 of the explanation tells you what to do with each one and the Result gives you the commands.

- The table of step 4 has one row per key in `~/.ssh`: its type, what to do and what you use it for (the blocks of `~/.ssh/config` that choose it, git signing, or "default" if ssh tries it on any server).
- **Replace**: you use it and its type should change (Ed25519 and ECDSA P-256 use 256-bit curves, which the NSA asks to review; RSA below 3072 bits is weak). The next steps tell you which key to use instead, where to add it, which line to change and how to test it.
- **Retire**: it is not in `~/.ssh/config`. If you do not use it, the next steps tell you how to move it to `~/.ssh/retired`, without deleting it.
- **Check**: it has a standard name (`id_rsa`, `id_ed25519`…) and ssh tries it on any server, so the script cannot know if you use it.
- **git signing**: ENISA asks for one key to log in to servers and another one to sign. If git signs with a key that you also use to log in to servers, step 4 shows WARN and the next steps tell you how to create `~/.ssh/id_ecdsa_firma` (ECDSA P-384) and use it only for signing. Keep the old key on GitHub as "Signing Key": GitHub uses it to check the old commits.
- The new key is an ECDSA P-384 key, the temporary solution until your servers accept post-quantum ML-DSA keys. The best one is ML-DSA-87 with P-384 (`ssh-keygen -t mldsa87-p384`), the one that the NSA and ENISA ask for: it needs OpenSSH 10.7 (28 December 2026) on both sides. Another option, ML-DSA-44 with Ed25519, needs OpenSSH 10.6 on your Mac and on the server. If you have an ML-DSA-44 key and your ssh already supports ML-DSA-87, step 4 says so. `--keys` tells you which type each server accepts. Do not delete a key until the new one works.

**How long are my keys good for?**
On 30 December 2026, NIST set dates ([timelines](https://csrc.nist.gov/projects/crypto-transitions/timelines)) and the NSA asked to move quickly away from 256-bit curves ([statement](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4687735/usg-follow-up-joint-statement-on-post-quantum-cryptography/)). They bind the US administration; this script follows them to be safe.

```
                       2027 2028 2029 2030 2031 2032 2033
Ed25519, ECDSA P-256   ---- XXXX XXXX XXXX XXXX XXXX XXXX
P-384, P-521, RSA (*)  ==== ==== ---- ---- ---- ---- XXXX
ML-DSA                 ==== ==== ==== ==== ==== ==== ====

==== can be used   ---- advised against   XXXX withdrawn (2033: planned)
```

| Key | NIST advises against it | NIST withdraws it | In this script |
|---|---|---|---|
| Ed25519, ECDSA P-256 | Now | End of 2027 | WARN; FAIL from 2028 |
| ECDSA P-384 and P-521, RSA (*) | From 2029 | End of 2032 (planned) | OK; WARN from 2029 and FAIL from 2033 |
| RSA under 2048 bits, DSA | Withdrawn before | Now | FAIL |
| ML-DSA | No date | No date | OK |

(*) NIST accepts RSA from 2048 bits; this script is stricter and asks for 3072 or more: with less, FAIL. The dates are for login and for signing: you can still verify what is already signed. The script draws this timeline with your keys.

`sntrup761x25519-sha512` is post-quantum, but SNTRUP761 is not a NIST standard. The script accepts it and says so; it puts ML-KEM first if your ssh has it (OpenSSH 9.9 or later).

**Why not just use RSA-4096 and forget about it?**
You can: the script accepts RSA keys of 3072 bits or more, and NIST gives them the same dates as ECDSA P-384. It is a reasonable choice if you do not trust the constants of the P-256, P-384 and P-521 curves, which come from unexplained NSA seeds (no backdoor is known). To create one: `ssh-keygen -t rsa -b 4096`.

- The script proposes P-384 because it gives more security (192 bits, against about 140 for RSA-4096) with smaller keys and signatures.
- Neither of them resists a quantum computer that can run the attack: a longer RSA key makes it more expensive, but does not prevent it. That is what ML-DSA is for.
- An RSA key does not replace the post-quantum key exchange. The key identifies you; the exchange protects the data, which someone can record today to decrypt later. Apply the improvement also if you use RSA.

**Why AES-256-GCM and not ChaCha20-Poly1305?**
ChaCha20-Poly1305 has no published attack. But ENISA recommends AES-256 with GCM and does not include ChaCha20 in its list, and the NSA (CNSA 2.0) asks for AES-256-GCM. The script follows the stricter criterion. ChaCha20 stays available for servers that do not support AES-256-GCM.

**Does the GitHub change of 13 January 2027 affect me?**
On that day, GitHub stops accepting RSA signing with SHA-1 (`ssh-rsa`) and the `diffie-hellman-group-exchange-sha256` key exchange. The script also marks `diffie-hellman-group14-sha256` (2048 bits) as old, because ENISA no longer accepts it. Your RSA key still works: what matters is how the program signs. OpenSSH signs RSA with SHA-2 from version 7.2, so your Mac is fine.

- The usual problem is a configuration line that replaces the list of algorithms instead of adding to it, for example `PubkeyAcceptedKeyTypes ssh-rsa`: then ssh signs only with SHA-1. With `+` before it (`PubkeyAcceptedAlgorithms +ssh-rsa`) it only adds and breaks nothing. Step 4 checks it in the general configuration and in each `Host` block.
- `--servers` marks with FAIL ("SHA-1 signing only") the servers that accept only that signature.
- The script does not check CI or the SSH libraries of other programs (paramiko, JSch, ssh2, Go). Minimum versions according to GitHub for RSA with SHA-2: OpenSSH 7.2, libssh2 1.11.0 and PuTTY 0.82. If you use `https://` with git, it does not affect you.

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
- [OpenSSH 10.7 release notes](https://www.openssh.com/txt/release-10.7)
- [NIST: transition timelines](https://csrc.nist.gov/projects/crypto-transitions/timelines)

## License

[MIT](LICENSE). Copyright (c) 2026 Luis Grañana ([luisgranana](https://github.com/luisgranana)).
