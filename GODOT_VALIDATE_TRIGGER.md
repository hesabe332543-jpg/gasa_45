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
