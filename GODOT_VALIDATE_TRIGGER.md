Validate Godot 4.8 project after the CC0 art import and the expanded village economy.

Check:
- all imported Voxel and CC0 asset folders are readable,
- all eleven village building plots instantiate and redraw,
- mine, warehouse, and market panels load,
- worker hiring, 30-second production, storage caps and resource saving parse,
- guild shop, soldier recruitment and companion AI instantiate,
- wall graphics and gate collision align,
- existing quests, combat, armor, pickups, save/load and touch UI still parse and the main scene runs.
Do not export an APK. Do not treat headless validation as a physical Android playtest.

Validation attempt after the building-cost indentation correction: 0676b8dfea52a6fa3fbd66acb838567cb9195a7f

Explicit String typing fix for worker and companion animation names. Re-run the Godot parser and scene smoke test.

Visual asset integration validation:
- Pixel Village buildings are drawn for house, smithy, guild, warehouse and barracks.
- Market stalls, mining carts, ore veins, timber props and watchtowers load from CC0 textures.
- Workers show pickaxes while mining.
- Town building rows do not collide with fixed residential art; a free starter cottage remains.
- Check decoration paths are optional and procedural fallback stays available.


Combat AI and companion survivability:
- Player and companion units register as allied combat targets.
- Enemies can switch targets with hysteresis so they do not rapidly flick between the hero and escorts.
- Companions take damage, display a health bar when wounded, and are removed from the saved troop count if defeated.
- Spiders and skeletons use ranged projectiles and try to maintain distance.
- Slimes, treants and stags receive distinct telegraphed special attacks.
- Boss health thresholds activate three escalating phases; boss special attacks are more frequent and stronger at later phases.
- Verify that projectiles can be dodged, melee attacks hit the selected target, and area attacks can damage nearby allies without damaging enemies.

- Reacquire another valid ally target immediately when the previous target dies or leaves the scene.


Weapon crafting and ranged combat:
- Forge sword, bow, and spear up to three levels at the blacksmith.
- Equip owned weapons and preserve selection/levels through save-load.
- Sword remains a close attack; spear has extended melee reach; bow fires a moving arrow that can miss if the target dodges.
- Bow and spear are shown on the hero using the existing voxel item atlas.
- Confirm legacy saves without weapon fields load with the original level-one sword.


Barracks soldier tactics:
- Barracks level is passed to every recruited companion and affects health, speed, attack interval, detection range, damage and damage reduction.
- Soldiers prioritize enemies that threaten the leader and can focus bosses at higher barracks levels.
- Companions step out of marked boss area attacks and stag charge lanes before the impact.
- Verify casualty persistence and replacement recruitment still work after a soldier falls.

- Bow ammunition: craft bundles of 12 arrows for 5 wood + 3 stone; bow shots consume one arrow; arrow count persists with the save.

- Blacksmith dialogue and inventory display arrow ammunition count; crafting arrows is available without re-equipping the bow.

- Bow attack uses a steady release pose and refuses to fire when the quiver is empty; HUD displays remaining arrows.


Creature-specific tactics:
- Goblins move to a side-flanking point when closing on the hero.
- Ghosts teleport close to the marked target for a blink strike.
- Bats perform a marked dive along a line and can be avoided.
- Orcs use a slower, wider sweep attack.
- Confirm all four special attacks telegraph their danger area and can damage allies without affecting hostile units.

- Confirm bat and stag line-dash evasions use nearest-point escape vectors; ghost blink ends behind the marked target.

- Ensure soldiers dodge the full damage width of marked stag and bat dive lanes.



Frost Highlands expansion validation:
- The fourth region is reachable only after the Stone Dungeon objective is met and its three bosses are defeated.
- The frost gate and return gate appear only when the hero is close enough; the return route leads back to the dungeon.
- Frost Highlands use the existing dungeon tiles, crystal props, and creature atlas assets (no original user images removed or overwritten).
- The region contains blue slimes, red scorpions, blue mushrooms, frost mages, hobgoblins, golden mimics, and dark knights.
- Frost mages use blue ranged bolts and a visible frost burst telegraph; the two region bosses use escalating boss phases.
- Frost region unlock and completion flags persist in save data; returning to the dungeon restores its completed objective display.
- Validate Godot 4.8 import/parse and headless main-scene startup. This is not a physical Android playtest and does not export an APK.

Validation target commit: d42942dcded52277f6b4c8341bf9e4214a012011




Clean-start survival settlement and collision validation:
- A fresh game starts with zero gold, wood, stone, ore, crystals, herbs, potions, workers, soldiers and constructed buildings; the basic starter sword remains.
- The first house requires 10 wood, 4 stone and 35 gold; collect resources in the forest and return to build it.
- Settlement ranks derive from constructed buildings: camp, village, town and kingdom. The building panel shows the rank and next requirements.
- Forest and dungeon collision strips match broken-wall tile segments and preserve intended openings; frozen pools receive collision footprints.
- Validate Godot 4.8 import/parse and headless main scene startup. This does not replace physical Android testing.




Village arrangement and NPC unlock validation:
- Fresh camp starts with a guide and builder close to the hero; services appear after related buildings are built.
- The merchant and herbalist unlock at house level 1; trainer and healer at house level 2; guard at walls; guild staff at guild; blacksmith at smithy; market, warehouse and barracks staff at their corresponding buildings.
- Village decorations grow by rank; nameplates are smaller and separated from the buildings; residents are decorative sprites without duplicated labels.
- Confirm building completion refreshes the corresponding services and decorations without duplicate NPC interaction IDs.




Final clean-camp layout follow-up:
- Guide and builder spawn within a short walk of the new player start; their nameplates do not overlap the later service-NPC row.
- Mage NPCs retain their 64x52 atlas cells when they unlock; the service-NPC helper accepts per-character cell dimensions and scale.
- Run Godot 4.8 editor import and parser validation, then start the main scene headlessly. Confirm all staged NPCs and village decorations instantiate without script errors.


Service-row clearance: place the barracks captain in the existing lower NPC row, leaving clearance from the eastern palisade and the blacksmith nameplate.




Final UI consistency checks:
- Character panel and settlement dialogue describe staged residents, not a fully populated starting town.
- Construction redraws the village once per upgrade; NPC identities remain unique.
- Quest journal includes forest, dungeon and Frost Highlands milestones.


Documentation consistency check: README must state that a new game starts with no built house; old saves remain intact and the player builds the first house from collected materials.


Worker housing validation (latest update):
- Worker recruitment requires at least one built house.
- Each house level grants capacity for three workers; each work building supports up to two workers per level.
- Workforce UI displays total employed workers versus housing capacity and disables recruitment when either limit is reached.
- Load older saves by clamping assigned workers to both housing capacity and each mine or workshop capacity.
- Confirm worker production continues every 30 seconds, respects warehouse storage capacity, and persists resources and worker assignments.

Validation re-run requested after worker housing-cap enforcement in commit c1443190eba8c8162f51f5f90d954a802c74fc41.

Latest validation scope (2026-12-29): worker reassignment between built production sites, per-job output estimates, storage-full notification, persistent worker counts, and headless scene startup.

Latest validation scope (2026-12-29): saved idle-worker population, free reassignment between built workplaces, recruitment costs for genuinely new workers, per-job production estimates, and storage-full handling.

Latest validation scope (2026-12-29): arrow and mage tower scripts, automated village raid waves, tower targeting and damage, save backup recovery and atomic replacement, 12-second autosave and area-transition saves, resource quick-panel toggle, transient notification panel, and silent routine pickup/save events.

Follow-up parser correction (2026-12-29): include defense towers in the canonical building ID array and fresh-game dictionary; define the village raid tick called by the main process; keep raiders inside the south gate lane.

Follow-up UI bindings (2026-12-29): define quick-resource toggle and explicit manual-save feedback callbacks referenced by the HUD.

Android UI and defense follow-up (2026-12-29): two-row responsive HUD for narrow screens; hide resource drawer when a modal opens; save on Android focus loss and immediately after continuing or completing an area transition; raids require a built wall and at least one automatic defense tower; keep routine resources out of transient notifications.

Save safety refinement (2026-12-29): _save_game returns a success result to manual-save UI; known-good backup is preserved if primary save is missing or corrupt; a corrupt primary file is never promoted over a valid backup. Defense tower locations moved clear of the building rows.

Compact Android resource button label (2026-12-29): use a short «موارد / إخفاء» label with a 60 px touch target to avoid clipping in the top HUD.

Previous-save slot validation (2026-12-29): archive the current game before starting a fresh world; restore the previous slot from settings while archiving the currently active run; verify interrupted archive and restore operations preserve the main or backup save.

Raid tick parser/runtime fix (2026-12-29): make the raid timer continue after the tower requirement passes; document the previous-journey archive and restore option in settings.

Village fortification damage and repair (2026-12-29):
- Each of five wall segments has independent persistent health; raiders prioritize the nearest surviving wall segment before towers.
- Wall collision is disabled when a segment breaks and restored when repaired; the fortification drawing shows a matching gap.
- Arrow and mage towers are valid raid targets with persistent health bars; destroyed towers stop firing until repaired.
- The repair panel shows current durability and repair costs for each damaged segment or tower; each repair restores 35% durability.
- Legacy saves with existing walls/towers but no defense-health data initialize those pieces at full durability; new worlds start with no defenses built.
- Validate Godot 4.8 import/parse and headless main-scene startup; no APK export or physical device test.

Raider structure reach refinement: village raiders use enough attack reach to strike a tower from the edge of its construction collision body rather than getting stuck against the tower footprint.
