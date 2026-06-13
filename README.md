# Campaign Dispatcher

A proof-of-concept that automates customer feedback collection. You create a
**campaign**, attach a list of **recipients**, and dispatch it. A background job
simulates sending each review request, and the dashboard updates **in real time** —
no page refresh — as each recipient flips from _queued_ → _sent_ / _failed_ and the
overall progress bar fills in.

Built to show idiomatic Rails 7 + Hotwire: Turbo Streams drive all the realtime UI,
Stimulus is used only for the form, and the dispatch job isolates failures so one bad
recipient never takes down the run.

| | |
|---|---|
| **Ruby** | 3.3.0 |
| **Rails** | 7.2 |
| **DB** | PostgreSQL |
| **Realtime** | Hotwire (Turbo Streams + Turbo Frames), Action Cable |
| **Background jobs** | Active Job on Sidekiq + Redis |
| **CSS** | Tailwind (`tailwindcss-rails`, importmap — no Node build) |
| **Tests** | RSpec, Capybara + headless Chrome, FactoryBot |

---

## Getting started

### Prerequisites

- Ruby 3.3.0 (a `.ruby-version` is included)
- PostgreSQL running locally
- Redis running locally (`redis-cli ping` → `PONG`)
- Google Chrome (only needed to run the system spec)

### Setup

```bash
bundle install
bin/rails db:create db:migrate
bin/rails db:seed          # optional: a demo campaign ready to dispatch
```

### Run it

The simplest path — `bin/dev` boots the web server, the Tailwind watcher, and the
Sidekiq worker together (via `Procfile.dev`):

```bash
bin/dev
```

Then open **http://localhost:3000**, create a campaign (or open the seeded one),
and click **Dispatch campaign** to watch it process live.

Prefer separate terminals? Run the three processes yourself:

```bash
redis-server                 # if not already running
bundle exec sidekiq          # the worker
bin/rails server             # the web app
```

The Sidekiq dashboard is mounted at **http://localhost:3000/sidekiq**.

### Tests

```bash
bundle exec rspec
```

The suite (57 examples) covers:

- **Models** — validations, status enums/defaults, `dependent: :destroy`, nested
  recipient attributes (accept / `reject_if` blank / `_destroy`), the progress-count
  math (including the empty and fully-processed edges), and the status-change
  broadcasts.
- **Request** — every action, nested-attribute creation, blank-row handling, invalid
  title and malformed-email rejection (422), dispatch enqueuing + idempotency
  (no re-dispatch once it has left `pending`), turbo-stream vs HTML responses, and 404s.
- **Job** — the `processing → completed` transition, only-queued processing (safe
  re-run), the random-failure path, and per-recipient failure isolation.
- **System** (headless Chrome) — the live dispatch updating the UI without a reload,
  plus creating a campaign through the Stimulus nested form (add/remove rows,
  validation errors).

---

## Assumptions

Where the brief left room, the calls I made:

- **Contact field.** The brief allows "an email (or phone number)". I went with
  **email** and validate its format; switching to phone would be a column rename plus
  a different validator.
- **Adding recipients.** The brief allows a textarea *or* nested forms. I used
  **nested forms** (a small Stimulus controller) so each recipient is a real,
  individually-validated record rather than parsed text.
- **Failure simulation.** The brief only asks to mark recipients `sent`, but the
  schema has a `failed` state, so the job fails ~15% of sends at random. This
  exercises the failure path the brief asks about under "Architectural Sanity" and
  makes the red/green UI states meaningful.
- **Dispatch is one-shot from `pending`.** A campaign can only be dispatched while
  pending, and a re-run only processes recipients still `queued`, so an accidental
  double-click or a retried job never double-sends.
- **Scope left out (PoC).** No authentication/multi-tenancy, no pagination on the
  recipient list, and the Sidekiq dashboard is mounted without auth. All called out
  in Future Improvements.

---

## Architecture decisions

- **Active Job on Sidekiq, not a raw Sidekiq worker.** `DispatchCampaignJob`
  subclasses `ApplicationJob`, so the app stays adapter-agnostic and trivially
  testable (the test env swaps the adapter to `:inline`). Sidekiq is just the
  production queue.

- **Turbo Streams do the realtime work; the job stays thin.** Status changes go
  through the model (`recipient.sent!`, `campaign.completed!`), and `after_update_commit`
  callbacks broadcast the changes. The job only orchestrates — it never touches a view.
  This is the key "let Turbo do the heavy lifting" decision: there is **no custom
  Stimulus** for the live updates.

- **Turbo Frames for the aggregate, Turbo Streams for the rows.** The "Sent X of Y"
  progress card lives in a `<turbo-frame>` that gets replaced as a whole; each
  recipient row is replaced individually by id. This matches the two different update
  granularities cleanly.

- **Stimulus only where it belongs.** A single ~30-line `nested_form_controller`
  handles add/remove recipient rows in the form — the one piece of genuinely
  client-side UX. Everything else is server-rendered + broadcast.

- **Failure isolation.** The dispatch loop rescues per-recipient, so a single failed
  send is recorded as `failed` and the run continues. ~15% of sends fail randomly to
  exercise the `failed` state end-to-end.

- **SQL-backed progress counts.** `sent_count` / `failed_count` query the DB
  (`recipients.sent.count`) rather than counting an in-memory association, so the live
  progress stays correct even though the job mutates separately-loaded rows.

- **Normalized schema.** `campaigns 1—N recipients`, statuses as first-class enums
  with DB defaults and `NOT NULL`, plus a composite `(campaign_id, status)` index for
  the per-campaign status lookups the job and progress card perform.

### Pragmatism / trade-offs (6-hour budget)

Time went into the realtime mechanics and the dispatch/failure model, since that's the
heart of the brief. The simulated "send" is a `sleep` + random failure rather than a
real provider. There's no auth, the recipient list isn't paginated, and the Sidekiq
dashboard is mounted without auth — all fine for a PoC, all called out below.

---

## Future improvements (with 40 hours instead of 6)

- **Real delivery.** Swap the simulated send for pluggable Email/SMS adapters
  (ActionMailer / Twilio) and ingest provider **webhooks** to track true delivery,
  bounce, and open/click status instead of a coin-flip.
- **Resilience.** Per-recipient retries with backoff, a dead-set for permanent
  failures, and idempotency keys so a re-dispatch never double-sends.
- **Scale.** Batch/throttle large lists (fan-out one job per recipient or per chunk),
  paginate/virtualize the recipient table, and replace the per-broadcast `COUNT`
  queries with maintained counter columns for race-safe aggregates.
- **Lifecycle.** Pause / resume / cancel a running campaign; scheduled dispatch.
- **Product.** CSV/clipboard import for recipients, per-campaign analytics
  (sent/failed/open rates over time), templated message bodies.
- **Hardening.** Authentication + multi-tenancy, authorization on the Sidekiq
  dashboard, and rate limiting on dispatch.
- **Test depth.** Add wire-level broadcast assertions with the Action Cable test
  adapter (the suite currently spies on the broadcast methods and proves end-to-end
  delivery in the system spec), and wire up CI with eager loading on.
