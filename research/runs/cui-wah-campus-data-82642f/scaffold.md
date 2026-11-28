# Scaffold (private)

## User Prompt (VERBATIM)
the realistic data of the cui wah campus and try to update and fix quick.

## Run config
- vault_tag: cui-wah-campus-data-82642f
- query_file_path: research/runs/cui-wah-campus-data-82642f/query.md
- modality: collect (enumerate real CUI Wah campus facts: buildings/blocks, departments, labs, offices, library, cafeteria, gates, coordinates)
- wrapper requirements: none; output feeds lib/core/data/seed_data.dart + docs/seed/sample_campus.json of the Campus Navigator app

## Modality rationale
Practical data collection to replace mock seed names with real campus entities. Enumerative, per-entity fields.

## Tier rationale
(filled after step 1) — user asked "quick": expect light.

## Tier rationale
Light + structured: bounded collection task (real names/locations of campus entities) with an explicit "quick" constraint. No contested thesis; breadth over adversarial depth. Output feeds a concrete seed-data edit.
