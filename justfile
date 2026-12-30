# Core tasks for megadots. Run from `nix develop`; `just --list` shows commands.

set shell := ["bash", "-euo", "pipefail", "-c"]

hosts := "endgame flatmate"

# List available tasks.
default:
    @just --list

_check-host host:
    @case " {{hosts}} " in *" {{host}} "*) ;; *) echo "no such host: {{host}} (valid: {{hosts}})" >&2; exit 1 ;; esac

# Build HOST's closure locally, without activating it.
build host:
    #!/usr/bin/env bash
    set -euo pipefail
    just _check-host {{host}}
    nixos-rebuild build --flake ".#{{host}}" \
      --option allow-import-from-derivation true \
      --option extra-substituters 'https://nyx-cache.chaotic.cx/' \
      --option extra-trusted-public-keys 'nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk='

# Switch HOST to a locally-built closure over SSH.
rebuild host:
    #!/usr/bin/env bash
    set -euo pipefail
    just _check-host {{host}}
    nixos-rebuild switch --flake ".#{{host}}" \
      --target-host "tomwrw@{{host}}" --sudo --ask-sudo-password

# Build HOST and show what would change versus the running system.
diff-host host:
    #!/usr/bin/env bash
    set -euo pipefail
    just _check-host {{host}}
    just build {{host}}
    nvd diff /run/current-system result

# Install HOST from scratch over SSH. FORMATS ITS DISKS.
deploy host:
    #!/usr/bin/env bash
    set -euo pipefail
    just _check-host {{host}}
    usb="${MEGADOTS_USB:-/run/media/$USER/SURVIVOR/keys}"
    if [ ! -d "$usb" ]; then
      echo "no key material at $usb - is the USB mounted?" >&2
      echo "override with MEGADOTS_USB=/path/to/keys" >&2
      exit 1
    fi
    staging="$(mktemp -d)"
    trap 'rm -rf "$staging"' EXIT
    host_key="$usb/hosts/{{host}}/key.txt"
    if [ ! -f "$host_key" ]; then
      echo "missing host key: $host_key" >&2
      exit 1
    fi
    install -Dm600 "$host_key" "$staging/persist/var/lib/sops-nix/key.txt"
    chown_args=()
    for u in "$usb"/users/*/; do
      [ -d "$u" ] || continue
      name="$(basename "$u")"
      case "{{host}}:$name" in
        endgame:tomwrw|flatmate:tomwrw) owner="1000:100" ;;
        *) echo "the USB has users/$name, but {{host}} has no such user in the roster" >&2; exit 1 ;;
      esac
      user_key="$u/keys.txt"
      if [ ! -f "$user_key" ]; then
        echo "missing user key: $user_key" >&2
        exit 1
      fi
      install -d "$staging/persist/home/$name"
      install -Dm600 "$user_key" "$staging/persist/home/$name/.config/sops/age/keys.txt"
      chown_args+=(--chown "persist/home/$name" "$owner")
    done
    nixos-anywhere \
      --disko-mode disko \
      --extra-files "$staging" \
      "${chown_args[@]}" \
      --flake ".#{{host}}" \
      --target-host "nixos@{{host}}"

# Re-sync sops recipients on every host secrets file against .sops.yaml.
secrets-updatekeys:
    #!/usr/bin/env bash
    set -euo pipefail
    for h in {{hosts}}; do
      if [ ! -f "modules/hosts/$h/secrets.yaml" ]; then
        echo "no modules/hosts/$h/secrets.yaml" >&2
        echo "create it with sops before rekeying" >&2
        exit 1
      fi
    done
    for h in {{hosts}}; do
      sops updatekeys "modules/hosts/$h/secrets.yaml"
    done
