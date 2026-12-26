---
name: persisting-data
description: Maintain MenuPokke group order, app assignments and hover preference across launches.
---

# Saved layout

Core stores JSON Data under `pokke.layout.v1` in standard UserDefaults. Version 1
contains ordered groups (title and ordered bundle IDs) and hover. Group zero always
exists. Bundle IDs survive PID changes and updates. An absent process retains its
assignment. Unknown versions and malformed data must survive without being overwritten.
Test migrations with an isolated suite and real previous JSON. Never save permission
state, running processes, coordinates, images or an active lease. Read login state
from SMAppService so System Settings remains authoritative.
