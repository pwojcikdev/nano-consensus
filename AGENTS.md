# Working on the Nano consensus model

Notes for coding agents. `README.md` says what the model covers, `SCENARIOS.md` how each check came out and `FINDINGS.md` what that shows; read "What is modelled" and the findings before changing either.

## Files

- `spec/NanoConsensus.tla` is the model. Every action names the node code it mirrors; keep that mapping and the table in `README.md` in step when the node changes.
- `spec/MC_<Scenario>.tla` and `.cfg` are scenarios, next to the model so that `EXTENDS NanoConsensus` needs no search path. A scenario's own configuration checks only the properties that must hold (`TypeOK`, `WellFormed`, `Agreement`, `FinalVotesUnique`).
- `checks.txt` lists checks of up to about a quarter of an hour each, `checks-slow.txt` the longer ones. A line is `id | module | check | expected | overrides`: check is `base`, `invariant <name>` or `property <name>`; expected is `holds`, `violated` or `violated <invariant>`; overrides replace constants of the configuration (`Key=Value`, `Key<-Definition`).
- `check.sh` runs a list with TLC and compares every outcome with the expected one. Logs and generated configurations go to `.tlc/`, which is not tracked.
- `simulations.txt` lists weight distributions for random runs, as `id | module | overrides`. `simulate.sh` has TLC walk random runs of each line and prints the share of every outcome; a scenario reports how a run ended through its `MC_Record` invariant. Logs and configurations go to `.tlc/sim/`.
- `common.sh` holds what the two scripts share: where TLC is, the configuration of one run, and runs on another machine.

## Running checks

```bash
./check.sh fork                               # the checks whose id contains "fork"
./check.sh -t fork-split                      # with the trace TLC found
CHECKS=checks-slow.txt ./check.sh             # the slow list
LIMIT=600 ./check.sh                          # stop each check after ten minutes, reported as "timeout"
```

Use `-t` and read the trace before describing what a violation means. Check names state the intent; the trace is the evidence.

`JAVA` points at a JDK 11 or later when the `java` on the path is missing or older. Set `WORKERS` and `HEAP` too; TLC is memory bound.

A check can run for hours. Keep local runs to what finishes quickly and send the rest to a bigger machine with `REMOTE`. A long local run needs its time limit on the JVM itself, so that stopping it stops TLC: `LIMIT` does that, while a limit on a wrapper around `check.sh` kills the script and leaves the JVM running.

## Random runs

```bash
./simulate.sh large                           # the lines of simulations.txt whose id contains "large"
./simulate.sh large Boost=5                   # with a constant replaced in every line
RUNS=15000 SEED=2 ./simulate.sh               # more runs per line, other random choices
```

The table has a column per outcome; outcomes starting with "stuck" also add up in the first one. Rates depend on how the next step is picked, so compare lines with each other and say which setting produced a number.

## Running on another machine

`REMOTE` names a Docker context. The script then runs in a container on that machine, on the files of this checkout as they are on disk:

```bash
REMOTE=<context> ./check.sh fork
REMOTE=<context> CHECKPOINT=30 CHECKS=checks-slow.txt ./check.sh
REMOTE=<context> ./check.sh --fetch <run>
REMOTE=<context> RUNS=15000 ./simulate.sh
```

Output streams back and the logs land in `.tlc/` as after a local run. The first run builds the image there around the `tla2tools.jar` in `.tlc/`, so both machines run the same TLC version. Nothing is capped by default: `REMOTE_MEMORY`, `REMOTE_CPUS` and `HEAP` size the run to the machine and to whatever else it hosts.

With `CHECKPOINT` set, the run survives restarts of the machine and Ctrl-C only stops following it; `--fetch` follows it again and collects the result once it ends. Without it, Ctrl-C stops the run and leaves nothing behind.

Containers and images carry the label `nano-tla`. A collected run removes its container; `docker --context <context> ps -a --filter label=nano-tla` lists anything left over.

## Interrupted runs

`RESUME=1` makes `check.sh` skip the checks a previous run of the same list finished and continue the one it was in from the checkpoint TLC left (every 30 minutes by default, `CHECKPOINT` sets the interval). Run it with the same list, filter and `WORKERS` as the interrupted run.

## Changing things

- After a model change, run all of `checks.txt` and compare with the tables in `SCENARIOS.md`: every outcome must match, and so must the state count of every check that holds; a changed count there still needs its row updated. A violated check stops at whichever violation its workers find first, so its count differs between runs; take those counts from the same run as the rest.
- A new check goes into the list its runtime fits (up to about a quarter of an hour: `checks.txt`), with a row in its scenario's table in `SCENARIOS.md`. A slow check that has not finished is listed as an expectation, not a result.
- Keep findings in `FINDINGS.md` tied to the check ids that show them, and rates to the lines of `simulations.txt` and the settings they ran with.
- Do not change the node's rules in the model to explore a fix without saying so; a what-if goes behind a constant that defaults to the node's behaviour, as `StaleVotes` does.
