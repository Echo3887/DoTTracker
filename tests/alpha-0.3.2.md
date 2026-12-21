# v0.3.2-alpha – in-game tests

12 passed, 0 failed, 0 pending. User-reported results, nameplates-disabled test workflow.

| Test | Result |
|---|---|
| Loads without Lua errors | PASS |
| Native display unchanged | PASS |
| Enemy remains visible after complete target loss | PASS |
| Estimated timers orange and marked ~ | PASS |
| Curse of Elements five-minute duration | PASS |
| Multiple stored enemies displayed separately | PASS |
| Reacquisition restores native display | PASS |
| Refresh updates internal timer | PASS |
| Expired timers removed | PASS |
| No duplicate enemies | PASS |
| All enemies disappear after combat | PASS |
| Layout and colors preserved | PASS |

User observation: dead enemies without an accessible unit token remain displayed until death is recognized through mouseover or target, estimated timers expire, or combat ends. This is a known limitation, not a failed test. Native resynchronization of stored estimates remains future work; switching to native display does not establish that the internal estimate is corrected.
