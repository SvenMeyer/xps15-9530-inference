#!/usr/bin/env bash
# Qwen4-35B-A3B UD-Q4_K_XL on the OFFICIAL Strata Qwen4 engine (strata-q4-lite 0.1.74 package from release v0.2.26,
# its GGUF 'strata' binary) with the official v0.2.27 server and install recipe (qwen4_split_gguf trunk view + iq_pack).
# Tuned for the 8 GB RTX 4070 Laptop (2026-12-05 A/B: 55.2 t/s = PR #7790 build 56.7 within noise).
# Starts the OpenAI-compatible server on :8099 and leaves it running.   Usage: ./qwen4-35b-strata-official-serve.sh [stop]
# Optional (2026-12-05 loop A/B): LOOP=<Loop .safetensors> [LOOP_PASSES=2|3] [LOOP_CODA=universal] adds Strata's Looped adapter;
# EFFORT=off|low|high sets the server's default thinking level for requests that name none (config "reasoning_effort", which
#   takes none|low|medium|high; off -> none; unset = the template default high). xhigh is not settable here (per request only).
# PREFILL=<prompt chunk, default auto> MTPRT=<drafter dir> SPEC=<MTP window, default 4> EXTRA="<engine flags>" SPEC_COST=1 (STRATA_SPEC_COST) ENGINE_ENV="K=V ..." (engine env) EXE/SRV/TPY (engine binary, server dir, its python) LOG=<server log> (2026-12-08 MTP A/B).
# LOOP_CODA=none skips --loop-coda (author alesha-v3 checkpoints), LOOP_CD_OMEGA=F sets LoopCD; NOMTP=1 drops the MTP drafter (Strata's own setup turns MTP off while Loop is on for the UD-Q4_K_XL build).
set -uo pipefail
cd /home/sum/Downloads/AI-Runtime
EXE=${EXE:-/home/sum/Downloads/AI-Runtime/strata-official/q4lite-0.1.77/strata}    # 2026-12-08 evening: 0.1.77 (= 0.1.76 = 0.1.74 speed with MTP; has DFlash2); older ones kept beside it
SRV=${SRV:-/home/sum/.local/share/strata/terminal/0.1.77}    # Terminal 0.1.77 (strata 0.2.29) server; older: terminal/0.1.76, strata-main/terminal (v0.2.27)          # git worktree of Niko1221/Strata at v0.2.27 (origin/main f73230dbd)
TPY=${TPY:-/home/sum/.local/share/strata/terminal/0.1.77/python/bin/python3.12}
M=/home/sum/.cache/lm-studio/models/unsloth/Qwen4-35B-A3B-GGUF
S2=$M/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf                # PLE / n-gram table
OP=/home/sum/.cache/lm-studio/packs/qwen4-35b-udq4kxl-official
MTPRT=${MTPRT:-/home/sum/.cache/lm-studio/packs/qwen4-35b-udq4kxl-mtp-rt-dec7-native}    # drafter: blk.40 after the Dec-7 MTP update (graft), native Q5_K experts (qwen4_mtp_rt.py --experts native); pre-update Q2_0 pack: ...-mtp-rt
DF2=/home/sum/.cache/lm-studio/dflash2   # DFlash2 drafter (RadixArk/Qwen4-35B-A3B-Dflash2, packed by `strata drafting fetch`, 399 MiB VRAM)
SPEC=${SPEC:-6}; EXTRA=${EXTRA---spec-min-p 0.5 --draft dflash2 --draft-model $DF2/qwen4-35b-a3b-dflash2.q4_0-selq4.pack --draft-fallback none --mtp-draft-vocab $DF2/draft_vocab.bin --draft-conf 0.35 --draft-tap block-input}
# 2026-12-08 evening: DFlash2 (window 6, conf 0.35) 69.4 t/s vs MTP drafter 62.3 (+11%), no drafter 47.1; 63k stress + agent suite 8/8.
# MTP drafter instead: SPEC=4 EXTRA="--spec-min-p 0.5" (uses MTPRT). NOT --kv-grow: past ~40k tokens it refuses requests unless --prefill <= 4096 (#8750).
CTX=${CTX:-65536}
CFG=$OP/strata-qwen4-35b-official.json
LOG=${LOG:-strata-serve-qwen4-35b-official${LOOP:+-loop${LOOP_PASSES:-2}}-$(date +%Y%m%d-%H%M).log}
stop() { pkill -TERM -f "serve/server.py --engine strata --config $CFG"; pkill -TERM -x strata-host
         for i in $(seq 1 30); do pgrep -x strata-host >/dev/null || break; sleep 1; done; pkill -KILL -x strata-host; }
[[ "${1:-}" == stop ]] && { stop; echo stopped; exit 0; }
stop
args=(--pack $OP/pack --native $OP/trunk40.gguf --native-dense-gguf $OP/trunk40.gguf --ple-gguf $S2 --ple-io ram
      --expert-cache auto --prefill "${PREFILL:-auto}" --max-context $CTX --kv int8
      --expert-profile $OP/pack/expert-profile-learned-snap.bin --expert-profile-save $OP/pack/expert-profile-learned.bin
      )
# tuned defaults (2026-12-05); a flag given in EXTRA replaces its default here
for kv in "--vram-reserve-mib 160" "--pool-affinity p-cores" "--pool-workers 5"; do [[ " ${EXTRA:-} " == *" ${kv%% *} "* ]] || args+=($kv); done
if [[ "${NOMTP:-0}" == 1 ]]; then args+=(--spec 2); else args+=(--spec "$SPEC" --mtp $MTPRT); fi
[[ -n "${EXTRA:-}" ]] && read -r -a _extra <<< "$EXTRA" && args+=("${_extra[@]}")   # extra engine flags, e.g. EXTRA="--spec-min-p 0.5" (the IQ pack needs --spec >= 2 even without a drafter)
[[ -n "${LOOP:-}" ]] && args+=(--loop-adapter "$LOOP" --loop-passes "${LOOP_PASSES:-2}")
[[ -n "${LOOP:-}" && "${LOOP_CODA:-universal}" != none ]] && args+=(--loop-coda "${LOOP_CODA:-universal}")   # LOOP_CODA=none for non-Strata (alesha-v3) files
[[ -n "${LOOP:-}" && -n "${LOOP_CD_OMEGA:-}" ]] && args+=(--loop-cd-omega "$LOOP_CD_OMEGA")
EFFORT="${EFFORT:-}" SPEC_COST="${SPEC_COST:-}" ENGINE_ENV="${ENGINE_ENV:-}" python3 -I - "$CFG" "$EXE" "$OP/pack/tokenizer" "$PWD/$LOG" "$SRV" "${args[@]}" <<'EOF'
import json,os,sys
cfg,exe,tok,log,srv,*args=sys.argv[1:]
eff={"off":"none"}.get(os.environ.get("EFFORT") or "", os.environ.get("EFFORT") or None)
if eff not in (None,"none","low","medium","high"): sys.exit(f"EFFORT must be off|low|medium|high, not {eff}")
json.dump({"exe":exe,"args":args,"args_written":args,"cwd":srv,"tokenizer":tok,"model_name":"qwen4-35b-a3b-udq4kxl-strata",
           "log":log+".engine","lib_dirs":[],"port":8099,"env":{"STRATA_ROUTE_TAIL_SKIP":"0",**({"STRATA_SPEC_COST":"1"} if os.environ.get("SPEC_COST")=="1" else {}),**dict(kv.split("=",1) for kv in os.environ.get("ENGINE_ENV","").split())},"gpu":0,"gpus_asked":True,**({"reasoning_effort":eff} if eff else {})},open(cfg,"w"),indent=1)
EOF
( cd $SRV && exec $TPY serve/server.py --engine strata --config "$CFG" --port 8099 --no-api-key ) > "$LOG" 2>&1 < /dev/null &
SPID=$!
for i in $(seq 1 150); do
  curl -s -m3 localhost:8099/health 2>/dev/null | grep -q '"ok"' && break
  kill -0 $SPID 2>/dev/null || { echo "server died:"; tail -20 "$LOG"; exit 1; }
  sleep 2
done
out=$(curl -s -m 600 localhost:8099/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"x","messages":[{"role":"user","content":"What is 17*23? Reply with just the number."}],"max_tokens":4096}' \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); print((d["choices"][0]["message"].get("content") or "")[:40], d.get("usage",{}).get("completion_tokens"))' 2>&1)
echo "ready (PID $SPID, log $LOG), VRAM $(nvidia-smi --query-gpu=memory.used --format=csv,noheader), smoke: $out"
[[ "$out" == *391* ]]
