# SoOS openShop — Public catalogue specification v1.0

openShop is the **optional published website view** of a SnapPOS shop, *not* an internet POS and not a direct window into private SQLite.

## Public pages

- `/shops/<slug>`: shop title, authorized logo, location summary, opening hours/contact chosen for public display, categories and products, `Last published` date.
- `/shops/<slug>/items/<item_ref>`: item hero + up to 2 additional images, price in GHS, unit, category, availability band, optional description and call/WhatsApp enquiry.
- Small-screen-first responsive layout using generated SoOS website tokens and Open Canvas. Keep product controls obvious for older shoppers.

## Publication contract

- Owner selects products (`publish_online=Yes`) and categories (ordered), confirms public shop profile/contact, previews exact publication, then deliberately publishes.
- Sanitize and serialize a **strict allowlist**: `shop_public_id`, `slug`, `display_name`, `logo_public_url`, `public_contact`, `public_area`, `opening_hours`, `revision`, `published_at`, `categories`, `items[{item_ref, name, category, description, price_pesewas, currency, unit, status_band, images_public_url[0..3]}]`.
- Do not include buyer/customer identities or phone numbers, user accounts, receipts, cost prices, payment details, serial primary keys, supplier records, precise stock count by default, local file paths, or sync device logs.
- Images are uploaded from app-managed optimized **copies**, not Google Photos base URLs; remove EXIF. Site/asset hosting must be HTTPS with authorization for publication, storage abuse controls, and cache invalidation.
- Site availability is a **snapshot**. Show published timestamp; if stale, ask visitor to confirm with shop. Shop's offline stock changes remain queued and the published page is not live until next successful upload.
- Unpublish/update while offline => queued; app states site may remain accessible until network resumes. Unpublish deletes public listing/deindexes as feasible, but cached copies are not instantly retractable.
- No online payments, checkout, delivery or public user accounts in v1.0. Optional enquiry CTA delegates to owner-approved phone/WhatsApp.

## Delivery and acceptance

Agent must implement publisher contract + staged backend hosting/authorization separately; never hardcode an arbitrary domain or report a URL as working when not deployed. Ensure one shop cannot overwrite another shop's slug/publication. Public JSON schema tests reject any non-allowlisted private field and reject >3 images per item.
