# Permission Request — Kenney

**Status:** DRAFT — NOT SENT · **Prepared:** 2026-12-11 · **Policy checked:** 2026-12-11
**Route:** contact form at `https://kenney.nl/support#contact` (form action verified in the page HTML: `POST https://kenney.nl/support#contact`)
**Sender:** project owner (`curionex47-spec`) — the owner sends; the agent does not.

---

## Subject (form field)

Asking permission before automating anything — free CC0 packs, one at a time

---

## Message (ready to paste into the form)

Hello Kenney,

I am building **ELARUNE: THE WORLDWEAVE**, a single-player, offline fantasy game in Godot 4.7.2 for Android. I use your free packs and they are genuinely excellent.

Your `robots.txt` disallows `/assets/`, `/downloads/` and `/files/` for automated agents. **I am respecting that and have not automated anything.** I am writing because I would rather ask a direct question than quietly assume either way.

**What I do today.** I browse the catalogue myself, open a pack page, check the licence and price, click download, and save the file by hand. Fully manual.

**The question.** Is there any officially supported way for an owner-operated client to fetch a free pack without crawling your catalogue? For example:

1. **Discovery** — an official catalogue feed, JSON index or API, or a documented search endpoint.
2. **Retrieval** — a stable official direct download URL per free pack.
3. **Licence** — whether a client may record the pack name, page URL and stated licence (CC0) from the pack page as metadata, with the page and included licence file remaining the source of truth.
4. **Automated download** — whether one owner-operated client may fetch **a single named free pack archive**, only after the owner has opened that pack page and confirmed the pack, licence, destination and expected size.
5. **Rate limits** — what request rate and concurrency you would consider acceptable. I am happy with a very low limit; a number from you is better than my guess.
6. **Local caching** — whether downloaded archives may be kept locally for this one project, in a private repository, with no redistribution.
7. **Attribution** — your support page says attribution is not required. Would you like credit anyway, and where?
8. **Ongoing or per-pack** — whether such permission would be ongoing, or whether you would prefer to approve each pack.

**What I am not asking for, and will not do:**

- no crawling of the catalogue or of `/assets/`,
- no mirroring or redistribution of your files,
- the paid **All-in-1** bundle is a paid product and is out of scope entirely,
- no sharing of files with anyone else,
- no AI training on your assets.

If there is no such route, or you would prefer to keep it manual, that is a completely fine answer — I will keep doing it by hand and I will not build a workaround. Thank you for the decade of free assets.

**[Owner name]**
ELARUNE: THE WORLDWEAVE — private project, `curionex47-spec`

---

## Notes for the owner before sending

- The support page notes that **asset ideas sent via the form are not read**. This is a policy/permission question, not an asset suggestion, so the form is the right channel — but keep it short and factual, as above.
- If the answer is "no automation", delete nothing: the connector's existing manual handoff is already correct and needs no change.
- If they offer an API, ask for the documentation link before implementing anything.
- Save the reply verbatim to `REPLY-<date>.md` and update `../REQUEST-TRACKER.json`.
