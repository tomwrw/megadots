{ lib, ... }:
{
  options.fleet.syncthing.devices = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          user = lib.mkOption {
            type = lib.types.str;
            description = "The Den user whose Syncthing instance this device belongs to.";
          };
          host = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "The NixOS host for this device, or null for an external device such as the NAS.";
          };
          name = lib.mkOption {
            type = lib.types.str;
            description = "The display name Syncthing uses for this device.";
          };
          id = lib.mkOption {
            type = lib.types.str;
            description = "The device's Syncthing device ID.";
          };
          addresses = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Explicit sync addresses; empty uses Syncthing's dynamic discovery.";
          };
        };
      }
    );
    default = { };
    description = "Syncthing devices in the fleet.";
  };

  config.fleet.syncthing.devices = {
    "tomwrw@endgame" = {
      user = "tomwrw";
      host = "endgame";
      name = "endgame";
      id = "MZDCHGM-AVGJKKT-Y5W3DD3-N4CORX2-GL5ZCYC-YO3Z7X2-EIMRKIN-KHPVFQO";
    };

    "tomwrw@flatmate" = {
      user = "tomwrw";
      host = "flatmate";
      name = "flatmate";
      id = "7L6VJQ7-FQMGY5T-IDZCLMU-FD5JAJE-V7XJGS7-O7GNMIF-PUN3UJL-SDJUBAD";
    };

    "nas" = {
      user = "tomwrw";
      name = "nas";
      id = "DICV3RW-3JU3OO6-HSTO4PY-VUTAVRR-WD2D757-FCTM2OJ-YLC3ME4-6BTFJQ5";
      addresses = [ "tcp://syncthing.extranet.casa:20978" ];
    };
  };
}
