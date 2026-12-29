# FIX-REVIEW-FINDINGS-TOOLS - ctld-tools defects to fix before the next release

Status: implemented

## Problem

Open issues from the automated code review of 2026-12-28 by which ctld-tools loses or alters the Mission Maker's work.

## Solution

Each issue is fixed as it proposes, with a regression test.

| Issue | Behaviour after the fix |
|-------|-------------------------|
| #431 | installing only renumbers a trigger's references to its own slot |
| #432 | a reload keeps the open configuration; leaving with unsaved changes asks first |
| #433 | moving the AA library never replaces a file; a folder can be used as it is |

## Out of scope

The other open review issues.

## Found by the review of the branch

An AA library folder that cannot be used was remembered.
