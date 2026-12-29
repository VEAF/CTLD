# TOOLING-CLOSED-ISSUE-COMMENTS - comments on closed issues are no longer missed

Status: implemented

## Problem Statement

A tester reported flight results on an issue already closed, a day before a release. Only open issues were looked at,
so the report was found by chance.

## Solution

- The release checklist reads what others wrote since the last stable release, open and closed threads alike.
- A GitHub workflow labels `needs-reply` a closed issue someone else comments on; a maintainer's reply removes it.

## User Stories

1. As a maintainer, I want a late report to show up in the issue list, so that I answer it.
2. As a maintainer, I want the release checklist to show it, so that I do not ship without having read it.

## Implementation Decisions

- The workflow checks nothing out and never reads the comment text.
- It runs from the default branch, so it acts once merged.

## Testing Decisions

- The checklist command is run against the repository; the workflow can only be observed after the merge.

## Out of Scope

- Reopening issues, notifications outside GitHub.
