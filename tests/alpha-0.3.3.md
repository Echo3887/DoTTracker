# v0.3.3-alpha

User reported all 16 functional tests passed, including dungeon tracking, reuse, settings and preview. Dungeon snapshot: 7 native, 0 fallback, 72 containers, pool 8, restricted GUIDs. Reduction from 459 to 72 (84.3%).

FAIL: Later three pool errors at Core.lua:233, forbidden aura button SetSize. Stability not approved. v0.3.3.1-alpha guards forbidden buttons, parks pool on player before settings rebuild and removes unnecessary roster-triggered rebuilds. Retest required.
