Monster Anim Pack 1.1.0
=========================

8 top-down monsters x 4 directions (down, left, right, up) x 5 animations,
3 or 4 palettes each, plus 4 projectiles. Made to sit beside the Voxel Dungeon Pack:
same 64x64 cell, same 2x2 art pixel, same feet line.

Quickstart
- Import sheets/<monster>_<palette>.png as a grid of 64x64 cells, no spacing.
  Filter: nearest. Mipmaps: off. Never scale by a non-integer.
- Set every frame's origin to the anchor in atlas.json: (32, 60). It is the
  ground point under the feet. Flyers (bat, ghost) hover above it.
- Play frames in order using durationsMs (attacks hold the anticipation and
  impact frames). Death does not loop: hold its last frame.
- Attacks with a projectile name it in events.spawnProjectile, with the spawn
  offset from the anchor at the strike frame. Projectiles are 32x32 cells with
  a centred origin; play 'fly' looped, then 'impact' once.
- Left is drawn by the rig (light stays top-left), not a mirrored right.
- Hurt frame 0 and death frame 0 are the white hit-flash.

Layout
  sheets/                 one sheet per monster palette; rows = direction x animation
  frames/                 every frame as its own PNG
  projectiles/            projectile sheets and frames
  previews/               looping GIFs (4 directions, 2x, dark background baked in)
  aseprite/               one tagged .aseprite per monster palette: a tag per
                          direction_animation, per-frame ms, loops repeat forever,
                          one-shots play once (Aseprite and the Unity/GameMaker
                          Aseprite importers; those engine imports are untested)
  atlas.json              rects, durations, loop flags, anchor, events, palette
  examples/godot/         Godot 4 project: builds SpriteFrames from atlas.json
                          (tested in Godot 4.7.2; see its README.md)

Licence: CC0 1.0 (see LICENSE.txt).

----
This pack's page: https://colefoster.itch.io/monster-anim-pack
New versions go up there, and a rating helps other devs find it.
Follow me on itch to hear when new tools and packs go up:
https://colefoster.itch.io
