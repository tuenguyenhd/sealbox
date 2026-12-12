# Demo video: 1:34

From the Presentation kit tab of the build plan. The video is story first, with captions on every shot so it works with the sound off. Record the live shots on **mainnet** once it is deployed there (mainnet GNOT arrives by Wed Dec 16, 20:00 Vietnam time), edit Thursday morning, upload by noon. Until then, `localchain/` gives the same pages on a local chain for rehearsal; label any such shot "local chain", never "LIVE".

## Build it

The whole video is [`demo/storyboard.json`](../demo/storyboard.json), built by the `demo-video` skill:

```sh
python3 ../.claude/skills/demo-video/scripts/build.py demo/storyboard.json
```

That writes `demo/out/sealbox-demo.mp4`, the slides (`frames/`, `slides.pdf`), `captions.srt` for YouTube and `contact.png` to review. A rough cut exists already: cards and diagram are final, and every live shot is a slate saying what to record. Record each shot below to the file named in the storyboard (`demo/clips/seal.mov`, `box-page.png`, `pass.mov`, `open.mov`, `tests.mov`), build again, and the recordings replace the slates. Trim waiting time with `start`, `end` and `speed` in the storyboard.

## Script

| Time | On screen | Caption or voice-over |
| --- | --- | --- |
| 0:00 | One line in large type | "At Lunar New Year, a red envelope can change hands twice before anyone opens it." |
| 0:05 | Same style, second line | "GNOT can't do that." |
| 0:08 | Diagram builds in three steps: coins stop at B's address; a claim link is used up by the first opener; a Sealbox goes A → B → C and C opens it | "Coins stop at the first address. A claim link gets used up." |
| 0:20 | Title card: [cover](cover.png) | "A box of GNOT that lives in your wallet." |
| 0:26 | Three cards: "Why it fits Gno.land" (below) | "One small contract that anyone can read and reuse." |
| 0:39 | Alice seals 8 GNOT with a Lunar New Year note | "Alice seals 8 GNOT. She holds box #1." |
| 0:47 | Plain NFT transfer, Alice to Bob | "She hands it to Bob, unopened." |
| 0:53 | Bob to Carol | "Bob hands it to Carol. The coins never moved." |
| 1:00 | Alice's open is refused; Carol opens and receives 8 GNOT | "Alice can't open it now. Carol can, once." |
| 1:08 | The prize box realm raffles box #3 | "Another realm raffles a box as a prize." |
| 1:15 | Real `gno test -v` output, `TestCoinsHeldAtLeastCoinsSealed` highlighted | "17 tests. The realm always holds what it owes." |
| 1:22 | "Where it stands" checklist | (below) |
| 1:29 | End card: name, tagline, getsealbox.xyz, repo | none |

The current cut uses local-chain screenshots with the badge "Local chain · rehearsal". After the mainnet deploy, record the same four steps on mainnet, swap the `src` of each clip scene, and change the badge to "Gno.land mainnet · LIVE".

Put the real box number, amount and test count on screen. Count tests with `gno test -v ./gno.land/... 2>&1 | grep -c '^--- PASS'`.

Do not reuse Bearer's words ("sealed gift", "pass the vault") or its gold-coin mascot; the README credits it as inspiration.

### "Why it fits Gno.land" cards

1. **A wallet can hold it.** Each box is a standard GRC721 token, so NFT tools can hold and send it.
2. **Reuse it in ten lines.** The raffle realm in the repo uses boxes as prizes with plain NFT calls.
3. **Small and finished.** One realm without an admin key or a server. The code that pays you is on-chain.

Once Adena is checked on Onyx and shows the box card in its NFT tab, card 1 can say "Adena shows it" and use a screenshot.

### "Where it stands"

- [ ] Live on Onyx testnet
- [ ] Live on Gno.land mainnet
- [x] Standard GRC721 token
- [x] Nobody can pause or change it
- [x] 17 tests cover every rule
- [ ] Audited

## Commands for the live shots

Use two browser profiles, each with its own Adena wallet, for the web shots. The same steps from a terminal:

```sh
NET="-gas-fee 1000000ugnot -gas-wanted 20000000 -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land"
PKG=gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox
A=<A address>; B=<B address>; C=<C address>; N=<box id printed by Seal>

# 0:42  A seals 5 GNOT
gnokey maketx call -pkgpath $PKG -func Seal -args "Happy Lunar New Year!" -args 0 -send 5000000ugnot $NET walletA

# 1:05  A -> B -> C
gnokey maketx call -pkgpath $PKG -func TransferFrom -args $A -args $B -args $N $NET walletA
gnokey maketx call -pkgpath $PKG -func TransferFrom -args $B -args $C -args $N $NET walletB

# 1:20  A is refused ("only the box owner can open it"); C opens
gnokey maketx call -pkgpath $PKG -func Open -args $N $NET walletA
gnokey maketx call -pkgpath $PKG -func Open -args $N $NET walletC

# 1:30
gno test -v ./gno.land/p/tavern/sealbox ./gno.land/r/tavern/sealbox ./gno.land/r/tavern/prizebox
```

Tabs to have open: `/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox`, `/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox:box/<N>`, `/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox:owner/<C>`, `/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/prizebox`.

### Prizebox, set up before recording

So the raffle page at 1:30 shows a finished draw. Entry stays open for `entryBlocks` blocks (20 is under two minutes); after that anyone can call `Draw`.

```sh
PB=gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/prizebox
gnokey query vm/qeval -data "$PB.Address()" -remote https://rpc.onyx.testnets.gno.land   # -> PBADDR
gnokey maketx call -pkgpath $PKG -func Seal -args "raffle prize" -args 0 -send 2000000ugnot $NET walletA
gnokey maketx call -pkgpath $PKG -func Approve -args $PBADDR -args <box id> $NET walletA
gnokey maketx call -pkgpath $PB -func Start -args <box id> -args 20 $NET walletA
gnokey maketx call -pkgpath $PB -func Enter -args 1 $NET walletB
gnokey maketx call -pkgpath $PB -func Enter -args 1 $NET walletC
# after 20 blocks:
gnokey maketx call -pkgpath $PB -func Draw -args 1 $NET walletB
```

## Recording checklist

- [ ] Two browser profiles, each with its own Adena wallet, so A and B never switch mid-shot
- [ ] Browser zoom 125%, clean bookmarks bar, screen at 1920×1080
- [ ] Title cards and the diagram made first, as slides, so the recording covers only the live part
- [ ] Screen recording: QuickTime or OBS
- [ ] Editing and captions: CapCut or iMovie, captions burned in
- [ ] Badges on live shots: "Gno.land mainnet · LIVE", and the speed whenever a section is sped up
- [ ] Under 2:00; watch it once with the sound off
- [ ] Upload to YouTube as unlisted; put that link in DoraHacks, not a file in the repo
- [ ] Same video attached natively to the X post
