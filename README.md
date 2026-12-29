<p align="center">
  <img src="./assets/megadots.png" width="400" />
</p>

# megadots

[![check](https://github.com/tomwrw/megadots/actions/workflows/check.yml/badge.svg)](https://github.com/tomwrw/megadots/actions/workflows/check.yml)

My NixOS configuration, built on the [Den](https://github.com/denful/den) framework, Home Manager and flakes. I publish it as an example of a readable, modular Den setup; hardware details, secrets and personal choices are my own, so adapt them before reusing anything here.

## Hosts

| Host | Machine | Desktop | Bootloader | Kernel | Roles |
| --- | --- | --- | --- | --- | --- |
| `endgame` | AMD desktop (zen4) | GNOME | lanzaboote (Secure Boot) | CachyOS | base, workstation, gaming, dev |
| `flatmate` | Microsoft Surface Pro (Intel) | GNOME | lanzaboote (Secure Boot) | nixpkgs default | base, workstation, dev |

Both hosts use a tmpfs root over btrfs on LUKS, with `/nix`, `/persist` and swap on btrfs subvolumes. Home directories live inside the tmpfs, so user state is opt-in through `persistHome` just as system state is opt-in through `persist`.

## What is in the box

- NixOS aspects for multiple hosts, plus Home Manager as a NixOS module.
- Per-host secrets with sops-nix: one encrypted file per host, readable by that host, its users and the FIDO2 recovery keys.
- FIDO2 hardware keys for SSH and an optional LUKS unlock keyslot.
- Impermanence with explicit persistence declarations owned by each aspect.
- Secure Boot through lanzaboote, with declarative disk layout via disko.
- Stylix theming at both system and user scope, driven by per-host settings.
- A small `justfile` for the tasks I use day to day.

## Repository layout

```text
modules/
├── aspects/              # every feature, filed by what it is
│   ├── roles/            #   base, workstation, gaming, dev
│   ├── system/           #   boot, disks, networking, security, nix
│   ├── desktop/          #   gnome, stylix, fonts, networkmanager
│   ├── hardware/         #   audio, bluetooth, graphics, machine profiles
│   └── apps/             #   one aspect per user-facing app
├── den/                  # defaults, host roster, schema, settings and attributes
├── flake/                # inputs, formatter, devshell and checks
├── hosts/                # one directory per host: manifest, hardware config, secrets
└── users/                # one directory per person: facts and personal aspect

docs/
├── design.md             # how the Den model is used here
└── operations.md         # deployment, secrets and everyday workflows
```

Aspect directories are filing only: aspect names are flat, such as `den.aspects.bluetooth`, and no shared aspect names a host or user. Hosts choose aspects in their manifest; roles group the common basement. Details of the scope model and deliberate trade-offs are in [docs/design.md](docs/design.md).

## Quick start

Prerequisites: Nix with flakes enabled, and `just` inside the development shell.

```bash
nix develop                  # provides just, sops, age, nixos-anywhere and helpers
just --list                  # show the available tasks
just build endgame           # build a host closure locally
just diff-host endgame       # build and compare with the running system
just rebuild endgame         # switch a remote host over SSH
just deploy flatmate         # bare-metal install over SSH (formats disks)
just secrets-updatekeys      # re-encrypt host secrets files to match .sops.yaml
```

Deployment needs key material on a mounted USB drive; the layout and the full bootstrap checklist are in [docs/operations.md](docs/operations.md).

## How Den is used here

- **Aspects** are self-contained features. An aspect can carry `nixos` config, `homeManager` config or both, and owns the state it needs to persist.
- **Roles** (`base`, `workstation`, `dev`, `gaming`) are ordinary aspects made mostly of `includes`.
- **Hosts** are readable manifests listing the aspects they take. Per-machine facts live in `modules/den/hosts.nix`.
- **Users** declare shared facts under `den.users.<name>` and their personal choices under `den.aspects.<name>`.
- **Settings** hold per-host or per-user knobs declared next to the aspect that reads them; **Den attributes** (`persist`, `persistHome`, `firewall`) let an aspect publish data for a dedicated consumer.
- **Cross-scope delivery** is explicit: host-to-user `provides.to-users` needs no opt-in, while user-to-host settings use `provides.to-hosts` with `den.batteries.mutual-provider`.

Current Den guidance is followed for nested aspects (direct nested keys rather than the legacy `provides` namespace for non-routing children) and for user-to-host scope boundaries (`den.migrations.user-host-content.acknowledged = true`).

## Checks

`nix flake check` runs the formatter and builds the host checks. CI runs the formatting and flake-file checks, then instantiates every host without building full closures. There are no bespoke routing or control checks; the important invariants live in assertions next to the aspects they protect.

## Adapting this repository

Fork it, replace `modules/users/` and `modules/hosts/` with your own, empty the roster in `modules/den/hosts.nix`, put your own age recipients in `.sops.yaml` and each host's `settings.sops.recipient`, and set your own look under `settings.stylix`. Replace `assets/` too: the wallpapers are not covered by this repository's licence. The shared pieces worth keeping are `modules/aspects/` and `modules/den/`.

## Credits

I learnt a great deal from other people's public configs, especially:

- [ryan4yin](https://github.com/ryan4yin/) and [nixos-and-flakes.thiscute.world](https://nixos-and-flakes.thiscute.world/)
- [Misterio77](https://github.com/Misterio77/) and [nix-starter-configs](https://github.com/Misterio77/nix-starter-configs)
- [Nvim](https://github.com/Nvim), [mtrsk](https://github.com/mtrsk), [runarsf](https://github.com/runarsf), [librephoenix](https://github.com/librephoenix) and [Frost-Phoenix](https://github.com/Frost-Phoenix)
