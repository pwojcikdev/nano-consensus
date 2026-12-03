# Scenarios and results

Every scenario of the [Nano consensus model](README.md), with how each check of `checks.txt` and `checks-slow.txt` came out and what the random runs of `simulations.txt` measured. Rule numbers refer to [What is modelled](README.md#what-is-modelled) and property names to [Properties](README.md#properties); [FINDINGS.md](FINDINGS.md) says what the results show. Scenarios are grouped by theme, in the order of `checks.txt`.

Weights are out of 100 and delta is 67 unless a scenario moves it. "States" counts the distinct states TLC explored. A check that holds explores them all, so its count is exact; one that finds a violation stops at the first, and which comes first depends on how the workers' searches interleave, so its count changes from run to run. The counts below come from one run of `checks.txt` on 64 workers with TLA+ revision `faafd17`. A violated probe is a result, not a failed check: `checks.txt` records the outcome each check is expected to have, and every check below has it.

## Baseline

### No forks: `MC_Baseline`

A send, its receive and a change of representative move weight between three voters (40, 30, 30) while the three blocks are confirmed. Every owner is honest.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `baseline-safety` | The properties that must hold | hold | 98,875 |
| `baseline-no-dead-end` | `NoDeadEnd` | holds | 98,875 |
| `baseline-live` | `EventuallySettled` | holds | 98,875 |
| `baseline-restart` | `NoDeadEnd`, with one node restart | holds | 1,583,508 |
| `baseline-restart-live` | `EventuallySettled`, with one node restart | holds | 1,583,508 |
| `baseline-dropped` | `NoDeadEnd`, with one election timeout and one backlog rollback | holds | 2,557,377 |

## Forks between honest voters

### A fork between two voters: `MC_Observer`

One account signs two blocks at a root. Two voters of 60 and 40 hold the weight; a third node only follows.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `observer-safety` | `NoFinalVoteSplit` | holds | 6,609 |
| `observer-no-dead-end` | `NoDeadEnd` | holds | 6,609 |
| `observer-live` | `EventuallySettled` | holds | 6,609 |
| `observer-restart` | `NoDeadEnd`, with one restart, election timeout and cache eviction | holds | 1,642,759 |
| `observer-restart-live` | `EventuallySettled`, with the same | holds | 1,642,759 |
| `observer-rollback` | `NoDeadEnd`, with one election timeout and one backlog rollback | violated | 246,576 |
| `observer-all-faults` | The properties that must hold, with one restart, election timeout, cache eviction and backlog rollback | hold | 10,334,731 |

### Blocks built on a fork: `MC_Successors`

The same two voters. The account signs one more block on top of each of its two blocks, and elections also start on blocks whose dependencies are not cemented.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `successors-safety` | The properties that must hold | hold | 1,665 |
| `successors-no-dead-end` | `NoDeadEnd` | holds | 1,665 |
| `successors-live` | `EventuallySettled` | holds | 1,665 |
| `successors-rollback` | The properties that must hold, with one election timeout and one backlog rollback | hold | 52,114 |

### A fork between three voters: `MC_Fork`

One account signs two blocks at a root. Three honest voters (34, 33, 33) stay online.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `fork-safety` | The properties that must hold | hold | 118,646 |
| `fork-safety-deeper` | The same with four non-final votes per voter instead of two | hold | 288,490 |
| `fork-safety-rollback` \* | The same with one election timeout and one backlog rollback | hold | 7,176,993 |
| `fork-split` | `NoFinalVoteSplit` | violated | 20,707 |
| `fork-hopeless` | `EveryRootWinnable` | violated | 59,727 |
| `fork-dead-end` | `NoDeadEnd` | violated | 93,163 |
| `fork-live` | `EventuallySettled` | violated | 235,543 |
| `fork-blocked-final` | `FinalQuorumConfirms` | violated | 8,088 |

\* in `checks-slow.txt`

### A fork between four voters: `MC_FourVoters`

The same fork between four honest voters of 25 each, so that quorum takes three of them.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `four-voters-split` | `NoFinalVoteSplit` | violated | 88,437 |
| `four-voters-hopeless` | `EveryRootWinnable` | violated | 2,363,645 |

## After a final vote split

### After a split: `MC_Bound`

Starts where a representative of weight k has its final vote on record for block B, a second one holding 90 - k has its final vote for block A, and a third one holding 10 has not voted. Every ledger holds A and every node knows both blocks.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `bound-16-settles` | `NoDeadEnd`, k = 16 | holds | 532 |
| `bound-30-dead-end` | `NoDeadEnd`, k = 30 | violated | 868 |
| `bound-30-ordering` | No node ever cements at the root, k = 30 | violated | 362 |
| `bound-35-stuck` | No node ever cements at the root, k = 35, with restarts, election timeouts and cache evictions | holds | 111,975 |

### After a split, weight moves: `MC_BoundMove`

Starts like `MC_Bound` with two voters: one holding 35 has its final vote on record for block B, the other holding 65 for block A. An honest account then moves part of that weight to another representative with a change block.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `bound-away-19-settles` | `NoDeadEnd`, 19 of the 35 move to the other voter | holds | 1,136 |
| `bound-away-18-dead-end` | `NoDeadEnd`, 18 move | violated | 1,136 |
| `bound-away-2-ordering` | No node ever cements at the root, 2 move | violated | 175 |
| `bound-away-1-stuck` | The same, 1 moves | holds | 625 |
| `bound-away-rollback` | `NoDeadEnd`, 20 move, with one election timeout and one backlog rollback | holds | 40,412 |
| `bound-gone-stuck` | No node ever cements at the root, all 35 move to a representative that never votes | holds | 375 |
| `bound-toward-1` | `NoDeadEnd`, 16 bound and 1 more moves to it | violated | 782 |
| `bound-toward-18` | No dead end with the root cemented at one node only, 16 bound and 18 more move to it | violated | 812 |
| `bound-three-20-settles` | `NoDeadEnd`, with the third voter of `MC_Bound`, 20 of the 35 move | holds | 1,195,764 |
| `bound-three-18-dead-end` | The same, 18 move | violated | 552,410 |

### A split, then offline weight returns: `MC_Returning`

Starts like `MC_Bound`: a representative of weight k has its final vote on record for block B and a second one holding 85 - k for block A. A third one holding 15 was offline and comes back. The two running nodes had stopped counting it as online, so their delta is 56, 67% of the 85 they see.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `returning-16-settles` | `NoDeadEnd`, k = 16 | holds | 89,296 |
| `returning-16-live` | `EventuallySettled`, k = 16 | holds | 89,296 |
| `returning-30-dead-end` | `NoDeadEnd`, k = 30 | violated | 73,216 |
| `returning-30-ordering` | No node ever cements at the root, k = 30 | violated | 3,048 |
| `returning-35-stuck` | No node ever cements at the root, k = 35 | holds | 48,425 |
| `returning-35-fixed` | The same with online weight tracking off, so that delta stays at 56 | violated | 815 |

## Byzantine representatives

### A byzantine representative: `MC_Byzantine`

One account signs two blocks at a root. Two honest voters share the weight the byzantine representative does not hold.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `byzantine-33-safety` | The properties that must hold, byzantine weight 33 | hold | 17,030 |
| `byzantine-34-agreement` | The same, byzantine weight 34 | `Agreement` violated | 8,030 |
| `byzantine-20-dead-end` | `NoDeadEnd`, byzantine weight 20 | violated | 2,591 |
| `byzantine-20-no-fork` | `NoDeadEnd`, byzantine weight 20, a single block at the root | holds | 164 |
| `byzantine-2-split` | `NoFinalVoteSplit`, byzantine weight 2 | violated | 6,394 |

In the checks below the nodes track the online weight with a minimum of 60, and their trended weight starts at the honest weight alone: the byzantine representative has been away long enough to drop out of it. It shows up and falls silent as it likes.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `byzantine-33-absent` | The properties that must hold, byzantine weight 33 | hold | 98,744 |
| `byzantine-33-expiring` | The same with one election timeout | hold | 1,144,088 |
| `byzantine-14-absent` | The same, byzantine weight 14 | hold | 61,984 |
| `byzantine-14-stale` | The same, byzantine weight 14, without rule 9 | `Agreement` violated | 94,131 |
| `byzantine-13-stale` | The same, byzantine weight 13, without rule 9 | hold | 165,424 |

### A byzantine representative next to three voters: `MC_ByzantineThree`

The same fork with three honest voters. With the byzantine representative at 33% they hold 34%, 16.5% and 16.5%, so the heaviest one confirms with the byzantine weight alone and the two lighter ones cannot. Balances are in half percents, which puts delta at 134 of 200.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `byzantine-three-34` | The properties that must hold, byzantine weight 34% | `Agreement` violated | 1,897,134 |

## Online weight and the quorum delta

### A partition: `MC_Partition`

One account signs two blocks at a root while two voters of 50 each may lose sight of each other. Nodes track the online weight and derive delta from it.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `partition-history` | The properties that must hold, minimum 60, trended weight 100 | hold | 1,492 |
| `partition-no-history` | The same, minimum 60, no trended weight | `Agreement` violated | 8,471 |
| `partition-high-minimum` | The same, minimum 77, no trended weight | hold | 5,968 |
| `partition-low-minimum` | The same, minimum 50, trended weight 100 | `Agreement` violated | 9,949 |

### Weight that never votes: `MC_Offline`

No forks. 40 of the weight is delegated to a representative that never votes; the trended weight still counts it.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `offline-recovers` | `NoDeadEnd`, minimum 50 | holds | 89 |
| `offline-live` | `EventuallySettled`, minimum 50 | holds | 89 |
| `offline-halts` | `NoDeadEnd`, minimum 70 | violated | 15 |

### An amount in transit: `MC_Pending`

No forks, every owner honest. An account under the first voter sends its whole balance to an account under the second voter, and the two voters share the rest. Between the send and its receive the amount counts for no representative.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `pending-33-settles` | `NoDeadEnd`, 33 sent | holds | 67 |
| `pending-33-live` | `EventuallySettled`, 33 sent | holds | 67 |
| `pending-34-halts` | `NoDeadEnd`, 34 sent | violated | 15 |
| `pending-34-careless` | `NoDeadEnd`, 34 sent, the receiver does not wait for the send to be cemented | holds | 395 |
| `pending-34-trend` | `NoDeadEnd`, 34 sent, online weight tracked, minimum 50 | holds | 262 |
| `pending-34-floor` | The same, minimum 70 | violated | 15 |
| `pending-fork-33-safety` | The properties that must hold next to a fork of another account, 33 sent and received early | hold | 217,985 |
| `pending-fork-34-early` | The same, 34 sent and received early | `Agreement` violated | 10,428 |
| `pending-fork-34-honest` | The same, 34 sent, the receiver waits | hold | 20,639 |

## Moving weight

### Weight moving during a fork: `MC_Redelegation`

One account signs two blocks at a root while the honest owner of another account moves its balance to another representative with a change block. Unless a check says otherwise, two voters hold 34 and 33 of their own and 33 move from the first to the second.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `redelegation-33-safety` | The properties that must hold, 33 moving | hold | 42,313 |
| `redelegation-34` | The same, 34 moving between voters of 33 each | `Agreement` violated | 4,751 |
| `redelegation-rollback` | The same as the first, with one election timeout and one backlog rollback | hold | 1,759,155 |
| `redelegation-33-split` | `NoFinalVoteSplit`, 33 moving | violated | 14,544 |
| `redelegation-33-stuck` | `NoDeadEnd`, 33 moving | violated | 32,853 |
| `redelegation-33-lone` | No dead end with the root cemented at one node only, 33 moving | violated | 33,308 |
| `redelegation-9-no-split` | `NoFinalVoteSplit`, voters of 60 and 40, 9 of the 60 moving | holds | 8,025 |
| `redelegation-9-live` | `EventuallySettled`, the same | holds | 8,025 |
| `redelegation-10-split` | `NoFinalVoteSplit`, voters of 60 and 40, 10 of the 60 moving | violated | 5,946 |
| `redelegation-1-split` | `NoFinalVoteSplit`, voters of 51 and 49, 1 of the 51 moving | violated | 5,921 |

Without the fork, the balance leaves for a representative that never votes:

| Check | Asks | Outcome | States |
|---|---|---|---|
| `leaving-33-settles` | `NoDeadEnd`, 33 leaving | holds | 25 |
| `leaving-34-halts` | `NoDeadEnd`, 34 leaving | violated | 15 |
| `leaving-34-trend` | The same, online weight tracked, minimum 50 | holds | 75 |
| `leaving-34-floor` | The same, minimum 70 | violated | 15 |
| `leaving-34-undone` | `NoDeadEnd`, 34 leaving, and the owner signs a second change block that names a voter | holds | 395 |

With the fork, the balance arrives from a representative that never votes. The voters hold 31 and 14, and the trended weight is their sum, 45:

| Check | Asks | Outcome | States |
|---|---|---|---|
| `arriving-35-static` | The properties that must hold, 35 arriving at the second voter, delta fixed at 30 | `Agreement` violated | 3,530 |
| `arriving-35-dynamic` | The same, online weight tracked, minimum 40 | hold | 157,814 |
| `arriving-35-unseen` | The same, and a node may lose sight of a running voter | `Agreement` violated | 30,980 |
| `arriving-55-dynamic` | The same as the second, 55 arriving | `Agreement` violated | 5,413 |

### A fork that carries the balance: `MC_WeightedFork`

One account signs two change blocks at a root, each naming a different voter, and holds a balance. A node counts that balance for the voter the block in its ledger names. Two voters, unless a check adds a third, honest or byzantine.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `weighted-33-safety` | The properties that must hold; voters of 34 and 33, the account holds 33 | hold | 594 |
| `weighted-34-agreement` | The same; voters of 33 and 33, the account holds 34 | `Agreement` violated | 456 |
| `weighted-three-safety` | The same; voters of 17, 33 and 17, the account holds 33 | hold | 295,746 |
| `weighted-three-34` | The same; voters of 17, 33 and 16, the account holds 34 | `Agreement` violated | 18,846 |
| `weighted-5-settles` | `NoDeadEnd`; voters of 55 and 40, the account holds 5 | holds | 321 |
| `weighted-5-live` | `EventuallySettled`, the same | holds | 321 |
| `weighted-20-frozen` | A dead end comes only after a final vote; voters of 40 and 40, the account holds 20 | violated | 319 |
| `weighted-three-frozen` | The same; voters of 45, 25 and 20, the account holds 10 | violated | 36,117 |
| `weighted-20-split` | `NoFinalVoteSplit`; voters of 40 and 40, the account holds 20 | violated | 475 |
| `weighted-byz-17-16` | The properties that must hold; byzantine weight 17, the account holds 16 | hold | 15,389 |
| `weighted-byz-17-17` | The same; byzantine weight 17, the account holds 17 | `Agreement` violated | 5,042 |
| `weighted-byz-32-1` | The same; byzantine weight 32, the account holds 1 | hold | 13,511 |
| `weighted-byz-33-1` | The same; byzantine weight 33, the account holds 1 | `Agreement` violated | 4,988 |

## Dependencies between accounts

### Around a send that cannot be confirmed: `MC_Dependencies`

Starts with the two voters' final votes on record for different sends of one account. The destination of one send receives it before it is cemented; an unrelated honest account changes its representative.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `dependencies-safety` | The properties that must hold | hold | 2,000 |
| `dependencies-honest` | `HonestNeverStuck` | holds | 2,000 |
| `dependencies-careless` | The receive is decided at every node | violated | 2,000 |

### A forked send and its receive: `MC_ForkedSend`

Starts from nothing. One account signs two sends at a root, to different accounts, and the destination of one receives it as soon as it is released. Three honest voters (34, 33, 33) stay online. The balance sent carries no voting weight, and elections also start on blocks whose dependencies are not cemented.

| Check | Asks | Outcome | States |
|---|---|---|---|
| `forked-send-safety` | The properties that must hold | hold | 1,329,382 |
| `forked-send-receive` | The receive is decided at every node | violated | 546,456 |

## Random runs of a fork: `MC_Weights`

One account releases two blocks at a root at the same moment. Up to twenty honest voters stay online, and each line of `simulations.txt` sets how the weight splits between them. Twelve nodes take part unless a line says otherwise, weightless ones included, so the lines differ in the weights alone. Weights are in thousandths and delta is 670.

`simulate.sh` walks random runs of each line: at every state it picks one of the possible steps, each with the same chance, and a run ends where no step is left. A run counts as stuck when some node has not cemented a block by then. The second column of results makes a node's own steps (voting, issuing a final vote, re-tallying) five times as likely as the delivery of a block or a vote, so that nodes act on less of what the others sent.

| Line | Weights, in % | Voters to reach delta | Stuck | Stuck, own steps 5x likelier |
|---|---|---|---|---|
| `equal-3` | 34, 33, 33 | 2 | 0.864% (0.728-1.025) | 1.961% (1.707-2.251) |
| `equal-4` | four of 25 | 3 | 1.489% (1.308-1.696) | 2.936% (2.623-3.284) |
| `equal-6` | six of 16.7 | 5 | 0.106% (0.065-0.173) | 0.458% (0.343-0.610) |
| `equal-12` | twelve of 8.3 | 9 | 0.000% (0.000-0.026) | 0.050% (0.021-0.116) |
| `large-34` | 34 and eleven of 6 | 7 | 0.000% (0.000-0.026) | 0.010% (0.002-0.056) |
| `large-20` | 20 and eleven of 7.3 | 8 | 0.007% (0.001-0.038) | 0.040% (0.015-0.102) |
| `large-17` | 17 and eleven of 7.5 | 8 | 0.013% (0.004-0.048) | 0.080% (0.040-0.157) |
| `large-16` | 16 and eleven of 7.6 | 8 | 0.000% (0.000-0.026) | 0.020% (0.005-0.073) |
| `large-34-33` | 34, 33 and ten of 3.3 | 2 | 0.512% (0.410-0.639) | 1.423% (1.209-1.674) |
| `skewed` | 25, 18, 13, 10, 8, 7, 6, 5, 3.5, 2.5, 1.5, 0.5 | 5 | 0.066% (0.036-0.122) | 0.289% (0.201-0.414) |
| `capped-16` | six of 16 and six of 0.7 | 5 | 0.007% (0.001-0.038) | 0.199% (0.129-0.307) |
| `only-3` | 34, 33, 33, three nodes | 2 | 0.798% (0.668-0.953) | not run |
| `only-4` | four of 25, four nodes | 3 | 1.543% (1.358-1.752) | not run |
| `only-6` | six of 16.7, six nodes | 5 | 0.133% (0.086-0.205) | not run |
| `twenty-3` | 34, 33, 33, twenty nodes | 2 | 0.731% (0.607-0.881) | not run |
| `twenty-equal` | twenty of 5, twenty nodes | 14 | 0.000% (0.000-0.026) | not run |
| `twenty-skewed` | 20, 15, 11, 9, 7.5, 6, 5, 4.5, 4, 3.5, 3, 2.5, 2, 1.8, 1.5, 1.2, 1, 0.7, 0.5, 0.3, twenty nodes | 6 | 0.007% (0.001-0.038) | not run |

"Voters to reach delta" is the smallest number of voters whose weights add up to 67%. The first column of results is `RUNS=15000 ./simulate.sh` (15,040 runs per line), the second `RUNS=10000 ./simulate.sh Boost=5` over the twelve-node lines (10,048 runs per line), both with the default seed on 64 workers. The ranges are 95% intervals.

No run had two nodes cement different blocks or a voter issue two final votes at a root.

Then the rules the node does not have, `FinalHold` first. Each cell is the share of stuck runs with its 95% interval; the last two columns make a node's own steps 20 times as likely as a delivery.

| `FinalHold` | `only-3` | `only-4` | `only-3`, own steps 20x | `only-4`, own steps 20x |
|---|---|---|---|---|
| 0, the node | 0.726% (0.636-0.829) | 1.489% (1.358-1.633) | 2.169% (1.924-2.445) | 3.075% (2.781-3.399) |
| 1 | 0.167% (0.126-0.220) | 0.380% (0.316-0.456) | not run | not run |
| 2 | 0.053% (0.033-0.087) | 0.150% (0.112-0.201) | 2.053% (1.814-2.322) | 3.191% (2.892-3.521) |
| 4 | 0.007% (0.002-0.024) | 0.010% (0.003-0.029) | not run | not run |
| 8 | 0.000% (0.000-0.013) | 0.000% (0.000-0.013) | 1.363% (1.171-1.586) | 2.402% (2.143-2.691) |
| 16 | not run | not run | 1.006% (0.842-1.200) | 1.438% (1.240-1.667) |

The first two columns are `RUNS=30000 ./simulate.sh only-3 FinalHold=<n>` and the same for `only-4` (30,016 runs per cell), the last two `RUNS=12000 ./simulate.sh only-3 Boost=20 FinalHold=<n>` and the same for `only-4` (12,032 runs). On twelve nodes with own steps five times as likely, `equal-4` goes from 2.936% without a hold (the table above) to 1.479% (1.204-1.817) at 4 and 0.100% (0.046-0.217) at 16 (`RUNS=6000 ./simulate.sh equal-4 Boost=5 FinalHold=<n>`, 6,016 runs).

Then `StickyVote`, with `MaxTs=9` so that voters have votes left after restarts. `Lifetime` makes the restart of an election that many times rarer than the delivery of a vote.

| `Lifetime`, `FinalHold` | `only-3` | `only-4` | `only-3`, own steps 20x | `only-4`, own steps 20x |
|---|---|---|---|---|
| 5, 0 | 0.223% (0.176-0.283) | 0.473% (0.402-0.557) | not run | not run |
| 20, 0 | 0.040% (0.023-0.070) | 0.070% (0.046-0.107) | 0.017% (0.005-0.061) | 0.058% (0.028-0.120) |
| 100, 0 | 0.003% (0.001-0.019) | 0.007% (0.002-0.024) | 0.000% (0.000-0.064) | 0.000% (0.000-0.064) |
| 100, 2 | 0.000% (0.000-0.013) | 0.000% (0.000-0.013) | not run | not run |

The first two columns are `RUNS=30000 ./simulate.sh only-3 StickyVote=TRUE MaxTs=9 Lifetime=<l> FinalHold=<n>` and the same for `only-4` (30,016 runs), the last two `RUNS=12000 ./simulate.sh only-3 Boost=20 StickyVote=TRUE MaxTs=9 Lifetime=20` (12,032 runs) and `RUNS=6000` with `Lifetime=100` (6,016 runs). With twelve nodes and own steps five times as likely, `equal-4` ends stuck in 0.050% (0.017-0.147) of the runs at `Lifetime=20`, and in 0.033% (0.009-0.121) with `FinalHold=4` as well (`RUNS=6000 ./simulate.sh equal-4 Boost=5 StickyVote=TRUE MaxTs=9 Lifetime=20`, 6,016 runs). Under `StickyVote` a voter changes its vote only at a restart: 75% to 77% of the `only-3` runs and 88% to 89% of the `only-4` runs settled after one.

All of these ran with the default seed on 64 workers, and no run broke `Agreement` or `FinalVotesUnique`.

## Slow checks: `checks-slow.txt`

These take longer than anything in `checks.txt`. `fork-safety-rollback` above is one of them and has run to completion; the others have not, so their outcomes in the list are expectations, and a check joins the tables above once a run of it finishes. Each was stopped where the last column says, without a violation by then.

| Check | Asks | Stopped at |
|---|---|---|
| `fork-rollback-deeper` | The properties that must hold for `MC_Fork` with one election timeout, one backlog rollback and four non-final votes per voter instead of two | 5.8 million states, 10 minutes |
| `fork-safety-restart` | The properties that must hold for `MC_Fork` with one restart, election timeout and cache eviction | 8.4 million states, 10 minutes |
| `four-voters-safety` | The properties that must hold for `MC_FourVoters` | 19.5 million states, 50 minutes |
| `second-fork-safety` | The properties that must hold for `MC_SecondFork`: the account of `MC_Fork` signs two more blocks on top of the first of its two. Three honest voters (34, 33, 33) stay online, and the second pair has its elections at a node once that node has cemented the block under it. | 5.7 million states, 10 minutes |
| `byzantine-three-safety` | The properties that must hold for `MC_ByzantineThree` with the byzantine representative at 33% | 4.7 million states, 10 minutes |
