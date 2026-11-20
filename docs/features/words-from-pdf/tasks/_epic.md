# Epic — words-from-pdf

Turn a PDF into a reviewed word list with the learner's highlights, rules and maximum. Spec: [spec.md](../spec.md) · SAD: [sad.md](../sad.md) · ADRs: [adr/](../adr/) · Screens: [screens.md](../screens.md) · Contract: [openapi.yaml](../contracts/openapi.yaml) · Data: [data-model.md](../data-model.md).

16 tasks, M. Parallel starts: T1, T2, T3, T5, T6, T8, T9, T11, T14. Worker lane: T5 → T6 → T7. App lane ends in T15.

```mermaid
flowchart LR
    T1["T1 infra"]
    T2["T2 domain"]
    T3["T3 domain"]
    T4["T4 infra"]
    T5["T5 migration"]
    T6["T6 app"]
    T7["T7 ports"]
    T8["T8 domain"]
    T9["T9 app"]
    T10["T10 app"]
    T11["T11 ui"]
    T12["T12 ui"]
    T13["T13 ui"]
    T14["T14 ui"]
    T15["T15 wiring"]
    T16["T16 docs"]
    T3 --> T4
    T5 --> T7
    T6 --> T7
    T8 --> T10
    T2 --> T12
    T3 --> T12
    T11 --> T12
    T1 --> T13
    T2 --> T13
    T3 --> T13
    T12 --> T13
    T1 --> T15
    T4 --> T15
    T9 --> T15
    T10 --> T15
    T11 --> T15
    T12 --> T15
    T13 --> T15
    T14 --> T15
    T7 --> T16
    T15 --> T16
```
