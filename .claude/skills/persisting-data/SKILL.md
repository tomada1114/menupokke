---
name: persisting-data
description: Maintain MenuPokke pocket order, app assignments and hover preference across launches.
---

# Saved layout

Core stores JSON Data under `pokke.layout.v1` in standard UserDefaults. Version 2
contains ordered items, the outside set of explicitly returned owners, and hover.
Read version 1 by flattening groups in order and retaining the first occurrence of each ID.
Never infer a group when an owner relaunches. Bundle IDs survive PID changes and updates. An absent process retains its
assignment. Unknown versions and malformed data must survive without being overwritten.
Test migrations with an isolated suite and real previous JSON. Never save permission
state, running processes, coordinates, images or an active lease. Read login state
from SMAppService so System Settings remains authoritative.
