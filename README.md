![Sealbox: pass it on, open it once](docs/cover.png)

# Sealbox

**A box of GNOT that lives in your wallet. Hand it on unopened; whoever holds it can open it, once.**

<!-- 10-second GIF here: seal, pass, pass, open. -->

[Live on Gno.land mainnet](https://gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox) · [Onyx testnet](https://onyx.testnets.gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox) · [Video](https://youtu.be/7swIiyo1BlE) · [Try it in 60 seconds](#try-it-in-60-seconds) · [How it works, step by step](docs/FLOW.md)

*Inspired by Bearer (NEAR Hackathon 2026), rebuilt for Gno.land as a standard GRC721.*

Sealbox turns GNOT into something you can hand over. Seal coins into a box and you get a standard GRC721 token. Pass the token on like any NFT; the coins never move. Whoever holds the token can open the box once and receive everything inside. Anyone can check what is inside first.

| Action | Who | What happens |
| --- | --- | --- |
| `Seal(note, notBefore)` + GNOT | anyone | Mints box N to you; records the amount |
| `TransferFrom`, `Approve`, `SetApprovalForAll` | per GRC721 | Standard NFT moves; the coins stay put |
| `TopUp(id)` + GNOT | anyone | Adds to box N |
| `Open(id)` | current holder | Burns token N and pays out everything inside, in one transaction |
| `Contents(id)`, `Total()`, `OwnerOf`, `BoxURL` | anyone, read-only | Inspect before you accept |
| `TokenURI` | wallets, read-only | The box card as an SVG image (`data:image/svg+xml;base64,...`), which the Adena wallet shows in its NFT tab |

## Try it in 60 seconds

Replace `walletA`/`walletB` with your gnokey key names. Common flags:

```sh
NET=(-gas-fee 100000ugnot -gas-wanted 20000000 -broadcast -chainid gnoland-1 -remote https://rpc.gno.land)
# On the Onyx testnet: -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land, and pages at https://onyx.testnets.gno.land
PKG=gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox
```

1. Seal 5 GNOT with a note. Seal prints the new box id, `N`:
   ```sh
   gnokey maketx call -pkgpath $PKG -func Seal -args "for dinner" -args 0 -send 5000000ugnot $NET walletA
   ```
2. Look inside without opening: `https://gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox:box/<N>`, or
   ```sh
   gnokey query vm/qeval -data "$PKG.Contents(<N>)" -remote https://rpc.gno.land
   ```
3. Hand it over with a plain GRC721 transfer:
   ```sh
   gnokey maketx call -pkgpath $PKG -func TransferFrom -args <A-address> -args <B-address> -args <N> $NET walletA
   ```
4. Open it as the new holder:
   ```sh
   gnokey maketx call -pkgpath $PKG -func Open -args <N> $NET walletB
   ```

Or do all of it from the web: the realm's pages have Seal, Top up, Transfer and Open links that open in Adena.

## Why it fits Gno.land

Gno.land's [philosophy](https://github.com/gnolang/gno/blob/master/PHILOSOPHY.md) asks for minimal code, readability, and software that is finished. Sealbox tries to be that.

- **A wallet can hold it.** Each box is a standard GRC721 token. `TokenURI` returns the box card as an image, the format the Adena wallet shows in its NFT tab.
- **Any realm can reuse it.** `prizebox` raffles boxes with the same `Approve` and `TransferFrom` calls any NFT uses. The ledger also ships as a pure package, `p/.../sealbox`.
- **Small and finished.** One realm holds the coins and the token together. It has no admin key and no upgrade path, and it charges no fees. The code that pays you is the code you can read on-chain.
- **The pages come from the contract.** Home, box and owner pages are the realm's own `Render()`.

## What makes it different

A gift link or a time-locked claim promises coins to one person, and the first claim uses it up. A Sealbox is bearer value: it can change hands any number of times before anyone opens it. You can give it, sell it, auction it or use it as a prize with tools that already handle NFTs.

The same idea exists elsewhere. Bearer did it on NEAR, and ERC-6551 lets any Ethereum NFT own a wallet. Sealbox is the Gno.land version: about 650 lines for the package and the realm, with every rule tested.

## Pillars

Three rules decide every design question. Each has a test for when two options compete.

| Pillar | Meaning | When choosing between two options, pick the one that |
| --- | --- | --- |
| **Pass it on** | A box moves like any NFT, any number of times | works with wallets and markets that already handle GRC721 |
| **Open once** | The holder opens it a single time and gets everything inside | keeps the payout to one step, done in full |
| **Nothing to trust** | The code holds the coins; no person can step in | leaves no one with a special key |

What these rule out:

- An admin key or pause switch would break **Nothing to trust**, so the realm has neither.
- Partial withdrawals would break **Open once**, so a box pays out in full or stays sealed.
- A custom transfer format would break **Pass it on**, so moves use the GRC721 calls.

## Guarantees

Every rule is enforced in code and covered by a test.

| # | Rule | Where | Test |
| ---: | --- | --- | --- |
| 1 | **Conservation.** The realm's ugnot balance never falls below the total held in boxes; every state change checks it and aborts otherwise | [`assertSolvent`](gno.land/r/tavern/sealbox/sealbox.gno) | [`TestCoinsHeldAtLeastCoinsSealed`](gno.land/r/tavern/sealbox/sealbox_test.gno): 200 random seals, top-ups, transfers and opens |
| 2 | **Effects before payment.** Open deletes the box and burns the token, then sends coins; a second Open finds nothing | `Open` | `TestSealPassOnOpen`, [`TestSealTopUpOpen`](gno.land/p/tavern/sealbox/sealbox_test.gno) |
| 3 | **Only ugnot.** A Seal or TopUp with any other coin, two coins, or zero is refused | `mustReceive` | `TestSealRefusals`, `TestTopUp` |
| 4 | **Minimum size.** Boxes start at 0.1 GNOT | `MinSeal` | `TestSealRefusals` (both packages) |
| 5 | **No burn except Open.** The NFT ledger is wrapped, not exposed; there is no Burn function | realm API | `TestNoBurnWithoutOpen` |
| 6 | **No admin.** No owner key, no pause, no upgrade path | whole realm | nothing to call |
| 7 | **Overflow.** Additions in TopUp and the running total are checked | `Ledger.TopUp`, `Ledger.Seal` | `TestOverflow` |
| 8 | **Holder only.** An approved operator can move a box but cannot open it | `Open` | `TestOperatorCanMoveButNotOpen` |
| 9 | **Paid by a direct user call.** Coins are accepted only from `maketx call`, the one case where the attached coins are proven to have arrived | `mustReceive` | `TestSealRefusals` (code-realm caller) |
| 10 | **Not before.** A box sealed with `notBefore` cannot be opened before that block | `Ledger.Open` | `TestNotBefore` (both packages) |
| 11 | **No unreachable owners.** A box cannot be sent or approved to an all-capitals address (which no wallet signs as) or to the Sealbox realm itself, so it cannot be locked by mistake | `mustBeReachable` | `TestNoBurnWithoutOpen` |

## Use it from your realm

`r/tavern/prizebox` is a raffle whose prize is an unopened Sealbox, written with nothing but the standard NFT calls. The host approves the raffle realm, which pulls the box in; when entry closes, anyone can trigger the draw and the box moves to the winner:

```go
import "gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox"

// The host has called sealbox.Approve(<this realm>, "7") first.
func Start(cur realm, boxID uint64, entryBlocks int64) int {
	host := cur.Previous().Address()
	sealbox.TransferFrom(cross(cur), host, cur.Address(), tok(boxID))
	// ... record the raffle ...
}

func Draw(cur realm, id int) address {
	// ... after entry closes, pick from the closed entrant list ...
	sealbox.TransferFrom(cross(cur), cur.Address(), winner, tok(r.boxID))
	return winner
}
```

The bookkeeping also ships as a pure package, `p/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox`, that any realm can embed: seal, top up, open, with every rule checked and no coins inside.

## Packages

| Path | What it is |
| --- | --- |
| `p/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox` | Pure ledger: box records, running total, every rule check. No coins, fully unit-tested |
| `r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox` | The realm: holds the GNOT, wraps the GRC721 token, pages (home, `box/<id>`, `owner/<address>`) |
| `r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/prizebox` | Example raffle that uses Sealbox from another realm |

## Limits

- GNOT only. No GRC20 tokens inside a box, no partial withdrawal.
- Opening a box costs a normal transaction fee, so a holder needs a little GNOT to open it. There is deliberately no fee-paying server.
- Live on Gno.land mainnet and the Onyx testnet. Mainnet paths are permanent, so fixes ship at a new path (for example `.../v2`).
- **Not audited.** Use small amounts.
- The prizebox winner comes from a hash of the closed entrant list: the host cannot steer it, but the last entrant can predict it. Fine for a demo or a small giveaway.
- The owner page walks every unopened box. Pages only; no transaction does this.
- Coins sent to the realm address directly, outside Seal or TopUp, stay there. There is no admin to sweep them.

## Roadmap

A gift is used once, so Sealbox grows through the apps that reuse it, each bringing new boxes: a raffle today, then trades and seasonal campaigns.

1. Swap a sealed box through Trade Window, a hackathon entry that trades NFTs between two people.
2. GRC20 tokens inside a box.
3. A red-envelope campaign for Lunar New Year, Feb 6, 2027.

## Develop

Needs Go and gno v1.8.1-rc.1, the release the Onyx testnet runs:

```sh
git clone --depth 1 --branch v1.8.1-rc.1 https://github.com/gnolang/gno.git ~/src/gno-v181
cd ~/src/gno-v181 && make install.gno install.gnodev install.gnokey
cd <this repo>
gno test -v ./gno.land/...
gnodev ./gno.land/p/tavern/sealbox ./gno.land/r/tavern/sealbox ./gno.land/r/tavern/prizebox
```

The source uses the placeholder namespace `tavern`. Gno only lets an address deploy under `gno.land/{p,r}/<its address>/`, so:

```sh
scripts/set-namespace.sh g1yourAddress yourKeyName
```

writes a copy with your address to `build/` and prints the `gnokey maketx addpkg` commands in the order in `scripts/deploy-order.txt`. It broadcasts nothing.
