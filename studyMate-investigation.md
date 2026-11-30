# StudyMate flashcard-generation investigation

Date: 2026-11-28  
Scope: read-only investigation of the existing Node.js backend and Docker logs. No model requests, configuration changes, image rebuilds, or source edits were made.

## Executive summary

The Sectionizer is working: Docker evidence reports successful PDF extraction and HTTP 200 responses from `POST /internal/v1/sectionize`. The flashcard issue is downstream, in the Node/OpenRouter generation step.

The configured primary model, `inclusionai/ling-3.2-flash:free`, is explicitly rejected by OpenRouter because it is no longer offered for free. The two configured Gemma `:free` fallbacks are also rejected, although the application discards their provider error details. The fallback chain also contains two model IDs without `:free`, which are not appropriate if paid API requests are prohibited.

The Flutter error, `Model response must contain a cards array.`, has a separate and precise cause: at least one model call returned JSON successfully, but the JSON did not contain a `cards` array. That error cannot be produced by an invocation in which every fallback failed at the HTTP/SDK layer.

## 1. Flashcard implementation and fallback configuration

Implementation: [Backend/services/flashcardGenerator.js](Backend/services/flashcardGenerator.js)

Relevant code:

```js
// lines 11-22
const DEFAULT_MODEL = 'inclusionai/ling-3.2-flash:free';
const DEFAULT_CARDS_PER_SECTION = 3;

function selectedModel() {
  return process.env.OPENROUTER_MODEL || DEFAULT_MODEL;
}

function cardsPerSection() {
  const configured = Number(process.env.FLASHCARDS_PER_SECTION);
  return Number.isInteger(configured) && configured > 0 ? configured : DEFAULT_CARDS_PER_SECTION;
}
```

```js
// lines 31-37
function modelChain() {
  const primary = selectedModel();
  const fallbacks = (process.env.OPENROUTER_FALLBACK_MODELS || '')
    .split(',')
    .map((name) => name.trim())
    .filter(Boolean);
  return [...new Set([primary, ...fallbacks])];
}
```

The running API was read without exposing credentials. Its active non-secret settings were:

1. `inclusionai/ling-3.2-flash:free` (primary)
2. `google/gemma-4-31b-it:free` (fallback)
3. `google/gemma-4-26b-a4b-it:free` (fallback)
4. `google/gemma-3-27b-it` (fallback)
5. `google/gemma-3-12b-it` (fallback)
6. `FLASHCARDS_PER_SECTION=3`
7. No explicit `OPENROUTER_TIMEOUT_MS`, so the code default applies.

The final two fallbacks do not use the `:free` suffix. They may incur paid usage and are therefore incompatible with a no-paid-request requirement.

## 2. Why the configured free models are reported unavailable

### Confirmed

The Docker logs contain this provider error for the primary model:

```text
404 This model is unavailable for free. The paid version is available now - use this slug instead: inclusionai/ling-3.2-flash
```

Therefore `inclusionai/ling-3.2-flash:free` is no longer available on OpenRouter's free tier.

The application logs also repeatedly show failures for:

```text
Flashcard model google/gemma-4-31b-it:free is unavailable, trying the next one.
Flashcard model google/gemma-4-26b-a4b-it:free is unavailable, trying the next one.
```

### Limitation / hypothesis

The source discards the original SDK error before it writes the generic warning. Consequently, the local evidence proves that those two Gemma free slugs are rejected, but does **not** prove whether their provider reason is a retired slug, capacity exhaustion, a rate limit, or unsupported structured-output capability.

The generic warning is written at [Backend/services/flashcardGenerator.js:66](Backend/services/flashcardGenerator.js:66):

```js
console.warn(`Flashcard model ${model} is unavailable, trying the next one.`);
```

## 3. Failure handling when every fallback is unavailable

`completeWithFallback` is implemented at [Backend/services/flashcardGenerator.js:52-75](Backend/services/flashcardGenerator.js:52):

```js
async function completeWithFallback(client, payload) {
  const chain = modelChain();
  let lastError;
  for (const model of chain) {
    for (let attempt = 0; attempt <= RETRY_DELAYS_MS.length; attempt += 1) {
      try {
        const completion = await client.chat.completions.create({ ...payload, model });
        return { completion, model };
      } catch (error) {
        lastError = error;
        if (!isRateLimited(error) || attempt === RETRY_DELAYS_MS.length) break;
        await new Promise((resolve) => setTimeout(resolve, RETRY_DELAYS_MS[attempt]));
      }
    }
    console.warn(`Flashcard model ${model} is unavailable, trying the next one.`);
  }
  const error = lastError || new Error('No model was available for flashcard generation.');
  if (isRateLimited(error) || error?.code === 'APIConnectionError') {
    error.message = 'The AI model is busy or rate limited right now. Please try again in a minute.';
  }
  throw error;
}
```

If all configured models throw, the last provider/SDK error is rethrown. A 429 or connection error is normalized to a retry-later message; other errors retain their provider text.

The asynchronous route job catches that error and persists its message in the session status:

```js
// Backend/routes/appSessions.routes.js, lines 151-171
async function runFlashcardsJob({ session, userId, language, sections }) {
  try {
    const result = await generateFlashcards({
      sessionId: session.id,
      language,
      lectureTitle: session.title,
      sections: sections.sections,
    });
    if (!Array.isArray(result?.sections) || result.sections.length === 0) {
      throw new Error('OpenRouter returned no flashcards.');
    }
    await saveFlashcards(session.id, result, { ownerId: userId });
    const cardCount = result.sections.reduce((total, section) => total + (section.cards?.length || 0), 0);
    await updateSession(session.id, { status: 'completed', cardCount, error: null }, { ownerId: userId });
  } catch (error) {
    await updateSession(session.id, {
      status: 'generation_failed',
      error: error.message || 'Flashcard generation failed.',
    }, { ownerId: userId }).catch(() => {});
  } finally {
    releaseSessionJob(session.id);
  }
}
```

Source: [Backend/routes/appSessions.routes.js:151](Backend/routes/appSessions.routes.js:151).

## 4. Exact origin of the Flutter error

The displayed text comes exactly from `parseCards` in [Backend/services/flashcardGenerator.js:94-99](Backend/services/flashcardGenerator.js:94):

```js
function parseCards(content) {
  const trimmed = content.trim().replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/, '');
  const parsed = JSON.parse(trimmed);
  if (!parsed || !Array.isArray(parsed.cards)) throw new Error('Model response must contain a cards array.');
  return parsed.cards;
}
```

### Confirmed interpretation

For this error to occur, a model response must have:

1. arrived as `completion.choices[0].message.content`;
2. been a string;
3. parsed as JSON; and
4. lacked an array property named `cards`.

It cannot be caused by a call where every configured model was unavailable at the SDK/HTTP layer. Those are distinct failure paths.

## 5. Generation granularity

Flashcards are generated **once per extracted section**, not once per PDF and not in batches.

Evidence: [Backend/services/flashcardGenerator.js:108-157](Backend/services/flashcardGenerator.js:108):

```js
const generatedSections = [];
const headers = sections.map((section) => section.header);
const requestedCount = cardsPerSection();
const usedModels = new Set();
for (const section of sections) {
  const { completion, model } = await completeWithFallback(client, {
    // one request is constructed for this section
  });
  // validate and append this section's cards
}
```

With `FLASHCARDS_PER_SECTION=3`, a 16-section PDF asks for 48 cards through 16 independent LLM completions.

## 6. Sequential versus parallel processing

Generation is strictly **sequential**. The loop uses `await completeWithFallback(...)` before proceeding to the next section; it uses no `Promise.all`, queue, or worker pool.

Evidence: [Backend/services/flashcardGenerator.js:112-113](Backend/services/flashcardGenerator.js:112):

```js
for (const section of sections) {
  const { completion, model } = await completeWithFallback(client, {
```

There is also an intentional 400 ms wait after each section at [Backend/services/flashcardGenerator.js:153-156](Backend/services/flashcardGenerator.js:153):

```js
generatedSections.push({ sectionId: section.id, header: section.header, cards: validatedCards });
await new Promise((resolve) => setTimeout(resolve, 400));
```

## 7. Retry counts, timeouts, and output-token limits

| Setting | Value | Evidence |
|---|---:|---|
| App-level retry delay | 1,000 ms | [flashcardGenerator.js:42](Backend/services/flashcardGenerator.js:42) |
| App-level retry count | One extra attempt, only after HTTP 429 | [flashcardGenerator.js:42-64](Backend/services/flashcardGenerator.js:42) |
| SDK timeout | 90,000 ms by default | [flashcardGenerator.js:83](Backend/services/flashcardGenerator.js:83) |
| SDK `maxRetries` | 2 | [flashcardGenerator.js:84](Backend/services/flashcardGenerator.js:84) |
| Temperature | 0.3 | [flashcardGenerator.js:113](Backend/services/flashcardGenerator.js:113) |
| Structured-output request | `response_format: { type: 'json_object' }` | [flashcardGenerator.js:114](Backend/services/flashcardGenerator.js:114) |
| Cards requested | 3 per section | [flashcardGenerator.js:14](Backend/services/flashcardGenerator.js:14) |
| Explicit output token limit | None; no `max_tokens` is sent | [flashcardGenerator.js:113-131](Backend/services/flashcardGenerator.js:113) |

The SDK's own retries may add delay in addition to the explicit 429 retry. No application-level timeout applies to the entire 16-section lecture; the timeout is attached to each SDK completion.

## 8. Why a 1-section PDF can succeed while a 16-section PDF is slow or fails

### Confirmed

The Sectionizer result is the key multiplier. A one-section result needs one successful completion. A 16-section result needs 16 successful completions, in series.

For the 16-section lecture:

- 16 separate model requests are required;
- each request first walks through the unavailable free-model chain unless an earlier model becomes available;
- the code intentionally waits 400 ms after each successful section, adding at least 6.4 seconds;
- each provider request can wait up to 90 seconds before timeout, plus retries;
- each request includes `allSectionHeaders`, so every request carries the whole lecture's header list.

The request payload includes the current section plus every header at [Backend/services/flashcardGenerator.js:121-128](Backend/services/flashcardGenerator.js:121):

```js
content: JSON.stringify({
  lectureTitle,
  allSectionHeaders: headers,
  language,
  section: { id: section.id, header: section.header, text: section.text, images: section.images },
  requestedCardCount: requestedCount,
}),
```

### Hypothesis

The supplied log sequences indicate the first three free entries repeatedly fail, then a later fallback may be serving some completions. A completion from such a later fallback that returns schema-invalid JSON would stop the entire job at that section. The generic logs do not record which model produced a successful completion, so this cannot be conclusively correlated without additional non-secret diagnostics.

## 9. Are invalid or empty responses accepted as valid cards?

No.

1. JSON without `cards` is rejected by `parseCards` with the Flutter-visible error.
2. `{ "cards": [] }` passes `parseCards` but is immediately rejected because the length does not equal the requested count.
3. Card objects with an invalid type/difficulty, missing question/answer, or blank question/answer are rejected.

Evidence: [Backend/services/flashcardGenerator.js:134-152](Backend/services/flashcardGenerator.js:134):

```js
const content = completion.choices?.[0]?.message?.content;
if (typeof content !== 'string') throw new Error(`OpenRouter returned no card content for ${section.id}.`);
const cards = parseCards(content);
if (cards.length !== requestedCount) throw new Error(`OpenRouter returned an incorrect card count for ${section.id}.`);
const validatedCards = cards.map((card, index) => {
  if (!card || !cardTypes.has(card.type) || !difficulties.has(card.difficulty)
    || typeof card.question !== 'string' || !card.question.trim()
    || typeof card.answer !== 'string' || !card.answer.trim()) {
    throw new Error(`OpenRouter returned an invalid card for ${section.id}.`);
  }
```

The test suite verifies rejection of empty card arrays at [Backend/tests/flashcardGenerator.test.js:57-67](Backend/tests/flashcardGenerator.test.js:57).

## 10. Smallest safe fix recommendation

Do not change the Flutter contract or the existing card schema.

1. Replace the stale/unavailable primary and `:free` fallback model IDs with currently verified free OpenRouter model IDs.
2. Remove the two fallbacks without `:free` if paid model calls are not permitted.
3. Preserve the existing required model-output schema:

```json
{
  "cards": [
    {
      "type": "definition|concept|compare|application|cause_effect",
      "question": "string",
      "answer": "string",
      "difficulty": "easy|medium|hard"
    }
  ]
}
```

4. After model IDs are corrected, make malformed JSON/schema responses eligible for trying the next fallback. Today only SDK-thrown failures are handled by `completeWithFallback`; a completion that lacks `cards` aborts the entire lecture immediately. This robustness change can preserve the exact session status, flashcard JSON, and Flutter-facing contract.
5. Log the model name and non-secret provider status/error class for rejected fallbacks. The current code logs only a generic warning, which prevents distinguishing retired model IDs from temporary capacity failures.

No source changes were made as part of this investigation.


