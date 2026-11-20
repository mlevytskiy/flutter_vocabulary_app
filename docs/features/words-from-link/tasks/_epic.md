# Epic — words-from-link

13 tasks, M, app only (no Worker change). Parallel starts: L1, L4, L6.

```mermaid
flowchart LR
    L1["L1 domain"]
    L2["L2 infra"]
    L3["L3 infra"]
    L4["L4 domain"]
    L5["L5 app"]
    L6["L6 ui"]
    L7["L7 ui"]
    L8["L8 ui"]
    L9["L9 ui"]
    L10["L10 app"]
    L11["L11 ui"]
    L12["L12 wiring"]
    L13["L13 docs"]
    L1 --> L2
    L1 --> L3
    L1 --> L5
    L4 --> L5
    L1 --> L7
    L1 --> L8
    L1 --> L9
    L5 --> L10
    L2 --> L11
    L4 --> L11
    L2 --> L12
    L3 --> L12
    L5 --> L12
    L6 --> L12
    L7 --> L12
    L8 --> L12
    L9 --> L12
    L10 --> L12
    L12 --> L13
    L11 --> L13
```
