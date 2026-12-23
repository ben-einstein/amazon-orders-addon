#!/bin/bash
# Daily Amazon export -> private GitHub data repo. Secrets come from add-on options only.
set -u
OPT=/data/options.json
cfg() { jq -r --arg k "$1" '.[$k] // empty' "$OPT"; }
log() { echo "[$(date -u +%FT%TZ)] $*"; }
export HOME=/data
# HA Green is slow; the library defaults to a 30s browser challenge timeout.
export AMAZON_BROWSER_TIMEOUT=120
export AMAZON_USERNAME="$(cfg amazon_username)"
export AMAZON_PASSWORD="$(cfg amazon_password)"
export AMAZON_OTP_SECRET_KEY="$(cfg amazon_otp_secret_key)"
RUN_HOUR="$(cfg run_hour)"
DAYS="$(cfg lookback_days)"
REPO="$(cfg github_repo)"
TOKEN="$(cfg github_token)"
WORK=/data/work
# amazon-orders 6.x does NOT read AMAZON_USERNAME/PASSWORD from the environment; they must be CLI options.
AO() { amazon-orders --username "$AMAZON_USERNAME" --password "$AMAZON_PASSWORD" "$@" </dev/null; }
redact() { if [ -n "$TOKEN" ]; then sed "s/${TOKEN}/***/g"; else cat; fi; }

do_run() {
  log "Export starting (run.sh 0.1.8; user set: $([ -n "$AMAZON_USERNAME" ] && echo yes || echo NO); password set: $([ -n "$AMAZON_PASSWORD" ] && echo yes || echo NO); otp key set: $([ -n "$AMAZON_OTP_SECRET_KEY" ] && echo yes || echo no))"
  mkdir -p /data/out
  # Import a session created on another machine (drop cookies.json in the add-on's config folder).
  SD=/data/.config/amazonorders
  if [ -f /config/cookies.json ] && [ /config/cookies.json -nt "$SD/cookies.json" ]; then
    mkdir -p "$SD" && cp /config/cookies.json "$SD/cookies.json" && chmod 600 "$SD/cookies.json" \
      && log "Imported session from /config/cookies.json"
  fi
  if ! AO check-session --verify 2>&1 | tail -3 | grep -q "Amazon accepts"; then
    log "No saved session; logging in"
    AO login || { log "ERROR: login failed (captcha, WAF or 2FA?)"; return 1; }
  fi
  AO orders --last-3-months --full-details -o json > /data/out/orders.json.tmp \
    && mv /data/out/orders.json.tmp /data/out/orders.json || { log "ERROR: orders failed"; return 1; }
  AO transactions --days "$DAYS" -o json > /data/out/transactions.json.tmp \
    && mv /data/out/transactions.json.tmp /data/out/transactions.json || log "WARNING: transactions failed"
  if [ -n "$REPO" ] && [ -n "$TOKEN" ]; then
    rm -rf "$WORK"
    git clone --depth 1 "https://x-access-token:${TOKEN}@github.com/${REPO}.git" "$WORK" 2>&1 | redact
    cp /data/out/*.json "$WORK"/ && cd "$WORK" || return 1
    git add -A
    if git -c user.name=ha-amazon -c user.email=ha@localhost commit -qm "Amazon export $(date -u +%F)"; then
      git push -q origin HEAD 2>&1 | redact
    else
      log "Nothing new to push"
    fi
    cd /
  else
    log "WARNING: github_repo/github_token not set; kept files in /data/out only"
  fi
  log "Export done"
}

[ "$(cfg run_now)" = "true" ] && do_run
while true; do
  now=$(date +%s)
  next=$(date -d "$(date +%F) ${RUN_HOUR}:00" +%s)
  [ "$next" -le "$now" ] && next=$((next + 86400))
  sleep $((next - now))
  do_run
done
