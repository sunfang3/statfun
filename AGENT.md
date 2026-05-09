# StatFun — Architecture Guidelines

Rails 8.1 Vanilla

Source: ["The Rails Way in 2026"](https://blog.arkency.com/the-rails-way-in-2026/) by Andrzej Krzywda (Arkency), adapted to this project's stack.

---

## The Dominant Architectural Shape

The prevailing Rails pattern in 2026 is a four-part flow:

```
Fat Model → Callback → Service Object → Background Job
```

This is the default shape. Use it explicitly and consciously — not accidentally.

### What this means in practice

Models hold **both** entity data **and** workflow/process state:

- **Status enums** encode lifecycle phases (`pending → confirmed → paid → shipped`)
- **Tracking columns** record operational checkpoints (`last_reminder_email_sent_at`, `failed_payment_attempts`)
- **Callbacks** advance the workflow (trigger emails, schedule jobs, update derived state)
- **Service objects** encapsulate complex business operations
- **Background jobs** handle async work triggered by callbacks or service objects

---

## When to Introduce Each Layer

This project is currently simple (4 models, 12 controllers, no services). Introduce layers **when the need arises**, not speculatively.

### 1. Keep Controllers Thin

Controllers should:
- Parse and permit params
- Call a model method or service object
- Redirect or render

Controllers should **not**:
- Contain business logic
- Directly orchestrate multi-step workflows
- Hold email delivery, job scheduling, or external API calls beyond a single call

**Current state:** Most controllers are already thin. Preserve this as the project grows.

```ruby
# Good — controller delegates to service
def create
  result = OrderCreator.new(params: order_params).call
  if result.success?
    redirect_to result.order, notice: "Order created"
  else
    render :new, status: :unprocessable_entity
  end
end
```

### 2. Models: Entity Data + Workflow State

Models are the single source of truth for an entity. It is acceptable for a model to hold:

- Core attributes (name, email, amount)
- Status enums encoding lifecycle
- Tracking timestamps and counters
- Callbacks that **delegate** to service objects or jobs

**What belongs on the model:**
```ruby
class Order < ApplicationRecord
  enum status: { pending: 0, confirmed: 1, paid: 2, shipped: 3, delivered: 4, cancelled: 5 }

  # Tracking operational state — this is fine on the model
  t.datetime :last_reminder_email_sent_at
  t.integer  :failed_payment_attempts, default: 0
end
```

**What does NOT belong on the model:**
- The implementation of sending an email → service object or mailer
- The implementation of charging a payment → service object
- Complex conditional branching (> 3 branches) → service object

### 3. Callbacks: Triggers, Not Logic

Callbacks should **trigger** work, not **perform** it:

```ruby
# Good — callback delegates
after_create :enqueue_welcome_email

def enqueue_welcome_email
  UserMailer.welcome(self).deliver_later
end

# Bad — callback does too much
after_create do
  Stripe::Charge.create(amount: calculate_total_with_tax(...), ...)
  InventoryService.reserve!(items)
  UserMailer.receipt(self).deliver_later
  analytics.track("purchase", ...)
end
```

### 4. Service Objects: When to Extract

Create a service object under `app/services/` when:
- A single operation involves **3+ steps** or **2+ models**
- The logic would make a controller action > 15 lines
- The same operation is called from multiple places (controller + job + console)
- You need to encapsulate a transaction boundary

**Naming:** `app/services/<noun>_creator.rb`, `<noun>_updater.rb`, `<action>_performer.rb`

```ruby
# app/services/order_creator.rb
class OrderCreator
  def initialize(params:)
    @params = params
  end

  def call
    Order.transaction do
      order = Order.create!(order_params)
      PaymentChargeJob.perform_later(order)
      OrderConfirmationMailer.with(order:).confirmation.deliver_later
      Result.success(order)
    end
  rescue ActiveRecord::RecordInvalid => e
    Result.failure(e.record.errors)
  end

  private
  attr_reader :params

  Result = Struct.new(:success?, :order, :errors, keyword_init: true) do
    def self.success(order) = new(success?: true, order:)
    def self.failure(errors) = new(success?: false, errors:)
  end
end
```

### 5. Background Jobs: pgbus (PGMQ)

This project uses **pgbus** — a PostgreSQL-native job processor and event bus built on the **PGMQ** extension. It replaces SolidQueue with a superior feature set.

**Why pgbus over SolidQueue:**
- **LISTEN/NOTIFY** for instant worker wake-up (SolidQueue uses polling only)
- **Dead letter queues** — failed jobs are archived, not silently discarded
- **Worker recycling** — prevents memory bloat by rotating workers after N jobs / MB / time
- **Event bus** — pub/sub with idempotent handlers, topic routing, and wildcards
- **Transactional outbox** — events only publish after the enclosing transaction commits
- **Job uniqueness** — prevents duplicate work with `ensures_uniqueness`
- **Concurrency controls** — `limits_concurrency` with block/discard/raise strategies
- **Batches** — group jobs with on_finish/on_success/on_discard callbacks
- **No lost messages on reconnect** — PGMQ `msg_id` acts as a replay cursor

**Configuration:** `config/pgbus.yml` — worker threads, queues, retries, recycling limits.

**Starting workers:**
```bash
bin/pgbus start                    # all roles
bin/pgbus start --workers-only     # just workers
bin/pgbus start --scheduler-only   # just scheduler
bin/pgbus start --dispatcher-only  # just dispatcher
```

**Embedded in Puma** (single-server): set `PGBUS_IN_PUMA=1`.

**Defining jobs** (standard ActiveJob interface):
```ruby
class OrderConfirmationJob < ApplicationJob
  queue_as :mailers

  def perform(order)
    OrderMailer.confirmation(order).deliver_now
  end
end
```

**Enqueuing:**
```ruby
OrderConfirmationJob.perform_later(order)
OrderConfirmationJob.set(wait: 30.minutes).perform_later(order)
OrderConfirmationJob.set(priority: 2).perform_later(order)
```

**Job uniqueness (prevent duplicates):**
```ruby
class ImportOrderJob < ApplicationJob
  ensures_uniqueness strategy: :until_executed,
                     key: ->(id) { "import-order-#{id}" },
                     on_conflict: :reject
end
```

**Concurrency controls:**
```ruby
class ProcessOrderJob < ApplicationJob
  limits_concurrency to: 1,
                     key: ->(id) { "ProcessOrder-#{id}" },
                     duration: 15.minutes,
                     on_conflict: :block
end
```

**Event bus (publish/subscribe):**
```ruby
# Publishing
Pgbus::EventBus::Publisher.publish("orders.created", { order_id: order.id })

# Subscribing
class OrderCreatedHandler < Pgbus::EventBus::Handler
  idempotent!

  def handle(event)
    Analytics.track_order(event.payload["order_id"])
  end
end

Pgbus::EventBus::Registry.instance.subscribe("orders.created", OrderCreatedHandler)
```

**Transactional outbox (event only publishes after commit):**
```ruby
ActiveRecord::Base.transaction do
  order = Order.create!(params)
  Pgbus::Outbox.publish("default", { order_id: order.id })
end
```

**Batches (group related jobs):**
```ruby
batch = Pgbus::Batch.new(
  on_finish: BatchFinishedJob,
  on_success: BatchSucceededJob,
  description: "Import users"
)

batch.enqueue do
  users.each { |u| ImportUserJob.perform_later(u.id) }
end
```

**Testing:** pgbus provides test helpers that capture jobs in-memory:
```ruby
# test/test_helper.rb
require "pgbus/testing/minitest"

class ActiveSupport::TestCase
  include Pgbus::Testing::MinitestHelpers
end
```

**Dashboard:** mount at `/pgbus` for queue inspection, dead letter review, and job stats:
```ruby
# config/routes.rb
mount Pgbus::Engine => "/pgbus"
```

---

## Concerns: Deliberate Composition

Concerns should distribute **genuinely shared behavior** across multiple models — not hide complexity inside a single model.

**Good uses of concerns:**
- `Trackable` — adds `created_by`, `updated_by` to multiple models
- `SoftDeletable` — shared `deleted_at` scope across models
- `StatusWorkflow` — shared state machine logic for models with lifecycles

**Bad uses of concerns:**
- Extracting a huge chunk of one model's logic into a concern just to make the file shorter
- Concerns that only apply to a single model (just keep it on the model)

Follow the 37signals pattern: use concerns **deliberately** for cross-cutting behavior, not as organizational hiding places.

---

## Conventions Specific to This Project


### Request Context: Current

`Current` (`ActiveSupport::CurrentAttributes`) holds per-request state:
- `Current.session`, `Current.user` — set by `ApplicationController`
- `Current.user_agent`, `Current.ip_address` — set by `set_current_request_details`

Use `Current` for request-scoped data only. Do **not** use it for cross-request state or to bypass parameter passing.

### Authentication

Cookie-based session tokens with bcrypt. See `SessionsController` and `ApplicationController#authenticate`.

---

## Directory Structure Reference

```
app/
├── controllers/     # Thin routing layer — parse params, delegate, respond
│   ├── application_controller.rb
│   └── <namespace>/
├── models/          # Entity data + workflow state + callback triggers
├── serializers/     # Alba serializers (one per API response shape)
├── services/        # Service objects for multi-step business operations
├── jobs/            # Background jobs (pgbus / PGMQ)
├── mailers/         # Email delivery
├── concerns/        # Shared behavior across multiple models
```

---

## Decision Framework

When adding a feature, ask:

| Question | If yes | If no |
|----------|--------|-------|
| Does it touch only one model and is < 10 lines? | Keep it in the controller | Extract to service object |
| Is it shared across 2+ models? | Consider a concern | Keep it on the model |
| Does it need to run outside the request cycle? | Use a background job | Keep it synchronous |
| Does the model need to track workflow progress? | Add status enum + tracking columns | Don't add process state |
| Does a callback need to do > 1 thing? | Extract to service object, call from callback | Keep the callback simple |

---

## Anti-patterns to Avoid

1. **Skinny controller, anemic model, no services** — pushing everything into controllers when it outgrows them
2. **God model** — a single model holding data, workflow, emails, API calls, and job scheduling without delegation
3. **Premature extraction** — creating service objects for single-line operations that belong on the model
4. **Callback soup** — chains of callbacks calling callbacks. If A triggers B triggers C, make the chain explicit in a service object
5. **Concern as closet** — sweeping mess under the rug with concerns that only one model uses
6. **Skipping serializers** — building JSON manually in controllers instead of using Alba

---

## CI & Testing Standards

Run `bin/ci` before every commit. The pipeline (defined in `config/ci.rb`) executes:

1. **Style** — `bin/rubocop` (auto-correct with `bin/rubocop -A` before committing)
2. **Security** — `bin/bundler-audit --quiet` (vulnerable gems) + `bin/brakeman` (code analysis)
3. **Tests** — Models + Mailers + Controllers (split to avoid Vite compilation race)

### Test architecture

```
test/
├── controllers/     # Integration tests (ActionDispatch::IntegrationTest)
├── models/          # Unit tests (ActiveSupport::TestCase)
├── mailers/         # Mailer tests
├── fixtures/        # Test data (only users.yml has data; new model fixtures are empty)
├── test_helper.rb   # Minitest config + pgbus helpers + session helper
└── test_helpers/
    └── session_test_helper.rb  # sign_in(user), sign_out, signed_cookie
```

### Test conventions

- **Fixtures:** Use `users(:one)` / `users(:two)` for test users. Password is `Secret1*3*5*`.
- **Authentication:** `sign_in users(:one)` before authenticated controller tests.
- **Database constraints:** Models with NOT NULL columns need explicit values in test setup. Use `save(validate: false)` to bypass file-attachment validations during model tests.
- **pgBus:** Test adapter is `:test`. Use pgbus test helpers (`require "pgbus/testing/minitest"`).

### Writing new tests

1. **Model tests** — Test validations, associations, enums, scopes, and custom methods. Each model's unique constraints and dependent destroy behavior must be tested.
2. **Controller tests** — Test response codes, redirects, authentication requirements, and record counts (`assert_difference`). Test both happy path and error path.

### Test coverage baseline
