# Permission Request — Quaternius

**Status:** DRAFT — NOT SENT · **Prepared:** 2026-12-11 · **Policy checked:** 2026-12-11
**Route:** email to `laulhet@gmail.com` (address taken from the official site footer)
**Alternate routes:** Discord invite linked from quaternius.com · Twitter @quaternius
**Sender:** project owner (`curionex47-spec`) — the owner sends; the agent does not.

---

## Subject

Permission to automate download of individual free Quaternius packs for a single offline game project

---

## Body (ready to send as-is)

Hello,

I am building **ELARUNE: THE WORLDWEAVE**, a single-player, offline fantasy game in Godot 4.7.2, released as an Android app. I use your free packs and I think your work is excellent — the stylised low-poly style fits the project well.

I have a question about automation, and I would rather ask than assume.

**What I do today.** I open the pack page in a browser, read the licence and the free/paid tier myself, click Download, and save the folder by hand. All of this is manual. Nothing about my current setup contacts your site automatically.

**What I would like to do.** Save the manual step for packs I have already reviewed. That is the whole request.

Specifically, I would like your written answer on each of these nine points:

1. **Discovery** — Is there an official catalogue feed, index, JSON endpoint or API for your packs? If not, may a client read the public pack pages to list pack names and page URLs only?
2. **Retrieval** — Is there an official direct download URL per pack (a stable file URL), rather than the Google Drive folder the Download button currently opens? If a Drive folder is the only supported route, is scripted retrieval from it permitted, and by what method?
3. **Licence and tier** — May a client display the licence (CC0 or QAL) and the free/paid split per pack as recorded from that pack page, on the understanding that the page and the licence .txt inside the download remain the source of truth?
4. **Automated download** — May an owner-operated client fetch **one** pack archive at a time, only after the owner has reviewed that specific pack page and confirmed the exact pack, tier, licence and destination?
5. **Rate limits and concurrency** — What request rate, burst size and concurrency would you consider acceptable? I am happy with a strict low limit; I would rather be told a number than guess one.
6. **Local caching** — May the downloaded archives be cached locally on the owner's own device for this one project, in a private repository, with no redistribution?
7. **Extraction and import** — May the archives be safely extracted locally and imported into the Godot project, keeping the included licence file alongside the assets?
8. **Attribution** — Your FAQ says attribution is not required. Would you like credit anyway, and in what form (for example a line in the game's credits)?
9. **Ongoing or per-pack** — Would such a permission be ongoing, or would you prefer to approve each pack individually?

**What I am not asking for, and will not do without your agreement:**

- no crawling of your whole catalogue,
- no mirroring or redistribution of your files,
- no access to Source kits, Patreon content or any paid tier,
- no sharing of downloaded archives with anyone else,
- no scraping of your Google Drive folder,
- no use of your assets for AI training — the game is handmade, offline and does not use generated art.

If the answer is no, or if you would prefer to keep it manual, that is completely fine and I will keep doing it by hand. I am not trying to work around your site; I would simply like to know what you consider respectful before I write any code.

Thank you for keeping these packs free.

Kind regards,
**[Owner name]**
ELARUNE: THE WORLDWEAVE — private project, `curionex47-spec`

---

## Notes for the owner before sending

- Replace `[Owner name]` with how you wish to sign.
- The key question is whether a **stable direct file URL exists**. If Quaternius says "the Drive folder is the only way", that is a clean *no* to automating retrieval, and the connector stays manual — no follow-up needed.
- If they answer only some points, record exactly which, and treat the rest as **denied** (fail-closed).
- Save the reply verbatim to `REPLY-<date>.md` and update `../REQUEST-TRACKER.json`.
