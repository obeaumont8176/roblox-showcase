# Celestial Dragon Sanctuary

Open `Celestial Dragon Sanctuary.rbxlx` and allow Mesh / Image APIs. Stay in edit mode (do not press Play) and run this in the command bar:

```lua
require(game.ReplicatedStorage.Sanctuary.Film).watch()
```

Play mode does not allow enough mesh memory for this scene.

| Path | What it is |
|---|---|
| `studio/` | `Build` makes the scene, `Anim` moves it, `Film` drives the camera |
| `blender/` | Python that models the dragon and island, and the exported mesh data |
| `Sound/make_audio.py` | Generates the soundtrack |
