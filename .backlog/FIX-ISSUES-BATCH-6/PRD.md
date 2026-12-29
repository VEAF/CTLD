# FIX-ISSUES-BATCH-6 - Messages, spawn side and JTAC targets

Status: implemented

Seven short defects moved from the last code review: #453, #455, #456, #460, #461, #462, #463. All change in-game
behaviour: busted specs, then trials in DCS.

Choices: #453 accepts names in any case and the DCS constants, and keeps blue (with a log line) for anything else;
#461 never lases an aircraft in flight, as v1; #462 measures the range the same way for a new target and for the
lased one.
