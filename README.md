# Tavern Quest Board

A noticeboard nailed to the tavern wall — except the wall is a blockchain.

**Tavern Quest Board** is a single on-chain quest board built as a [Gno.land](https://gno.land) realm for the **Gnome Tavern Hackathon** (DoraHacks). Anyone can post a quest, anyone else can claim it, and only the poster can mark it complete. Every quest, claim, and completion lives in the realm's own state — there is no server, no database, and no admin.

## Live on testnet (Onyx)

- **Realm:** `gno.land/r/g13v0akxftts4jk0cq55ch4u6yp3hyzn89h4xv7j/questboard`
- **Board (gnoweb):** https://latest.testnets.gno.land/r/g13v0akxftts4jk0cq55ch4u6yp3hyzn89h4xv7j/questboard
- **Demo video (55 s, live loop recorded during the transactions):** https://www.youtube.com/watch?v=k-8FsrXKqwE
- **Deploy transaction:** `EI3mikpsLVyNVhwrZ8u754sulg+a9AFXUYp1lKhvzrQ=` (height 1686344)

Verified live loop (two different accounts, each step emitted its on-chain event):

| Step | Transaction |
|---|---|
| PostQuest #1 "Feed the tavern cat" (poster) | `+of+tAutHhA0pv10B2twilTSrm/2RY1XCxG+FY4d5uc=` |
| ClaimQuest #1 (second account) | `EheJu3PaUIY8oKuClQarukrNCjgMMmPoF3rt1cqROl8=` |
| CompleteQuest #1 (poster) | `UBFgsWOjEPpRciB2HF/Fz82NOj5UAgKBBbXTrkEAcnc=` |

The board was then seeded with three more real quests, so it currently shows **4 quests: 2 open, 1 claimed, 1 completed**.

## How it works

```
PostQuest  ──►  ClaimQuest  ──►  CompleteQuest
 (anyone)       (anyone except    (poster only)
                 the poster)

  Open     ──►    Claimed     ──►    Completed
```

| Function | Who | Rules |
|---|---|---|
| `PostQuest(title, description, reward)` | anyone | Title and description must be non-empty. Returns the new quest ID. |
| `ClaimQuest(id)` | anyone except the poster | Quest must be Open. |
| `CompleteQuest(id)` | the poster only | Quest must be Claimed. Completed is final. |
| `GetQuest(id)` / `GetCounts()` | read-only | One quest's summary / board-wide counts, derived from the quest list itself. |

The **reward is a free-text note** between poster and claimer (e.g. "50 GNOT", "a coffee in the tavern"). The realm never escrows, holds, or transfers funds — by design, so the whole board logic stays small, auditable, and exactly as stateful as it claims to be.

The board itself is the realm's `Render` output on gnoweb: quests grouped into Open / Claimed / Completed tables, a detail page per quest (`:q/<id>`) that shows the exact command for the next step, and a `:help` page with copy-paste commands. Render never panics on bad input — unknown quests and pages render a friendly not-found page.

Every state change also emits an on-chain event (`QuestPosted`, `QuestClaimed`, `QuestCompleted`).

## Try it (testnet Onyx)

You need a Gno key (`gnokey add <name>`) and some testnet GNOT from the [faucet](https://faucet.gno.land).

```sh
# Post a quest (returns its ID)
gnokey maketx call -pkgpath "gno.land/r/g13v0akxftts4jk0cq55ch4u6yp3hyzn89h4xv7j/questboard" \
  -func "PostQuest" -args "Feed the tavern cat" -args "She guards the cellar door." -args "10 GNOT" \
  -gas-fee 5000ugnot -gas-wanted 5000000 -chainid onyx-1 \
  -remote https://rpc.latest.testnets.gno.land:443 <your-key>

# Claim quest 1 (anyone but the poster)
gnokey maketx call -pkgpath "gno.land/r/g13v0akxftts4jk0cq55ch4u6yp3hyzn89h4xv7j/questboard" \
  -func "ClaimQuest" -args "1" \
  -gas-fee 5000ugnot -gas-wanted 5000000 -chainid onyx-1 \
  -remote https://rpc.latest.testnets.gno.land:443 <your-key>

# Complete quest 1 (poster only)
gnokey maketx call -pkgpath "gno.land/r/g13v0akxftts4jk0cq55ch4u6yp3hyzn89h4xv7j/questboard" \
  -func "CompleteQuest" -args "1" \
  -gas-fee 5000ugnot -gas-wanted 5000000 -chainid onyx-1 \
  -remote https://rpc.latest.testnets.gno.land:443 <your-key>
```

## Run it locally

With the [Gno toolchain](https://docs.gno.land/builders/getting-started/) (this project was built with v1.8.0):

```sh
gno test ./questboard        # 9 tests: the full loop + every rejection case
gnodev local ./questboard    # local devnet + gnoweb at http://127.0.0.1:8888/r/demo/questboard
```

The source in `questboard/` uses the local module path `gno.land/r/demo/questboard`; the deployed copy differs only in the module/Render paths, which carry the deployer address (Gno.land's user-realm convention).

## Layout

```
questboard/            the realm source (local module path, for gnodev/tests)
  questboard.gno       state, quest logic, public functions, getters
  render.gno           the gnoweb board (home, quest detail, help)
  questboard_test.gno  unit tests
  gnomod.toml
questboard-deploy/     the exact copy deployed to Onyx (address module path)
```

## Design notes

- **Caller identity** comes from the realm call itself (`cur.Previous().Address()`) — no signatures or allowlists to manage.
- **Access rules are enforced in the realm**, not the UI: claiming your own quest, claiming twice, or completing someone else's quest all panic with a plain-language reason.
- **Counts are derived, never stored** — the quest list is the single source of truth.
- Deliberately out of scope: payments/escrow, editing or deleting quests, un-claiming, comments, expiry. One realm, one complete loop.

## License

MIT
