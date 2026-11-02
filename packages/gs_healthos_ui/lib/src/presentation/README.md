# Widget implementation notes

`myhealth_ui.dart` is retained as a provenance-friendly filename even though its public classes are now `HealthOS*`. Do not rename it without updating exports and consumers. `healthos_form.dart` adds lightweight reusable form primitives based on the myHealth screen-level layout. Neither file implements clinical validation, persistence, reports or workflow logic.
