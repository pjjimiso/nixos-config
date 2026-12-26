# nixos-config

Personal NixOS and home-manager configuration using [Nix Flakes](https://nixos.wiki/wiki/Flakes).

## Structure

```
nixos-config/
├── flake.nix                     # Flake inputs/outputs
├── modules/
│   ├── common.nix                # Shared NixOS and Home Manager integration
│   ├── corporate.nix             # Corporate NixOS settings
│   └── host.nix                  # Per-host options (`host.corporate`, `host.gui`)
├── home/
│   ├── default.nix               # Core Home Manager settings and shared imports
│   ├── bash.nix                  # Shell aliases, functions and zoxide
│   ├── ccstatusline.nix          # Claude Code status line
│   ├── cinnamon.nix              # Cinnamon keyboard shortcuts
│   ├── corporate.nix             # Proxy, Intel CAs and SSH config for user tools
│   ├── elastic-agent.nix         # Corporate Elastic agent, plugin and skill sources
│   ├── ghostty.nix               # Ghostty terminal
│   ├── git.nix                   # Git settings and GitHub authentication
│   ├── neovim.nix                # Neovim, its config clone and language tools
│   ├── notes.nix                 # Daily-note and note-finder scripts
│   ├── opencode.nix              # Pinned OpenCode, config, agents, plugins and shell helpers
│   ├── packages.nix              # Personal tools shared by all hosts
│   ├── skills.nix                # Shared skills for OpenCode and Claude Code
│   ├── tmux.nix                  # tmux config, scripts, TPM and SSH login hook
│   └── wsl.nix                   # Windows hotkeys, work-notes sync and Obsidian autostart
└── hosts/
    ├── wsl/
    │   └── configuration.nix     # NixOS WSL (corporate network)
    └── legion/
        ├── configuration.nix     # Lenovo Legion laptop (Cinnamon desktop)
        ├── hardware.nix          # Hardware-specific config (generated on device)
        └── nvidia.nix            # Graphics, pinned NVIDIA driver and PRIME settings
```

## Environments and hosts

Each flake configuration is named after a machine or installation. Three
independent flags describe its Home Manager environment:

- `corporate`: enable work settings such as the proxy, SSH config and corporate tools.
- `nixos`: use NixOS integration or, when false, generic Linux integration.
- `gui`: include desktop applications or run headless.

| Host | Machine or installation | `corporate` | `nixos` | `gui` |
|------|-------------------------|-------------|---------|-------|
| `legion` | Lenovo Legion with Cinnamon | false | true | true |
| `wsl` | NixOS on WSL | true | true | true |
| `pjjimiso-dev1` | Headless RHEL VM (`rhel-vm` config) | true | false | false |

On NixOS, set `host.corporate` and `host.gui` in
`hosts/<host>/configuration.nix`. `modules/common.nix` passes both to Home
Manager and sets `nixos = true`. `host.corporate` also controls the system
proxy, Intel roots, corporate hostname and Podman.

RHEL VMs share the `rhel-vm` config in `flake.nix`, which sets all three
flags. This standalone Home Manager configuration only manages user
settings; the system and Nix daemon proxy are configured separately.

Home Manager installs GCC, GNU Make, Go, Python 3, ripgrep, fd, fzf, jq and
comma for `pjjimiso` on all three hosts.

## Bootstrap New Machine
After installing NixOS, clone the repo
```
nix shell nixpkgs#git --command git clone https://github.com/pjjimiso/nixos-config ~/nixos-config
```

Rebuild 
```
sudo nixos-rebuild switch --flake .#hostname
```

Add git token to gh auth
```
mkdir -p ~/.config/sops/age
bw login && bw get notes "nixos-age-key" > ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
sudo nixos-rebuild switch --flake .#hostname
```
After that, gh should authenticate automatically on every login. See
[GitHub PAT (SOPS)](#github-pat-sops) for rotating the token itself.

## Usage

### One-time OpenCode database migration

On each host using `opencode2.db`, close all OpenCode clients. From a regular
terminal in this repo, run as your own user **before switching** to this revision:

```bash
opencode service stop
./scripts/migrate-opencode-db.py
```

The script verifies a SQLite backup at `opencode.db` and keeps `opencode2.db`.
If it fails or finds an existing destination, stop and inspect both databases.
After success, switch the host configuration below before reopening OpenCode.
From a fresh shell without `OPENCODE_DB`, run `opencode session list` in a
known project. The old database only contains history up to the migration.

### NixOS machines

Rebuild WSL

```bash
sudo nixos-rebuild switch --flake .#wsl
```

Rebuild Legion

```bash
sudo nixos-rebuild switch --flake .#legion
```

Update Bootdev cli (non-flake git input)
```bash
nix flake update bootdev-src
nix build .#bootdev
```

Update the m365 agent skill (corporate only). Its releases live on internal
mfg-github, which Nix can't download from, so a script fetches the zip with `gh`,
adds it to the Nix store, and bumps `pkgs/m365-skill.json`:
```bash
./scripts/update-m365-skill.sh          # latest release; or pass a tag, e.g. v1.1.26
sudo nixos-rebuild switch --flake .#wsl
```
On a fresh machine, run it with the pinned tag (see `pkgs/m365-skill.json`) before
the first rebuild.

elastic-agent (corporate only). `home/elastic-agent.nix` links the
`elastic` agent, its MCP plugin and skills from a clone; clone it before the first
rebuild or switch, then add Keys:
```bash
git clone -b <tag-or-branch> git@mfg-github.mfg.intel.com:pjjimiso/elastic-agent.git ~/Projects/agents/elastic-agent
cd ~/Projects/agents/elastic-agent && ./create-key.sh <cluster>   # or copy an existing .env in (mode 600)
```
After the rebuild, restart the OpenCode service from a new login shell (not an
existing tmux session) so it gets `ELASTIC_AGENT_DIR`.

### RHEL VM (standalone Home Manager)

One-time setup, in order:

1. Install Nix (multi-user) through the proxy:

   ```bash
   export http_proxy=http://proxy-chain.intel.com:912 https_proxy=http://proxy-chain.intel.com:912
   sh <(curl -L https://nixos.org/nix/install) --daemon
   ```

2. Give the Nix daemon the proxy (`sudo systemctl edit nix-daemon`), then
   `sudo systemctl restart nix-daemon`:

   ```ini
   [Service]
   Environment=http_proxy=http://proxy-chain.intel.com:912
   Environment=https_proxy=http://proxy-chain.intel.com:912
   Environment=no_proxy=localhost,127.0.0.1,intel.com
   ```

3. Enable flakes:

   ```bash
   mkdir -p ~/.config/nix
   echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
   ```

4. Clone this repo to `~/nixos-config`:

   ```bash
   nix shell nixpkgs#git --command git clone https://github.com/pjjimiso/nixos-config ~/nixos-config
   ```

5. Copy sops-nix age key from a machine that has it so we can decrypt the Github PAT:

   ```bash
   mkdir -p ~/.config/sops/age
   scp -r ~/.config/sops <user>@<host>:~/.config/
   chmod 700 ~/.config/sops ~/.config/sops/age
   chmod 600 ~/.config/sops/age/keys.txt
   ```

6. Put the m365 skill zip in the Nix store. RHEL doesn't trust the Intel root
   CAs mfg-github is signed with, and home-manager only sets `SSL_CERT_FILE` once
   it's installed, so we have to build the CA bundle by hand for this step:

   ```bash
   export SSL_CERT_FILE=$(nix-build --no-out-link -E 'let pkgs = import (builtins.getFlake (toString ~/nixos-config)).inputs.nixpkgs {}; in pkgs.cacert.override { extraCertificateFiles = pkgs.callPackage ~/nixos-config/pkgs/intel-root-cas.nix {}; }')/etc/ssl/certs/ca-bundle.crt
   nix shell nixpkgs#gh --command gh auth login --hostname mfg-github.mfg.intel.com
   cd ~/nixos-config
   # the pinned tag, from pkgs/m365-skill.json
   tag=v$(nix eval --impure --raw --expr '(builtins.fromJSON (builtins.readFile ./pkgs/m365-skill.json)).version')
   nix shell nixpkgs#gh --command ./scripts/update-m365-skill.sh "$tag"
   ```

7. Remove anything installed with `nix profile` that home-manager also
   installs (e.g. `gh`), or activation fails with a file conflict:

   ```bash
   nix profile list
   nix profile remove gh
   ```

Then apply the profile (`-b backup` moves aside the existing `~/.bashrc` etc.):

```bash
nix run home-manager/release-25.05 -- switch --flake ~/nixos-config#pjjimiso-dev1 -b backup
```

Open a new shell to pick up the session variables (proxy, CA bundle). Later
switches only need that last command.

### Restricted machines (no Nix available)

Clone nvim config manually:

```bash
git clone https://github.com/pjjimiso/kickstart.nvim ~/.config/nvim
```

## SSH and tmux

Local shells start plain. Use `ta` to create or attach to `main` (Ctrl+A).
Interactive SSH logins start `remote` on a separate `ssh` socket (Ctrl+S).
The socket also selects the status bar position and the session save directory.

On Legion and WSL, `modules/common.nix` also requests remote tmux for
outgoing SSH shell sessions, except on hosts matching `*uts*`. This works
even when the destination lacks Home Manager. The corporate `dev [host]` function
connects to the default box in `lib/dev-box.nix` unless given a host. It
uses ordinary SSH inside tmux and requests `main` when run outside tmux.

Edit plugin declarations in `home/tmux/tmux.conf`. Home Manager runs TPM
after linking that file. Note scripts are managed by `home/notes.nix`.

## Git HTTPS trust

Git verifies HTTPS certificates by default. Legion uses the system trust
store. WSL adds Intel roots to the system store, and RHEL VMs use a
Home Manager CA bundle containing public and Intel roots. The corporate
proxy and CA settings also reach `gh-auth` and the Neovim and tmux
downloads during activation, before the first login shell.

## GitHub PAT (SOPS)

The GitHub PAT is stored encrypted in `secrets/secrets.yaml` under the
`github_pat` key, sealed to the age key listed in `.sops.yaml`.

| Piece | Location |
|-------|----------|
| Encrypted secret | `secrets/secrets.yaml` (`github_pat`) |
| Age private key | `~/.config/sops/age/keys.txt` (from Bitwarden, see bootstrap) |
| Recipients | `.sops.yaml` |
| Secret declaration | `home/git.nix` (`sops.secrets.github_pat`) |
| Consumer | `gh-auth.service` user unit in `home/git.nix` |

On login, `gh-auth.service` pipes the decrypted PAT into
`gh auth login --with-token`.

### Generating a new PAT

Create a classic token at <https://github.com/settings/tokens>

### Rotating the token

1. Edit the secret in place. `sops` decrypts into `$EDITOR`, then re-encrypts on
   save — replace the `github_pat` value and quit:

   ```bash
   nix-shell -p sops --run 'sops secrets/secrets.yaml'
   ```

2. Rebuild so sops-nix re-decrypts the secret to its runtime path:

   ```bash
   sudo nixos-rebuild switch --flake .#wsl
   ```

3. Force `gh` onto the new token. `gh-auth.service` is guarded by
   `if ! gh auth status`, so while the old token is still valid the service
   skips re-authenticating — the logout is what makes the swap happen now
   rather than whenever the old token expires:

   ```bash
   gh auth logout --hostname github.com
   systemctl --user restart gh-auth
   gh auth status
   ```

4. Commit the re-encrypted secret (ciphertext only, safe to push):

   ```bash
   git commit -am "Rotate github PAT"
   ```

If `gh auth status` reports a `gho_*` token, that came from an interactive
`gh auth login` web flow rather than from this pipeline; a PAT from
`secrets.yaml` shows as `ghp_*` or `github_pat_*`.

## Adding a new host

1. Create `hosts/<hostname>/configuration.nix`. Import `modules/common.nix` and
   set `networking.hostName`, `host.corporate` and `host.gui`
2. For physical machines, generate hardware config on the device and save it to
   `hosts/<hostname>/hardware.nix`:
   ```bash
   nixos-generate-config --show-hardware-config > hosts/<hostname>/hardware.nix
   ```
3. Add the host to `flake.nix` under `nixosConfigurations`

For another RHEL VM, e.g. `pjjimiso-dev2`:

1. Add one line to `flake.nix`:
   ```nix
   homeConfigurations.pjjimiso-dev2 = rhel-vm;
   ```
2. Follow [RHEL VM setup](#rhel-vm-standalone-home-manager) on the VM, using
   `#pjjimiso-dev2` in the switch command.
3. Connect with `dev pjjimiso-dev2`. To make it the default, change `default`
   in `lib/dev-box.nix`.
