Lighter copies of block-built models (2026-11-28, performance)
==============================================================

Made by art/roblox-import-v1/tools/debevel.py from the farm fence (art/export/environment-v4) and the plaza models
(art/center-review-v2/models): every box with bevelled edges is rebuilt as a plain box of the same extents, with its
material, its picture and its vertex colours; whatever is not a box stays as it is. models/preview/*.png: the old one
left, the new one right.

    blender -b --python art/roblox-import-v1/tools/debevel.py -- art/lite-v1/models

Triangles                 before   after
  W_Fence                    784     208
  W_FencePost                272      48
  Gunsmith                 14120    3656
  Brawler                  13402    3754
  PetNursery               14220    4300
  Skinner                  14796    5324
  FenceBunting               576     192
  LanternPost                728     168
  QuestBoard                2728    1256

Uploaded through Open Cloud on 2026-11-28 (Model assets):
  Brawler 81840864524942, LanternPost 106250957549451, Gunsmith 99639642184687, PetNursery 123481304251495,
  FenceBunting 116371150105759, QuestBoard 131916705661568, Skinner 80720143321420, W_FencePost 82315565425222,
  W_Fence 74077881585484

In the place: ReplicatedStorage.ArtModels holds them under these names (normalize_v5.lua; the fence's part renamed
Main, the gunsmith's display cases made see-through again). W_Fence and W_FencePost there replace the old meshes of
ArtManifestEnvironment (the fallback if the models are missing). The heavy plaza models are kept in
ServerStorage.ArtHeavyV1; the heavy originals' asset ids are in art/center-review-v2 (see DesignNotes, 2026-11-28).
To go back: move a model from ArtHeavyV1 into ArtModels in place of the lighter one; for the fence, delete W_Fence and
W_FencePost from ArtModels.
