# v0.3.0-alpha runtime test

8/12 checks marked OK by user; 4 pending.

Passed: load, single target, multidot, pet target, registry retention without token, reacquisition, reachable dead enemy removal, combat-end cleanup.

Pending: pet target switching, duplicate display, incorrect DoT assignment, alternate-token visibility.

User log confirms same public GUID across target -> unreachable -> pettarget -> unreachable -> target -> pettarget, followed by empty registry after combat. Only one GUID in supplied log; multi-enemy identity isolation not independently demonstrated by log.

No estimated timers yet. No raid validation.
