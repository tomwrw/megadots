# Design notes

This file explains the choices behind the layout. The README is the front door; the code is the source of truth.

## Den model

The configuration is organised around Den's entities and scopes:

- **Hosts** are declared in `modules/den/hosts.nix`, with their machine facts under `settings`.
- **Users** are declared once under `den.users.<name>` in `modules/users/<name>/default.nix`. A host lists `users.<name> = { };` to add that person.
- **Aspects** hold all configuration. Shared aspects live in `modules/aspects/` and never name a host or user.
- **Roles** are aspects that mostly list other aspects, so a host manifest stays short and readable.

Each host has a manifest in `modules/hosts/<name>/default.nix`. The manifest is the place to see what a machine takes. Hardware files sit beside it with a leading underscore so import-tree skips them as standalone modules.

## Settings, schema and attributes

These three mechanisms have distinct jobs:

- **Schema facts** belong to the entity itself and live in `modules/den/schema.nix`: a host's `stateVersion` and `persistRoot`, a user's `email`, `sshKeys`, `ageRecipient` and `uid`.
- **Aspect settings** are typed knobs declared next to the aspect that reads them, such as `disko.device`, `gnome.xkbLayout` or `git.signingKey`. A host sets `settings.<aspect>.<option>` in the roster; a user sets it under `den.users.<name>.settings`.
- **Den attributes** pass data from aspects to one consumer: `persist` and `persistHome` feed impermanence, and `firewall` feeds the single rule generator in `system/networking.nix`.

`modules/den/_settings-type.nix` is the generator copied from Den's aspect-settings guide. It stays until Den ships a built-in settings type (discussion #776). The leading underscore keeps import-tree away from it.

`persist` and `firewall` are read at host scope. The guard in `modules/den/attributes.nix` fails evaluation if a user-scope aspect emits either, instead of silently dropping the value. `persistHome` is read in the emitting user's scope and can be used from either side of a host-to-user route.

## Crossing scopes

Den 0.21 keeps user content with the user unless an explicit channel moves it. Here:

- Host-scope aspects send user-visible state down with `provides.to-users` (for example GNOME dconf settings, Stylix, and persisted app directories).
- User aspects send the few host-level settings they need up with `provides.to-hosts`. The host accepts these through `den.batteries.mutual-provider`, declared in `modules/den/defaults.nix`.
- `den.migrations.user-host-content.acknowledged = true` turns off Den's transitional user-to-host defaults. The config does not rely on them.

Non-routing sub-aspects use direct nested keys, for example `den.aspects.boot.lanzaboote` and `den.aspects.shell.zsh`. `provides` is reserved for the cross-entity routing keys (`to-users`, `to-hosts`, named users and hosts).

## Patterns worth copying

- **One aspect per concern.** A small app aspect is still one file: it is easy to find, include or remove.
- **Roles are aspects.** `base`, `workstation`, `dev` and `gaming` are listed in host manifests exactly like any other aspect.
- **The desktop and bootloader are host choices.** They sit in the host manifest, not in the workstation role, so changing either is a local edit.
- **Role user halves are opt-in.** The `dev` and `gaming` roles give the host its system services, while their user tools are enabled by `settings.dev.userTools` and `settings.gaming.userTools` per user.
- **State lives with the aspect that creates it.** For example, bluetooth persists its pairing database in the same file that enables bluetooth, and fwupd persists its cache in the firmware aspect.
- **Hardware fixes are isolated.** The Surface suspend fix and Xbox dongle override live in their own aspects with a short explanation and, where useful, an assertion.

## Deliberate trade-offs

These are conscious choices rather than oversights:

- `nix.settings.trusted-users = [ "root" "@wheel" ]` lets wheel users build and substitute arbitrary derivations for remote rebuilds. That suits a single-admin LAN fleet; reconsider it for a shared machine.
- `nix.settings.allow-import-from-derivation = true` is required because Stylix reads its base16 scheme YAML at evaluation time.
- `endgame` trusts the chaotic-cx binary cache for its CachyOS kernel, even though it also signs its own boot chain. The cache saves building a kernel on every bump; `flatmate` does not use it.
- Firewall rules are scoped to the host's LAN interface and source subnets, not to a network identity. A foreign network that reuses the same subnet would still match. The subnets currently cover IPv4; IPv6 LAN rules are supported by the generator if added to `lanSubnets`.
- Stable disk identifiers in `modules/den/hosts.nix` contain real NVMe serials. They identify hardware rather than grant access, but they are visible in a public repository.
- Per-host secrets files are encrypted to every user on that host, so each user can read the whole file. That is acceptable for a household of administrators.

## Comments

Comments should explain why something non-obvious is there, what invariant it protects, or what would break if it were removed. They are written in UK English. Avoid repeating what the code already says, recording project history, or duplicating Den's documentation; put that in `docs/` or git history instead. Short warnings about fragile behaviour are worth keeping.
