# Nano consensus model

A TLA+ model of how Nano nodes confirm blocks through representative votes, with scenarios the TLC model checker explores exhaustively. It mirrors the node at [`c3793c96c3`](https://github.com/nanocurrency/nano-node/tree/c3793c96c3c69dac0d884d144e52697c9918cb0f), the head of the v29 development line; names such as `election::confirm_if_quorum` refer to the `nano::` classes and functions of that tree.

Each scenario puts a small network through every ordering and delay of messages and asks two questions. Can two nodes cement different blocks at the same root? Can a released block stay undecided forever, and if so, what gets it out?

The short answer: under the node's rules no scenario reaches two nodes with different cemented blocks at a root while byzantine weight plus weight that changes representative during a contested root stays below 34 of 100, and nodes keep their trended weight. A forked root, however, can stay undecided forever with every representative honest and online, and this gets rarer the more voters a quorum takes. Where enough weight votes, unforked roots always settle, and so do chains that do not build on another account's unconfirmed block. A send or representative change that takes more than a third of the weight out of the vote halts all confirmation until that weight returns. [FINDINGS.md](FINDINGS.md) has the details.

## Layout

| File | Content |
|---|---|
| `spec/NanoConsensus.tla` | The model: state, steps, properties |
| `spec/MC_*.tla`, `spec/MC_*.cfg` | One scenario each: accounts, blocks, weights, representatives, bounds |
| `checks.txt` | The checks: scenario, property, expected outcome |
| `checks-slow.txt` | Checks that take longer, for a dedicated runner |
| `check.sh` | Runs checks with TLC and compares outcomes with expectations, locally or in Docker on another machine |
| `simulations.txt` | Weight distributions for random runs |
| `simulate.sh` | Walks random runs of those with TLC and counts how they end, locally or on another machine |
| `common.sh` | What the two scripts share |
| `Dockerfile` | The image runs on another machine use |
| `SCENARIOS.md` | Every scenario with the outcome and state count of each check, and the rates of the random runs |
| `FINDINGS.md` | What the checks and random runs show |
| `AGENTS.md` | Notes for coding agents; `CLAUDE.md` imports it |

## Running

The scripts need bash, curl and Java 11 or later. On first use they fetch `tla2tools.jar` from the TLA+ 1.8.0 release line into `.tlc/`; the latest stable release, 1.7.4, lacks options they pass. The check results in `SCENARIOS.md` come from TLA+ revision `faafd17` (2026-12-01), the rates of the random runs from revision `1138302` (2026-11-26).

```bash
./check.sh                           # every check in checks.txt
./check.sh fork                      # the checks whose id contains "fork"
./check.sh -t fork-split             # also print the trace TLC found
CHECKS=checks-slow.txt ./check.sh    # the slow list
```

`JAVA`, `TLA2TOOLS`, `WORKERS`, `HEAP` and `LIMIT` select the Java binary, the tools jar, the worker threads, the heap size and a time limit per check. TLC is memory bound, so `HEAP` is worth setting. Logs and generated configurations land in `.tlc/`. On 14 threads no check in `checks.txt` takes more than about a quarter of an hour and the whole list about an hour and a half; anything longer lives in `checks-slow.txt`.

`CHECKPOINT` sets the minutes between TLC checkpoints (30 by default). `RESUME=1` skips the checks an interrupted run of the same list finished and continues the one it was in from its last checkpoint.

Each scenario's own configuration in `spec/` also runs as is in the TLA+ Toolbox or the VS Code extension, checking the properties that must hold. `checks.txt` derives every other check from it by replacing constants and adding one property.

### On another machine

With `REMOTE` naming a Docker context, `check.sh` runs in a container on that machine, against this checkout as it is on disk, uncommitted changes included:

```bash
docker context create tlc-runner --docker host=ssh://user@build-host    # once
REMOTE=tlc-runner ./check.sh fork
REMOTE=tlc-runner CHECKPOINT=30 CHECKS=checks-slow.txt ./check.sh
REMOTE=tlc-runner ./check.sh --fetch <run>
```

Output streams back as it comes, logs land in `.tlc/`, and the exit status is the remote run's. The first run builds the image on that machine around the local `tla2tools.jar`, so both machines run the same TLC; a new jar or `Dockerfile` gets a new image.

Without `CHECKPOINT`, TLC keeps its states in memory, Ctrl-C stops the run, and the container goes once the run is collected, or by itself an hour after the run ends. With `CHECKPOINT`, the states are on disk, the container restarts with the machine and resumes, and Ctrl-C only stops following it; `--fetch` follows it again and collects it once it ends.

`REMOTE_MEMORY` caps the container's memory (no cap by default) and `REMOTE_CPUS` pins it to some CPUs. The container runs at a low CPU share, so it yields to other work on that machine, and without `HEAP` TLC takes half of the memory the container gets. Containers and images carry the label `nano-tla`, so `docker --context <context> ps -a --filter label=nano-tla` lists leftovers.

### Random runs

Checks say whether something can happen; `simulate.sh` says how often it does. It has TLC walk random runs of each line of `simulations.txt`, each run reporting how it ended, and prints the share of every outcome:

```bash
./simulate.sh                          # every line of simulations.txt
./simulate.sh large                    # the lines whose id contains "large"
./simulate.sh large Boost=5            # with a constant replaced in every line
./simulate.sh only-4 FinalHold=8       # with one of the rules the node does not have
REMOTE=tlc-runner ./simulate.sh        # on another machine, as check.sh does
```

`RUNS` sets the random runs per line (10000 by default) and `SEED` the seed; the same seed repeats the same runs. Logs and generated configurations land in `.tlc/sim/`. [Random runs of a fork](SCENARIOS.md#random-runs-of-a-fork-mc_weights) has the results.

## What is modelled

Every node keeps a ledger and a set of cemented blocks. Blocks with the same account and previous block share a root and are forks of each other; a ledger holds at most one block per root, together with everything that block depends on. The network is two sets that only grow, released blocks and votes, and a node may receive any element at any time, in any order, any number of times. That covers delay, loss with retransmission, the vote cache, rebroadcasting and solicited replies.

Confirmation follows these rules of the node:

1. Representative weights follow every block in a node's ledger, cemented or not, so two nodes can weigh the same representative differently.
2. An election holds the ledger block of its root and the forks the node knows. Per representative it keeps the latest vote, ordered by timestamp, then by block hash; a final vote outranks every other vote. A vote for a block the election does not hold never reaches it.
3. A tally weighs the recorded votes with the node's own weights. Once they add up to the node's quorum delta, the winner moves to the heaviest voted block, ties going to the higher hash.
4. An election has quorum when its winner leads every other voted block by the full delta, and final quorum when the final votes for the winner add up to delta.
5. A voter votes for its election's winner once that block is in its ledger and everything it depends on is cemented. The vote is non-final until the election has quorum. At quorum the voter asks for a final vote, granted unless a final vote for another block of the root is on record. The record is never removed, and from then on the voter answers every request to vote at that root with the recorded final vote.
6. Asked about a block, a voter answers with a final vote only: the one on record for the root, or one for the block it has cemented there.
7. An election confirms its winner when it has quorum and final quorum at once. The node then cements the winner and everything it depends on.
8. The quorum delta is 67% of the largest of three weights: the online weight the node observes, its trended online weight and the configured minimum.
9. A representative counts towards the online weight from the moment one of its votes reaches an election of the node, or it answers a probe, until the node has not heard from it for ten minutes. An election ends within five minutes, so no election holds the vote of a representative its node has stopped counting.

| Model | Node | What it does |
|---|---|---|
| `ReceiveBlock` | `block_processor::process_one`, `ledger_processor`, `active_elections::handle_fork`, `fork_cache` | A released block reaches a node. If it extends the ledger it goes in, and an election starts at once when the block is eligible; if its root is taken, it goes to the fork cache and joins a running election there. |
| `Started`, `StartElection`, `Activatable` | `active_elections::insert`, `scheduler::priority::activate`, `scheduler::hinted`, `scheduler::optimistic` | `Started` is a new election on the ledger block with the cached forks of its root and an empty ballot. `StartElection` starts one later for an uncemented ledger block, after an expiry or once it became eligible. `Activatable` is when a scheduler does so: dependencies cemented, final votes cached for the block adding up to delta, or, with `Optimistic`, the block heads its account. |
| `ReceiveVote`, `Supersedes` | `vote_router::vote`, `election::vote`, `election_ballot::vote` | A vote reaches a running election that holds its block. It replaces the representative's earlier vote only if newer: a higher timestamp, or the same timestamp and a higher hash. With `DynamicQuorum` the representative counts as online from then on. The election then reacts. |
| `TallyOf` | `election_ballot::evaluate` | Weighs a ballot with the node's ledger weights. Once the votes add up to delta the winner moves to the heaviest block, ties going to the higher hash. Reports quorum (the winner leads every other block by delta) and final quorum (final votes for the winner add up to delta). |
| `React` | `election::confirm_if_quorum`, `election::evaluate_locked`, `block_processor::force`, `block_processor::rollback_competitor`, `ledger::rollback`, `cementing_set::run_batch`, `ledger::cement`, `active_elections::block_cemented` | What an election does after a tally: takes the new winner; puts it in the ledger once it can take the root's place, rolling back the block there and everything built on it, never a cemented block; cements a decided winner with all it depends on and ends their elections; at quorum, a voter with no final vote on record for the root queues a request for one, replacing any queued for the root. |
| `Reevaluate` | `election::tick`, `election::broadcast_vote_locked` | Tallies an election again without a new vote, which matters once weights, delta or the ledger moved under it. |
| `VoteNormal` | `vote_generator::process_normal`, `voting_policy::vote` | A voter casts a non-final vote for its election's winner while the election lacks quorum (or a what-if keeps it on the normal path), the winner is in its ledger with its dependencies cemented, no final vote of the voter is on record for the root, and its last vote, if any, was for another block. Timestamps count up from one to `MaxTs`. The vote also enters the voter's own election. |
| `ProcessFinal` | `vote_generator::process_final`, `voting_policy::vote_final`, the final vote store | Handles a queued request: if the block is in the ledger with its dependencies cemented and the root has no final vote on record for another block, records the final vote for good and broadcasts it, into the voter's own election too when that holds the block; otherwise drops the request. |
| `ReplyFinal` | `vote_replier::process`, `voting_policy::reply_final` | A voter asked about a block it has cemented answers with a final vote for it. With a final vote already on record for the root, that recorded vote is the answer and is out already. |
| `Weight` | `ledger::weight` | A representative's weight in one ledger: the balances of the accounts whose latest block there, cemented or not, names it, plus those of accounts without modelled blocks that start out delegated to it. |
| `DeltaOf`, `Observe`, `Trim`, `Sample` | `online_reps::delta`, `online_reps::observe`, `online_reps::trim` and its wait against `election::time_to_live`, `online_reps::sample`, `rep_crawler` | `DeltaOf` is `QuorumPercent` of the largest of the online weight, the trended weight and `MinOnline`. With `DynamicQuorum`, `Observe` adds a running voter or a byzantine representative to the online set, as answering a probe does. `Trim` drops one: a stopped voter, a running one with `TrimLive`, a byzantine one at will, but never while a running election of the node holds its vote unless `StaleVotes`. `Sample` moves the trended weight to the online weight when that is at least `MinOnline`. |
| `Expire` | The time to live in `election::tick`, `scheduler::bucket::cancel_lowest_election` | A running election ends and loses its ballot, as on a timeout or a cancellation for capacity. Spends from the fault budget. |
| `EvictFork` | `fork_cache::put` | A block drops out of the fork cache. Spends from the fault budget. |
| `Rollback` | `bounded_backlog::perform_rollbacks` | The backlog rolls back an uncemented block whose root has no election, with everything built on it, and ends the elections of those blocks. Spends from the fault budget. |
| `Crash`, `Recover` | A node restart | `Crash` stops a node: the ledger, the cemented blocks, the final votes and the trended weight are stored; elections, the fork cache, queued final vote requests and the online set are lost. Spends from the fault budget. `Recover` starts it again. |
| `Hold`, `Restart` | None | What-ifs, off by default. `Hold` counts one of the voter's own steps while its winner keeps leading by delta (`FinalHold`). `Restart` starts an undecided election again from the block its tally favours, keeping its votes (`StickyVote`). |

Two constants switch on rules the node does not have, proposed against splits of final votes. Both default to the node's behaviour, and the checks run with them off.

- `FinalHold`: a voter asks for its final vote only once its election's winner has led by delta for that many of the voter's own steps (`Hold`). The count starts over when the lead is lost or moves to another block. A step is not a duration: how long it lasts against the delivery of a vote depends on how a random run picks its steps.
- `StickyVote`: an election keeps the block it started with until another block is decided, and its voter keeps voting for that block. An undecided election that ran its time starts again (`Restart`), from the block its tally favours and with the votes it holds. A new election starts from the ledger block, which a sticky election would never leave, so the rule needs that change as well; and a node would learn the votes again rather than keep them.

Account owners are part of a scenario. An honest owner never signs two blocks at one root and receives a send only once it is cemented. An optional owner does the same but may never release its blocks. A careless one receives a send as soon as it is released. A byzantine one signs anything at any time. Byzantine representatives have every vote on offer, final and non-final, and choose which node gets which.

## What is left out

- Capacity: the limits on active elections and their priorities, queue overflows, bandwidth limits. Every eligible block can have an election at every node; `Expire` stands in for an election that is dropped.
- Time: vote cooldown inside a ballot, the pacing of votes, broadcasts and requests, the passive phase of an election. Steps are ordered freely instead. The one order between timers kept is rule 9: `Trim` leaves a representative alone while a running election of the node holds a vote of it. The constant `StaleVotes` lifts that.
- The limit on blocks per ballot and the eviction it causes; the size and age limits of the vote cache.
- Principal representative thresholds and representative tiers.
- Wall clock vote timestamps. A voter's non-final timestamps count up from one, and a voter casts a new non-final vote only when its choice changes; `MaxTs` bounds them.
- The gap between an election asking the block processor or the cementing set for something and its completion: both run to completion in the step that triggers them. The gap between asking for a final vote and issuing it is modelled.
- The gap between a voter issuing a vote and its own election counting it.
- The two-week median behind the trended weight. `Sample` moves it to the current online weight in one step, reaching in a step what takes the node more than a week.
- The reasons the bounded backlog leaves a block alone other than the block having an election: cached votes for it and a place in the scheduler.
- The weight table shipped with a release. `ledger::weight` answers from it until the node has synced past a block count, so such a node ignores the weight the blocks in its ledger move.
- Bootstrapping, pruning, epochs, signatures and work. Blocks being receivable at any time covers bootstrapping.

## Properties

These must hold in every reachable state:

- `Agreement`: no two nodes cement different blocks at one root.
- `FinalVotesUnique`: a voter never issues final votes for two blocks at one root.
- `WellFormed`: ledgers hold one block per root with all its dependencies, cemented blocks have cemented dependencies, and elections hold only what they were given.

These probe for conditions of interest; a violation comes with the shortest trace that leads there:

- `NoFinalVoteSplit`: voters never issue final votes for different blocks at one root.
- `EveryRootWinnable`: at every root some block can still gather a delta of final votes, counting every voter without a final vote for another block there.
- `FinalQuorumConfirms`: an election whose winner has a full delta of final votes can confirm it.
- `NoDeadEnd`: the nodes never run out of steps while a released block is undecided. A block is decided at a node once it, or a competitor of it or of a block it builds on, is cemented there.
- `HonestNeverStuck`: the same, for the blocks of honest owners alone.
- `EventuallySettled`: every fair run decides every released block.

Steps split into those the nodes and well-behaved owners take on their own (`Protocol`) and those left to the adversary, the operators and the passing of time (`Environment`): node restarts, election timeouts, cache evictions, backlog rollbacks, late or byzantine releases, the delivery of byzantine votes, and a running or byzantine representative dropping out of a node's online set. A dead end is a state with no `Protocol` step. Fairness applies to `Protocol` only.

## Reading the evidence

TLC explores every reachable state of each scenario, so "holds" is a statement about that scenario and its bounds: two to four voters, one contested root, `MaxTs` non-final votes per voter and root, and the fault budget given. It is not a proof for larger networks.

The model allows every ordering of messages. A trace shows that an ordering leads somewhere, not how likely the network is to produce it.

The random runs do not close that gap. They give every possible step the same chance, which is one way of ordering messages among many and not the timing of a network: with a node's own steps made five times as likely, the same weights end stuck at least twice as often. Comparisons between weight distributions hold under both; the percentages are not rates to expect from the network.

## Adding a scenario

A scenario module sits next to the model in `spec/`, extends `NanoConsensus` and defines the accounts with their starting balances and representatives, how each owner behaves, and every block that can ever be signed, forks included. Its configuration binds those definitions and the bounds to the constants of the model. A scenario that starts from a state other than the empty one defines its own initial predicate, as `MC_Bound` does. Lines in `checks.txt` then name the properties to check and the outcome to expect, and a section of `SCENARIOS.md` records how each came out.

A scenario for random runs also defines `MC_Record`, which prints `<<"run", "<outcome>">>` in the state no step leads out of, as `MC_Weights` does. `simulate.sh` adds it to the configuration and counts the outcomes, adding up those that start with "stuck".

## License

BSD 2-Clause; see [LICENSE](LICENSE).
