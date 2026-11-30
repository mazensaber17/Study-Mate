# StudyMate conversation record — 2026-11-28

> Sanitized user-visible project record. This document excludes internal system instructions, raw tool traces, API keys, tokens, passwords, and other secret values.

## Initial project context

The user continued an existing Flutter graduation project at `E:\graduation_project` rather than restarting or redesigning it.

- Flutter package: `com.example.graduation_project`
- Backend: `E:\graduation_project\Backend`
- Backend stack: Node.js/Express API, Redis, host PostgreSQL, Python Sectionizer, Supabase Authentication, and OpenRouter.
- The prior Supabase project mismatch had already been corrected.
- Initial visible fault: `The remote sectionizer is unavailable`.

The user required preservation of existing work, no database/volume deletion, no authentication bypass, no mock production data, and no secret disclosure.

## Sectionizer investigation

### Repository state observed

The initial working tree contained two pre-existing Flutter changes, which were preserved:

```text
M lib/repository/flashcards_repository.dart
M lib/ui/home/flashcards/cubit/flashcards_view_model.dart
```

The backend source directory, Docker Compose file, and API Dockerfile were present:

- `Backend/docker-compose.yml`
- `Backend/Dockerfile`

### Working services

- The Node API health endpoint on port 3000 returned HTTP 200.
- The API Docker container was healthy.
- The Redis Docker container was healthy.

### Sectionizer failure evidence

The Compose file configured the service as:

```yaml
sectionizer:
  build:
    context: D:/ELplumber
    dockerfile: Dockerfile.remote
```

The API was configured to use the compose-network URL:

```text
http://sectionizer:7000
```

The following facts were confirmed:

- `D:\ELplumber` did not exist.
- `D:\ELplumber\Dockerfile.remote` did not exist.
- There was no `Dockerfile.remote` in the workspace.
- There was no Sectionizer image or Sectionizer container locally.
- Host health check `http://127.0.0.1:4040/health` failed.
- API-to-Sectionizer health checking failed.

The exact API error transformation was found in:

- `Backend/services/pythonSectionizerClient.js`

Connection failures were caught and converted to:

```text
PYTHON_SERVICE_UNAVAILABLE
The remote sectionizer service is unavailable.
```

### Sectionizer recovery conclusion

The source could not be recovered locally:

- The `Backend/` directory is ignored by the main Git repository.
- There was no submodule.
- Git history contained no separate Sectionizer repository reference.
- Local Docker images and volumes did not contain a Sectionizer artifact.
- The only Git remote was the StudyMate repository.

Documentation stated that the adapter source intentionally lived outside the College App repository, under `D:\ELplumber`.

Requested recovery material from the backend developer:

1. The original Sectionizer repository, or the complete `D:\ELplumber` directory.
2. `Dockerfile.remote`.
3. `remote_sectionizer_api.py`, or the package containing `remote_sectionizer_api:app`.
4. `requirements-remote-api.txt`.
5. All imported extraction/sectioning modules, assets, and non-secret setup instructions.
6. The repository URL and commit/tag, if separately maintained.

### Node-to-Sectionizer contract found

The missing service contract was determined from the Node backend:

- `GET /health` must return success.
- `POST /internal/v1/sectionize`
  - request: `multipart/form-data`
  - fields: `sessionId`, `title`, and `file`
  - header: `x-service-key`
  - input files: PDF or PPTX
  - response: JSON containing a non-empty `sections` array

Downstream flashcard generation uses `id`, `header`, `text`, and `images` for each section.

## Sectionizer later confirmed operational

The user later supplied Docker log evidence that the recovered/running Sectionizer was working:

- A PDF of 627,634 bytes was extracted into 16 sections.
- `POST /internal/v1/sectionize` returned HTTP 200.
- A smaller PDF of 135,441 bytes was extracted into one section.

This moved the investigation to the OpenRouter flashcard-generation layer.

## Flashcard-generation investigation

### Implementation located

Primary implementation:

- `Backend/services/flashcardGenerator.js`

Job-state handling:

- `Backend/routes/appSessions.routes.js`

Unit tests:

- `Backend/tests/flashcardGenerator.test.js`

### Model configuration observed

The running service used a primary OpenRouter model plus fallbacks. The primary and the first two fallbacks were explicitly marked `:free`; two later fallback IDs were not marked free.

The API logs explicitly reported that the primary free model was no longer available on the free tier. The generic application logs also showed the first two free fallback IDs failing.

The original fallback code only handled SDK-thrown failures. It did not fall back when a model returned HTTP-successful but malformed/invalid card JSON.

### Exact source of the Flutter error

The Flutter-visible error, `Model response must contain a cards array.`, was thrown by `parseCards` in `Backend/services/flashcardGenerator.js` after a response:

1. arrived as model text;
2. parsed as JSON; and
3. lacked a `cards` array.

This was distinct from the all-models-unavailable error path.

### Generation behaviour confirmed

Flashcards are generated once per Sectionizer section, sequentially.

- The 1-section PDF needs one completion.
- The 16-section PDF needs 16 completions and 48 cards at the configured three cards per section.
- The generator waits 400 ms after every successful section.
- Every section request includes the list of all section headers.
- No batching or parallel requests were used.

The model client configuration used a 90-second default request timeout, two SDK retries, and one explicit one-second retry only for rate-limit errors. No explicit output-token limit was set.

## Backend-only safety fix implemented

The user then authorized implementation of the smallest safe backend-only fix, with these safeguards:

- no real model/API request;
- no paid OpenRouter model request;
- no Flutter, Sectionizer, database, schema, Docker, or unrelated backend changes;
- mock-only tests.

### Files changed

1. `Backend/services/flashcardGenerator.js`
2. `Backend/tests/flashcardGenerator.test.js`

### Production-code changes

`Backend/services/flashcardGenerator.js` now:

- filters model configuration to IDs ending in `:free`;
- excludes the three free IDs confirmed unavailable in the prior logs;
- rejects a configuration with no remaining safe free model before any model call;
- ensures non-free fallbacks cannot be called;
- validates a completion inside the fallback loop;
- moves to the next free fallback when a completion has malformed JSON, has no `cards` array, has the wrong card count, or has invalid card objects;
- rejects empty card arrays;
- reports safe error categories/statuses alongside the model ID without logging model content, request headers, credentials, or lecture data;
- returns a clear failure code if all allowed free models fail.

The existing card schema and session lifecycle were preserved.

### Tests added/updated

Mock-only test coverage verifies:

1. A free model returning valid cards succeeds.
2. JSON without `cards` uses the next free fallback.
3. Malformed JSON uses the next free fallback.
4. Invalid card schema uses the next free fallback.
5. All free models failing never call a paid fallback.
6. Empty card arrays remain invalid.
7. No safe free model fails before a request is made.

### Verification results

Executed locally from `Backend`:

```text
npm run test:flashcards
node --check services/flashcardGenerator.js
node --check tests/flashcardGenerator.test.js
git diff --check
```

Result:

- 7 tests passed.
- Both Node syntax checks passed.
- `git diff --check` passed.
- No lint script was defined in `Backend/package.json`.
- No Docker image was rebuilt.
- No container was restarted.
- No paid or real OpenRouter request was made.

### Remaining manual action

The backend developer must configure an independently verified, currently available OpenRouter free model ID ending in `:free` in `OPENROUTER_MODEL` or `OPENROUTER_FALLBACK_MODELS`.

Non-`:free` model IDs must not be added. The previously confirmed unavailable free IDs are deliberately blocked until replaced with a verified alternative.

## Reports created

Two investigation-report copies were saved:

- `E:\graduation_project\flashcard-investigation.md`
- `E:\graduation_project\studyMate-investigation.md`

This conversation record is saved as:

- `E:\graduation_project\StudyMate-Arabic-PowerPoint-Report-2026-11-28.md`

