ESPHOME_VER="2025.8.1"


jq --arg ver "$ESPHOME_VER" '
  # Keep original doc for reference
  . as $root

  # Build a mapping { "<old-bom-ref>": "<new-bom-ref>", ... } from the ORIGINAL components
  | (
      ($root.components // [])
      | map(
          select(.group? | tostring | startswith("esphome/")) 
          | {key: ."bom-ref", value: ("pkg:github/esphome/esphome@" + $ver + "#" + .group + "/" + .name)}
        )
      | from_entries
    ) as $map

  # 1) Rewrite components purl and bom-ref using the map
  | .components = (
      ($root.components // [])
      | map(
          if (.group? | tostring | startswith("esphome/")) then
            .purl = ($map[."bom-ref"]) |
            ."bom-ref" = ($map[."bom-ref"])
          else
            .
          end
        )
    )

  # 2) Rewrite dependencies.ref and dependencies.dependsOn[*] using the same map
  | .dependencies = (
      ($root.dependencies // [])
      | map(
          # update the dependency’s own ref if it was remapped
          (if (.ref and ($map[.ref])) then .ref = $map[.ref] else . end)
          # update each dependsOn entry if it was remapped
          | (if (.dependsOn) 
               then .dependsOn = (.dependsOn | map( if $map[.] then $map[.] else . end ))
               else .
             end)
        )
    )
' sbom.1.96.cdx.json > sbom.out.1.96.cdx.json