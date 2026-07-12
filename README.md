# ALU Connect

A mobile platform that connects **ALU students** looking for real internship
experience with **verified, student-led startups** in the ALU ecosystem.
Startups post opportunities; students discover, match against their skills, and
apply; founders review applicants and message candidates — all in real time.

Built with **Flutter + Firebase + Riverpod**.

---

## 1. The problem it solves

Two unmet needs on campus, matched to each other:

- **Students** struggle to land internships at established organisations and
  lack a trusted, ALU-specific place to find hands-on experience.
- **Student founders** need affordable help across software, design, marketing,
  operations, research, business analysis, content, and community — but have no
  structured pipeline to ALU talent.

ALU Connect is a two-sided marketplace that closes this loop. The core design
bet is **trust**: because the "employers" are student-led ventures rather than
vetted companies, the product leads with verification instead of treating this
as a generic job board.

## 2. How students and startups interact

```mermaid
flowchart LR
  subgraph Student
    A[Sign up with ALU email] --> B[Build profile + skills]
    B --> C[Discover + skill match]
    C --> D[Apply with cover note]
    D --> E[Track status]
    E --> F[Chat with founder]
  end
  subgraph Founder
    G[Register startup] --> H[Admin verification]
    H -->|verified| I[Post opportunities]
    I --> J[Review applicants by match]
    J --> K[Advance pipeline]
    K --> F
    J --> L[Analytics dashboard]
  end
  subgraph Admin
    H
  end
  D -->|notifies| J
  K -->|notifies| E
```

- **Verification gate:** a startup is created `pending`. Its opportunities are
  invisible in discovery until an **admin** marks it `verified`. Rejections
  carry a reason and the founder can fix-and-resubmit.
- **Skill matching:** every opportunity lists required skills. The student's
  profile skills produce a 0–100 match score used to (optionally) rank the feed
  and to sort applicants for founders.
- **Real-time everywhere:** discovery, applications, the review board, chat, and
  notifications are all Firestore snapshot streams, so changes propagate live.

## 3. Why key workflows are designed this way

- **One account, role-tailored home.** A single sign-in resolves to a role
  (`student` / `founder` / `admin`) and the bottom navigation adapts, rather
  than shipping separate apps. This keeps the codebase and identity model
  simple while giving each role a focused surface.
- **Verify the startup, not every post.** Verification happens once at the
  startup level and propagates to all its opportunities (batch write on
  approval). This is far less admin work than per-post moderation and still
  guarantees only legitimate ventures reach students.
- **Denormalisation for read-heavy screens.** Opportunities carry a snapshot of
  their startup (`startupName`, `startupVerified`, `startupLogoUrl`) and
  applications carry a snapshot of the student. The discovery feed and review
  board are read far more than the source data changes, so denormalising avoids
  N+1 reads and lets each screen render from a single query.
- **Apply is atomic + eventful.** Submitting an application uses a batched write
  (create application + increment the opportunity's applicant counter) and then
  fires an in-app notification to the founder. Status changes notify the student
  back. The pipeline (`submitted → reviewing → shortlisted → accepted/rejected`)
  gives both sides a shared mental model.

## 4. Architecture & how it scales

Feature-first structure with a light Clean-Architecture split. Riverpod is the
single state-management approach.

```
lib/
  app/            router (auth-guarded go_router), theme wiring
  core/           constants, theme, validators, failures, utils, shared widgets,
                  Firebase service providers
  features/<f>/
    data/         models (immutable, fromMap/toMap) + repositories + providers
    application/  Riverpod notifiers / derived providers (e.g. discovery filters)
    presentation/ screens + widgets
```

**Why Riverpod?** (chosen over BLoC/Provider)

- Compile-safe dependency injection: every repository is a `Provider`, so the
  entire data layer can be overridden with fakes in tests by swapping the three
  root Firebase providers in `core/firebase_providers.dart` — nothing else
  changes.
- First-class streams: `StreamProvider` maps cleanly onto Firestore snapshots,
  giving real-time UI with `AsyncValue`'s loading/error/data handling for free.
- Derived state without boilerplate: the discovery feed
  (`filteredOpportunitiesProvider`) composes the live opportunity stream + a
  `Notifier`-based filter state + the user's skills into a single reactive
  value.

**Scalability & maintainability choices**

- **Reads scale, not fan-out.** Denormalised list documents + equality-only
  Firestore queries (with the composite indexes in `firestore.indexes.json`)
  keep the hot paths cheap. Filtering/search on the discovery feed is applied
  client-side over the live stream so it stays real-time; for very large
  datasets this is the natural seam to move to a paginated query or a search
  service (e.g. Algolia/Typesense) without touching the UI.
- **Security is server-enforced.** `firestore.rules` is the source of truth for
  the ALU-domain gate, ownership, and the verified-only invariant; the client
  checks are UX sugar.
- **Testable core.** Pure logic (email/domain validation, skill matching, model
  mapping) lives in dependency-free functions with unit tests in `test/`.

## 5. Features

Core requirements: authentication & onboarding, ALU-verified startup profiles,
opportunity posting, discovery & search, application submission, real-time
updates, Firebase persistence, and cross-screen state management.

Beyond the minimum: **startup verification workflow (admin console)**,
**skill-match recommendations & ranking**, **application tracking + founder
review board**, **bookmarking**, **in-app notifications (+ FCM scaffold)**,
**1:1 messaging**, **founder analytics dashboard**, role-based navigation, and
category/commitment/skill filtering.

---

## 6. Getting started

### Prerequisites

- Flutter 3.41+ (Dart 3.11+)
- A Firebase project (Auth + Firestore enabled)

### Connect Firebase (required to run against a real backend)

The repo ships with a **stub** `lib/firebase_options.dart` so it compiles
out-of-the-box, but network calls fail until you point it at a real project:

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure   # overwrites lib/firebase_options.dart with real config
```

In the Firebase console:

1. **Authentication → Sign-in method →** enable **Email/Password**.
2. **Firestore →** create a database, then deploy the rules and indexes:

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

3. **Create an admin:** sign up a user, then in Firestore set that user's
   `users/{uid}.role` to `admin` (admins can't self-promote by design).

Android application id is `com.example.alu_connect`
(`android/app/build.gradle.kts`).

### Run

```bash
flutter pub get
flutter run
```

### Test & analyze

```bash
flutter analyze
flutter test
```

## 7. Data model (Firestore)

| Collection | Key fields |
|---|---|
| `users/{uid}` | role, name, email, skills[], portfolioLinks[], onboarded |
| `users/{uid}/bookmarks/{oppId}` | snapshot of a saved opportunity |
| `users/{uid}/notifications/{id}` | title, body, route, read |
| `startups/{id}` | name, founderId, status (pending/verified/rejected), reviewedBy |
| `opportunities/{id}` | startupId, title, category, skills[], commitment, isOpen, startupVerified (denormalised), applicantCount |
| `applications/{id}` | opportunityId, startupId, studentId, coverNote, status, matchScore (denormalised student fields) |
| `chats/{id}` + `messages/{id}` | participantIds, participantNames, lastMessage |

## 8. Assumptions & production next steps

- Admins are flagged via a `role` field for a self-contained demo; production
  should use a **custom claim** set by a trusted backend.
- Notifications are written client-side on events; production should move this
  (and FCM push) into a **Cloud Function** triggered by Firestore writes so it
  can't be spoofed and works even when the acting client is offline.
- Discovery filtering is client-side over the live stream; swap in server-side
  pagination / a search index when the dataset grows.
