# Browser Battery Save Storage Research

**Project:** libfuturo — browser-host workstream  
**Researched:** 2026-11-10  
**Status:** Candidate v2.0 assessment; BROWSER-01 remains deferred and is not selected scope.  
**Confidence:** MEDIUM (primary specifications and vendor documentation agree; no runtime storage experiment was run.)

## Recommendation

Use the browser's native IndexedDB API as the only automatic persistence mechanism for BROWSER-01. Keep the existing pinned Chrome for Testing route and implement one small, versioned database/object store in the browser consumer, with a thin owned JavaScript helper and no storage dependency. Store one complete battery-save record per exact core/profile/configuration/content identity. Do not persist the user-selected cartridge file.

For a save update, validate the identity and byte extent before opening a transaction. Replace the record in one `readwrite` transaction; observe transaction `complete` rather than an individual request's `success`, then open a fresh `readonly` transaction and verify the exact identity, generation, length and bytes before showing the new save as committed. A failed or refused replacement must not clear/overwrite the last committed record or advance the host's committed-save status. On restore, validate before calling the public battery-import API and before guest advancement. A rejected import must leave the current machine and saved record intact.

The v1.9 generated profile exposes a 34,816-byte HSC/SaveKey span, so file-oriented OPFS machinery is not justified for this first save record. This size is project context, not a general limit: [.planning/workstreams/browser-host/research/v1.9-browser/FEATURES.md](../v1.9-browser/FEATURES.md).

## Facts and design inferences

### Facts from primary sources

- IndexedDB transactions group writes atomically: commit writes all changes or none, and abort rolls the transaction back. The `complete` event fires only after a successful commit; request-level success can precede a later transaction failure. [IndexedDB 3.0, transactions and lifecycle](https://www.w3.org/TR/IndexedDB/#transactions), [commit and complete](https://www.w3.org/TR/IndexedDB/#committing-a-transaction)
- IndexedDB transactions are short-lived and only accept requests while active. Doing unrelated asynchronous work after opening one can let it become inactive; calculate hashes/identities and prepare bytes first, then queue transaction requests promptly. [IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/#transaction-lifecycle)
- The Storage Standard makes origin storage best-effort by default. Quota and usage are implementation-defined estimates, not a promise that a future write will fit. `persist()` asks for the origin-wide persistent-storage permission; it protects against user-agent eviction policy, but users and the origin can still clear data. The Storage API is secure-context-only. [Storage Standard](https://storage.spec.whatwg.org/#persistence-permission), [quota](https://storage.spec.whatwg.org/#usage-and-quota), [API](https://storage.spec.whatwg.org/#api)
- Chrome changed IndexedDB's default durability to `relaxed` in Chrome 121. `strict` can delay `complete` until the backing write is flushed, but Chrome says it still does not guarantee against all power-loss data loss. [Chrome for Developers: IndexedDB durability](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed)
- WebKit documents quota failures, origin-level eviction under storage pressure, and possible proactive deletion of script-writable storage after inactivity with tracking prevention. Safari 17 and later support the Storage API, but persistence grants depend on heuristics. [WebKit storage policy](https://webkit.org/blog/14403/updates-to-storage-policy/), [WebKit tracking prevention](https://webkit.org/tracking-prevention/)
- v1.9 qualifies one browser row only: Chrome for Testing 157.0.8103.50 on Linux/amd64. Its audit explicitly does not claim Safari, Firefox, mobile or cross-browser behavior. [v1.9 milestone audit](../../milestones/v1.9-MILESTONE-AUDIT.md)
- The HTML Web Storage API exposes direct string-valued `localStorage` methods and warns authors to assume no locking across windows. It has no IndexedDB transaction completion signal. [HTML Standard: Web Storage](https://html.spec.whatwg.org/multipage/webstorage.html#the-storage-interface)
- OPFS is origin-private and is not intended to be user-accessible as ordinary files. A plain download link can offer an explicit export; the browser controls the destination, and Chrome documents that a download is not an overwrite-in-place workflow. [File System Standard](https://fs.spec.whatwg.org/#accessing-the-bucket-file-system), [Chrome for Developers: OPFS and file access](https://developer.chrome.com/docs/capabilities/web-apis/file-system-access), [HTML Standard: downloads](https://html.spec.whatwg.org/multipage/links.html#downloading-resources)

### Inferences for this project

- IndexedDB is the best fit because BROWSER-01 specifically needs transactional replacement, asynchronous binary storage, and a verifiable commit boundary. Storage estimates cannot replace handling `QuotaExceededError`, aborts, open failures or readback mismatches.
- Use a versioned envelope with the selected public core identity, profile/configuration identity, stable content identity, save-format/schema version, byte length, generation and battery bytes. If the public route has no stable content identity, derive one before opening the transaction; do not store the ROM to obtain it. Keep machine-snapshot build identity separate unless the core's documented battery format requires it.
- One full-record `put` in one transaction means an aborted replacement can preserve the previous committed save. Do not clear a store in one transaction and write the replacement in another. If multiple tabs can write the same identity, compare a stored generation inside the write transaction and refuse stale replacement; otherwise explicitly limit the first route to one active writer per identity.
- The phase discussion must choose the save trigger from the selected core/profile semantics (a trustworthy dirty signal or an explicit host save action). The browser specifications cannot establish whether the current API exposes a reliable dirty signal or what write frequency is safe.
- Page reload is a same-origin, same-browser-profile journey. Changing scheme, hostname, port, browser profile or storage partition can make the origin-scoped record unavailable. Keep the consumer served from a stable HTTP localhost origin in the existing test route and HTTPS in deployment; do not qualify `file://`.
- Use default transaction durability for the reload contract and make the save signal depend on `complete` plus readback. `strict` is a possible later choice for infrequent explicit saves if a stronger crash-loss objective is accepted and measured; neither it nor `persist()` makes user deletion or power-loss recovery impossible.

## Alternatives and tradeoffs

| Option | Assessment |
|---|---|
| **IndexedDB (recommended)** | Native, asynchronous, structured-clone/binary friendly, origin-scoped, and transactional. Meets the required commit and rollback model. Still best-effort storage that can be cleared or evicted. |
| `localStorage` | Reject for this contract. A small base64 string could fit in practice, but it blocks the main thread, requires binary-to-string conversion, lacks the transaction/`complete` proof, and has cross-window lost-update hazards. It does not satisfy BROWSER-01's stated IndexedDB contract. |
| OPFS | Defer. Useful for large file-like data and high-throughput access, but still origin-private storage with browser quota/eviction policy; it is not a user-visible save file and adds file lifecycle handling without benefit for this small record. |
| Export/download | Optional companion, not a replacement for automatic reload persistence. Add only if “user-owned” means portable backups, origin migration or recovery after site-data clearing. Import still needs identity/format validation and failure-preserving replacement. |
| `navigator.storage.persist()` | Optional eviction mitigation, not required for page reload. It is origin-wide, secure-context-only, permission/heuristic controlled, and may return false. If requested, show the result honestly; never treat it as a backup or protection from the user clearing site data. |

## Runtime limits and footguns

- Keep v2 qualification on the exact existing Chromium row unless a separate requirement names another engine. IndexedDB is mature, and IndexedDB 3.0 lists the durability option in Chrome 82+, Firefox 126+ and Safari 15+, but API presence does not qualify storage policy or the whole consumer on those engines.
- Never start the only save during `unload`/page shutdown. The host cannot wait for an observable transaction completion after teardown has begun. Write at an explicit save/known battery-change boundary, keep the host state “unsaved” until verified, and let the user retry before stopping or navigating away.
- Do not `await` hashing, core calls, timers or unrelated promises inside a live IndexedDB transaction. Handle `error`, `abort`, `blocked` and `versionchange`; close old database connections on version change so schema upgrades do not hang.
- Do not interpret a quota estimate as capacity reservation. Catch storage errors and preserve the previously committed row. Quota and eviction behavior differ among browsers; browser settings can clear the site's entire origin data.
- A successful same-profile page reload/readback proves orderly page recreation only. It does not prove browser-process restart, crash/power-loss durability, permanent retention, cross-origin migration or sync.
- IndexedDB is local to the site's origin; it is not encrypted, account-backed or portable. Do not log save bytes, ROM names or cartridge bytes. A changed deployment origin is a save migration decision, not transparent continuity.

## Verification signals for a future plan

- Page A saves through the public battery-copy boundary; the host reports success only after transaction `complete` and exact readback. A fresh Page B at the same origin and browser profile reads the same record and restores it before any guest advancement.
- Deliberately injected write failure/abort leaves the previous record and committed generation unchanged and does not show a false “saved” state. Do not fill CI storage to simulate quota; inject the adapter error.
- Wrong core/profile/configuration/content identity, unsupported record schema, bad length and corrupt bytes refuse restore before positive guest progress and do not overwrite either the previous saved record or active machine state. A valid retry then succeeds.
- If concurrent tabs are supported, race two revisions and prove the stale writer is refused without replacing the newer record. Otherwise, the acceptance contract should state one writer per save identity.
- Report the result as browser-local, best-effort battery-save persistence across orderly page reload. Do not call it snapshot recovery or crash-durable storage.

## What would change this recommendation

- Add export/import if the product decision requires a portable file, browser-profile migration or user-managed backup. This changes the save file format and import UX, so it should be an explicit requirement.
- Add a user-triggered `persist()` request only if automatic eviction is unacceptable and the product accepts origin-wide browser permission behavior; retain honest behavior when denied.
- Consider OPFS only if measured save sizes or write rates create a file/stream performance problem.
- Expand runtime coverage only when a browser/OS row is selected. In particular, WebKit's documented inactivity eviction makes a Safari save-retention claim materially different from the current Chromium row.

## Sources

- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/) — transactions, atomic rollback, completion event, lifetime and durability hints.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — origin storage, best-effort/persistent modes, estimates, permission and secure-context API.
- [Chrome for Developers: IndexedDB durability](https://developer.chrome.com/blog/indexeddb-durability-mode-now-defaults-to-relaxed) — Chromium default and strict-mode limits.
- [WebKit: Updates to Storage Policy](https://webkit.org/blog/14403/updates-to-storage-policy/) and [Tracking Prevention](https://webkit.org/tracking-prevention/) — Safari/WebKit quota, persistence and eviction behavior.
- [WHATWG HTML Web Storage](https://html.spec.whatwg.org/multipage/webstorage.html) and [downloads](https://html.spec.whatwg.org/multipage/links.html#downloading-resources) — localStorage and export semantics.
- [WHATWG File System Standard](https://fs.spec.whatwg.org/) — origin-private file-system behavior.
