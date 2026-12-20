# Client test: 0.1.5-alpha

WoW Forever 1.60.1 build 71542, interface 16001.
User confirmed on 2026-12-20 that all timers now work after the ID-keyed candidate filter and frame template corrections. Earlier tests confirmed slash commands and combat-gated display. Direct aura access fails under secret restrictions with ForceTaint_Strong; native rendering works. Individual causal contribution of the two changes was not isolated.

Pending: multiple enemies, focus/target switching, duplicate handling, nameplates disabled, boss tokens, raid restrictions, refresh and expiration behavior. No claim of full spell catalog validation.

## Multi-target follow-up
User confirms multi-dot tracking works and additional enemy bars are created when applying DoTs to multiple enemies. Independent expiration, duplicate handling, focus and nameplate loss remain unverified.

## Nameplates disabled
User reports that only the currently targeted enemy is tracked with nameplates disabled. Focus and boss tokens remain untested. Native tracking of enemies without a reachable unit token is not established; estimated fallback requires permitted unambiguous cast/target association and must not bypass secret restrictions.

## Focus without nameplates
User confirms focus tracking works in the nameplates-disabled test. Raid-specific availability and restrictions remain unverified.
