# Product scope and requirements (HW3)

## Product

**IRX — Industrial Resource Exchange.** A B2B marketplace that helps small industrial businesses in Catalonia find,
verify and obtain surplus spare parts from nearby businesses before buying new.
Target users: maintenance and procurement managers at 10–49-employee industrial firms (buyers) and industrial
businesses holding surplus stock (suppliers). North Star: **monthly completed exchanges** (approved by the supplier, paid by the buyer, handover confirmed by the supplier).

HW3 continues HW1 (vision, strategy, metrics) and HW2 (clickable availability-check prototype, Paper designs). Session 1
describes the final deliverable as a live service with two technical features and a Demo Day pitch. The two technical
features delivered here are (1) **authenticated roles** — buyers and database-provisioned suppliers, enforced by RLS — and
(2) a **persistent relational database with transactional exchange logic**.

## Evidence vs hypotheses (carried over from HW1/HW2 design notes)

| Validated / sourced (as reported in HW1) | Hypotheses still unvalidated |
|---|---|
| Idescat counts of Catalan industrial businesses with 10–49 employees (5,069, Jan 2025) | Buyers start from an exact reference rather than photos/measurements |
| Reported unplanned-downtime survey figures (RS, UK/IE 2023) | Suppliers will share stock and pickup terms with unfamiliar local buyers |
| Existing alternatives (recircular, SparePartners, NextSpares…) | Local density of usable surplus; willingness to pay; GMV illustration (20 % × €5,000 × 8 %) |
| — | Seven-day fulfilment is the right target for urgent maintenance |

No interviews, real inventory or transactions exist. **All inventory, suppliers and people in this app are fictional.**
Brand names describe parts; they do not imply that any manufacturer verified a listing.

## In scope (implemented)

* Marketplace landing page: hero search, category browsing with live counts, recently added stock, pickup locations
  with distance, nearby stock, "how an exchange works".
* Catalogue: server-side search (name, brand, exact reference with separator-insensitive normalisation, pickup town),
  category, price range, condition, minimum available units, max distance; sort by recency, price, distance, stock;
  pagination (24/page) with exact counts; URL-persisted filters; grid and comparison-table views; empty/loading/error states.
* Product details: illustration/photo gallery, exact reference, specifications, condition, available/reserved stock,
  price, pickup, supplier card, request CTA, exact-reference matches only.
* Availability requests: quantity, pickup date, typed reference verification, subtotal review, server-side validation,
  tracking, withdrawal, status history, dual handover confirmation.
* Supplier dashboard: live metrics, pending requests, low stock; inventory table (search, filter, sort, quick stock &
  price edit, publish/unpublish/archive); listing editor with specs and photo upload; incoming requests with
  accept (reserve) / decline / cancel reservation / confirm handover.
* Account: profile & company editing, supplier public profile, password change & recovery, request history, logout.
* Auth: registration, login, logout, recovery, session restore, protected routes.

## Out of scope (deliberately deferred)

Payments/checkout, logistics, chat, substitutions/equivalence suggestions, ratings, ERP integration, construction
materials, multi-user organisations, supplier self-onboarding, analytics tracking. These either distract from validating
the exchange loop or require evidence that does not exist yet (HW2 decision record).

## Decisions beyond the brief (for review)

| Decision | Rationale |
|---|---|
| Reference re-check is **optional** (changed 2026-12-18 after review): the request always targets the selected listing; if the buyer types a reference, the server still blocks a mismatch | Originally mandatory (HW2 decision record). Product owner judged it redundant friction because the exact reference is shown on the listing; kept as an opt-in safety check |
| Pickup window: tomorrow … +30 days (Europe/Madrid) | HW2 used 7 days; 30 allows planned maintenance while staying bounded |
| One open request per buyer and listing | Carried from HW2; prevents duplicate demand |
| Supplier can cancel an accepted reservation before any handover confirmation | Real-world stock loss; releases units and records a decline |
| Completed exchange deducts stock; reserved units hidden from "available" | Keeps marketplace stock truthful |
| Conditions: new, unused surplus, refurbished, used | Unused surplus is the common case in industrial overstock |
| Distance = fixed road-distance estimate from Barcelona centre stored per listing | No geocoding service; consistent with HW2 fixed-origin distances |
| Vector illustrations generated in code instead of stock photos | No licensing risk; suppliers can upload real photos |
| Public catalogue browsing without sign-in; requests require sign-in | Lowers discovery friction; protects contact data |
| Single supplier owns all 70 demo listings (4 pickup sites) | Brief requires exactly two demo accounts |
| ChangeNotifier instead of a state library | See ARCHITECTURE.md |

## Academic requirement mapping

| Course / brief item | Where |
|---|---|
| Session 1: live service with two technical features | Auth roles + RLS; relational DB with transactional lifecycle (DATABASE.md) |
| Sessions 3–4: strategy, North Star, input metrics | Dashboard "confirmed exchanges · this month"; completion only on dual confirmation |
| Session 5: jobs, journey, scope | Request flow mirrors HW2 journey (search → narrow → inspect → ask → record → revisit) |
| Session 6: search quality vs technical health | Exact-reference search, explicit no-substitution messaging, error/empty states |
| Session 7: guardrails | Server-enforced: no wrong-reference requests, no overstock acceptance, pending ≠ reserved |
| Session 8: simple rules for identifiers | Normalised reference matching (separators/case only) |
| Session 10: context → logic → artifact | HW2 decision record → schema/functions → Flutter UI |
| HW3 brief §§4–18 | README + docs/*, TESTING.md |

## Decision 2026-12-18: demo payment step and supplier-only handover
Requested by the product owner. The supplier's **approval** reserves the units; the buyer's **payment** officially confirms the request; the **supplier alone** confirms the physical handover, which completes the exchange. Payment is a single "Pay (demo)" button that records a fake `DEMO-…` reference: no payment provider, no card data, nothing charged. A real payment integration is out of scope for the MVP. This replaces the earlier rule that both parties confirm the handover.
