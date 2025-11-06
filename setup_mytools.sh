#!/data/data/com.termux/files/usr/bin/bash
# setup_mytools.sh
# Personal Termux toolbox installer for flash_break (by flashbreak650)
# Last updated: 2025-11-06
# Safe and ready to run on Termux

set -euo pipefail

OWNER_NAME="flash_break"
GITHUB_USER="flashbreak650"
REPO_NAME="flash_break-termux-tools"
BASE_DIR="$HOME/${OWNER_NAME}_Toolbox"
LOGFILE="$BASE_DIR/install_$(date +%Y%m%d_%H%M%S).log"

echo ">>> Installing Termux toolbox for $OWNER_NAME"
echo ">>> GitHub source: https://github.com/${GITHUB_USER}/${REPO_NAME}"
echo ">>> Log file: $LOGFILE"

mkdir -p "$BASE_DIR" "$BASE_DIR/logs"
touch "$LOGFILE"

log() { printf "%s\n" "$*" | tee -a "$LOGFILE"; }

# --- function: ensure command/package exists ---
ensure_cmd() {
  local cmd="$1"
  local pkg="$2"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log "Installing missing package: $pkg"
    pkg install -y "$pkg" || log "Failed to install: $pkg"
  else
    log "Found command: $cmd"
  fi
}

log ">>> Updating packages"
pkg update -y && pkg upgrade -y

log ">>> Checking required commands"
ensure_cmd git git
ensure_cmd curl curl
ensure_cmd whois whois
ensure_cmd dig dnsutils
ensure_cmd jq jq
ensure_cmd termux-open termux-api || true
pkg install -y w3m >/dev/null 2>&1 || log "w3m optional, skipped"

log ">>> Creating directory structure"
mkdir -p "$BASE_DIR"/{facebook_reports,site_reports,social_info,templates,scripts,logs}

# --- README ---
cat > "$BASE_DIR/README.txt" <<'README'
📦 flash_break Termux Toolbox

Folders:
 - facebook_reports : saved FB report templates & generated reports
 - site_reports     : WHOIS / DNS / HTTP header info
 - social_info      : saved public HTML of social profiles
 - templates        : ready report templates (Bangla & English)
 - scripts          : helper tools
 - logs             : saved outputs

Run tools with:
  bash scripts/<tool-name>.sh [arguments]

Example:
  bash scripts/report_facebook.sh "https://facebook.com/example" "অশ্লীল পোস্ট রিপোর্ট"
README

# --- Bangla & English templates ---
cat > "$BASE_DIR/templates/facebook_report_bn.txt" <<'BN'
প্রিয় ফেসবুক টিম,

আমি (আপনার নাম): __________________ একটি রিপোর্ট দিচ্ছি:
- রিপোর্ট করা অ্যাকাউন্ট: [FB username / profile link]
- সমস্যা: (অশ্লীলতা / হয়রানি / ভুয়া অ্যাকাউন্ট / স্প্যাম / ইত্যাদি)
- উদাহরণ পোস্ট/লিঙ্ক: [link(s)]
- দিন ও সময়: [date/time]
অনুরোধ করছি বিষয়টি তদন্ত করে ব্যবস্থা নিন।

ধন্যবাদ,
(আপনার নাম)
BN

cat > "$BASE_DIR/templates/facebook_report_en.txt" <<'EN'
Dear Facebook Team,

I am (your name): __________________. I would like to report the following:
- Account/Page: [FB username or profile link]
- Issue: (explicit content / harassment / impersonation / spam / etc.)
- Example link(s): [link(s)]
- Observed on: [date/time]

Please investigate and take appropriate action.

Thanks,
(Your name)
EN

# --- Script: report_facebook.sh ---
cat > "$BASE_DIR/scripts/report_facebook.sh" <<'RFB'
#!/data/data/com.termux/files/usr/bin/bash
# Usage: bash report_facebook.sh "<facebook-profile-url>" "<reason>"
OWNER_NAME="flash_break"
PROFILE_URL="$1"
REASON="${2:-Unspecified reason}"
OUT="$HOME/${OWNER_NAME}_Toolbox/facebook_reports/report_$(date +%Y%m%d_%H%M%S).txt"

if [ -z "$PROFILE_URL" ]; then
  echo "Usage: bash report_facebook.sh <facebook-profile-url> [reason]"
  exit 1
fi

echo "Creating report: $OUT"
cat > "$OUT" <<EOF
Reported target: $PROFILE_URL
Reason: $REASON
Reported at: $(date -u)
EOF

termux-open "$PROFILE_URL" >/dev/null 2>&1 || true
sleep 1
termux-open "https://www.facebook.com/help/contact/168173069032190" >/dev/null 2>&1 || true

echo "Report saved: $OUT"
RFB
chmod +x "$BASE_DIR/scripts/report_facebook.sh"

# --- Script: resolve_domain.sh ---
cat > "$BASE_DIR/scripts/resolve_domain.sh" <<'RDS'
#!/data/data/com.termux/files/usr/bin/bash
# Usage: bash resolve_domain.sh <domain>
OWNER_NAME="flash_break"
DOM="$1"
OUTDIR="$HOME/${OWNER_NAME}_Toolbox/site_reports"
TS=$(date +%Y%m%d_%H%M%S)
if [ -z "$DOM" ]; then
  echo "Usage: bash resolve_domain.sh <domain>"
  exit 1
fi
DOM_CLEAN=$(echo "$DOM" | sed -E 's#^https?://##; s#^www\.##; s#/.*##')
OUTFILE="$OUTDIR/${DOM_CLEAN}_$TS.txt"
{
  echo "+++ DIG RECORDS ($DOM_CLEAN) +++"
  dig +short "$DOM_CLEAN" A
  dig +short "$DOM_CLEAN" MX
  dig +short "$DOM_CLEAN" NS
  echo ""
  echo "+++ WHOIS (first 100 lines) +++"
  whois "$DOM_CLEAN" | head -n 100
  echo ""
  echo "+++ HTTP HEADERS (http/https) +++"
  curl -Is "http://$DOM_CLEAN" | head -n 20
  curl -Is "https://$DOM_CLEAN" | head -n 20
} > "$OUTFILE"
echo "Saved to: $OUTFILE"
RDS
chmod +x "$BASE_DIR/scripts/resolve_domain.sh"

# --- Script: save_public_profile.sh ---
cat > "$BASE_DIR/scripts/save_public_profile.sh" <<'SPP'
#!/data/data/com.termux/files/usr/bin/bash
# Usage: bash save_public_profile.sh "<url>"
OWNER_NAME="flash_break"
URL="$1"
OUTDIR="$HOME/${OWNER_NAME}_Toolbox/social_info"
if [ -z "$URL" ]; then
  echo "Usage: bash save_public_profile.sh <url>"
  exit 1
fi
FNAME="$(echo "$URL" | sed -E 's/https?:\/\///; s/[\/:?&]/_/g')_$(date +%Y%m%d_%H%M%S).html"
OUT="$OUTDIR/$FNAME"
curl -L --user-agent "Mozilla/5.0 (Termux)" "$URL" -o "$OUT"
echo "Saved HTML: $OUT"
SPP
chmod +x "$BASE_DIR/scripts/save_public_profile.sh"

# --- Script: list_tools.sh ---
cat > "$BASE_DIR/scripts/list_tools.sh" <<'LST'
#!/data/data/com.termux/files/usr/bin/bash
OWNER_NAME="flash_break"
echo "Available tools:"
ls -1 "$HOME/${OWNER_NAME}_Toolbox/scripts"
LST
chmod +x "$BASE_DIR/scripts/list_tools.sh"

# --- Done ---
log ">>> Installation complete!"
log "Toolbox created at: $BASE_DIR"

cat <<EOF

✅ Installation Complete!

📂 Toolbox Path:
  $BASE_DIR

🧰 Example usage:
  bash "$BASE_DIR/scripts/list_tools.sh"
  bash "$BASE_DIR/scripts/report_facebook.sh" "https://facebook.com/example" "অশ্লীল কনটেন্ট"
  bash "$BASE_DIR/scripts/resolve_domain.sh" example.com

🛑 Note:
This toolbox only gathers public info (WHOIS, DNS, public HTML).
Do not use for private data or illegal activities.

EOF
