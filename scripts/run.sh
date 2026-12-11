#!/bin/bash
# Usage: scripts/run.sh <run_dir> <data_dir> <label> "<script.R> [args]"
# Runs an R script in the Docker image with a 28 GB memory cap, logging
# output, a memory timeline (every 10 s), peak memory, and OOM kills.
set -u
run=$(realpath "$1"); data=$(realpath "$2"); label=$3; script=$4
name="tra-$(basename "$run")-$label"
log="$run/$label"
start=$(date +%s)
docker run --rm --name "$name" --memory=28g --memory-swap=28g \
  --user "$(id -u):$(id -g)" -v "$run":/project -v "$data":/project/data \
  trail-running-analysis bash -c "Rscript $script; rc=\$?; \
    echo PEAK_MEM_GB \$(awk '{printf \"%.2f\", \$1/2^30}' /sys/fs/cgroup/memory.peak); \
    grep oom_kill /sys/fs/cgroup/memory.events; exit \$rc" > "$log.log" 2>&1 &
pid=$!
: > "$log.mem"
while kill -0 $pid 2>/dev/null; do
  m=$(docker stats --no-stream --format '{{.MemUsage}}' "$name" 2>/dev/null)
  [ -n "$m" ] && echo "$(( $(date +%s) - start ))s $m" >> "$log.mem"
  sleep 10
done
wait $pid; rc=$?
echo "EXIT $rc ELAPSED $(( $(date +%s) - start ))s" | tee -a "$log.log"
