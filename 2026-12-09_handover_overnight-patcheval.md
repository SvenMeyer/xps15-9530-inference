# Handover: overnight PatchEval, Qwen4-35B-A3B on Strata 0.1.77 - ours (DFlash2) vs Strata's stock setup (start when the user says go, 2026-12-08/09)

Read first: README.md status 2026-12-08 (evening), `2026-12-08_benchmark_strata-0176-upgrade.md`, `2026-12-08_benchmark_qwen4-mtp-dec7.md`.

## Rules (user)

- Bandwidth is shared: downloads capped at 40 Mbit/s, big ones only after 01:30. Strata's downloader has **no rate limit**, so phase B
  runs only with `ALLOW_STRATA_FETCH=1` (about 1.0 GB, the draft layer from Qwen's repo). **The user approved this 1 GB uncapped fetch on 2026-12-08 and may give the go before 01:30.** The script refuses a plan that wants more.
- Check the run at least every 50 min (never more than 1 h apart), and post one or two lines per finished PatchEval task.
- Quick lookups always get `timeout 60`; never `pkill -f` patterns that match your own shell.
- KV stays int8. Do **not** use `--kv-grow` (refuses requests past ~32k tokens on this card).
- The user may need the machine in the morning: when they check in, report where it stands and stop cleanly if asked
  (`./qwen4-35b-strata-official-serve.sh stop`, `strata launch --stop`).

- Boot with the "Manjaro (gpu-unlock)" entry (the user always does; all 2026-12-08 numbers were on it). The script logs it; if
  `lsmod | grep gpu_unlock` is empty, say so in the report (no known Strata effect, but runs should match).

## Update 2026-12-08 20:35 (supersedes the state below where they differ)

- Strata 0.2.29 is installed: Terminal/Control 0.1.77, engine q4-lite 0.1.77 (`strata-official/q4lite-0.1.77`, also installed as Strata's component).
- **Our default is now DFlash2**: `--draft dflash2 --draft-model ~/.cache/lm-studio/dflash2/qwen4-35b-a3b-dflash2.q4_0-selq4.pack --draft-fallback none
  --mtp-draft-vocab ~/.cache/lm-studio/dflash2/draft_vocab.bin --spec 6 --draft-conf 0.35 --draft-tap block-input`, 69.4 t/s vs 62.3 with our MTP drafter and
  47.1 with none (2 passes, 35 W steady); 63k stress test passes; agent suite 8/8.
- Strata's own setup is complete without any download (our hard-linked shards + mmproj); its setup chose **MTP off** on this card ("[ok] MTP: off"),
  so Phase B is Strata's stock configuration: no drafter (~47 t/s class). `strata launch --plan` says "Nothing to download".
- All downloads are done (DFlash2 0.79 GB, mmproj 0.9 GB, 0.1.77 packages); nothing else may be fetched without asking the user.
- Run: `./overnight-20261209.sh > overnight-20261209.log 2>&1 &` (no ALLOW_STRATA_FETCH needed). Phase A label `qwen4-official0177-df2-high-pi18-t1-20-<ts>`.

## State at hand-off (2026-12-08 18:30)

- Our default (`./qwen4-35b-strata-official-serve.sh`, `./serve.sh qwen4-35b-a3b`): engine 0.1.76 (`strata-official/q4lite-0.1.76`),
  Terminal 0.1.76 server, drafter `~/.cache/lm-studio/packs/qwen4-35b-udq4kxl-mtp-rt-dec7-native` (Dec-7 MTP, native Q5_K experts),
  `--spec 4 --spec-min-p 0.5`, `--vram-reserve-mib 160 --pool-affinity p-cores --pool-workers 5`, 64k int8 KV. ~61 t/s at 35 W steady,
  agent suite 8/8, stress-tested to 63k tokens. Reference: PatchEval 17/20 at high (Dec 5-7, older setup, ~4.7 h).
- Strata's own setup is prepared without the 40 GB download: `~/.cache/lm-studio/models/qwen4-35b-a3b/` holds hard links to the original
  (pre-MTP-update) Unsloth shards - exactly the files and sha256 Strata pins (`c70ce391...`, `419b9385...`); `strata models explain` finds them.
  Engine 0.1.76 is installed as a Strata component (`strata components install-file`, offline). `strata launch --plan` then wants only
  "the draft layer (1.0 GB)": Strata's BF16 route (`tools/mtp_fetch.py` range-reads `mtp.*` from Qwen/Qwen4-35B-A3B at the pinned revision
  849378c8, i.e. the **pre-update** MTP, packed with Q8_0 experts, 923 MiB). First launch also writes its own trunk view (24 GB) and pack.
- Do not delete the hard-linked folder; deleting it frees nothing (same inodes) but breaks Strata's setup.

## Run

```bash
cd ~/Downloads/AI-Runtime
ALLOW_STRATA_FETCH=1 ./overnight-20261209.sh > overnight-20261209.log 2>&1 &     # or PHASES=A without the fetch
```

- **A** (~2.5-3 h): PatchEval 20 tasks at high on our default. Label `qwen4-official0176-mtpdec7-high-pi18-t1-20-<ts>`.
- **B** (~0.5-1 h setup incl. `--tune quick` ~20 min, then ~3-5 h): `strata launch --family qwen4-35b-a3b --model ud-q4_k_xl --context 64k
  --kv int8 --vision off --effort high --tune quick --access local --port 8099`, its run config saved to `strata-own-runconfig-<ts>.txt`,
  a 3-prompt speed trace (`qwen4-strata-own-trace-<ts>.jsonl`), then PatchEval 20 at high. Label `qwen4-strata-own-0176-high-pi18-t1-20-<ts>`.
- Progress: `overnight-20261209-summary.txt` (one line per task), full logs `benchkit-patcheval-<label>.log`, `strata-launch-own-<ts>.log`.
  Per-task lines: `grep -aE '(✓|✗) [0-9]+/20' benchkit-patcheval-<label>.log`.

## Things that may need you

- Phase B's server must answer `/v1/models` without an API key (the PatchEval bridge sends none). If launch made a key, restart it
  with `--no-api-key` (still `--access local`) and re-run only B: `PHASES=B ALLOW_STRATA_FETCH=1 ./overnight-20261209.sh`.
- If `--tune quick` hangs or fails, re-run B with `TUNE=skip` (note it in the report).
- A PatchEval task FAIL with a very short time: check the engine log for refused requests ("cannot grow", HTTP 400) before calling it a model fail.
- A stall (no new task line for > 35 min = 30 min task limit + build): look at the benchkit log tail and `nvidia-smi`; don't restart blindly.

## After

Report: `2026-12-09_benchmark_qwen4-patcheval-ours-vs-strata-own.md` - per-task table for A, B and the Dec 5-7 17/20 runs (pass, time, tok/s),
Strata's chosen flags vs ours, the trace t/s. Update README status, `profiles/qwen4-35b-a3b.json` if a setup wins, memory
(`strata-0176-upgrade-kv-grow`). Strata issues filed 2026-12-08: #8748 (--model-path refusal), #8749 (MTP update / native blk.40 drafter), #8750 (--kv-grow refusals) - check for replies and add tonight's numbers there if useful (ask the user before posting).
