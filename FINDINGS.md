# Findings

What the checks and random runs of the [Nano consensus model](README.md) show. Rule numbers refer to [What is modelled](README.md#what-is-modelled), check ids to the tables in [SCENARIOS.md](SCENARIOS.md), and line names such as `equal-4` to [Random runs of a fork](SCENARIOS.md#random-runs-of-a-fork-mc_weights). [Reading the evidence](README.md#reading-the-evidence) says how far a result reaches.

The findings run from what holds to what gives. Agreement survives everything short of a third of the weight misbehaving or moving. Liveness gives way much earlier: honest voters split their final votes, weight moves or goes missing, and one safety argument rests on the order of two timers.

## Agreement holds

No scenario reaches two nodes that cemented different blocks at one root while the voters are honest, the trended weight is intact, and byzantine weight plus weight that two ledgers count for different representatives stays under 34. That covers forks under every message ordering, blocks built on either side of a fork, restarts, election timeouts, backlog rollbacks, up to 33 of the weight changing representative during an election, and blocks depending on blocks of other accounts. The one check that gets there with less, `byzantine-14-stale`, switches rule 9 off on purpose.

At 34 the byzantine representative gets there by giving a final vote for one block to half of the honest weight and one for the other block to the rest. The halves can be one voter each (`byzantine-34-agreement`) or one against two (`byzantine-three-34`). In the second trace the heavier voter first votes for A, moves to B on the byzantine vote and cements it, while the two lighter ones still count its earlier vote for A, reach quorum with the byzantine vote for A and cement that.

## Honest voters can split their final votes

Rule 5 lets a voter issue its final vote once its own election shows the winner leading by delta. That election is one node's view of non-final votes still in motion, so two voters can each see such a lead for a different block. `fork-split` finds it with three honest voters that stay online (34, 33, 33):

| | n1 (34) | n2 (33) | n3 (33) |
|---|---|---|---|
| Blocks arrive | holds B, knows A | holds A, knows B | holds A |
| First votes | B | A | A |
| n2 tallies n1: B, n2: A | | 67 took part and B is heavier: switches to B | |
| n1 tallies n1: B, n2: A, n3: A | A is heavier: switches to A, votes A | | |
| n1 tallies its own new vote | A at 100: final vote for A | | |
| n2 votes B, its ballot still holds the first vote of n1 and nothing of n3 | | B at 67, A at 0: final vote for B | |

Once every vote has reached every node, A has 67 (n1 final, n3 non-final) and B has 33 (n2 final). All three ledgers hold A and all three elections name A the winner, but A leads by 34 where quorum needs 67, so n3 never issues a final vote and the final weight behind A stays at 34. `fork-dead-end` shows that no step is left in that state, and `fork-live` that a fair run stays there forever. Nothing in it is byzantine except the account that signed two blocks.

The account cannot get out on its own. Another block at the same root is one more fork, and by rule 5 no voter votes on a block built on either fork while that fork is not cemented.

More voters do not prevent it. Four honest voters of 25 each split as well (`four-voters-split`) and can end with two final votes on each side, after which neither block can gather a delta (`four-voters-hopeless`).

## What a split leaves behind

Rule 7 asks for quorum as well as final quorum. `fork-blocked-final` reaches an election whose winner has 67 of final weight against 33 for another block, and which therefore does not confirm. While the other votes are non-final this passes, because their voters follow the heavier block; final votes stay where they are.

Let k be the weight whose final votes are on record for blocks other than the one the rest of the weight favours, and W the weight that votes. Nothing can be confirmed when k exceeds W - delta, and the lead of rule 4 is out of reach when k exceeds half of that. With delta at 67 of 100:

| k | What follows | Checks |
|---|---|---|
| above 33 | No block can gather a delta of votes any more. Three honest voters get there with one final vote for A and two for B. Restarts, timeouts and forgotten forks change nothing. | `fork-hopeless`, `bound-35-stuck` |
| 17 to 33 | The favoured block can gather a delta of final votes, but an election that has recorded the votes of the k never has quorum again. A node issues its final vote, or confirms, only if its election tallies the other votes first; each restart of the election is another try. | `bound-30-dead-end`, `bound-30-ordering` |
| up to 16 | The favoured block leads by delta with everyone else behind it and is confirmed. | `bound-16-settles` |

The same arithmetic lets a byzantine representative holding more than 16 keep a forked root unconfirmed for as long as it likes, by voting for the block the honest voters did not choose (`byzantine-20-dead-end`). Without a second block at the root it has nothing to vote for and the honest 80 confirm (`byzantine-20-no-fork`). A byzantine representative of any weight can also tip evenly divided honest voters into a split (`byzantine-2-split`).

## A voter can turn around after others issued their final votes

A non-final vote binds nothing. `Rollback` stands for the bounded backlog rolling back an uncemented block that has no election at that moment; the node may then take a competing block and vote for it. `observer-rollback` reaches a dead end with two honest voters this way:

1. The heavier voter (60) holds B and votes for it.
2. The lighter voter (40) follows, sees 100 behind B and issues its final vote for B.
3. The election of the heavier voter times out and its backlog rolls B back.
4. The heavier voter receives A first and votes for it.

A now has the heavier voter's 60, and B the lighter voter's 40, cast as a final vote. Neither reaches quorum, and the heavier voter never returns to B: by rule 3 its election stays with the heavier block, which its own vote makes A, although B is the only block that could still be confirmed. Without the rollback the same two voters always settle, across restarts and election timeouts too (`observer-no-dead-end`, `observer-live`, `observer-restart`, `observer-restart-live`).

The node's backlog also spares a block while votes for it are cached or the scheduler holds it, which the model does not track. The step stands for a node that stayed saturated long enough that neither applies.

## What gets a root out

- Weight moving away from the representatives bound to the other block, to representatives that can still vote for the favoured one. A node counts a change of representative as soon as the block is in its ledger, and the table for k then applies to what is left. With 35 bound, moving 19 or more away leaves 16 or less and every node confirms (`bound-away-19-settles`, `bound-three-20-settles`), across a rollback too (`bound-away-rollback`). Moving 18 leaves 17, the ordering lottery of the middle row (`bound-away-18-dead-end`, `bound-away-2-ordering`, `bound-three-18-dead-end`); moving 1 leaves 34 and nothing (`bound-away-1-stuck`). Weight that leaves for a representative that never votes frees nothing, however much of it goes, because the favoured block needs a delta of final votes as well as the lead (`bound-gone-stuck`).
- The order in which an election tallies votes, when k is 33 or less (`bound-30-ordering`).
- Weight that was offline coming back, when k is 16 or less. Above that it does not settle the root; the next section has the cases.
- Outside the model: the operator of a bound representative removing the final vote record of that root.

The same rule cuts the other way. Weight moving toward a bound representative stops a root that would have settled (`bound-toward-1`). It can also leave the block cemented at a node that decided before it had the change block and out of reach for a node that has it, which counts 66 of final votes at most (`bound-toward-18`).

## Weight that comes back online

`MC_Returning` adds 15 of weight that was offline during the split and returns. The two running nodes had stopped counting it as online, so before it returns their delta is 56, 67% of the 85 they see. The returning weight counts as online as soon as a node hears its vote, and delta rises to 67 in the same step.

| k | Before the return | After the return | Checks |
|---|---|---|---|
| 16 | A has 69 of final votes but leads by 53, short of 56, unless an election tallies them before the vote for B. | A reaches 84 and leads by 68 against a delta of 67. Every node confirms. | `returning-16-settles`, `returning-16-live` |
| 30 | A has 55 of final votes, one short of 56. | A can reach 70 against a delta of 67, but only in an election that has not recorded the 30 for B. In the trace of `returning-30-dead-end` the two running nodes get there and the returning one does not: it holds 70 of final votes for A and never confirms. | `returning-30-dead-end`, `returning-30-ordering` |
| 35 | A has 50 of final votes, 6 short of 56. | The returning 15 would have covered that, but delta has risen to 67 with them and A can reach only 65. Nothing is ever cemented. With delta held at 56, a node does cement A. | `returning-35-stuck`, `returning-35-fixed` |

Weight coming back online settles a split only while the weight bound to the other block is small.

## Only chains built on the unconfirmed block are affected

In `MC_Dependencies` a forked send can no longer be confirmed. The unrelated honest account is always confirmed (`dependencies-honest`). The account that received the send before it was cemented is not: its receive is rolled back at the node that held it once that node's election moves to the other send, no ledger can take it again, and it is neither cemented nor ruled out (`dependencies-careless`). An honest owner never signs that receive, so its chain keeps working.

`MC_ForkedSend` reaches the same place from nothing, with three voters and the receive released while the two sends compete. No two nodes cement different blocks on the way (`forked-send-safety`). The final votes of two voters can split between the sends; every ledger then holds the send that was not received, nothing is cemented, and no ledger can take the receive (`forked-send-receive`).

## An amount in transit votes for nobody

A send takes its amount from the sender's representative as soon as it is in a ledger, and the receive gives it to the receiver's representative later. Delta stays at 67% of the trended weight in between. With 34 in transit the ledgers that hold the send add up to 66, one short of delta: the send cannot be confirmed by the weight it leaves behind, nothing else can be confirmed either, and an honest receiver waits for the send to be cemented before it signs the receive (`pending-34-halts`). It takes seven steps, with no fork and no fault, and every owner and representative honest, online and voting. With 33 in transit everything settles (`pending-33-settles`, `pending-33-live`).

Two things get it out: a receive released before the send is cemented (`pending-34-careless`), or the trended weight following the online weight down (`pending-34-trend`), which takes the node more than a week and does not happen while the online weight is under the minimum (`pending-34-floor`). The threshold is not 34 as such. A send halts confirmation when the weight still voting after it is less than delta, so with part of the weight offline a smaller amount does it.

Next to a fork, a send and an early receive move weight the way a change block does, and 34 of it break agreement (`pending-fork-34-early`, against `pending-fork-33-safety`). With a receiver that waits, no amount does (`pending-fork-34-honest`): the receive needs the send cemented, and weight that has only left a ledger cannot give two quorums. Receiving only cemented sends protects agreement, and it is also what turns a large send into a halt.

This is the model's reading of two node rules, the weights in `ledger::weight` and wallets receiving only cemented sends. It has not been tried on a node.

## The quorum delta is only as good as the trended weight

`MC_Partition` separates two voters of 50 each.

| Minimum online weight | Trended weight at the start | What follows | Check |
|---|---|---|---|
| 60 | 100 | Neither side confirms alone. | `partition-history` |
| 60 | none | Each side confirms its own block: delta falls to 67% of the minimum, 40. | `partition-no-history` |
| 77 | none | Neither side confirms alone: 67% of the minimum is more than half of the weight. | `partition-high-minimum` |
| 50 | 100 | Each side confirms its own block once its trended weight has followed its online weight down to 50. | `partition-low-minimum` |

Delta never falls below 67% of the minimum. Agreement under a partition therefore needs twice that to exceed the weight that can vote, or every node to keep a trended weight from before the partition. The model moves the trended weight in one step; in the node it is the median of two weeks of samples.

`MC_Offline` is the other side of the same rule. With 40 of the weight delegated to a representative that never votes, the remaining 60 confirm nothing until the trended weight has followed the online weight down (`offline-recovers`, `offline-live`), and never if 60 is under the minimum (`offline-halts`).

A change block takes weight out of the voting set the same way. With 34 leaving for a representative that never votes, neither the change block nor anything else can be confirmed by the weight it leaves behind (`leaving-34-halts`, against `leaving-33-settles`) until the trended weight follows (`leaving-34-trend`, `leaving-34-floor`). Unlike the sender of a large amount, the owner can undo it alone: a second change block on top of the first goes into the ledgers unconfirmed and brings the weight back (`leaving-34-undone`).

Weight arriving from a representative that never votes is where a delta that moves with the online weight helps. With voters of 31 and 14 and a trended weight of 45, a fixed delta of 30 lets 35 arriving at the second voter break agreement: one voter confirms alone in a ledger without the change block, the other in a ledger with it (`arriving-35-static`). With the online weight tracked, the ledger that counts the new weight also counts a higher online weight, and agreement holds (`arriving-35-dynamic`). It stops helping when a node's online set lacks the other voter (`arriving-35-unseen`) or when more arrives than was online (`arriving-55-dynamic`).

## Elections have to end before a silent representative stops counting

A tally weighs every vote an election has recorded with the ledger weight of its representative, whether or not the node still counts that representative as online, while delta comes from the weight the node does count. Rule 9 keeps the two in step: an election ends within five minutes (`election::time_to_live`) and a representative counts for ten minutes after its last vote reached an election (`online_reps::trim`, twice `weight_interval`), so the weight behind every recorded vote is part of delta.

`MC_Byzantine` shows what that is worth. The byzantine representative has been away long enough that the trended weight is the honest weight alone. It returns, gives each of the two honest voters a final vote for a different block, and falls silent again. With rule 9 its weight counts towards delta for as long as its votes count, and 33 of it break nothing (`byzantine-33-absent`), also when an election times out, the representative drops out and the election starts again (`byzantine-33-expiring`). Without rule 9, 14 are enough: each honest voter holds 43 and sees 57 behind its own block against a delta of 57, 67% of the 86 that remain online (`byzantine-14-stale`). With 13 the same adds up to 57 against 58 (`byzantine-13-stale`).

Only the order of the two timers keeps the byzantine bound at 34 here. If an election could outlive the time a silent representative stays counted, a representative with about 14.5% of the weight (34 / 2.34) could make two halves of the honest weight cement different blocks. It would first have to stay away for more than a week, since the trended weight is a median of two weeks, and the two halves would have to miss each other's votes in the meantime.

## Weight that moves during a fork

`MC_Redelegation` moves a balance from one voter to the other with a change block while another account has two blocks at a root. A node that has the change block counts the balance for the new representative, a node that has not for the old one. The owner of the balance signs one valid block and nothing else.

With 34 of the weight moving, each voter reaches quorum alone in its own view and the two cement different blocks (`redelegation-34`). With 33 they cannot, across an election timeout and a backlog rollback too (`redelegation-33-safety`, `redelegation-rollback`). What matters is that the weight moves between the two decisions, not that the change block is unconfirmed: a voter that has cemented the change block and one that has not differ in the same way.

Far below 34, moving weight costs liveness. Two honest voters with fixed weights never split their final votes (`observer-safety`). With 33 moving they do (`redelegation-33-split`): one ledger weighs them 34 and 66, the other 67 and 33, so each sees the other as the heavier one and moves to the other's block. The other's first vote for that block is still in its ballot, so it sees 100 behind the block and issues its final vote. The two final votes name different blocks and the two voters reach a dead end (`redelegation-33-stuck`).

The threshold is the weight that makes two ledgers disagree about which voter is heavier: more than half of their difference, or exactly half where the hash order breaks the tie. Between voters of 60 and 40 it is 10 (`redelegation-10-split`, against `redelegation-9-no-split` and `redelegation-9-live`), between 51 and 49 it is 1 (`redelegation-1-split`).

One node can also decide alone and leave the other behind (`redelegation-33-lone`). The first voter holds 67 in a ledger without the change block and cements A on its own vote. The second holds 66 once it has the change block, has voted for B and stays there, because its own vote outweighs the final vote of the first. `Agreement` holds, and the second node never cements anything at the root.

## A fork whose blocks carry the balance

The cheapest way to move weight during a fork is for the forked account to hold it. In `MC_WeightedFork` one account signs two change blocks at a root, each naming a different voter. A node counts the balance for the voter the block in its ledger names, so its weights move when its election switches to the other block.

For agreement this is `MC_Redelegation` again at a hundredth of the cost: 33 hold and 34 break it, with two voters and with three (`weighted-33-safety`, `weighted-34-agreement`, `weighted-three-safety`, `weighted-three-34`). Next to a byzantine representative the two add up, and byzantine weight plus the weight two ledgers count for different representatives has to stay under 34: 17 and 17 break agreement and so do 33 and 1, while 17 and 16 or 32 and 1 do not (`weighted-byz-17-17`, `weighted-byz-33-1`, `weighted-byz-17-16`, `weighted-byz-32-1`).

It also gives a dead end that no final vote led to (`weighted-20-frozen`, `weighted-three-frozen`). With voters of 40 each and 20 on the account, each voter holds the block that names itself, so each ledger makes its own block the heavier one, 60 against 40. Nobody switches, nobody reaches quorum and no final vote is ever cast, so removing final vote records would not help. The freeze takes a balance larger than the difference between the two camps: with 5 between voters of 55 and 40 the root always settles (`weighted-5-settles`, `weighted-5-live`).

When the blocks arrive the other way round, each voter starts on the block that names the other one. Each election then switches, the switch moves the balance, and each voter votes for the block it switched to. The other's first vote for that block is still in its ballot, so the voter sees 100 behind it and issues its final vote. The two final votes name different blocks (`weighted-20-split`).

## How often a fork ends stuck depends on how few voters make a quorum

`MC_Weights` puts numbers on the split of final votes: the share of random runs that end with a node that never cements, for different ways of holding the same weight.

- Few voters holding a quorum is the bad case. Where two or three voters reach delta between them, 0.5% to 1.5% of the runs end stuck (`equal-3`, `equal-4`, `large-34-33`). Where it takes seven or more, at most two runs in 15,000 do (`equal-12`, `large-34`, `large-20`, `large-17`, `large-16`).
- One large voter among small ones does little: a voter of 34% next to eleven of 6% left no run stuck (`large-34`). A second large voter changes that (`large-34-33`), and most of its stuck runs are stuck for good, with more than a third of the weight bound to each block.
- One final vote can be enough. With four voters of 25%, half of the stuck runs have final votes for one block only (`equal-4`, `only-4`): one voter issued its final vote and the other three then settled on the other block, which leads by 50 where quorum needs 67. An election in that state shows a total above delta and too few final votes.
- Small voters still split their final votes, in about 0.1% of the runs with twelve or twenty equal ones, but the smaller side stays under the 16.5% that can block, and every such run settled (`equal-12`, `twenty-equal`).
- The rate follows the weights, not the number of nodes. Three voters holding everything end stuck about as often among three, twelve and twenty nodes (`only-3`, `equal-3`, `twenty-3`).
- With a node's own steps five times as likely, every line ends stuck more often: about twice as often where few voters make a quorum, and many times as often where the rate was near zero (`capped-16` goes from 1 run in 15,040 to 20 in 10,048). The order of the lines stays much the same. Twelve equal voters then end stuck in 5 runs of 10,048, so spreading the weight lowers the rate without removing it.

## A hold before the final vote works when it outlasts the votes in flight

`FinalHold` makes a voter wait with its final vote until the lead it saw has stood for a number of its own steps. Measured against the delivery of a vote, a hold of one step under even odds lasts about as long as one vote takes to arrive, and with own steps 20 times as likely only a twentieth of that.

- Long against the delivery of votes, the hold removes nearly all stuck runs: four voters of 25% go from 1.489% to 0.380% at 1 step, 0.010% at 4 and none in 30,016 at 8 (`only-4`), three voters from 0.726% to none (`only-3`).
- Short against it, the hold does little: with own steps 20 times as likely, 16 steps (about 0.8 of a delivery) only halve the rate, 3.075% to 1.438% for `only-4`.
- What a hold in the node would have to outlast is the time from a representative changing its vote to other nodes counting it. Today that is propagation plus the wait for its next vote broadcast (`vote_broadcast_interval`, 15 seconds on the live network) and the cooldown on its next vote in each ballot (1 to 15 seconds by representative tier).

## Votes that keep their block until the election starts again

`StickyVote` takes the stale view out of the question: a vote other nodes have counted stays the voter's vote until its election starts again.

- It holds up where the hold alone does not. With elections lasting 20 times as long as a vote takes to arrive, 0.040% and 0.070% of the runs end stuck (`only-3`, `only-4`), and 0.017% and 0.058% with own steps 20 times as likely. Four voters among twelve nodes with own steps five times as likely go from 2.936% to 0.050% (`equal-4`).
- The longer elections last against the delivery of votes, the better it works: at 100 times, 1 run in 30,016 ends stuck for `only-3` and 2 for `only-4`, and none with a hold of 2 as well.
- The cost is restarts. With both blocks released at once, 88% to 89% of the four-voter runs and 75% to 77% of the three-voter runs settled only after a voter's election started again, which in the node comes after up to five minutes. A fork where one block reaches most voters first was not measured.

Neither rule was model-checked: the random runs say how often a split happens with them, not that it cannot.
