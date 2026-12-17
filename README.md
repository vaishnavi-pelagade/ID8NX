# ID8NX: Field Visit Logger

A Flutter app for field agents who visit shops all day and log each visit, often with no signal. Every visit is saved on the phone first and uploaded later. If the network drops, the visit stays queued and is retried until it syncs.

**Screen recording:** [Watch the demo (docs/demo.mp4)](docs/demo.mp4)

## What it does

- **Today's visits.** The list shows today's visits, newest first. Each visit has a sync badge: *Waiting*, *Syncing*, *Synced* or *Not synced*. A visit that failed to upload shows the error, a countdown to its next retry and a *Retry now* button. The header shows the day's totals and an online/offline indicator.
- **Log a visit.** A form with the shop name, the outcome (order placed, follow-up, no order, shop closed), a note, and an optional photo of the shop front from the camera or gallery.
- **Nothing is lost.** A visit is written to disk before the form closes, so it survives an app restart, a crash, or a phone with no signal all day.
- **Sync with retry.** Uploads go to a local stub endpoint. Failed uploads are retried with exponential backoff.

## Running it

```bash
flutter pub get
flutter run          # on a device or simulator
flutter test         # unit tests for sync, retry and storage
flutter test integration_test -d <simulator-or-device>   # end-to-end tests of the real app
```

### Simulating bad signal

Tap the connectivity pill at the top of the visits screen to open the network simulator:

| Mode    | Behavior |
|---------|----------|
| Online  | Every upload succeeds. |
| Flaky   | About half the uploads fail with a 503 or a timeout and are retried. |
| Offline | No signal. Visits queue on the phone. |

Real airplane mode works too, because the app listens to the device's connectivity.

A quick demo: switch to **Offline**, log two or three visits, kill and reopen the app (the visits are still there, still *Waiting*), then switch to **Online** and watch them sync oldest first. Try **Flaky** to see failures, backoff countdowns and automatic retries.

## How it works

```
lib/
├── app/            routes, theme, composition root (initial_binding.dart)
├── core/           connectivity, network simulator, SyncService (when to sync)
├── data/           Hive storage, photo store, fake API, repository
├── domain/         Visit entity, sync statuses, VisitSyncEngine, RetryPolicy
└── presentation/   GetX modules: visits list and log-visit form
```

**Local first.** `VisitRepository` writes to a Hive box and flushes before returning. The UI watches the box as a stream, so the list updates on its own when a visit is saved or changes sync state. Photos are copied out of the image picker's cache into the app's documents folder. Each visit stores only the photo's file name, because the full path can change between installs on iOS.

**The sync engine** ([visit_sync_engine.dart](lib/domain/sync/visit_sync_engine.dart)) is plain Dart with no Flutter dependency, so it is fully unit-tested.

- *Single flight.* Overlapping sync calls share one run. A visit saved during a run triggers exactly one follow-up run, so it is never skipped.
- *Oldest first.* Visits are uploaded in the order they were logged.
- *State saved at every step.* Before each upload the engine marks the visit `syncing`, and after it, `synced` or `failed`. If the app is killed mid-upload, the next launch moves any visit left in `syncing` back to the queue.
- *Idempotent uploads.* The visit's client-generated UUID is its idempotency key, so re-sending after a lost response never creates a duplicate.
- *Stops when the connection drops.* If the connection drops mid-batch, the engine stops instead of failing every remaining visit.
- *One failure doesn't block the rest.* A server error on one visit still lets the others go through.

**Retry policy** ([retry_policy.dart](lib/domain/sync/retry_policy.dart)): exponential backoff from 5 seconds, capped at 5 minutes, with ±20% jitter. There is no maximum attempt count, because the app never gives up on a visit.

**When syncing runs** ([sync_service.dart](lib/core/sync/sync_service.dart)): at startup, when the phone comes back online (any backoff is cancelled, since lost signal is the usual cause of failures), when the app returns to the foreground, when a visit is logged, on pull-to-refresh or Retry, and on a single timer set for the next due retry (it doesn't poll).

**Switching to a real backend** means implementing `VisitSyncGateway` with an HTTP client and changing one line in [initial_binding.dart](lib/app/bindings/initial_binding.dart). Nothing else changes.

## Tests

```bash
flutter test                                   # unit tests, no device needed
flutter test integration_test -d <device-id>   # end-to-end, on a simulator or phone
```

**Unit tests** (`test/`):

- `visit_sync_engine_test.dart`: the happy path, failure and backoff, backoff doubling, a failing visit not blocking the others, the connection dropping mid-batch, unexpected errors, manual retry, cancelling backoff on reconnect, overlapping syncs, crash recovery, and no duplicates on re-send.
- `retry_policy_test.dart`: exponential growth, the cap, and the jitter bounds.
- `hive_visit_local_data_source_test.dart`: visits survive a restart with every field intact, and the watch stream emits every change.

**End-to-end tests** (`integration_test/app_test.dart`) drive the real screens with real storage and cover each part of the brief: form validation and cancel; logging a visit online and seeing it sync; logging visits back to back; logging offline, restarting, and syncing when back online; failures on a flaky network being shown, retried and synced; failed visits retrying as soon as the network returns; and a shop photo being attached and kept after a restart. Only the photo picker is faked, because a simulator has no camera.

## Trade-offs and next steps

- The stub server keeps what it receives in memory. A real backend would persist it and upsert on the visit id.
- Photos are flagged in the payload (`hasPhoto`) but not uploaded. A real version would upload them separately, for example to a pre-signed URL, so a large photo can't hold up the visit record.
- Syncing only runs while the app is open. A background task (WorkManager on Android, BGTaskScheduler on iOS) would let queued visits upload while the app is closed.
- The network simulator is a demo tool and would be left out of a production build.
