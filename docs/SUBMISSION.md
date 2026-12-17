# DoraHacks submission: Gnome Tavern

Rules as of Dec 11 (see `../../GNOME_TAVERN_BRIEF.md`): every build must be live on **Gno.land mainnet** to be judged, as well as on the Onyx testnet.

| When (Vietnam time) | What |
| --- | --- |
| **Wed Dec 16, 08:00** | Testnet deploy live **and** the build submitted on DoraHacks. Only builds that pass the package check and screening by then get the free mainnet GNOT, sent to the address that deployed on testnet. Aim for Tuesday evening |
| Wed Dec 16, 20:00 | Mainnet GNOT sent |
| **Fri Dec 18, 08:00** | Submissions close. Mainnet deploy and the two Details lines must be in |

Second entry from the same team: Referral Tree (`../../reftree/docs/SUBMISSION.md`), a separate build. **Mainnet GNOT is one payment per deploy address**, so if both deploy from the same address, deploy Sealbox to mainnet first.

## Required items

| # | Item | Source | Status |
| ---: | --- | --- | --- |
| 1 | Live Onyx testnet link | `scripts/deploy.sh g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5 sealbox` | **live** (Dec 15): `p/sealbox` block 1803276, `r/sealbox` block 1860124 (tx `HTbXY7JMCBF2UVzS7cHmmD78sYgPG6b1kXwhmCVd1no=`), `r/prizebox` block 1860153 (tx `sVZQGIcFz81E8lCAuBOkFUXiDYb0OId4jAOBW9jYzfo=`) |
| 2 | Live mainnet link, plus two lines at the top of Details | `scripts/deploy.sh g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5 sealbox mainnet`, same key | **live** (Dec 16–17): `p/sealbox` block 2325783 (tx `FM83KRuPeMta8ZIQzqXUZoz9+640YSmZGuTBJQRTs1s=`), `r/sealbox` block 2330325; `r/prizebox` not deployed yet. Full flow run on Dec 17 (box 1 sealed, box 2 sealed, passed to a second wallet and opened) |
| 3 | Public repo | https://github.com/tuenguyenhd/sealbox | public |
| 4 | Real Gno component | `p/…/sealbox`, `r/…/sealbox`, `r/…/prizebox` | 17 tests pass on v1.8.1-rc.1; full flow run on a local chain on Dec 12 |
| 5 | README | `README.md` | links point at mainnet; GIF still to add |
| 6 | Demo video | `docs/DEMO.md` | rough cut only; record live shots on mainnet |
| 7 | Short description | below | ready |

### Top of the Details field (required, exactly these two lines first)

```
Mainnet deployment link: https://gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox
Mainnet realm or package path: gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox
```

Paste them as soon as the mainnet deploy is done (it is). A build submitted before that can be edited; if it fails screening, resubmit an improved build (only the newest is judged).

## Form fields

**Title:** Sealbox. Search the Builds page again on submission day; eight entries already start with "Seal". Fallbacks: Parcel, Handover, Bearer Box. None may start with "Gno".

**One-liner:**
> A box of GNOT that lives in your wallet. Hand it on unopened; whoever holds it can open it, once.

Keep "realm", "escrow", "gift app" and "Onyx testnet" out of the title and one-liner. At least six other entries send GNOT as gifts (Coo, Lantern Post, Lucky Parcel, Someday, WarmPocket, MintMark), so the pitch is the box in the wallet, not gifting.

**Description:**
> Like a red envelope you can pass on unopened, and also a GRC721 token any realm can reuse.
>
> At Lunar New Year, a red envelope can change hands twice before anyone opens it. GNOT can't do that. Coins sent to an address stop there, and a claim link is used up by whoever opens it first.
>
> Sealbox puts GNOT in a box that is a standard GRC721 token. Whoever holds the token can open the box, once, and receive what is inside. Until then it can be passed on, sold, auctioned or raffled with tools that already handle NFTs, and anyone can check the amount without opening it. Its TokenURI is the box card as an image, the format the Adena wallet uses for NFTs.
>
> It is one small, finished contract. A realm of about 650 lines with its pure package holds the coins and the token together. It has no admin key and no server, and charges no fees. 17 tests cover every rule, including one that the realm always holds what it owes. The pages are drawn by the contract, and a raffle realm in the repo shows another project using it in a few lines.
>
> The idea comes from Bearer (NEAR, 2026); this is the Gno.land version, built on the GRC721 standard.

**Links:**
- Testnet realm (live): `https://onyx.testnets.gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox`
- Example realm (live): `https://onyx.testnets.gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/prizebox`
- Mainnet realm (live): `https://gno.land/r/g1xeju3wvf85zn2zwws7u829dtc7ztl2529q4yd5/sealbox`
- Repo: `https://github.com/tuenguyenhd/sealbox`
- Video: `https://youtu.be/7swIiyo1BlE`

## Images

- **Cover:** [`docs/cover.png`](cover.png), 1200×675 (source: `cover.svg`; the stamp mark is `../brand/icon.svg`). Without a cover, the entry shows the default avatar in the grid (74 entries do).
- **Gallery, in order:** the cover; the box card page; the transfer history in the explorer; the passing test run.

## Launch post on X

Post after the mainnet deploy, from the Sealbox account. Attach the video natively. Keep the link out of the post body and put it in the first reply (the marketingskills social guide says links in the body cut reach).

> At Lunar New Year a red envelope can change hands twice before anyone opens it. GNOT couldn't, so I built Sealbox at the Gnome Tavern hackathon.
>
> Seal GNOT into a box. The box is an NFT in your wallet. Hand it on as many times as you like; whoever holds it opens it, once.
>
> [video]

First reply:

> Try it: getsealbox.xyz
> Code (about 650 lines, 17 tests): github.com/tuenguyenhd/sealbox

Tag the Gno.land account and the hackathon in a second reply, not in the post.

## Before pressing submit

- [x] `gno test ./gno.land/...` passes with nothing skipped, on v1.8.1-rc.1, the release Onyx runs (17 tests, 2026-12-12)
- [x] Full flow (seal, transfer twice, refused open by A, open by C) run on a local chain, 2026-12-12; storage deposit about 0.52 GNOT per Seal, paid by the sender and refunded to whoever opens; the realm stays solvent
- [x] Live on Onyx (Dec 15)
- [ ] The same flow run there with real wallets; transaction links saved
- [ ] Build submitted on DoraHacks **before Wed Dec 16, 08:00** (placeholder video link is fine)
- [x] Live on mainnet with the same key (Dec 17); seal, pass and open run there
- [ ] The two Details lines added at the top on DoraHacks
- [ ] Repo, video and GIF placeholders filled in the README and here
- [ ] Video under 2:00, real numbers on screen, watched once with the sound off
- [ ] Every link opened once from a logged-out, private browser window
- [ ] Name checked on the Builds page the same day
- [ ] Entry visible in the Builds list with all links and the cover

## After submitting

Winners are announced Dec 21; identity check due Dec 22. Three quarters of the prize is paid at months 3 and 6 for real use: unique addresses, transactions, active addresses, followers, and at least one other project using it. First integration targets: Trade Window, Hushbid and ClawBay, all hackathon entries that need NFTs worth trading.

Checked Dec 12: mainnet has no restricted denoms, so GNOT transfers are open and seal and open work there.
