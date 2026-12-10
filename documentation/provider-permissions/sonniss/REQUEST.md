# Permission Request — Sonniss

**Status:** DRAFT — NOT SENT · **Prepared:** 2026-12-11 · **Policy checked:** 2026-12-11
**Route:** contact form at `https://sonniss.com/contact/`
**Note:** the published contact email is Cloudflare-obfuscated on every page. It is deliberately not guessed or reconstructed; the form is the route used.
**Sender:** project owner (`curionex47-spec`) — the owner sends; the agent does not.

---

## Subject

Permission enquiry: owner-authorised retrieval of the five official #GameAudioGDC 2026 parts

---

## Message (ready to paste into the form)

Hello,

I am building **ELARUNE: THE WORLDWEAVE**, a single-player, offline fantasy game in Godot 4.7.2. I would like to use sound effects from the free **#GameAudioGDC 2026** bundle.

**I am not asking you to change your terms, and I am not working around them.** Your Terms of Service v2.0 reserve text and data mining expressly under Article 4(3) of Directive (EU) 2019/790, and I have treated that as a clear signal: I have **not** built any automated downloader, crawler or mirror client for Sonniss.

**How I work today:** entirely by hand. I open `gdc.sonniss.com`, download the parts I need in a browser, and record each file's name, size and SHA-256 locally for provenance. No automation contacts your site.

**My question is narrow.** For the free GDC bundle specifically, may an owner-operated client download **only the five official published ZIP parts** — from the exact direct URLs on your landing page, or your official torrent — under these limits:

- one part at a time, each started only after I explicitly confirm that part;
- no catalogue browsing, no metadata harvesting, no preview scraping, no mirroring;
- no sharing, no seeding of anything except the official torrent that your EULA already permits;
- a strictly low request rate, resumable transfers, and an immediate stop on any error;
- every part verified locally (signature, size, SHA-256) and recorded in a local provenance log.

Concretely, I would value your answer on:

1. **Retrieval** — is scripted retrieval of the five published part URLs permitted, or would you prefer download remains manual?
2. **Torrent** — your EULA permits seeding official torrents; may a client use the official torrent to retrieve the bundle?
3. **Rate and concurrency** — what rate and concurrency would you consider acceptable? A number from you is far better than my guess.
4. **Resumption** — may transfers resume with HTTP range requests after interruption, rather than restarting a multi-gigabyte part?
5. **Scope** — one-time, ongoing, or per-download permission?
6. **Record-keeping** — would you like a record of what is fetched, and in what form?

**What I will not do under any circumstances:**

- use the audio to train, develop or enhance any AI system — no transcription, no embeddings, no audio recognition, no model training;
- redistribute the effects as sound effects, or supply them to anyone as a library, sample pack or asset pack;
- commit your archives or raw audio to a public repository;
- mirror your bundle, or use any unofficial or third-party torrent.

If the answer is no, I will continue downloading manually and that is the end of it. I would simply rather ask than interpret your terms in my own favour.

Thank you — the GDC bundles are a remarkable resource for independent developers.

**[Owner name]**
ELARUNE: THE WORLDWEAVE — private project, `curionex47-spec`

---

## Notes for the owner before sending

- Keep this separate from any shop/purchase question — it is specifically about the free GDC bundle.
- If Sonniss answers only "download manually", that is a clean **no**: the connector keeps its handoff and the existing local recording tools. Nothing is lost.
- **Do not** attach raw audio, transcripts or waveform data to the message — that would itself be an AI-adjacent disclosure and is unnecessary.
- Save the reply verbatim to `REPLY-<date>.md` and update `../REQUEST-TRACKER.json`.
