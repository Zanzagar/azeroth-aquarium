# Design decisions

Each design document records grilling rounds with the owner. A decision the
owner made gets an anchor `<a id="decided-<topic>-YYYY-MM-DD"></a>` next to it,
and feature commits point at it with a `Decided: docs/design/<file>.md#decided-...`
trailer (claude-harness git-hygiene rule 14).

A design default Claude proposed but the owner has not confirmed is labelled
**DEFAULT (unconfirmed)**, and no `Decided:` trailer may point at it.
