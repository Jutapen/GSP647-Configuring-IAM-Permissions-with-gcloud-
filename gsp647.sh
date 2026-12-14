#!/usr/bin/env bash
# =============================================================================
#  GSP647 - Configuring IAM Permissions with gcloud
#  Credit : Jutapen
#  GitHub : https://github.com/Jutapen
# =============================================================================
#  Jalankan DUA kali dengan perintah yang sama:
#    1) Di Cloud Shell            -> membuat resource (lab-1..lab-4) dan IAM
#    2) Di SSH VM "centos-clean"  -> konfigurasi gcloud + variabel ~/.bashrc
#  Mode dipilih otomatis dari hostname. Paksa manual: GSP_MODE=vm atau
#  GSP_MODE=cloudshell, atau: curl ... | bash -s vm
#
#  Semua nilai (project, akun) diambil otomatis dari gcloud. Jika kosong,
#  script bertanya lewat terminal. Bisa juga lewat environment:
#  P1, P2, USER2, REGION1, ZONE1, ZONE_ALT, ZONE2, MACHINE.
# =============================================================================
set -e

# ---------- warna (nonaktif kalau output bukan terminal) ----------
if [ -t 1 ]; then USE_COLOR=1; else USE_COLOR=0; fi
paint() {
  if [ "$USE_COLOR" = 1 ]; then printf '\033[%sm%s\033[0m\n' "$1" "$2"; else printf '%s\n' "$2"; fi
}
info() { paint "36" "[INFO] $*"; }
ok()   { paint "32" "[ OK ] $*"; }
warn() { paint "33" "[WARN] $*"; }
err()  { paint "31" "[FAIL] $*" >&2; }
step() { echo; paint "1;35" "==> $*"; }

# ---------- input (selalu lewat /dev/tty agar jalan di curl | bash) ----------
ask() { # ask NAMA_VARIABEL "pertanyaan"
  local var="$1" q="$2" val
  val="${!var}"
  while [ -z "$val" ]; do
    read -r -p "$q: " val </dev/tty || { err "Tidak ada terminal untuk input."; exit 1; }
  done
  printf -v "$var" '%s' "$val"
}
pause() {
  echo
  read -r -p ">>> $* lalu tekan ENTER untuk lanjut... " _ </dev/tty || true
}

vm_exists() { gcloud compute instances describe "$1" --project "$2" --zone "$3" --format="value(name)" >/dev/null 2>&1; }

typeit() {
  if [ "$USE_COLOR" = 1 ]; then
    local s="$1" i
    for ((i = 0; i < ${#s}; i++)); do printf '%s' "${s:$i:1}"; sleep 0.02; done
    echo
  else
    echo "$1"
  fi
}

head_banner() {
  echo
  paint "1;36" "GSP647 - Configuring IAM Permissions with gcloud"
  paint "36" "Credit: Jutapen | https://github.com/Jutapen"
}

finish() { # finish "hasil penting" item1 item2 ...
  local result="$1"
  shift
  local art=(
    ' ____   ___  _   _ _____'
    '|  _ \ / _ \| \ | | ____|'
    '| | | | | | |  \| |  _|'
    '| |_| | |_| | |\  | |___'
    '|____/ \___/|_| \_|_____|'
  )
  local colors=(196 208 220 82 45) i
  echo
  for i in "${!art[@]}"; do
    if [ "$USE_COLOR" = 1 ]; then printf '\033[38;5;%sm%s\033[0m\n' "${colors[$i]}" "${art[$i]}"; else echo "${art[$i]}"; fi
  done
  echo
  if [ "$USE_COLOR" = 1 ]; then printf '\033[38;5;51m%s\033[0m\n' "GSP647 - Configuring IAM Permissions with gcloud"; else echo "GSP647 - Configuring IAM Permissions with gcloud"; fi
  echo
  local it
  for it in "$@"; do
    if [ "$USE_COLOR" = 1 ]; then printf '\033[38;5;82m✔ %s\033[0m\n' "$it"; else echo "✔ $it"; fi
  done
  echo
  echo "$result"
  echo
  if [ "$USE_COLOR" = 1 ]; then printf '\033[38;5;220m'; fi
  typeit "Jangan lupa mampir ke GitHub: https://github.com/Jutapen"
  if [ "$USE_COLOR" = 1 ]; then printf '\033[0m\033[38;5;213m'; fi
  echo "Credit: Jutapen"
  if [ "$USE_COLOR" = 1 ]; then printf '\033[0m'; fi
}

# =============================================================================
#  MODE 1: CLOUD SHELL
# =============================================================================
detect_user2() {
  local p u
  for p in "$P1" "$P2"; do
    [ -n "$p" ] || continue
    u="$(gcloud projects get-iam-policy "$p" --flatten="bindings[].members" \
      --format="value(bindings.members)" 2>/dev/null |
      grep '^user:student-' | sed 's/^user://' | grep -vx "$ACC" | head -1 || true)"
    if [ -n "$u" ]; then
      echo "$u"
      return 0
    fi
  done
  return 0
}

run_cloudshell() {
  command -v gcloud >/dev/null 2>&1 || { err "gcloud tidak ditemukan. Jalankan di Cloud Shell."; exit 1; }
  info "Mode: Cloud Shell"

  ACC="$(gcloud config get-value account 2>/dev/null || true)"
  [ -n "$ACC" ] || { err "Belum login. Jalankan: gcloud auth login"; exit 1; }

  # Deteksi project: P1 = yang punya VM centos-clean, P2 = project lab lainnya
  P1="${P1:-}"
  P2="${P2:-}"
  if [ -z "$P1" ] || [ -z "$P2" ]; then
    info "Mendeteksi project lab..."
    local cands p
    cands="$(gcloud projects list --filter="projectId:qwiklabs-gcp-*" --format="value(projectId)" 2>/dev/null || true)"
    if [ -z "$P1" ]; then
      for p in $cands; do
        if gcloud compute instances list --project "$p" --filter="name=centos-clean" \
          --format="value(name)" 2>/dev/null | grep -q centos-clean; then
          P1="$p"
          break
        fi
      done
    fi
    if [ -z "$P2" ]; then
      for p in $cands; do
        if [ "$p" != "$P1" ]; then
          P2="$p"
          break
        fi
      done
    fi
  fi
  if [ -z "$P1" ]; then P1="$(gcloud config get-value project 2>/dev/null || true)"; fi
  ask P1 "Project ID 1 (panel Lab setup and access)"
  ask P2 "Project ID 2 (panel Lab setup and access)"

  USER2="${USER2:-$(detect_user2)}"
  ask USER2 "Username 2 (panel Lab setup and access)"

  echo
  info "Akun aktif (Username 1) : $ACC"
  info "Project 1               : $P1"
  info "Project 2               : $P2"
  info "Username 2              : $USER2"
  pause "Periksa nilai di atas (Ctrl+C untuk batal)"

  # ---------- Task 1 ----------
  step "Task 1: konfigurasi region/zona & buat lab-1 di Project 1"
  gcloud --version | head -1
  gcloud config set compute/region "$REGION1"
  gcloud config set compute/zone "$ZONE1"
  if vm_exists lab-1 "$P1" "$ZONE1"; then
    warn "lab-1 sudah ada, dilewati."
  else
    gcloud compute instances create lab-1 --project "$P1" --zone "$ZONE1" --machine-type="$MACHINE"
  fi
  ok "lab-1 siap"

  # ---------- Task 3 ----------
  step "Task 3: bind roles/viewer user2 -> Project 2"
  gcloud projects add-iam-policy-binding "$P2" --member "user:$USER2" \
    --role=roles/viewer --condition=None >/dev/null
  ok "$USER2 = roles/viewer di $P2"

  pause "Klik 'Check my progress' untuk: lab-1"

  # ---------- Task 4 ----------
  step "Task 4: serviceAccountUser user2 pada Compute default SA Project 2"
  PN2="$(gcloud projects describe "$P2" --format="value(projectNumber)")"
  COMPUTE_SA2="${PN2}-compute@developer.gserviceaccount.com"
  gcloud iam service-accounts add-iam-policy-binding "$COMPUTE_SA2" --project "$P2" \
    --member "user:$USER2" --role=roles/iam.serviceAccountUser >/dev/null
  ok "serviceAccountUser -> user2 pada $COMPUTE_SA2"

  step "Task 4: review role custom devops"
  gcloud iam roles describe devops --project "$P2" --format="value(name)"

  step "Task 4: bind role custom devops user2 -> Project 2"
  gcloud projects add-iam-policy-binding "$P2" --member "user:$USER2" \
    --role="projects/$P2/roles/devops" --condition=None >/dev/null
  ok "user2 = projects/$P2/roles/devops"

  step "Task 4: buat lab-2 di Project 2"
  if vm_exists lab-2 "$P2" "$ZONE2"; then
    warn "lab-2 sudah ada, dilewati."
  else
    gcloud compute instances create lab-2 --project "$P2" --zone "$ZONE2" --machine-type="$MACHINE"
  fi
  ok "lab-2 siap"

  pause "Klik 'Check my progress' untuk: serviceAccountUser user2 dan lab-2"

  # ---------- Task 5 ----------
  step "Task 5: service account devops"
  SA="$(gcloud iam service-accounts list --project "$P2" --format="value(email)" --filter "displayName=devops")"
  [ -n "$SA" ] || { err "Service account devops tidak ditemukan di $P2"; exit 1; }
  info "SA = $SA"
  gcloud iam service-accounts add-iam-policy-binding "$COMPUTE_SA2" --project "$P2" \
    --member "serviceAccount:$SA" --role=roles/iam.serviceAccountUser >/dev/null
  ok "SA devops = serviceAccountUser pada Compute default SA"

  # ---------- Task 6 ----------
  step "Task 6: compute.instanceAdmin untuk SA devops & buat lab-3"
  gcloud projects add-iam-policy-binding "$P2" --member "serviceAccount:$SA" \
    --role=roles/compute.instanceAdmin --condition=None >/dev/null
  ok "SA devops = roles/compute.instanceAdmin"
  if vm_exists lab-3 "$P2" "$ZONE2"; then
    warn "lab-3 sudah ada, dilewati."
  else
    gcloud compute instances create lab-3 --project "$P2" --zone "$ZONE2" --machine-type="$MACHINE" \
      --service-account "$SA" --scopes "https://www.googleapis.com/auth/compute"
  fi
  ok "lab-3 memakai SA devops"

  pause "Klik 'Check my progress' untuk: SA devops serviceAccountUser dan lab-3"

  # ---------- Task 7 ----------
  step "Task 7: SSH ke lab-3 via IAP lalu buat lab-4 dari dalam VM"
  if vm_exists lab-4 "$P2" "$ZONE2"; then
    warn "lab-4 sudah ada, dilewati."
  else
    local done_ssh=0 n
    for n in 1 2 3 4 5 6; do
      info "Percobaan SSH $n/6 ..."
      if gcloud compute ssh lab-3 --project "$P2" --zone "$ZONE2" --tunnel-through-iap --quiet \
        --command "gcloud config list; gcloud compute instances create lab-4 --project $P2 --zone $ZONE2 --machine-type=$MACHINE --quiet; gcloud compute instances list --project $P2" \
        </dev/null; then
        done_ssh=1
        break
      fi
      sleep 20
    done
    if [ "$done_ssh" != 1 ]; then
      err "SSH via IAP gagal. Manual: gcloud compute ssh lab-3 --zone $ZONE2 --tunnel-through-iap, lalu buat lab-4."
      exit 1
    fi
  fi
  ok "lab-4 dibuat dari dalam lab-3"

  warn "LANGKAH WAJIB BERIKUTNYA: jalankan perintah yang SAMA di SSH VM centos-clean"
  warn "(Compute Engine > VM instances > centos-clean > SSH), lalu klik semua Check my progress."

  finish "Instance Project 1: $(gcloud compute instances list --project "$P1" --format='value(name)' | tr '\n' ' ')
Instance Project 2: $(gcloud compute instances list --project "$P2" --format='value(name)' | tr '\n' ' ')" \
    "lab-1 dibuat di Project 1 ($ZONE1)" \
    "User2 = viewer + serviceAccountUser + role custom devops di Project 2" \
    "lab-2 dibuat di Project 2" \
    "SA devops = serviceAccountUser + compute.instanceAdmin" \
    "lab-3 memakai SA devops, lab-4 dibuat dari dalam lab-3"
}

# =============================================================================
#  MODE 2: VM centos-clean
# =============================================================================
run_vm() {
  command -v gcloud >/dev/null 2>&1 || { err "gcloud tidak ditemukan. Jalankan di SSH VM centos-clean."; exit 1; }
  info "Mode: VM centos-clean (user: $(whoami))"

  P2="${P2:-${PROJECTID2:-}}"
  USER2="${USER2:-${USERID2:-}}"
  if [ -f "$HOME/.bashrc" ]; then
    if [ -z "$P2" ]; then
      P2="$(grep -E '^export PROJECTID2=' "$HOME/.bashrc" | tail -1 | cut -d= -f2- || true)"
    fi
    if [ -z "$USER2" ]; then
      USER2="$(grep -E '^export USERID2=' "$HOME/.bashrc" | tail -1 | cut -d= -f2- || true)"
    fi
  fi
  ask P2 "Project ID 2 (panel Lab setup and access)"
  ask USER2 "Username 2 (panel Lab setup and access)"
  info "Project 2  : $P2"
  info "Username 2 : $USER2"

  local CFG="$HOME/.config/gcloud/configurations/config_user2"

  step "Task 1: ganti zona default ke zona lain di region yang sama"
  gcloud config configurations activate default --quiet >/dev/null 2>&1 || true
  gcloud config set compute/region "$REGION1" --quiet
  gcloud config set compute/zone "$ZONE_ALT" --quiet
  gcloud config list
  cat "$HOME/.config/gcloud/configurations/config_default"

  step "Task 2: buat konfigurasi user2"
  if gcloud config configurations list --format="value(name)" | grep -qx user2; then
    warn "Konfigurasi user2 sudah ada."
  else
    gcloud config configurations create user2 --no-activate
  fi
  gcloud config set account "$USER2" --configuration=user2 --quiet
  gcloud config set project "$P2" --configuration=user2 --quiet 2>/dev/null || true
  if [ -f "$CFG" ] && ! grep -q '^\[compute\]' "$CFG"; then
    printf '\n[compute]\nregion = %s\nzone = %s\n' "$REGION1" "$ZONE_ALT" >>"$CFG"
  fi
  cat "$CFG"
  gcloud config configurations list

  step "Task 3: simpan PROJECTID2 & USERID2 di ~/.bashrc"
  touch "$HOME/.bashrc"
  sed -i '/^export PROJECTID2=/d;/^export USERID2=/d' "$HOME/.bashrc"
  echo "export PROJECTID2=$P2" >>"$HOME/.bashrc"
  echo "export USERID2=$USER2" >>"$HOME/.bashrc"
  grep -E '^export (PROJECTID2|USERID2)=' "$HOME/.bashrc"

  step "Task 3: install jq (sesuai lab)"
  if command -v jq >/dev/null 2>&1; then
    warn "jq sudah terpasang."
  else
    sudo yum -y install epel-release </dev/null || warn "epel-release gagal, lanjut"
    sudo yum -y install jq </dev/null || warn "jq gagal, tidak memengaruhi check"
  fi

  step "Task 5: project default = Project 2"
  gcloud config configurations activate default --quiet >/dev/null 2>&1 || true
  gcloud config set project "$P2" --quiet || true
  gcloud config list

  pause "Klik 'Check my progress' pada semua item yang tersisa"

  finish "PROJECTID2=$P2
USERID2=$USER2
Konfigurasi gcloud: default (aktif), user2" \
    "Zona default diganti ($ZONE_ALT)" \
    "Konfigurasi user2 dibuat" \
    "PROJECTID2 & USERID2 tersimpan di ~/.bashrc" \
    "Project default = Project 2"
}

# =============================================================================
main() {
  MODE="${GSP_MODE:-${1:-auto}}"
  if [ "$MODE" = "auto" ]; then
    case "$(hostname 2>/dev/null)" in
      centos-clean*) MODE="vm" ;;
      *) MODE="cloudshell" ;;
    esac
  fi

  REGION1="${REGION1:-us-east1}"
  ZONE1="${ZONE1:-us-east1-c}"
  ZONE_ALT="${ZONE_ALT:-us-east1-b}"
  ZONE2="${ZONE2:-us-west1-a}"
  MACHINE="${MACHINE:-e2-standard-2}"
  ask REGION1 "Region"
  ask ZONE1 "Zona lab-1"
  ask ZONE_ALT "Zona pengganti (region sama)"
  ask ZONE2 "Zona lab-2/3/4"

  head_banner
  case "$MODE" in
    cloudshell) run_cloudshell ;;
    vm) run_vm ;;
    *) err "Mode tidak dikenal: $MODE (pakai cloudshell atau vm)"; exit 1 ;;
  esac
}

main "$@"
