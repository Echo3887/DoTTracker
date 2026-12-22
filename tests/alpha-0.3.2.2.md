# v0.3.2.2-alpha regression tests

Client: WoW Forever. User-reported tests, 2026-12-22.

- PASS: Dungeon native tracking increased from 2 to 6 visible enemies (limit 8).
- PASS: No duplicate enemies.
- PASS: Correct DoT assignment.
- PASS: Target switching without duplicate entries.
- PASS: Dead enemies removed.
- PASS: Combat-end cleanup.
- PASS: Open-world tracking remains functional.
- PASS: Estimated timers remain functional in open world.
- PASS: Consolidated debug output.

Dungeon snapshot: native 6, fallback 0, containers 459, all GUIDs unknown; one confirmed target/nameplate duplicate, one not engaged, one ambiguous pet target alias.

No additional issues reported. Raid behavior and tracking after complete token loss under restricted identities remain unverified. Next planned work: bounded reusable native aura container pool; preserve current selection and timer behavior.
