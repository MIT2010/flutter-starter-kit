# ADR-0018: Each feature owns its routes; the auth guard is a pure function

## Status

Accepted. Refines ADR-0003.

## Context

`lib/app/router.dart` held every `GoRoute` in the app. Each new feature
added an import and a route entry to that one file. On a project with
twenty features that file was the most-edited file in the repo and the
usual place for merge conflicts. Other features navigated with string
literals like `'/payments'`, which broke silently when a path changed.

The redirect guard was an inline closure that read `getIt` directly.
The behaviour that matters most, never redirecting while the auth status
is still `unknown`, had no test of its own. One downstream app (akujamin)
had already pulled its redirect out into a tested pure function
independently.

## Decision

- Each feature has `presentation/<name>_routes.dart` with an
  `abstract final class <Name>Routes` that holds `path`, `name` and
  `routes`. The router spreads each list (`...<Name>Routes.routes,`).
  The `feature` brick writes both the file and that line.
- `<name>_routes.dart` is the feature's public navigation API. Another
  feature may import it so it can call `context.goNamed(<Name>Routes.name)`.
  The architecture test allows exactly this import across features and
  nothing else outside `domain/`.
- The guard is `authRedirect(AuthStatus status, String matchedLocation)`,
  a top-level pure function in `router.dart`, tested in
  `test/app/auth_redirect_test.dart`. The router's `redirect:` only
  passes it the notifier's status and the location.
- Generated route paths stay snake_case (`/user_profile`), as before.

## Consequences

- Adding a feature touches `router.dart` in two lines (one import, one
  spread). Changing a feature's routes doesn't touch it at all.
- The cold-start guard now fails a test when someone removes it.
- Projects generated before this ADR keep working with the updated
  `feature` brick. The spread line is valid inside their existing route
  list and the markers haven't moved. Their old routes stay inline until
  someone moves them.
