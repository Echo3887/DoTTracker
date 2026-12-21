# v0.3.0-alpha runtime test

11/12 checks passed (user report).

Passed: load, single target, multidot, pet target, pet target switching, duplicate prevention, correct DoT assignment, registry retention without token, reacquisition, reachable dead enemy removal, combat-end cleanup.

Failed: enemies with alternative UnitTokens remain visible.

First log confirms same public GUID across target -> unreachable -> pettarget -> unreachable -> target -> pettarget, followed by empty registry. Second log confirms two distinct GUIDs retained when both unreachable, then assigned to target/pettarget and swapped, followed by empty registry.

Remaining issue: determine which alternate source fails and whether registry resolves it while display hides it. Planned v0.3.1 dynamic aura container assignment. No estimated timers or raid validation yet.
