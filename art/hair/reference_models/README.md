# Hair reference models (study only)

Catalog hairs exported from Roblox Studio as `.obj`, to MEASURE how they are built (root lines,
lock widths, layering, lift, where locks part). They belong to their creators: never copied into
the game, never redistributed. Our hairs are built from scratch with the roblox-anime-hair kit.

How to export: in Studio, the inserted accessories are in Workspace > HairReference. Select the
accessory's mesh part (usually "Handle"), right-click > Export Selection..., and save it here as
`<asset id>_<short name>.obj`.

The `.obj` / `.mtl` files are not committed (see .gitignore).

Exporting several at once is fine: Studio writes them into ONE .obj with groups Handle1, Handle2...
`python split_obj.py <file>.obj` splits it into one centred .obj per hair, named by asset id (it
tells them apart by their position: they are lined up in Studio in the order of REFERENCES.md).
