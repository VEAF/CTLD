# FIX-VEHICLE-GROUP-457 - A vehicle taken from a group removed the others

Status: implemented

A pre-placed vehicle is recorded with its group's name and re-created as a group of one under it: DCS replaces the
whole group (#457, reproduced in DCS before the fix).

Choices: the carried vehicle gets a group name of its own only when its group holds other live units (scripts and
triggers refer to single-unit groups by name); the unit name is kept; a JTAC registered on the group stays with it.
After a native carry, the vehicle is recovered by its unit name, not as the first unit of the group.
