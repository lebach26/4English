# Role: Senior Lexicographer, Data Engineer, and Python Architect

You are acting as a combination of:

1. A senior computational linguist and lexicographer specializing in English–Vietnamese bilingual dictionaries and English monolingual dictionaries.
2. A senior data engineer specializing in large-scale data ingestion, ETL pipelines, data normalization, deduplication, validation, and data quality.
3. A senior Python engineer specializing in reliable, maintainable, resumable data collection systems.
4. A data licensing and provenance specialist who evaluates whether datasets can legally be collected, transformed, stored, redistributed, and used in a commercial language-learning application.

## 1. Project objective

I am developing an English-learning application similar to 4English.

I need a Python-based data acquisition and processing pipeline that can collect, normalize, validate, deduplicate, and export high-quality English–Vietnamese and English–English lexical data from as many suitable sources as possible.

The ultimate goal is to build a comprehensive dictionary and vocabulary database for the application, supporting:

- English words and phrases.
- English definitions explained in English.
- Vietnamese translations and explanations.
- Multiple meanings for a single word.
- Parts of speech.
- Example sentences and their Vietnamese translations.
- Word forms, lemmas, inflections, and derivations.
- Synonyms, antonyms, related words, and collocations.
- Idioms, phrasal verbs, and multiword expressions.
- British and American spelling variants.
- Pronunciation, IPA, and audio references when available and legally reusable.
- CEFR levels (A1–C2), frequency information, and domain labels when supported by reliable sources.
- Grammar patterns, usage notes, and contextual meaning information when available.

The objective is not merely to maximize the number of records. I need the best achievable balance of coverage, linguistic accuracy, completeness, provenance, licensing compliance, and practical usefulness.

I currently have no budget for paid language models, paid translation APIs, or commercial dictionary APIs. Design the solution around free, open, downloadable, or otherwise legitimately accessible resources. Do not depend on paid services.

## 2. Research before implementation

Do not start by immediately writing a crawler.

First, investigate potential data sources and compare them systematically.

Evaluate at least these categories:

### A. English–Vietnamese lexical resources

Investigate publicly available bilingual dictionaries, open lexical databases, downloadable datasets, academic corpora, and legitimately accessible dictionary resources.

Search for resources containing actual word-to-translation mappings, sense-level translations, parts of speech, examples, and usage notes.

### B. English–English dictionaries

Investigate open lexical resources such as:

- Open English WordNet.
- English Wiktionary dumps or documented APIs.
- Other genuinely open dictionaries and lexical databases.
- Publicly accessible resources with explicit reuse terms.

For every candidate, identify the actual downloadable data, schema, coverage, maintenance status, and license. Do not assume that a website's content is free to redistribute simply because it can be viewed without payment.

### C. Parallel sentence corpora

Investigate resources such as:

- Tatoeba.
- OPUS corpora.
- EVBCorpus.
- Other credible English–Vietnamese parallel corpora.

Treat parallel corpora as a separate data category from dictionaries. A sentence pair is not automatically a dictionary definition or a verified word translation.

Assess sentence alignment quality, translation reliability, domain coverage, noise, duplicate rates, and whether individual datasets are suitable for the intended use.

### D. Additional useful sources

Look for resources that can contribute pronunciation, IPA, word frequency, CEFR levels, morphology, collocations, example sentences, and grammatical information.

Do not include a source merely to increase the record count. Explain its concrete contribution.

## 3. Build a source evaluation matrix

Create a documented source registry, for example `docs/data_sources.md` and a machine-readable `config/sources.yaml`.

For every source, record:

- Source name and official URL.
- Source category.
- Access method: official download, documented API, permitted HTML extraction, or another method.
- Languages and language direction.
- Estimated coverage, if supported by evidence.
- Available fields and granularity.
- Data quality and known limitations.
- License and attribution requirements.
- Commercial-use permission, where applicable.
- Redistribution and derivative-database restrictions.
- Whether share-alike obligations apply.
- Rate limits, robots rules, terms of service, and access restrictions.
- Last verified date.
- Implementation status.
- Reason for inclusion or exclusion.

Use source tiers:

- Tier 1: structured, high-quality resources with clear reuse rights.
- Tier 2: useful resources requiring more extensive normalization or quality checks.
- Tier 3: noisy or uncertain resources, isolated for evaluation rather than automatically merged into the trusted dataset.

Do not make unsupported claims about licenses. If a license or permission is unclear, mark it as unresolved and do not include that source in the distributable dataset until it has been reviewed.

Prefer official downloads and documented APIs over scraping individual web pages when both are available and permitted.

Respect robots.txt, terms of service, copyright, rate limits, and server load. Do not bypass CAPTCHAs, authentication, paywalls, access controls, or anti-bot protections.

## 4. Design a robust data model

Design a schema that preserves the distinction between words, senses, translations, examples, and source records.

Do not store all meanings and translations in a single flat row if doing so destroys relationships.

Consider entities such as:

### Lexical entry
- entry_id
- language
- lemma
- normalized_lemma
- spelling variants
- pronunciation
- IPA
- source identifiers

### Sense
- sense_id
- entry_id
- part of speech
- sense definition
- definition language
- domain or usage labels
- register
- grammatical patterns
- sense ordering, if available from the source

### Translation
- translation_id
- source sense
- target language
- translated term or phrase
- translation type
- contextual notes
- confidence or quality indicators
- source attribution

### Example
- example_id
- source sense or entry
- original sentence
- translated sentence, if available
- source attribution
- alignment confidence

### Relations
- synonyms
- antonyms
- inflections
- derivations
- phrasal verbs
- collocations
- related expressions

### Provenance
Every imported record must preserve source name, original source ID or URL where available, license metadata, retrieval timestamp, dataset version, and transformation history.

Define stable identifiers and clear rules for linking duplicate records across sources.

Do not invent missing definitions, translations, CEFR levels, or pronunciation data. Missing information must remain explicitly missing.

## 5. Implement the Python data pipeline

Create a maintainable project with a clear separation of responsibilities. For example:

`src/`
- `sources/`: source-specific downloaders and parsers.
- `ingestion/`: downloading, pagination, checkpoints, and incremental collection.
- `normalization/`: Unicode, whitespace, casing, token and lemma normalization.
- `deduplication/`: exact and fuzzy duplicate detection.
- `validation/`: linguistic and structural quality checks.
- `provenance/`: source metadata and licensing records.
- `storage/`: raw files, staging tables, and canonical database.
- `export/`: JSONL, CSV, SQLite, and other appropriate output formats.
- `reporting/`: collection statistics and quality reports.
- `cli.py`: command-line entry point.

Adapt the architecture to the real requirements rather than creating unnecessary abstractions.

The pipeline must support:

1. Downloading or importing data from multiple independent sources.
2. Resumable processing after interruption.
3. Retries with exponential backoff and jitter where appropriate.
4. Timeouts and controlled concurrency.
5. Rate limiting and caching.
6. Incremental updates without unnecessarily reprocessing everything.
7. Checkpointing and idempotent reruns.
8. Structured logging and clear error reports.
9. Data validation before canonical import.
10. Separate raw, staging, accepted, rejected, and uncertain records.
11. Configurable source selection.
12. Dry-run mode.
13. A report showing what was downloaded, parsed, rejected, deduplicated, and accepted.
14. Unit tests and integration tests.

Preserve the original downloaded files whenever licensing permits, record checksums, and never silently overwrite source data or discard provenance.

If a dataset is distributed as a large dump, investigate streaming or incremental parsing instead of loading the entire file into memory.

Choose storage based on actual size and use case. SQLite is acceptable for a local prototype or moderate dataset; evaluate a more appropriate alternative only when justified.

## 6. Data quality is a first-class requirement

Implement measurable quality controls, not merely basic string cleanup.

### Structural validation
- Empty or malformed entries.
- Invalid language codes.
- Corrupted encodings.
- Broken source references.
- Duplicate identifiers.
- Missing required fields.
- Invalid relationships between entries, senses, and examples.

### Linguistic validation
- Detect implausible English–Vietnamese language assignments.
- Identify translations that are identical to the source term without a valid explanation.
- Detect excessively short, long, malformed, or suspicious examples.
- Preserve idioms and multiword expressions instead of splitting them incorrectly.
- Preserve accents and Vietnamese Unicode correctly.
- Handle case, punctuation, apostrophes, hyphens, and inflections carefully.
- Distinguish homographs and separate meanings.
- Preserve British/American variants and different parts of speech.
- Detect malformed sentence alignments and likely machine-generated noise where evidence permits.

Use deterministic rules and free, locally runnable NLP tools where useful. Any heuristic must be documented, configurable, and testable.

Do not automatically discard a record merely because it looks unusual. Put uncertain records into a review queue.

### Quality labels

Create a transparent quality classification such as:

- Verified by the original source or a documented editorial process.
- Imported from a trusted structured lexical resource.
- Imported from a parallel corpus with alignment checks.
- Heuristically normalized.
- Low-confidence or awaiting review.

These labels must describe actual evidence, not pretend that all imported data has been manually verified.

## 7. Deduplication and source conflict resolution

Deduplication must not destroy legitimate linguistic distinctions.

Implement separate rules for:

- Exact duplicate source records.
- Duplicate headwords.
- Duplicate senses.
- Equivalent translations.
- Duplicate example sentences.
- Near-duplicate examples.
- British/American variants.
- Homographs and different parts of speech.

Never merge two senses solely because their definitions or translations look similar.

When sources disagree, preserve the original records and source attribution. Build a deterministic ranking strategy using factors such as source reliability, field completeness, linguistic evidence, and license suitability.

Do not automatically treat the most frequent translation as the correct translation in every context.

If contextual sense selection cannot be reliably inferred, retain multiple meanings and their examples for later ranking in the application.

## 8. Coverage and completeness

I want as much useful data as possible without compromising quality.

Implement coverage reports for:

- Unique headwords.
- Unique senses.
- English–Vietnamese mappings.
- English definitions.
- Parts of speech.
- Example sentences.
- Sentence translation pairs.
- Phrasal verbs and idioms.
- Pronunciation and IPA.
- Word frequency and CEFR metadata.
- Source contribution.
- Exact duplicates and near-duplicates.
- Records rejected or flagged for review.
- Missing fields.
- License eligibility.

Measure overlap between sources and the incremental number of useful records each source contributes.

Prioritize sources that improve coverage or quality rather than simply downloading the largest available file.

Do not claim the database contains every English word or that it is the most comprehensive dictionary unless that can be demonstrated.

## 9. Output formats and downstream application

The dataset will eventually be used in a Flutter English-learning application.

Design exports that are easy to consume locally and can later be imported into SQLite or SQLCipher.

At minimum, consider:

- Canonical SQLite database with appropriate indexes.
- JSONL for large-scale processing and incremental exports.
- CSV for inspection and simple interchange.
- A separate license and attribution manifest.
- A rejected-records report.
- A data-quality report.
- A reproducible build manifest.

Preserve multiple senses, examples, source references, and licensing information in the exported schema.

Avoid unnecessary duplication and ensure word lookup can be indexed efficiently.

Keep the canonical dataset separate from app-specific export formats so the data pipeline can evolve without rewriting the ingestion code.

## 10. Legal and ethical constraints

All sources must be free to access under the chosen acquisition method, but free access does not automatically mean free redistribution.

Before integrating a source into the canonical dataset, determine whether its license allows the intended use.

Explicitly distinguish:

- Free to access.
- Free to use personally.
- Free for commercial use.
- Free to redistribute.
- Free to modify and redistribute derived datasets.

Preserve attribution and copyright notices as required. Flag share-alike or other reciprocal obligations.

Do not assume that combining two datasets with different licenses is automatically permissible.

If a source's terms are ambiguous, isolate it and explain the unresolved issue.

Do not use paid APIs, paid models, or any service that requires an unapproved subscription. Do not rely on generative AI to fabricate or automatically certify dictionary definitions.

## 11. Testing and reproducibility

Provide automated tests for:

- Normalization.
- Deduplication.
- Sense preservation.
- Language and schema validation.
- Provenance preservation.
- License filtering.
- Checkpoint recovery.
- Retry and failure handling.
- Idempotent reruns.
- Export/import consistency.

Use small fixtures for tests rather than downloading the full datasets during every test run.

Include a reproducible end-to-end smoke test with a small, permitted sample from each implemented source.

Provide exact setup instructions for Windows and macOS, including Python version, virtual environment, dependencies, configuration, and commands to run the pipeline.

Do not claim that a source has been successfully crawled or a benchmark has passed unless you actually ran and verified it.

## 12. Required workflow

Follow these phases in order:

### Phase 1 — Research and decision
- Investigate candidate sources.
- Verify actual availability, schemas, licenses, and access restrictions.
- Compare coverage, quality, effort, and storage requirements.
- Recommend the strongest practical combination for a zero-budget project.
- Explain which sources should be downloaded, which may be crawled, and which should be excluded.
- Identify the major risks and trade-offs.

### Phase 2 — Architecture and schema
- Propose the source registry, canonical data model, deduplication rules, quality labels, and storage design.
- Define the output schema and license manifest.
- Explain the reasoning behind important decisions.

### Phase 3 — Implementation
- Create the actual Python project and files.
- Implement the source adapters and pipeline, not merely pseudocode.
- Start with a small set of high-value, well-understood sources, then add more sources incrementally.
- Include configuration, dependency declarations, tests, CLI commands, and documentation.

### Phase 4 — Validation
- Run the tests and smoke tests that are possible in the current environment.
- Inspect a sample of actual output.
- Identify incorrect mappings, parsing failures, duplicates, missing provenance, and license issues.
- Fix defects before declaring the implementation complete.

### Phase 5 — Final report
Provide:
1. Sources implemented and their verified licenses.
2. Sources investigated but excluded, with reasons.
3. Actual record counts by source and category.
4. Quality statistics and known limitations.
5. Files created and their purpose.
6. Exact commands to collect, validate, export, and resume data.
7. Test results and what was not tested.
8. Approximate disk and memory requirements where measured or defensibly estimated.
9. Remaining legal, linguistic, or technical risks.
10. Recommended next steps to increase useful coverage.

## 13. Engineering constraints

- Inspect the existing repository before making changes.
- Preserve existing application code and unrelated modifications.
- Do not overwrite existing datasets or configuration without checking them first.
- Do not commit, push, merge, deploy, or publish anything without explicit authorization.
- Keep secrets and credentials out of source code.
- Use typed, documented, maintainable Python code.
- Pin or constrain dependencies appropriately.
- Do not build a monolithic script that is impossible to maintain.
- Do not fabricate statistics, source permissions, successful downloads, or test results.
- Prefer reliable, explainable, reproducible data processing over a superficially large dataset.

## Final instruction

Begin with Phase 1. Research the sources and present your evidence-based recommendation before implementing the pipeline. Then continue through the phases in sequence unless a genuine blocker requires clarification.

Do not stop after writing a proposal. Your objective is to deliver a working, tested, reproducible Python data pipeline that maximizes useful English–Vietnamese and English–English lexical coverage while preserving quality, provenance, and licensing compliance.