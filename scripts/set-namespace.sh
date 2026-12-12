#!/usr/bin/env bash
# Copies gno.land/ to build/<address>/ with the placeholder namespace
# "tavern" replaced by your g1 address (Gno only lets an address deploy
# under gno.land/{p,r}/<that address>/), then prints the deploy commands in
# the order listed in scripts/deploy-order.txt. It broadcasts nothing.
#
#   scripts/set-namespace.sh g1yourAddress [key-name] [testnet|mainnet]
set -euo pipefail

addr="${1:?usage: $0 <g1address> [gnokey key name]}"
key="${2:-mykey}"
net="${3:-testnet}"
[[ "$addr" =~ ^g1[0-9a-z]{38}$ ]] || { echo "not a lowercase g1 address: $addr" >&2; exit 1; }

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/build/$addr"
rm -rf "$out"
mkdir -p "$out"
cp -R "$root/gno.land" "$out/"
find "$out" -name .DS_Store -delete

find "$out" -type f \( -name '*.gno' -o -name 'gnomod.toml' \) -print0 |
  xargs -0 sed -i.bak -e "s#gno.land/p/tavern/#gno.land/p/$addr/#g" \
                      -e "s#gno.land/r/tavern/#gno.land/r/$addr/#g" \
                      -e "s#\"/r/tavern/#\"/r/$addr/#g" \
                      -e "s#(/r/tavern/#(/r/$addr/#g"
find "$out" -name '*.bak' -delete
for d in p r; do
  [ -d "$out/gno.land/$d/tavern" ] && mv "$out/gno.land/$d/tavern" "$out/gno.land/$d/$addr"
done

if grep -rnE 'gno\.land/[pr]/tavern/|/r/tavern/' "$out"; then
  echo "warning: placeholder namespace left in the lines above" >&2
fi

case "$net" in
  testnet) chainid=onyx-1;    rpc=https://rpc.onyx.testnets.gno.land; netname="Onyx testnet" ;;
  mainnet) chainid=gnoland-1; rpc=https://rpc.gno.land;               netname="Gno.land mainnet; paths are permanent" ;;
  *) echo "network must be testnet or mainnet" >&2; exit 1 ;;
esac
echo "Wrote $out"
echo
echo "Deploy in this order ($netname). A new package is stored as \"inert\""
echo "until an approval bot type-checks and enables it."
echo "Wait for \"live\" before sending the next package, since it imports the one before."
while read -r pkg; do
  [ -z "$pkg" ] && continue
  kind="${pkg%%/*}"; name="${pkg##*/}"
  path="gno.land/$kind/$addr/$name"
  cat <<CMD

gnokey maketx addpkg -pkgpath "$path" -pkgdir "$out/gno.land/$kind/$addr/$name" \\
  -gas-fee 1000000ugnot -gas-wanted 100000000 -broadcast -chainid $chainid \\
  -remote $rpc $key
gnokey query vm/qpkgmeta_json -data "$path" -remote $rpc   # repeat until "status":"live"
CMD
done < "$root/scripts/deploy-order.txt"
