#!/usr/bin/env bash
# Copy the shareable part of this working folder into the public repo, in a structured layout.
# Re-run after new results; it only adds/overwrites files in the repo (git shows what changed).
#   ./export-to-repo.sh [repo dir]   (default ~/Downloads/local-llm-bench)
# Left out on purpose: binaries and llama.cpp builds, model/eval data (eval-data/), third-party clones
# (benchkit-src, bonsai-ada-surgery, mcode-sandbox-dist), server logs (some print a local API key),
# the PatchEval dataset (hidden tests stay with BenchKit), backups and aborted runs.
set -euo pipefail
SRC=$(cd "$(dirname "$0")" && pwd)
DST=${1:-$HOME/Downloads/local-llm-bench}
mkdir -p "$DST"/{docs,scripts,reports/charts,patches,data/{benchkit-results,agent-eval,runs,logs}}
cd "$SRC"
cpf() { command cp -f "$@"; }

# docs: lab notes, guides, summaries, handovers (the old README becomes the lab notebook)
for f in *.md; do
  grep -q -e 'Claude Code CLI Session' -e '^Session ID: ' "$f" && continue   # chat session summaries stay private
  case "$f" in README.md) cpf "$f" "$DST/docs/lab-notebook.md" ;; *) cpf "$f" "$DST/docs/" ;; esac
done
cpf "2026-10-31 10:00 Summary Benchmak IQ3_XXS IQ3_S U" "$DST/docs/2026-10-31_10-00_Summary_IQ3_XXS_IQ3_S_UD-IQ4_XS.md"

# scripts and run configs (except this exporter and backups)
for f in *.sh *.py *.yaml; do
  [ "$f" = export-to-repo.sh ] && continue
  cpf "$f" "$DST/scripts/"
done

# per-model tuned profiles (serve.sh / studio-sync.py)
mkdir -p "$DST/profiles"; cpf profiles/*.json profiles/README.md "$DST/profiles/"

# report generators, data and rendered pages
cpf reports/*.py reports/*.json reports/*.md reports/*.html "$DST/reports/"
rm -f "$DST"/reports/*post-draft*.md   # drafts of community posts stay private
cpf reports/charts/*.svg "$DST/reports/charts/"

# patches: llama.cpp, BenchKit (diff against v0.2.0, incl. committed local work; also on github.com/SvenMeyer/BenchKit
# branch xps15-local-patches), PatchEval dataset fix
cpf *.patch "$DST/patches/"
git -C benchkit-src/BenchKit diff v0.2.0 > "$DST/patches/benchkit-v0.2.0-local.diff"
cpf benchkit-src/BenchKit/src/benchkit/mcode_agent.py "$DST/patches/benchkit-mcode_agent.py"
cpf benchkit-src/BenchKit/src/benchkit/claude_agent.py "$DST/patches/benchkit-claude_agent.py"
cpf patcheval-dataset/pilot-20-local1/hidden-tests/pygments-2828.patch "$DST/patches/patcheval-pygments-2828-hidden-test.patch"

# raw BenchKit results (full agent transcripts in results.json)
for d in benchkit-src/BenchKit/results/*/; do
  n=$(basename "$d"); mkdir -p "$DST/data/benchkit-results/$n"
  cpf "$d"results.json "$d"results.csv "$DST/data/benchkit-results/$n/"
done

# agent-suite results, run summaries, thermal/power/VRAM traces, benchmark logs (no server logs)
cpf llama-agent-eval-*.jsonl pi-agent-eval-*.jsonl "$DST/data/agent-eval/"
# never public (hardware serial number, disk/LUKS UUIDs, thermald debug logs): see 2026-11-24_handover_neon.md "Public Repo Hygiene"
private() { case "$1" in BIOS-Check*|sen6-diag-turbostat*|sen6-thermald-*.log|sen6-install-thermald.log|sen6-gpu-cpu-cap.log|sen6-gpu-cpu-cap-telemetry.txt) return 0 ;; esac; return 1; }
for f in *.txt *.tsv *.power *.ceiling *.vram; do
  case "$f" in *aborted*) continue ;; esac
  private "$f" && continue
  cpf "$f" "$DST/data/runs/"
done
for f in *.log; do
  case "$f" in llama-serve-*|medgemma2-serve-*|serve-*|*ternary*|*aborted*) continue ;; esac   # no server logs
  private "$f" && continue
  cpf "$f" "$DST/data/logs/"
done

# fix relative Markdown links for the new layout
python3 - "$DST" <<'EOF'
import os, re, sys
from pathlib import Path
dst = Path(sys.argv[1])
where = {}
for p in dst.rglob("*"):
    if p.is_file() and ".git" not in p.parts:
        where.setdefault(p.name, p)
where["README.md"] = dst / "docs" / "lab-notebook.md"
link = re.compile(r"\]\((?!https?://|#|mailto:)([^)\s]+?)(#[^)]*)?\)")
for md in (dst / "docs").glob("*.md"):
    text = md.read_text()
    def fix(m):
        target, frag = m.group(1), m.group(2) or ""
        if target.endswith("/") and (dst / target).is_dir():
            return "](" + os.path.relpath(dst / target, md.parent) + "/" + frag + ")"
        new = where.get(os.path.basename(target))
        if not new:
            return m.group(0)
        return "](" + os.path.relpath(new, md.parent) + frag + ")"
    md.write_text(link.sub(fix, text))
EOF

# redact disk-encryption UUIDs (df output in run logs), and drop any never-public file left from an older export
grep -rIl --exclude-dir=.git -E 'luks-[0-9a-f-]{36}' "$DST" | xargs -r sed -i -E 's/luks-[0-9a-f-]{36}/luks-REDACTED/g'
for f in "$DST"/data/runs/* "$DST"/data/logs/*; do private "$(basename "$f")" && rm -f "$f"; done
if grep -rIlE -i -e 'Serial Number: +[A-Z0-9]' -e 'product_uuid|board_serial|service tag: *[A-Z0-9]' --exclude-dir=.git "$DST"; then
  echo "STOP: serial-number-like strings found in the files above" >&2; exit 1
fi

# last line of defence: refuse to finish if anything key-like got copied
if grep -rIlE -e 'sk-or-v1-[A-Za-z0-9]{10,}' -e 'sk-[A-Za-z0-9_-]{30,}' -e 'gh[pousr]_[A-Za-z0-9]{20,}' \
     -e 'hf_[A-Za-z0-9]{20,}' -e 'vck_[A-Za-z0-9]{10,}' -e 'Bearer [A-Za-z0-9._-]{24,}' --exclude-dir=.git "$DST"; then
  echo "STOP: key-like strings found in the files above" >&2; exit 1
fi
du -sh "$DST" --exclude=.git
