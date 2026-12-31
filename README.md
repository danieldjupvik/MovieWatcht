# Browse inspector research · 31 December 2026

This archive preserves the 9C inspector experiment separately from the app.
It has no app history, account data, configuration, poster artwork or recordings.
The two Swift files are reference sources, not a standalone app. BrowseView.swift
ends after the BrowseView type. Keep the app’s existing grid types when porting.

## What to reuse

The original wide layout used one Filter or Close control, a 365 pt preferred
column, a shared editor and per-media state. The compact editor used a draft.
In the integrated experiment the inspector moved outside the Browse navigation
stack. Its own stack kept Genres, Keywords and Rating pushes in the right column.
Keep the quick menu. Use a single presentation owner and test automatic inspector
restoration before allowing an alternative sheet.

## How to inspect the changes

Read integrated-study.patch against the uncommitted 9C source at the time of
the study. It is a record of the experiment, not a patch for a later release.
It includes temporary fixture IDs, programmatic navigation, a replacement
UI journey, fixed timings and English-only labels. Do not merge it into the app.
The offline simulator study used -offlineMovies -offlineLongGrid -study -inside.
Adding -modal selected the draft sheet. Use a disposable simulator bundle ID
and your own poster fixtures named art0.jpg through art20.jpg in Caches/FixtureArt.

## Why this was deferred

On a scrolled 13-inch iPad in portrait, opening and closing changed six columns
to four and back. Even after suppressing animation in the grid, intermediate
frames showed holes and crossing cards. Moving the inspector outside the stack
also needs a toolbar placement check with floating tabs. The centered sheet held
the grid still during edits. The loading capsule, runtime steppers and abbreviated
rating page were temporary experiments.

Before reconsidering, record the full opening and closing on a scrolled grid,
with and without edits. Check anchor retention, labels, the media picker,
the sidebar, rotation, resizing, keyboard, Back, empty results and slow queries.
Compare frame by frame with a centered sheet. Keep one shared range control.
