#!/usr/bin/env bash
# Deploys this project to Onyx testnet or Gno.land mainnet, one package at a
# time, waiting for each to go live before the next (new packages are parked
# until an approval bot enables them, and each package here imports the one
# before).
#
#   scripts/deploy.sh <g1address> <gnokey key name> [testnet|mainnet]
#
# Default is testnet. Mainnet paths are permanent: run the full flow on
# testnet first, and deploy to mainnet with the same key.
#
# gnokey asks for the key's password once per package. A package that is
# already live is skipped, so the script can be re-run after a failure.
set -euo pipefail

addr="${1:?usage: $0 <g1address> <key name>}"
key="${2:?usage: $0 <g1address> <key name>}"
net="${3:-testnet}"
case "$net" in
  testnet) chainid=onyx-1;     rpc="https://rpc.onyx.testnets.gno.land"; web="https://onyx.testnets.gno.land"; netname="Onyx testnet" ;;
  mainnet) chainid=gnoland-1;  rpc="https://rpc.gno.land";               web="https://gno.land";               netname="Gno.land mainnet" ;;
  *) echo "network must be testnet or mainnet, not $net" >&2; exit 1 ;;
esac
# RPC URLs have no :443 - gnokey hangs with it.
root="$(cd "$(dirname "$0")/.." && pwd)"
# Onyx runs gno v1.8.1-rc.1 and refuses transactions signed by gnokey older
# than v1.7.1 ("non-canonical encoding"). ../.tools/bin/gnokey is built from
# that release; set GNOKEY to use another.
gnokey="${GNOKEY:-$root/../.tools/bin/gnokey}"
[ -x "$gnokey" ] || { echo "gnokey not found at $gnokey; build it from gno v1.8.1-rc.1 or set GNOKEY" >&2; exit 1; }

status() {
  # The RPC takes query data hex-encoded.
  curl -s -m 20 "$rpc/abci_query?path=%22vm/qpkgmeta_json%22&data=0x$(printf '%s' "$1" | xxd -p | tr -d '\n')" |
    python3 -c 'import sys,json,base64
r=json.load(sys.stdin)["result"]["response"]["ResponseBase"]
d=r.get("Data")
print(json.loads(base64.b64decode(d)).get("status","?") if d else "error: "+str(r.get("Log") or r.get("Error"))[:200])' 2>/dev/null || echo "unreachable"
}

if ! curl -s -m 20 -o /dev/null "$rpc/health"; then
  echo "The $netname RPC ($rpc) is not answering right now, so nothing was sent. Try again later." >&2
  exit 1
fi
balance=$(curl -s -m 20 "$rpc/abci_query?path=%22bank/balances/$addr%22" |
  python3 -c 'import sys,json,base64;d=json.load(sys.stdin)["result"]["response"]["ResponseBase"].get("Data");print(json.loads(base64.b64decode(d)) if d else "")')
echo "Balance of $addr: ${balance:-none}"
if [ -z "$balance" ] || [ "$balance" = '""' ]; then
  if [ "$net" = testnet ]; then
    echo "This address has no GNOT on Onyx. Get some at $web/faucet first." >&2
  else
    echo "This address has no GNOT on mainnet yet. The organizers send it to the address that deployed on testnet." >&2
  fi
  exit 1
fi
if [ "$net" = mainnet ]; then
  echo
  echo "MAINNET: package paths are permanent and cannot be changed after deploy."
  echo "Deploy only code that already ran the full flow on testnet."
  read -r -p "Type 'mainnet' to continue: " ok
  [ "$ok" = mainnet ] || { echo "Stopped; nothing was sent."; exit 1; }
fi

"$root/scripts/set-namespace.sh" "$addr" "$key" >/dev/null
out="$root/build/$addr"

# The package list comes in on fd 3, so gnokey keeps the terminal for its
# password prompt.
while read -r pkg <&3; do
  [ -z "$pkg" ] && continue
  kind="${pkg%%/*}"; name="${pkg##*/}"
  path="gno.land/$kind/$addr/$name"
  s=$(status "$path")
  echo
  echo "== $path ($s)"
  if [ "$s" = "live" ]; then echo "already live, skipping"; continue; fi
  if [ "$s" = "unreachable" ] || [ "${s#error}" != "$s" ]; then
    echo "The $netname RPC ($rpc) is not answering, so nothing was sent. Try again later." >&2
    exit 1
  fi
  if [ "$s" = "absent" ]; then
    "$gnokey" maketx addpkg -pkgpath "$path" -pkgdir "$out/gno.land/$kind/$addr/$name" \
      -gas-fee 1000000ugnot -gas-wanted 100000000 -broadcast -chainid "$chainid" \
      -remote "$rpc" "$key"
  fi
  echo -n "waiting for the approval bot"
  for _ in $(seq 1 60); do
    s=$(status "$path")
    [ "$s" = "live" ] && break
    echo -n "."; sleep 5
  done
  echo
  if [ "$s" != "live" ]; then
    if [ "$s" = "unreachable" ]; then
      echo "The $netname RPC ($rpc) stopped answering, so the status is unknown. Your package was sent; re-run this script later and it will pick up from here." >&2
    else
      echo "$path is still \"$s\" (waiting for the $netname approval bot) after 5 minutes. Re-run this script later; it will pick up from here." >&2
    fi
    exit 1
  fi
  echo "live: $web/$kind/$addr/$name"
done 3< "$root/scripts/deploy-order.txt"

echo
echo "All packages live on $netname."
