# Operations

Everyday commands run from a checkout, inside `nix develop` so that `just`, `sops`, `age`, `nvd`, `nixos-anywhere` and helpers are on `PATH`.

## Commands

```bash
just --list              # show available recipes
just build endgame       # build a host closure locally
just diff-host endgame   # build and compare with the running system
just rebuild endgame     # switch a remote host over SSH
just deploy flatmate     # bare-metal install over SSH (formats disks)
just secrets-updatekeys  # re-encrypt host secrets files against .sops.yaml
```

The host names in the `justfile` and the seed ownership in `deploy` are deliberately written out so the file stays readable. Update both when adding or renaming a host or user. The deploy recipe also assumes the default `persistRoot` (`/persist`); adjust it if a host overrides that setting.

Tasks need to be run from the repository root; `just` handles that for its own recipes, and `just build` is invoked directly by `diff-host`. For one-off flags, run the underlying `nixos-rebuild` or `nix` command directly.

## Secrets and `.sops.yaml`

`.sops.yaml` is maintained by hand. It contains every host and user age recipient plus the FIDO2 recovery recipients. Each host has one encrypted file at `modules/hosts/<host>/secrets.yaml`, containing at least:

- `users/<name>/password`: the crypt(3) password hash for that account.

After changing a recipient or adding a host or user:

1. Edit `.sops.yaml`.
2. Run `just secrets-updatekeys` to re-encrypt each host file to the new recipient set.
3. Commit the updated `.sops.yaml` and secrets files.

The private age key for a host lives on the USB drive at `<usb>/hosts/<host>/age.txt`. Each user's administrative age key lives at `<usb>/users/<user>/.config/sops/age/keys.txt` and is persisted in their home.

## USB key layout

The deploy recipe expects a removable drive at `/run/media/$USER/SURVIVOR/keys`, overridable with `MEGADOTS_USB`. It mirrors the destination:

```text
<usb>/hosts/<host>/age.txt                         -> /persist/var/lib/sops-nix/key.txt
<usb>/users/<user>/.config/sops/age/keys.txt       -> /persist/home/<user>/.config/sops/age/keys.txt
<usb>/users/<user>/.ssh/id_ed25519{,.pub}          -> /persist/home/<user>/.ssh/...
<usb>/users/<user>/.ssh/id_ed25519_sk_primary{,.pub}
<usb>/users/<user>/.ssh/id_ed25519_sk_backup{,.pub}
```

Modes are copied with `cp -a`, so private keys must already be `0600` on the USB. Ownership is set by `nixos-anywhere --chown` using the uid and gid pinned in the justfile; the seeded home is placed under `/persist/home/<user>` because `/home` is ephemeral.

`deploy` stages key material for the users present on the USB and refuses any user the host does not list in its roster. Update the ownership map in the justfile when a new user or uid is added.

## Bootstrapping a host

1. **Prepare key material.** Copy the host age key and each user's keys onto the USB at the layout above.
2. **Set the host's age recipient.** Put its public recipient in `.sops.yaml` under `keys`, add the host's rule under `creation_rules`, and add it to its `settings.sops.recipient` in `modules/den/hosts.nix`.
3. **Create the secrets file.** Add `modules/hosts/<host>/secrets.yaml` with the password hash under `users/<user>/password`, encrypted with sops.
4. **Fill the roster.** Add the host under `den.hosts.x86_64-linux.<host>` in `modules/den/hosts.nix` with its `stateVersion` and `settings`: `disko.device` and `swapSize`, `networking.lanInterface` and `lanSubnets`, `gnome.xkbLayout` and `sops.recipient`.
5. **Add the host manifest.** Create `modules/hosts/<host>/default.nix` listing the aspects it takes and import `./_hardware.nix`, generated from `nixos-generate-config`.
6. **Run `nix run .#write-flake`** if you changed flake inputs; then `nix flake check` and `just build <host>`.
7. **Deploy.** Boot the target from a NixOS installer ISO with SSH enabled for `nixos`, then run `just deploy <host>`. The recipe partitions with disko, copies the USB tree into the persist store and installs the host.

The first boot generates and enrols the Secure Boot keys; lanzaboote signs the installed images during that boot.

## Adding a user

1. Generate an age key pair. Put the public recipient in `.sops.yaml` and the private key on the USB at `<usb>/users/<name>/.config/sops/age/keys.txt`.
2. Create `modules/users/<name>/default.nix` with `den.users.<name>` facts (`email`, `ageRecipient`, `sshKeys`, optional `uid` and role `settings`) and a `den.aspects.<name>` block for personal apps, groups and `persistHome` paths.
3. Add `users.<name> = { };` to each host they use in `modules/den/hosts.nix`.
4. Add their password hash under `users/<name>/password` in each host's `secrets.yaml`.
5. Update `.sops.yaml` so those host files are encrypted to their recipient, then run `just secrets-updatekeys`.
6. Update the seed ownership map in the `justfile` if the user will be seeded by `deploy`.
7. Run `nix flake check` and rebuild the affected hosts.

Users are not administrators unless they include `den.batteries.primary-user`; that battery is what adds them to `wheel`.

## LUKS and FIDO2 reference

These are not wrapped in recipes, but here are the commands used when maintaining the LUKS keyslot:

```bash
# Print the configured LUKS device for a host.
nix eval --raw .#nixosConfigurations.endgame.config.boot.initrd.luks.devices.crypted.device

# Enrol an inserted FIDO2 token.
ssh -t tomwrw@endgame "sudo systemd-cryptenroll --fido2-device=auto --fido2-with-client-pin=yes <device>"

# Remove all FIDO2 keyslots, leaving the passphrase.
ssh -t tomwrw@endgame "sudo cryptsetup open --test-passphrase <device> && sudo systemd-cryptenroll --wipe-slot=fido2 <device>"
```

On the machine itself, replace the `ssh` wrapper with a local `sudo` command.

## Updating the configuration

- `nix flake update` updates the locked inputs; `nix run .#write-flake` regenerates `flake.nix` when input declarations change in the modules.
- `nix fmt` formats Nix files with nixfmt, statix and deadnix.
- `nix flake check` runs formatting and builds the host checks; CI instead runs formatting and instantiates every host without building full closures.
