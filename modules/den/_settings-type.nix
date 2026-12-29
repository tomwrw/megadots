# Copied from Den's aspect-settings guide (den 0.21; den discussion #776).
# The leading underscore keeps import-tree from loading it as a module.
{ den, lib }:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  reserved = k: (den.classes or { }) ? ${k} || (den.attributes or { }) ? ${k};
  skipKey = isRoot: k: isStructuralKey k || (!isRoot && reserved k);

  hasOptions =
    v:
    builtins.isAttrs v && (v._type or null == "option" || lib.any hasOptions (builtins.attrValues v));
  collides =
    isRoot: k: v:
    !isRoot && reserved k && builtins.isAttrs v && hasOptions (v.settings or { });

  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  hasSettingsDeep =
    isRoot: node:
    builtins.isAttrs node
    && (
      node ? settings
      || lib.any (
        k:
        let
          v = node.${k} or null;
        in
        (!(skipKey isRoot k) && hasSettingsDeep false v) || collides isRoot k v
      ) (builtins.attrNames node)
    );

  nodeModule =
    path: node:
    let
      isRoot = path == [ ];
      own = reshape (node.settings or { });
      children = lib.filterAttrs (
        k: v: (!(skipKey isRoot k) && builtins.isAttrs v && hasSettingsDeep false v) || collides isRoot k v
      ) node;
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          if collides isRoot name child then
            throw "den settings: aspect `${
              lib.concatStringsSep "." (path ++ [ name ])
            }` declares settings, but `${name}` is a registered ${
              if (den.attributes or { }) ? ${name} then "Den attribute" else "class"
            }, so den reads it as that data and its settings would be dropped. Rename the aspect or the ${
              if (den.attributes or { }) ? ${name} then "Den attribute" else "class"
            }."
          else
            mkOption {
              type = types.submodule (nodeModule (path ++ [ name ]) child);
              default = { };
              description = "Settings under ${name}";
            }
        ) children;
    };
in
types.submodule (nodeModule [ ] (den.aspects or { }))
