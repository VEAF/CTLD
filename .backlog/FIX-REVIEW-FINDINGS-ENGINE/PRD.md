# FIX-REVIEW-FINDINGS-ENGINE - engine defects to fix before the next release

Status: implemented; #421, #423, #424, #428 confirmed in DCS

## Problem

Open issues from the automated code review of 2026-12-28 that hurt pilots and mission makers in play.

## Solution

Each issue is fixed as it proposes, with a regression test.

| Issue | Behaviour after the fix |
|-------|-------------------------|
| #418 | `isInFOBTroopZone` answers false away from every FOB |
| #419 | a comment at the end of a configuration line is ignored |
| #420 | "Extract from field" takes the chosen group |
| #425 | an enemy vehicle cannot be packed |
| #427 | unloading in an enemy pickup zone deploys the troops |
| #429 | the targets of a dead or carried JTAC are free again |
| #424 | a parachuted vehicle keeps its country |
| #428 | a ground JTAC resumes its route |
| #421 | troops of a group CTLD did not create can be disembarked |
| #422 | crates of the other side are not offered |
| #423 | parachuted AA system crates wait to be assembled |

## Out of scope

#426, #430 and the other open review issues.

## Found by the review of the branch

Enemy FARPs offered by "Pack Equipt"; troops extracted after losses disembarked at full strength; neutral FOB
crates refused by the FOB build.
