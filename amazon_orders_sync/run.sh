#!/usr/bin/with-contenv bashio
# Daily Amazon export -> private GitHub data repo. Secrets come from add-on options only.
set -u
export HOME=/data
export PATH=/opt/venv/bin:$PATH
export AMAZON_USERNAME="$(bashio::config 'amazon_username')"
export AMAZON_PASSWORD="$(bashio::config 'amazon_password')"
export AMAZON_OTP_SECRET_KEY="$(bashio::config 'amazon_otp_secret_key')"
RUN_HOUR="$(bashio::config 'run_hour')"
DAYS="$(bashio::config 'lookback_days')"
REPO="$(bashio::config 'github_repo')"
TOKEN="$(bashio::config 'github_token')"
WORK=/data/work

do_run() {
  bashio::log.info "Export starting"
  mkdir -p /data/out
  if ! amazon-orders check-session >/dev/null 2>&1; then
    bashio::log.info "No saved session; logging in"
    amazon-orders login || { bashio::log.error "Login failed (captcha, WAF or 2FA?)"; return 1; }
  fi
  amazon-orders orders --last-3-months --full-details -o json > /data/out/orders.json.tmp \
    && mv /data/out/orders.json.tmp /data/out/orders.json || { bashio::log.error "orders failed"; return 1; }
  amazon-orders transactions --days "$DAYS" -o json > /data/out/transactions.json.tmp \
    && mv /data/out/transactions.json.tmp /data/out/transactions.json || bashio::log.warning "transactions failed"
  if [ -n "$REPO" ] && [ -n "$TOKEN" ]; then
    rm -rf "$WORK"
    git clone --depth 1 "https://x-access-token:${TOKEN}@github.com/${REPO}.git" "$WORK" 2>&1 | sed "s/${TOKEN}/***/g"
    cp /data/out/*.json "$WORK"/ && cd "$WORK" \
      && git -c user.name=ha-amazon -c user.email=ha@localhost add -A \
      && (git -c user.name=ha-amazon -c user.email=ha@localhost commit -qm "Amazon export $(date -u +%F)" && git push -q origin HEAD 2>&1 | sed "s/${TOKEN}/***/g" || bashio::log.info "Nothing new to push")
    cd /
  else
    bashio::log.warning "github_repo/github_token not set; kept files in /data/out only"
  fi
  bashio::log.info "Export done"
}

[ "$(bashio::config 'run_now')" = "true" ] && do_run
while true; do
  now=$(date +%s)
  next=$(date -d "$(date +%F) ${RUN_HOUR}:00" +%s)
  [ "$next" -le "$now" ] && next=$((next + 86400))
  sleep $((next - now))
  do_run
done
