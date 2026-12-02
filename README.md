# dotfiles

My shell, editor, terminal and Sway desktop setup, managed with [chezmoi](https://www.chezmoi.io/). One command sets
up a desktop, a server or a container without asking anything, and [mise](https://mise.jdx.dev/) installs my tools at
the versions pinned in a lockfile. On NixOS, Nix installs them instead and mise stays for projects.

```mermaid
flowchart LR
    Crib["crib up"] -->|setup.sh| Install
    Install["chezmoi init --apply"] --> Detect{"Which machine?"}
    Detect -->|desktop| Desktop["Everything"]
    Detect -->|"server (SSH)"| Server["No terminals, fonts<br/>or desktop session"]
    Detect -->|container| Container["Server set, no crib,<br/>Chrome for Testing on amd64"]
    Desktop & Server & Container --> Apply
    subgraph Apply["Every apply"]
        Dotfiles["Dotfiles<br/>zsh, tmux, git, herdr, yazi"]
        Tools["mise tools<br/>pinned by mise.lock"]
        Externals["nvim config, agent skills,<br/>zsh plugins"]
        Claude["Claude Code<br/>settings, plugins, MCP"]
        Pi["pi<br/>settings, extensions, MCP"]
        Gpg["gpg public key"]
    end
```

## New machine

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init --apply mgajewskik
```

- Dotfiles already there: drop `--apply`, read `chezmoi diff`, then `chezmoi apply`.
- YubiKey on this machine: install its [packages](#yubikey) first, so the first apply imports my public key.
- Desktop set up over SSH: `env -u SSH_CONNECTION chezmoi init`, or it counts as a server.
- What it detected: `chezmoi data | grep -E '"(remote|container|nixos)"'`.
- Another git identity on this machine: a `[user]` block in `~/.gitconfig.local`, which git reads last.

## Day to day

| I want to                         | I run                                         |
| --------------------------------- | --------------------------------------------- |
| edit a dotfile                    | `chezmoi edit ~/.zshrc`, then `chezmoi apply` |
| keep a change I made in place     | `chezmoi re-add ~/.zshrc`                     |
| see what apply would change       | `chezmoi diff`                                |
| commit and push                   | `chezmoi cd`, then git as usual               |
| pull and apply on another machine | `chezmoi update`                              |
| same, plus nvim, skills, plugins  | `chezmoi update -R -k`                        |

`c` is my alias for `chezmoi`. The nvim config is its own repo: I commit and push it from `~/.config/nvim`.

## Tools and plugins

- **mise**, outside a container and not on NixOS (containers lack crib, so locking there drops it):
  - add: put it in `dot_config/mise/config.toml.tmpl`, then `chezmoi apply`
  - upgrade all: `mise lock -g --bump && mise install`
  - remove: delete it from the config, then `mise lock -g`
  - then `chezmoi add ~/.config/mise/mise.lock`
- **Nix**, on NixOS: the same tools from nixos-unstable in `nixos/modules/tools.nix` of my
  [homelab](https://github.com/mgajewskik/homelab) repo (crib in `nixos/modules/pkgs/crib.nix`), which chezmoi clones to
  `~/homelab` on NixOS hosts and x1 installs system-wide, chezmoi and mise included; jq comes from stable. A tool added
  to mise goes there too, then `nh os switch`. Moving a host over, devenv, and NixOS agent containers: homelab's
  [`nixos/devenv/README.md`](https://github.com/mgajewskik/homelab/blob/main/nixos/devenv/README.md).
- **yazi**: after `ya pkg add` or `ya pkg upgrade`, `chezmoi re-add ~/.config/yazi/package.toml`.
- **herdr**: plugins are listed in `.chezmoiscripts/run_onchange_after_plugins_herdr.sh.tmpl`; changing its
  `refreshed:` date updates them all.
- **tmux**: `prefix I` installs, `prefix U` updates.
- **Claude Code**: plugins go in `enabledPlugins` in `.chezmoitemplates/claude/settings.json`, MCP servers in
  `.chezmoiscripts/run_onchange_after_plugins_claude.sh.tmpl`.
- **pi**: after editing an extension in place, `chezmoi re-add ~/.pi/agent`; a new one needs
  `chezmoi add ~/.pi/agent/extensions/<file>`. Settings and MCP servers go in `dot_pi/agent/modify_settings.json` and
  `modify_mcp.json`, which set their keys and keep the ones pi writes itself. crib copies `~/.pi/agent/auth.json` into
  each container; elsewhere, `/login` in pi.
- After changing `.chezmoi.toml.tmpl`, I run `chezmoi init` on each machine before the next apply, or the templates
  fail with `map has no entry for key`.

## YubiKey

```sh
sudo pacman -S --needed gnupg pcsclite ccid                         # Arch
sudo apt install gnupg scdaemon pcscd                               # Debian/Ubuntu
sudo dnf install gnupg2 pcsc-lite pcsc-lite-ccid                    # RHEL/Rocky
sudo dnf install gnupg2 gnupg2-scdaemon pcsc-lite pcsc-lite-ccid    # Fedora 43+
sudo systemctl enable --now pcscd.socket
gpg --card-status
```

## Containers

My dotfiles go into any project's container through [crib](https://github.com/fgrehm/crib), which clones this repo
and runs `setup.sh`. To start from my default container, in the project root:

```sh
mkdir -p .devcontainer && cp ~/.local/share/chezmoi/.devcontainer/default/devcontainer.json .devcontainer/
cp ~/.local/share/chezmoi/.devcontainer/default/.cribrc .
echo .cribrc >> .git/info/exclude     # in someone else's repo
crib up && crib shell
```

`default/` and `mini/` mount `~/.claude/projects/-home-${localEnv:USER}-dev-<repo>` onto the container's project folder so host and container share Claude sessions and memory, and mount `<repo>/.agy-profile` (git-ignored) onto `~/.gemini` to persist per-container `agy` sessions and settings across rebuilds. For repos outside `~/dev/` or with non-alphanumeric folder names, run `claude-path` in the project root to get the exact Claude mount line.

For the project's own dependencies, I add an executable `.devcontainer/setup.sh`. The container runs it from the
project root on every start, after my dotfiles (so mise and its tools are there), which means it has to be safe to
re-run.

| I want to                                  | I run                         |
| ------------------------------------------ | ----------------------------- |
| start it and get a shell                   | `crib up`, then `crib shell`  |
| apply changed mounts, env, ports, runArgs  | `crib restart`                |
| apply a changed image or features          | `crib rebuild`                |
| pause it                                   | `crib stop`                   |
| remove it (the next `up` recreates it)     | `crib down`                   |
| remove it with its images and state        | `crib remove`                 |

To test this repo, `crib up && crib shell` in the checkout runs `setup.sh` from the working tree, uncommitted changes
included. Its desktop is at http://localhost:6080 (password `vscode`). After changing `setup.sh`: `crib rebuild`.
The first time on a host, the gpg socket it mounts must exist:

```sh
gpg-connect-agent /bye
```

### AWS credentials in a container

A container gets AWS access only through a `devcontainer` role, never my IAM user's keys. Once per account, I
create that role with its `devcontainer-guardrails` permissions boundary from
[`.devcontainer/devcontainer-role.cfn.yaml`](.devcontainer/devcontainer-role.cfn.yaml), whose first lines are the
deploy command. The boundary allows admin, minus IAM users and groups, identity providers, Organizations and
account settings. Roles it creates must carry the same boundary, so every `aws_iam_role` sets
`permissions_boundary`. What the boundary blocks, I run from the host.

For each project, I set the role in its mise env and point the container at the credentials file:

```toml
[env]
DEVCONTAINER_AWS_ROLE_ARN = "arn:aws:iam::<account>:role/devcontainer"
```

```jsonc
"containerEnv": { "AWS_CONFIG_FILE": "${containerWorkspaceFolder}/.devcontainer/aws/config" }
```

Then, on the host in the project root, `mise run aws-devcontainer` assumes the role with my `default` profile
(`DEVCONTAINER_AWS_SOURCE_PROFILE` picks another) for 12 hours (`DEVCONTAINER_AWS_DURATION`, in seconds) and writes
`.devcontainer/aws/`, which my global gitignore excludes. When the credentials expire, I run it again; the
container picks them up without a restart.
