# How Sealbox works, step by step

Every step below was run as a real transaction on a local Gno chain on Dec 12, 2026 (`localchain/story.sh`), and each screenshot is the page right after that step. The people are test accounts.

## The idea in one picture

```
            seal 8 GNOT                transfer              transfer               open
  Alice ───────────────────▶ Box #1 ─────────────▶ Bob ─────────────▶ Carol ─────────────▶ Carol's wallet
  wallet                    (an NFT                (holds the          (holds the            +8 GNOT
  -8 GNOT                   Alice holds)           NFT)                NFT)                 box burned

  Where the 8 GNOT sits:   Sealbox realm ─────── stays in the Sealbox realm the whole time ───────▶ paid to Carol
```

The coins move twice: in when sealed, out when opened. In between, only the NFT changes hands. Whoever holds the NFT when it is opened gets the coins.

## Cast

| Name | Role in the story |
| --- | --- |
| Alice | Seals a red-envelope box for Bob |
| Bob | Receives it and passes it on unopened |
| Carol | Ends up holding it and opens it |
| Dave | Puts a box up as a raffle prize |
| Sealbox realm | The contract. Holds every unopened box's coins, and keeps the NFT ledger |
| Prize box realm | A second contract that runs raffles with Sealbox boxes as prizes |

## Flow 1: seal, pass on twice, open

### Step 1. Alice seals a box

| | |
| --- | --- |
| Alice does | Clicks **Seal a box** on the Sealbox page, types the note "Happy Lunar New Year, Bob! Open at midnight.", sets 8 GNOT in her wallet, signs |
| Function | `Seal(note, notBefore)` with 8 GNOT attached |
| The contract checks | The coins came straight from a user's wallet (not via a script); only GNOT; at least 0.1 GNOT; note at most 140 characters |
| What changes | 8 GNOT moves from Alice into the Sealbox realm. A new NFT, token `1`, is minted to Alice. The box record says "8 GNOT, sealed by Alice, note ..." |
| Costs | Gas, plus a storage deposit of about 0.52 GNOT for the new box record. Alice pays it; it never comes out of the box. It is refunded to whoever opens the box, since opening deletes the record |
| Alice sees | Box #1 on the page, held by her |

![Box #1 right after sealing](flow/01-sealed.png)

### Step 2. Alice gives the box to Bob

| | |
| --- | --- |
| Alice does | Clicks **Transfer** on the box page, enters Bob's address, signs |
| Function | `TransferFrom(Alice, Bob, "1")`. This is the standard GRC721 NFT call, so any NFT wallet, marketplace or auction realm can do the same |
| The contract checks | Alice holds token 1 (or Bob is an approved operator); Bob's address is lowercase and is not the Sealbox realm itself |
| What changes | Token 1 now belongs to Bob. **No coins move.** The 8 GNOT stays in the realm |
| Everyone sees | "Holder: Bob" on the box page. Anyone can still see 8 GNOT inside without opening it |

![Box #1 after Alice gives it to Bob](flow/02-alice-to-bob.png)

### Step 3. Bob passes it on to Carol, still unopened

Same call, signed by Bob: `TransferFrom(Bob, Carol, "1")`. Holder becomes Carol. Still no coins move.

![Box #1 after Bob passes it to Carol](flow/03-bob-to-carol.png)

### Step 4. Alice tries to open it: refused

| | |
| --- | --- |
| Alice does | Calls **Open** on box #1 |
| Result | Refused: `only the box owner can open it`. Alice sealed it, but she no longer holds it. Nothing changes |

### Step 5. Carol opens it

| | |
| --- | --- |
| Carol does | Clicks **Open** on the box page, signs |
| Function | `Open(1)` |
| The contract checks | Carol is the current holder; the not-before block height (if any) has passed |
| What changes, in this order | 1. The box record is deleted and the realm's total drops by 8 GNOT. 2. Token 1 is burned. 3. Only then, 8 GNOT is sent to Carol. 4. The realm checks it still holds at least what all other boxes promise |
| Carol's balance | 49,997.1 GNOT before, 50,004.8 GNOT after: +8 GNOT from the box, −1 GNOT fee (set high in the test script), +0.7 GNOT storage refund, because deleting the box frees on-chain storage and Gno returns that deposit to whoever frees it |
| Everyone sees | Box #1 gone from the list; "opened" count goes up |

![The Sealbox page after Carol opens box #1](flow/04-opened.png)

## Flow 2: a box as a raffle prize (another contract using Sealbox)

This shows another contract using Sealbox through the same standard NFT calls, with no special support.

```
 Dave ──approve──▶ Prize box realm ──pulls box #3 in──▶ raffle open (10 blocks)
                                                         │
                     Alice enters, Bob enters ◀──────────┘
                                                         │ entry closes
                     anyone calls Draw ──▶ box #3 goes to the winner, UNOPENED
                                           (the winner opens it in Sealbox)
```

| Step | Who | Function | What happens |
| --- | --- | --- | --- |
| 1 | Dave | `sealbox.Approve(<prize box address>, "3")` | Allows the prize box contract to move box #3. No coins move |
| 2 | Dave | `prizebox.Start(3, 10)` | The prize box contract pulls box #3 to itself and opens raffle 1 for 10 blocks |
| 3 | Alice, Bob | `prizebox.Enter(1)` | Each is added once |
| 4 | Dave | `prizebox.Enter(1)` | Refused: `the host cannot enter` |
| 5 | Carol (anyone) | `prizebox.Draw(1)` after 10 blocks | Picks a winner from the closed entry list and transfers box #3 to them, still sealed with its 2 GNOT. Here Alice won |

![Raffle open](flow/05-raffle-open.png)
![Raffle drawn: won by Alice](flow/06-raffle-drawn.png)
![Box #3 now held by the winner, still unopened](flow/07-box3-after-raffle.png)

## Every refusal, and why

| Someone tries to | They get | Why it matters |
| --- | --- | --- |
| Open a box they do not hold | `only the box owner can open it` | Sealing a box gives it away; only the holder can cash it |
| Open before the not-before height | `box cannot be opened before its not-before height` | "Open at midnight on New Year's Eve" can be enforced |
| Seal less than 0.1 GNOT | `amount is below the minimum` | Keeps dust out |
| Seal through a script or another realm | `coins must be sent by a direct user call` | Guarantees the attached coins really arrived |
| Send a box to the Sealbox realm itself | `cannot send a box to the Sealbox realm` | It could never be opened, so the coins would be stuck |
| Let an approved operator open | Refused; operators can move but not open | A marketplace can sell your box but never empty it |
| Burn a token outside Open | No such function exists | A token can never vanish while coins are inside |

The realm checks after every Seal, TopUp and Open that it holds at least the total of all unopened boxes. On the local chain after the whole story: 8 GNOT held, 8 GNOT promised.

## Which page shows what

| Page | Path | Shows |
| --- | --- | --- |
| Home | `/r/<addr>/sealbox` | Totals, the **Seal a box** link, the latest boxes |
| Box | `/r/<addr>/sealbox:box/<id>` | The SVG card, amount, holder, sealer, note, and **Top up / Transfer / Open** links |
| Owner | `/r/<addr>/sealbox:owner/<address>` | Every box one address holds |
| Raffles | `/r/<addr>/prizebox` | Each raffle, its prize, entrants and winner |

## Try it yourself on the local chain

```
localchain/start.sh          # terminal 1: the chain and the pages at http://127.0.0.1:8888
localchain/seed.sh           # terminal 2: test accounts and sample boxes
localchain/story.sh          # replays this whole page and retakes the screenshots
```
