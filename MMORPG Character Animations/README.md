# MMORPG Character Animations

Open `MMORPG Character Animations.rbxlx` and press Play. The controls are on screen.

| Path | What it is |
|---|---|
| `studio/` | `Motion` blends clips, `Animate.client` reads input, `Server.server` handles the sword |
| `animations/` | One `.rbxmx` per clip, sorted by type |
| `blender/` | The rig, the poses and the export script |

To use the clips in another game, upload them and put each id in `Clips`. Until then they only play in Studio.
Damage, stamina and hit detection are not included.
