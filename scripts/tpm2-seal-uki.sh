#!/bin/bash
# Seal a passphrase to TPM2 using PolicyAuthorize and predicted PCR11 digests.
# Outputs sealed blobs plus policy/sig files ready for initramfs consumption.

set -euo pipefail

SCRIPT_NAME=$(basename "$0")
DEFAULT_KERNEL=$(uname -r)
DEFAULT_OUTPUT_DIR="/etc/uki"
DEFAULT_PHASE=":"
DEFAULT_PREFIX="zfsroot"
DEFAULT_OS_RELEASE="/etc/os-release"
DEFAULT_CMDLINE="/etc/kernel/cmdline"
DEFAULT_SIGNING_KEY="/etc/kernel/secureboot/db.key.pem"
DEFAULT_SIGNING_CERT="/etc/kernel/secureboot/db.crt.pem"
DEFAULT_SIGNING_PUBKEY="/etc/kernel/secureboot/db_pubkey.pem"
DEFAULT_TPM_DEVICE="auto"

usage() {
  cat <<USAGE
Usage: $SCRIPT_NAME [OPTIONS]

Seal a passphrase with a PCR11 PolicyAuthorize flow suitable for the initramfs
helper. Without --passphrase/--stdin the script prompts interactively.

Options:
  --kernel VERSION          Target kernel (default: $(uname -r))
  --linux PATH              Path to vmlinuz image (default: /boot/vmlinuz-<kernel>)
  --initrd PATH             Path to initrd image (default: /boot/initrd.img-<kernel>)
  --cmdline PATH            Kernel cmdline file (default: /etc/kernel/cmdline)
  --os-release PATH         os-release file (default: /etc/os-release)
  --phase NAME              systemd-measure phase (default: ":")
  --output-dir PATH         Destination directory (default: /etc/uki)
  --prefix NAME             Output prefix (default: zfsroot)
  --passphrase FILE         Read passphrase from file (newline stripped)
  --stdin                   Read passphrase from stdin (single line)
  --prompt                  Force interactive prompt (default behaviour)
  --signing-key PATH        Private key signing PCR policy (default: /etc/kernel/secureboot/db.key.pem)
  --signing-cert PATH       Certificate for deriving pubkey (default: /etc/kernel/secureboot/db.crt.pem)
  --signing-pubkey PATH     Public key used by PolicyAuthorize (default: /etc/kernel/secureboot/db_pubkey.pem)
  --tpm-device PATH         TPM device (default: auto)
  --pcr-digest HEX          Override predicted PCR digest with provided hex string
  --dry-run                 Show PCR digest and exit
  -h, --help                Show this help
USAGE
}

log() { echo "[seal-uki] $*"; }
err() { echo "[seal-uki] ERROR: $*" >&2; exit 1; }

KERNEL="$DEFAULT_KERNEL"
LINUX=""
INITRD=""
CMDLINE_FILE="$DEFAULT_CMDLINE"
OS_RELEASE="$DEFAULT_OS_RELEASE"
PHASE="$DEFAULT_PHASE"
OUTPUT_DIR="$DEFAULT_OUTPUT_DIR"
PREFIX="$DEFAULT_PREFIX"
PASSPHRASE_MODE="prompt"  # prompt|file|stdin
PASSPHRASE_FILE=""
SIGNING_KEY="$DEFAULT_SIGNING_KEY"
SIGNING_CERT="$DEFAULT_SIGNING_CERT"
SIGNING_PUBKEY="$DEFAULT_SIGNING_PUBKEY"
TPM_DEVICE="$DEFAULT_TPM_DEVICE"
USER_DIGEST=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --kernel) KERNEL="$2"; shift 2 ;;
    --linux) LINUX="$2"; shift 2 ;;
    --initrd) INITRD="$2"; shift 2 ;;
    --cmdline) CMDLINE_FILE="$2"; shift 2 ;;
    --os-release) OS_RELEASE="$2"; shift 2 ;;
    --phase) PHASE="$2"; shift 2 ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    --prefix) PREFIX="$2"; shift 2 ;;
    --passphrase) PASSPHRASE_MODE="file"; PASSPHRASE_FILE="$2"; shift 2 ;;
    --stdin) PASSPHRASE_MODE="stdin"; shift ;;
    --prompt) PASSPHRASE_MODE="prompt"; shift ;;
    --signing-key) SIGNING_KEY="$2"; shift 2 ;;
    --signing-cert) SIGNING_CERT="$2"; shift 2 ;;
    --signing-pubkey) SIGNING_PUBKEY="$2"; shift 2 ;;
    --tpm-device) TPM_DEVICE="$2"; shift 2 ;;
    --pcr-digest) USER_DIGEST="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) err "Unknown option: $1" ;;
  esac
done

LINUX=${LINUX:-"/boot/vmlinuz-$KERNEL"}
INITRD=${INITRD:-"/boot/initrd.img-$KERNEL"}

for path in "$LINUX" "$INITRD" "$CMDLINE_FILE" "$OS_RELEASE"; do
  [ -f "$path" ] || err "Required file missing: $path"
done

for tool in /usr/lib/systemd/systemd-measure tpm2_createprimary tpm2_create tpm2_load tpm2_startauthsession \
            tpm2_policypcr tpm2_policyauthorize tpm2_createpolicy tpm2_unseal tpm2_flushcontext \
            tpm2_loadexternal openssl python3 xxd; do
  if ! command -v "$tool" >/dev/null 2>&1 && [ ! -x "$tool" ]; then
    err "Tool required but missing: $tool"
  fi
done

[ -f "$SIGNING_KEY" ] || err "Signing key not found: $SIGNING_KEY"
if [ ! -f "$SIGNING_PUBKEY" ]; then
  if [ -f "$SIGNING_CERT" ]; then
    log "Extracting public key from $SIGNING_CERT"
    openssl x509 -in "$SIGNING_CERT" -pubkey -noout > "$SIGNING_PUBKEY"
  else
    err "Signing public key not found: $SIGNING_PUBKEY"
  fi
fi

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

UNAME_FILE="$TMPDIR/uname.txt"
printf '%s' "$KERNEL" > "$UNAME_FILE"

MEASURE_JSON=$(/usr/lib/systemd/systemd-measure calculate \
  --phase "$PHASE" \
  --bank=sha256 \
  --linux "$LINUX" \
  --initrd "$INITRD" \
  --osrel "$OS_RELEASE" \
  --cmdline "$CMDLINE_FILE" \
  --uname "$UNAME_FILE" \
  --json=short)

PCR_DIGEST=$(python3 -c 'import json,sys; data=json.load(sys.stdin); print(data["sha256"][0]["hash"])' <<<"$MEASURE_JSON") || \
  err "Failed to parse PCR digest"
PCR_DIGEST=$(echo "$PCR_DIGEST" | tr '[:lower:]' '[:upper:]')

if [ -n "$USER_DIGEST" ]; then
  PCR_DIGEST=$(echo "${USER_DIGEST#0x}" | tr '[:lower:]' '[:upper:]')
fi

log "Predicted PCR11 ($PHASE) digest: $PCR_DIGEST"

if [ "$DRY_RUN" -eq 1 ]; then
  exit 0
fi

case "$PASSPHRASE_MODE" in
  file)
    [ -f "$PASSPHRASE_FILE" ] || err "Passphrase file not found: $PASSPHRASE_FILE"
    PASSPHRASE=$(tr -d '\n' < "$PASSPHRASE_FILE") ;;
  stdin)
    if ! IFS= read -r PASSPHRASE; then
      err "Failed to read passphrase from stdin"
    fi ;;
  prompt)
    printf 'Enter passphrase: ' >&2
    stty -echo
    IFS= read -r PASSPHRASE || PASSPHRASE=""
    stty echo
    printf '\n' >&2
    [ -n "$PASSPHRASE" ] || err "Empty passphrase"
    printf 'Confirm passphrase: ' >&2
    stty -echo
    IFS= read -r CONFIRM || CONFIRM=""
    stty echo
    printf '\n' >&2
    [ "$PASSPHRASE" = "$CONFIRM" ] || err "Passphrases do not match" ;;
  *) err "Unknown passphrase mode" ;;
esac

PASSPHRASE=${PASSPHRASE%$'\r'}  # strip CR if present
[ -n "$PASSPHRASE" ] || err "Passphrase must not be empty"

TPM_ARGS=()
if [ "$TPM_DEVICE" != "auto" ]; then
  TPM_ARGS+=("--tcti" "device:$TPM_DEVICE")
fi

PRIMARY_CTX="$TMPDIR/primary.ctx"
SEALED_PUB="$TMPDIR/${PREFIX}.sealed.pub"
SEALED_PRIV="$TMPDIR/${PREFIX}.sealed.priv"
SIGNING_CTX="$TMPDIR/signing.ctx"
SIGNING_NAME="$TMPDIR/signing.name"
AUTHORIZE_POLICY="$TMPDIR/authorize.policy"
PCR_POLICY="$TMPDIR/pcr.policy"
PCR_SIGNATURE="$TMPDIR/pcr.signature"
PCR_BIN="$TMPDIR/pcr.bin"

log "Creating TPM primary object"
tpm2_createprimary -Q -C o -g sha256 -G ecc -c "$PRIMARY_CTX" "${TPM_ARGS[@]}"

log "Loading signing authority public key"
tpm2_loadexternal -Q -C o -G rsa -u "$SIGNING_PUBKEY" -c "$SIGNING_CTX" -n "$SIGNING_NAME" "${TPM_ARGS[@]}"

log "Deriving PolicyAuthorize digest"
tpm2_startauthsession -Q -S "$TMPDIR/authorize.session" "${TPM_ARGS[@]}"
tpm2_policyauthorize -Q -S "$TMPDIR/authorize.session" -n "$SIGNING_NAME" -L "$AUTHORIZE_POLICY" "${TPM_ARGS[@]}"
tpm2_flushcontext "$TMPDIR/authorize.session" "${TPM_ARGS[@]}"

log "Building PCR policy for predicted digest"
printf '%s' "$PCR_DIGEST" | xxd -r -p > "$PCR_BIN"
tpm2_createpolicy --policy-pcr -l sha256:11 -f "$PCR_BIN" -L "$PCR_POLICY" "${TPM_ARGS[@]}"

log "Signing PCR policy with $SIGNING_KEY"
openssl dgst -sha256 -sign "$SIGNING_KEY" -out "$PCR_SIGNATURE" "$PCR_POLICY"

log "Sealing passphrase"
printf '%s' "$PASSPHRASE" | tpm2_create -Q -C "$PRIMARY_CTX" -i- -L "$AUTHORIZE_POLICY" \
  -u "$SEALED_PUB" -r "$SEALED_PRIV" "${TPM_ARGS[@]}"

PASSPHRASE=""

mkdir -p "$OUTPUT_DIR"
PUB_DEST="$OUTPUT_DIR/${PREFIX}-sealed.pub"
PRIV_DEST="$OUTPUT_DIR/${PREFIX}-sealed.priv"
POLICY_DEST="$OUTPUT_DIR/${PREFIX}-pcr.policy"
SIG_DEST="$OUTPUT_DIR/${PREFIX}-pcr.signature"
AUTH_DEST="$OUTPUT_DIR/${PREFIX}-authorize.policy"
DIGEST_DEST="$OUTPUT_DIR/${PREFIX}-pcr11.txt"

install -m 0644 "$SEALED_PUB" "$PUB_DEST"
install -m 0600 "$SEALED_PRIV" "$PRIV_DEST"
install -m 0644 "$PCR_POLICY" "$POLICY_DEST"
install -m 0644 "$PCR_SIGNATURE" "$SIG_DEST"
install -m 0644 "$AUTHORIZE_POLICY" "$AUTH_DEST"
printf '%s\n' "$PCR_DIGEST" > "$DIGEST_DEST"
chmod 0640 "$DIGEST_DEST" 2>/dev/null || true

log "Sealed artefacts written:"
log "  Public blob:    $PUB_DEST"
log "  Private blob:   $PRIV_DEST"
log "  PCR policy:     $POLICY_DEST"
log "  PCR signature:  $SIG_DEST"
log "  Authorize hash: $AUTH_DEST"
log "  Digest record:  $DIGEST_DEST"

cat <<EOM
Update /etc/uki/tpm-unseal.conf with:
ZFS_SEALED_PUBLIC_NAME="$(basename "$PUB_DEST")"
ZFS_SEALED_PRIVATE_NAME="$(basename "$PRIV_DEST")"
PCR_POLICY_NAME="$(basename "$POLICY_DEST")"
PCR_SIGNATURE_NAME="$(basename "$SIG_DEST")"
PCR_DIGEST_NAME="$(basename "$DIGEST_DEST")"
TPM_SECRET_OUTPUT="/run/zfs-sealed/$(basename "$PREFIX").plain"
EOM

log "Sealing complete"
