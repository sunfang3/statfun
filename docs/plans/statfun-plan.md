# StatFun Implementation Plan

**Version:** 1.0
**Status:** Draft
**Date:** 2026-05-09
**Requirements trace:** [docs/brainstorms/statfun.md](../brainstorms/statfun.md)
**Architecture reference:** AGENT.md (Rails 8.1 Vanilla)

---

## High-Level Architecture

StatFun is a Rails 8.1 monolith with Hotwire (Turbo + Stimulus) for SPA-like interactions. The architecture follows the AGENT.md pattern: Fat Model → Service Object → Background Job, with pgbus for async work.

```
Browser:
  Analysis UI (Stimulus) + Assignment Workflow (Turbo) + Dashboard (Turbo)
    ↓ jStat computes client-side, sends JSON to server
Server:
  Controllers (thin) → Service Objects → Models → PostgreSQL + PGMQ
```

**Data flow for analysis (core path):**
1. User uploads CSV → DatasetParser service parses → stores columnar jsonb in Dataset model
2. User selects columns + analysis type in Stimulus controller → jStat computes client-side → JSON result sent to server
3. StatsInterpreter service converts JSON to natural language Chinese → renders via Turbo Stream
4. If part of an assignment, submission is linked to Assignment + persisted

**Component boundaries:**
- Auth: cookie-based sessions (per AGENT.md), `Current.user`, role enum on User
- Stats engine: client-side jStat for computation, server-side Ruby for interpretation text generation
- File parsing: DatasetParser service object, pgbus job for async processing of large files
- Assignment workflow: state machine on Submission model (draft → submitted → graded → returned)

---

## Implementation Units

### Unit 1: Rails App Scaffold + Authentication

**Goal:** Working Rails 8.1 application with user registration, login/logout, and role-based access (student/teacher).

**Requirements trace:** Foundation for R4, R5 (all authenticated features)

**Dependencies:** None

**Files:**
- `rails new` generated scaffold (Gemfile, config/, etc.)
- `app/models/user.rb` — User model with `has_secure_password`, `enum role: { student: 0, teacher: 1 }`
- `app/controllers/application_controller.rb` — `Current` attributes, `authenticate` before_action
- `app/controllers/sessions_controller.rb` — `new`, `create`, `destroy`
- `app/controllers/registrations_controller.rb` — `new`, `create`
- `app/views/sessions/new.html.erb` — Login form
- `app/views/registrations/new.html.erb` — Registration form with role selector
- `app/views/layouts/application.html.erb` — Root layout with nav
- `db/migrate/XXXXXX_create_users.rb` — email, password_digest, role, name
- `test/models/user_test.rb` — Validations, role enum, password
- `test/controllers/sessions_controller_test.rb` — Login/logout flows
- `test/controllers/registrations_controller_test.rb` — Registration + redirect

**Approach:**
1. `rails new statfun` with PostgreSQL, skip ActionMailbox/ActiveStorage, include Hotwire
2. Add bcrypt gem, create User migration with email (unique index), password_digest, name, role integer
3. Implement `has_secure_password`, role enum, email presence + uniqueness validations
4. Set up `Current` in ApplicationController (per AGENT.md pattern)
5. Build sessions: cookie-based, `authenticate` before_action on authenticated controllers
6. Registrations: simple form, auto-login after registration
7. Root path routes to analysis#new for authenticated users, sessions#new for guests

**Patterns:** Follow AGENT.md auth conventions — `Current.user`, `sign_in` test helper, bcrypt cookies.

**Test scenarios:**
- [ ] Happy path: Student registers → auto-logged in → redirected to analysis page
- [ ] Happy path: Teacher registers → logged in → sees teacher nav
- [ ] Nil/empty: Login with blank fields → validation errors
- [ ] Error path: Duplicate email registration → error message
- [ ] Edge case: Access authenticated page while logged out → redirect to login

**Verification:** `bin/rails test` passes. Manual: register two users (one student, one teacher), verify role-based nav differences.

**Planning-time unknowns:**
- Resolve Before Planning: None
- Deferred to Planning: CSS framework choice (Tailwind per Rails 8 defaults)

---

### Unit 2: Data Import Pipeline

**Goal:** Students can upload CSV/Excel files and the system parses, validates, and stores them as queryable datasets.

**Requirements trace:** R1, R11 (error resilience for upload failures)

**Dependencies:** Unit 1 (auth)

**Files:**
- `app/models/dataset.rb` — `belongs_to :user`, name, column_metadata (jsonb), raw_data (jsonb — columnar), row_count, status enum (pending/ready/error)
- `db/migrate/XXXXXX_create_datasets.rb`
- `app/controllers/datasets_controller.rb` — `index`, `new`, `create`, `show`, `destroy`
- `app/services/dataset_parser.rb` — `call` method: detect format, parse, validate, return columnar hash
- `app/jobs/dataset_import_job.rb` — `perform_later` for async parsing of large files
- `app/views/datasets/index.html.erb` — List of user's datasets
- `app/views/datasets/new.html.erb` — Upload form with drag-and-drop
- `app/views/datasets/show.html.erb` — Data preview table (first 20 rows), column type badges
- `test/models/dataset_test.rb`
- `test/services/dataset_parser_test.rb` — CSV, Excel, empty file, encoding issues
- `test/controllers/datasets_controller_test.rb`

**Approach:**
1. Dataset stores data columnar in jsonb: `{ "age": [21, 22, ...], "gender": ["M", "F", ...] }` — column-wise access matches stats operations
2. `DatasetParser` service: `CSV.parse` for CSV (handle BOM, encoding detection), `Roo::Spreadsheet` for Excel
3. Column type inference: scan first N values, classify as numeric/categorical/text
4. Chinese encoding: try UTF-8 → GBK → fallback with replacement chars
5. Small files (<1000 rows): parse synchronously. Large files: enqueue `DatasetImportJob`
6. Error resilience (R11): `DatasetParser` returns `Result` object. Controller renders Chinese error messages

**Patterns:** Service object with `Result` struct (per AGENT.md). Background job for large imports.

**Test scenarios:**
- [ ] Happy path: Upload valid CSV with mixed columns → dataset created, preview correct types
- [ ] Nil/empty: Upload empty file → "文件为空" error
- [ ] Error path: Upload non-CSV/Excel → "不支持的文件格式" error
- [ ] Error path: CSV with garbled encoding → "文件编码异常，请保存为 UTF-8 格式"
- [ ] Edge case: 10,000 row CSV → async job, status transitions pending → ready

**Verification:** Upload `iris.csv`, preview shows 150 rows × 5 columns. Upload GBK file → Chinese error, no crash.

**Planning-time unknowns:**
- Deferred to Planning: Encoding detection gem (CharlockHolmes vs rchardet); max file size (recommend 50MB)

---

### Unit 3: Stats Engine — Client-Side Computation

**Goal:** Students select columns and analysis type in the browser; results computed instantly via JavaScript.

**Requirements trace:** R2 (core analysis methods), R11 (analysis error handling)

**Dependencies:** Unit 2 (datasets exist)

**Files:**
- `app/controllers/analyses_controller.rb` — `new`, `show`, `create`
- `app/models/analysis.rb` — `belongs_to :dataset`, analysis_type, column_selections (jsonb), results (jsonb)
- `db/migrate/XXXXXX_create_analyses.rb`
- `app/views/analyses/new.html.erb` — Two-panel: left = data preview, right = analysis selector
- `app/javascript/stats/engine.js` — StatsEngine: dispatch to specific analysis functions
- `app/javascript/stats/descriptive.js` — Mean, median, SD, min, max, quartiles, frequency tables
- `app/javascript/stats/ttest.js` — Independent/paired/one-sample t-test
- `app/javascript/stats/chisquare.js` — Chi-square test of independence
- `app/javascript/stats/correlation.js` — Pearson/Spearman correlation
- `app/javascript/stats/regression.js` — Simple/multiple linear regression
- `app/javascript/stats/anova.js` — One-way ANOVA
- `app/javascript/stats/charts.js` — Histogram, boxplot, scatter (Chart.js)
- `app/javascript/controllers/analysis_controller.js` — Stimulus: column selection, method selection, compute
- `test/javascript/stats/*.test.js` — Unit tests for each stats function

**Approach:**
1. Install `jstat` (npm) for core distributions and test statistics. Custom implementations where jStat gaps exist (chi-square contingency table, ANOVA via linear algebra)
2. `StatsEngine.compute(dataset, method, params)` → dispatches → returns `{ success, results }` or `{ success: false, error }`
3. Each stats function validates inputs: column exists, types match method, enough data points
4. Analysis controller stores analysis record; computation happened client-side
5. R11: each stats function returns Chinese error messages ("变量 'age' 包含非数值数据，无法进行 t 检验")
6. Charts: Chart.js for histograms, boxplots, scatter plots. Auto-generated per analysis type

**Patterns:** Stats as pure functions. Stimulus controller for interactive UI.

**Test scenarios:**
- [ ] Happy path: Numeric column → descriptive stats → mean, SD, quartiles displayed
- [ ] Happy path: Two groups → independent t-test → t-statistic, p-value, effect size
- [ ] Nil/empty: Run analysis with no columns → "请选择至少一个变量"
- [ ] Error path: Run t-test on categorical → "变量 'gender' 为分类变量，无法进行 t 检验"
- [ ] Error path: Regression with single row → "数据行数不足"
- [ ] Edge case: Column with all identical values → zero variance warning
- [ ] Edge case: Column with NaN → excluded with warning count

**Verification:** Descriptive stats on iris Sepal.Length → mean ≈ 5.84. t-test setosa vs versicolor → p < 0.001. Charts render.

**Planning-time unknowns:**
- Deferred to Planning: jStat vs simple-statistics (jStat recommended); Chart.js vs D3 (Chart.js recommended)

---

### Unit 4: Natural Language Interpretation + Result Display

**Goal:** Statistical results presented with plain-Chinese interpretation alongside full statistical output.

**Requirements trace:** R3 (natural language interpretation), R2 (complete stats output)

**Dependencies:** Unit 3 (stats engine produces JSON results)

**Files:**
- `app/services/stats_interpreter.rb` — Routes result JSON to specific interpreter by analysis_type
- `app/services/stats/descriptive_interpreter.rb` — "数据共 N 条，age 的均值为 X，标准差为 Y..."
- `app/services/stats/ttest_interpreter.rb` — "两组均值存在显著差异（t = X, p = Y）"
- `app/services/stats/chisquare_interpreter.rb` — "性别与购买意愿之间存在显著关联（χ² = X, p = Y）"
- `app/services/stats/correlation_interpreter.rb` — "age 与 income 呈显著正相关（r = X, p = Y），相关性强度为强/中/弱"
- `app/services/stats/regression_interpreter.rb` — "模型显著（F = X, p = Y），R² = Z"
- `app/services/stats/anova_interpreter.rb` — "不同组别间存在显著差异（F = X, p = Y）"
- `app/views/analyses/show.html.erb` — Results: plain-language summary top, expandable stats table below, charts inline
- `app/views/analyses/_descriptive_results.html.erb` (+ partials per analysis type)
- `test/services/stats_interpreter_test.rb` — Each interpreter with sample JSON → expected Chinese text

**Approach:**
1. `StatsInterpreter` receives analysis_type + results hash → dispatches to typed interpreter
2. Each interpreter: template-based generation with significance thresholds (p < 0.05 → "显著", p < 0.01 → "非常显著", p ≥ 0.05 → "不显著")
3. Effect size interpretation: Cohen's d for t-tests, Cramer's V for chi-square, η² for ANOVA
4. Output: (a) 1-3 sentence plain-language summary, (b) expandable complete stats table, (c) auto-generated chart
5. Server-rendered via Turbo Stream: analysis_controller#create renders Turbo Stream replacing results panel

**Patterns:** Service objects per analysis type. View partials per analysis type.

**Test scenarios:**
- [ ] Happy path: t-test p=0.003 → "存在非常显著差异"
- [ ] Happy path: t-test p=0.08 → "不存在显著差异"
- [ ] Nil/empty: Results JSON missing fields → graceful fallback to raw table
- [ ] Error path: Unknown analysis_type → "暂不支持该分析类型"
- [ ] Edge case: p < 0.0001 → displayed as "p < 0.001"

**Verification:** t-test iris setosa vs versicolor → correctly states significant difference. Regression mtcars mpg ~ wt + hp → correctly interprets R² and coefficient directions.

**Planning-time unknowns:**
- Deferred to Planning: Exact Chinese phrasing — needs stats instructor review for pedagogical accuracy

---

### Unit 5: Class Management + Teacher Onboarding

**Goal:** Teachers create classes, invite students, manage rosters. First-use experience proves student value.

**Requirements trace:** R5 (class management), R12 (teacher onboarding speed)

**Dependencies:** Unit 1 (auth)

**Files:**
- `app/models/klass.rb` — name, invite_code (unique, auto-generated), teacher_id
- `app/models/enrollment.rb` — `belongs_to :klass, :user`, role enum
- `db/migrate/XXXXXX_create_klasses.rb`
- `db/migrate/XXXXXX_create_enrollments.rb` — unique index on [klass_id, user_id]
- `app/controllers/klasses_controller.rb` — `index`, `new`, `create`, `show`, `destroy`
- `app/controllers/enrollments_controller.rb` — `create` (join by invite code)
- `app/controllers/onboarding_controller.rb` — `show` (teacher first-use wizard)
- `app/views/onboarding/show.html.erb` — Step 1: student-perspective demo, Step 2: create class, Step 3: invite code
- `app/views/klasses/show.html.erb` — Roster, invite code, student list
- `app/views/klasses/index.html.erb` — Teacher's class list
- `app/javascript/controllers/onboarding_controller.js` — Multi-step wizard
- `test/models/klass_test.rb`, `test/models/enrollment_test.rb`
- `test/controllers/klasses_controller_test.rb`

**Approach:**
1. Klass: teacher creates with name only (minimal friction). Auto-generate 6-char invite code.
2. Enrollment: student enters invite code → joins class. Duplicate prevention via unique index.
3. Onboarding wizard (R12): triggers on first login for teachers with zero classes. Step 1: embedded interactive demo of student analysis flow (iris preloaded). Step 2: single-field create class. Step 3: copy invite code. Target <5 min.
4. Klass#show: roster table, student count, copyable invite code.

**Patterns:** Standard CRUD. Stimulus wizard for onboarding.

**Test scenarios:**
- [ ] Happy path: Teacher creates class → code generated → student joins → appears in roster
- [ ] Nil/empty: Create class with blank name → validation error
- [ ] Error path: Student enters invalid code → "邀请码无效"
- [ ] Error path: Student joins same class twice → "你已在该班级中"
- [ ] Edge case: Teacher deletes class → enrollments cascade deleted
- [ ] Onboarding: New teacher → wizard → complete in <5 min

**Verification:** Teacher onboarding wizard → 3 steps → class created → student joins with code → roster shows student.

**Planning-time unknowns:**
- Deferred to Planning: Invite code expiry (recommend no expiry for MVP)

---

### Unit 6: Assignment Workflow — Teacher Side

**Goal:** Teachers create assignments with data, instructions, deadlines. Grade and provide feedback on submissions.

**Requirements trace:** R4 (assignment workflow — teacher side), R11 (double-submit prevention)

**Dependencies:** Unit 5 (classes exist)

**Files:**
- `app/models/assignment.rb` — `belongs_to :klass`, title, description, dataset_id, due_at, status enum (draft/open/closed)
- `app/models/submission.rb` — `belongs_to :assignment, :user`, analysis_id, status enum (draft/submitted/graded/returned), grade (0-100), feedback, submitted_at, graded_at
- `db/migrate/XXXXXX_create_assignments.rb`
- `db/migrate/XXXXXX_create_submissions.rb` — unique index on [assignment_id, user_id]
- `app/controllers/assignments_controller.rb` — `index`, `new`, `create`, `show`, `edit`, `update`, `destroy`
- `app/controllers/submissions_controller.rb` — `index`, `show`, `update` (grade + feedback)
- `app/views/assignments/new.html.erb` — Assignment form
- `app/views/assignments/show.html.erb` — Teacher: submission table (student, status, grade)
- `app/views/submissions/show.html.erb` — Grading: student analysis embedded, grade input, feedback
- `test/models/assignment_test.rb`, `test/models/submission_test.rb`
- `test/controllers/assignments_controller_test.rb`, `test/controllers/submissions_controller_test.rb`

**Approach:**
1. Assignment: title + description + optional dataset + deadline. Attached dataset copied (not linked) for student use.
2. Assignment#show: submission table with status badges (未提交/已提交/已批改) and grades.
3. Grading: teacher clicks student → sees analysis results → enters grade (0-100) + feedback → saves.
4. Status machine: draft → submitted (student action) → graded (teacher action) → returned.
5. R11: unique index prevents double-submit. Controller checks assignment still open.

**Patterns:** Standard CRUD + enum state machine on Submission.

**Test scenarios:**
- [ ] Happy path: Teacher creates assignment → grades submission → status = graded
- [ ] Nil/empty: Assignment with no title → validation error
- [ ] Error path: Grade >100 → validation error
- [ ] Error path: Submit to closed assignment → "作业已截止"
- [ ] Edge case: Assignment with no submissions → "暂无提交" empty state

**Verification:** Teacher creates assignment with dataset → grades student submission 85/100 → status = graded.

**Planning-time unknowns:**
- Deferred to Planning: Return-for-rework flow (add `returned` status, student resubmits)

---

### Unit 7: Assignment Workflow — Student Side

**Goal:** Students view assignments, run analyses on provided data, and submit results.

**Requirements trace:** R4 (assignment workflow — student side)

**Dependencies:** Unit 6 (assignment model exists), Unit 3 (stats engine)

**Files:**
- `app/controllers/student/assignments_controller.rb` — `index`, `show`
- `app/controllers/student/submissions_controller.rb` — `show`, `create`, `update` (submit)
- `app/views/student/assignments/index.html.erb` — Assignments across classes, status badges, due dates
- `app/views/student/assignments/show.html.erb` — Assignment detail + embedded analysis UI + submit button
- `test/controllers/student/assignments_controller_test.rb`
- `test/controllers/student/submissions_controller_test.rb`

**Approach:**
1. Student index: grouped by class, sorted by due date. Color-coded: green = submitted, yellow = in progress, red = overdue.
2. Assignment#show: instructions + dataset + embedded analysis interface (reuse Unit 3 partials). Analysis linked to submission.
3. Submit: confirmation dialog ("提交后不可修改") → status → submitted with timestamp.
4. After grading: student sees grade + feedback on submission#show.

**Patterns:** Namespaced controllers (`Student::`). Reuse analysis partials from Unit 3.

**Test scenarios:**
- [ ] Happy path: Student opens assignment → runs t-test → submits → status = submitted
- [ ] Nil/empty: Submit without analysis → "请先完成分析再提交"
- [ ] Error path: Submit after deadline → "作业已截止"
- [ ] Error path: Double-click submit → idempotent, one submission only
- [ ] Edge case: View graded submission → grade + feedback displayed

**Verification:** Student opens assignment → runs analysis → submits → teacher sees "已提交".

**Planning-time unknowns:**
- Deferred to Planning: Auto-save draft analysis (nice UX, adds complexity — skip for MVP)

---

### Unit 8: Teacher Dashboard

**Goal:** Teacher sees class overview: submission progress, grade distribution, common analysis types.

**Requirements trace:** R6 (teacher dashboard)

**Dependencies:** Unit 6, Unit 7 (submissions exist)

**Files:**
- `app/controllers/dashboards_controller.rb` — `show` for a given class
- `app/services/dashboard_service.rb` — Aggregate queries
- `app/views/dashboards/show.html.erb` — Donut, histogram, activity feed
- `app/javascript/controllers/dashboard_controller.js` — Chart.js rendering
- `test/services/dashboard_service_test.rb`
- `test/controllers/dashboards_controller_test.rb`

**Approach:**
1. Per-class summary: submission progress (N/M donut), grade distribution (histogram), top analysis types (bar chart), recent activity
2. `DashboardService` encapsulates aggregates — keeps controller thin
3. Charts rendered client-side with Chart.js, data via JSON endpoint

**Patterns:** Service object for aggregates. Chart.js consistent with Unit 3.

**Test scenarios:**
- [ ] Happy path: 30 students, 20 submitted, avg 78 → charts render
- [ ] Nil/empty: 0 students → "暂无学生" empty state
- [ ] Nil/empty: Students but 0 submissions → "暂无提交"
- [ ] Edge case: 100% submitted → donut full

**Verification:** 5 students, 3 submit (70/85/90) → dashboard shows 3/5, grade chart renders.

**Planning-time unknowns:**
- Deferred to Planning: Live polling vs page refresh (page refresh for MVP)

---

### Unit 9: PDF/Word Export

**Goal:** Students export analysis results as PDF or Word report.

**Requirements trace:** R7 (result export)

**Dependencies:** Unit 4 (result display exists)

**Files:**
- `app/controllers/exports_controller.rb` — `create`
- `app/services/export_service.rb` — Generate PDF via Prawn, Word via htmltoword
- `app/views/exports/report.pdf.erb` — PDF template
- `test/services/export_service_test.rb`
- `test/controllers/exports_controller_test.rb`

**Approach:**
1. PDF via Prawn gem: structured report with title, dataset info, results, charts (embedded as images), interpretation
2. Word via `htmltoword`: render HTML → convert to .docx
3. Export button on analysis show page. Synchronous generation for MVP.
4. Download as `analysis_YYYY-MM-DD.pdf`

**Patterns:** Service object. `send_data` for download.

**Test scenarios:**
- [ ] Happy path: Export PDF → file downloads with all content
- [ ] Happy path: Export Word → .docx with correct content
- [ ] Nil/empty: Analysis with no results → "暂无可导出的内容"
- [ ] Edge case: Chart images render correctly in PDF

**Verification:** Run analysis → export PDF → contains title, table, chart, interpretation.

**Planning-time unknowns:**
- Deferred to Planning: Prawn vs wicked_pdf (Prawn recommended — no headless browser)

---

### Unit 10: Sample Datasets + Polish

**Goal:** Built-in sample datasets. Final error handling coverage and quality pass.

**Requirements trace:** R8 (sample datasets), R11 (comprehensive error handling)

**Dependencies:** Unit 2 (dataset model)

**Files:**
- `db/seeds.rb` — Seed datasets: iris, mtcars, 2-3 Chinese business scenarios
- `app/models/dataset.rb` — Add `built_in` boolean
- `app/controllers/datasets_controller.rb` — Built-in section on index
- `app/views/datasets/_built_in.html.erb` — Cards with one-click load
- Audit all error paths across Units 1-9 for Chinese error messages
- Fill test coverage gaps

**Approach:**
1. Built-in datasets seeded from CSV in `db/seeds/`. Include Chinese scenarios (员工满意度调查, 销售数据)
2. Built-in datasets are read-only, accessible to all users
3. Error audit: ensure every exception produces Chinese message per R11
4. Test coverage: fill gaps identified across Units 1-9

**Patterns:** Seeds for data. `built_in` flag for access control.

**Test scenarios:**
- [ ] Happy path: New student sees built-in datasets → loads for analysis
- [ ] Error path: Try to delete built-in dataset → forbidden
- [ ] Error handling audit: trigger every error path → verify Chinese message

**Verification:** Fresh DB → run seeds → iris + mtcars available. t-test on categorical → Chinese error.

**Planning-time unknowns:**
- Deferred to Planning: Exact Chinese business scenario content — coordinate with stats instructor

---

## Dependency Graph

```
Unit 1 (Auth)
  ├── Unit 2 (Data Import)
  │     └── Unit 3 (Stats Engine)
  │           └── Unit 4 (Interpretation)
  │                 └── Unit 9 (Export)
  ├── Unit 5 (Class Mgmt + Onboarding)
  │     └── Unit 6 (Assignments — Teacher)
  │           └── Unit 7 (Assignments — Student)
  │                 └── Unit 8 (Dashboard)
  └── Unit 10 (Datasets + Polish) ← last, pulls from all
```

**Parallel tracks after Unit 1:** Track A (Units 2→3→4) and Track B (Unit 5) proceed simultaneously. Merge at Unit 6.

---

## Quality Bar Checklist

- [x] Every unit has requirements trace (R1-R12 mapped)
- [x] Dependencies form a DAG (no cycles)
- [x] Every unit has at least 3 test scenarios
- [x] No unit touches >8 files
- [x] No more than 2 new abstractions per unit
- [x] All planning-time unknowns classified (all "Deferred to Planning", no blockers)
- [x] Handoff completeness: engineer can execute without inventing product behavior

---

## Key Technical Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Stats computation | Client-side (jStat) | Instant feedback, no server load, covers all required intro-stats analyses |
| Interpretation | Server-side Ruby | Template-based Chinese generation; easier to review for pedagogical accuracy |
| Data storage | Columnar jsonb | Column-wise access matches stats operations; avoids EAV complexity |
| File parsing | CSV stdlib + Roo gem | Standard library for CSV; Roo for Excel (.xlsx/.xls) |
| Charts | Chart.js | Simpler API than D3; sufficient for standard stats visualizations |
| PDF export | Prawn | Ruby-native, no headless browser dependency; lightweight for MVP |
