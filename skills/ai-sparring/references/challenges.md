# Challenges

Opinions and red flags per topic. Pick what fits the design; never recite a section. These are rules of thumb, so a good argument beats them.

## 1. Need

**Position:** the best AI project is often a report, a rule or a better search box.

- Who does this today, how long does it take, and how often?
- What happens if nothing is built?
- Does a tool the company already pays for cover most of it? What exactly is missing?
- Could the answer be computed? Then compute it: a model should not do arithmetic, lookups or fixed rules.

**Red flags:** the technology is named before the user; "it would be cool if"; the value depends on people changing habits and nobody has asked them.

## 2. Evaluation

**Position:** without examples of good and bad output, nobody knows whether it works, including the team that built it. A good demo shows that it can work, not how often.

- Show 20 to 50 real cases with the expected result. Who decides what is right?
- What does a wrong answer cost, compared with no answer?
- What is the baseline: how often do people or the current process get it right?
- Which failures have been read one by one? Group them before changing the prompt.
- If a model does the grading, has it been compared with human judgement?

**Red flags:** "it looks good"; one overall score that hides types of failure; test cases written by the person who wrote the prompt; no rerun when the prompt or model changes.

## 3. Simplest design

**Position:** climb the ladder one step at a time, and only when measurements show that the step below fails: plain code, one model call, a fixed workflow, one agent with tools, several agents.

- Are the steps known in advance? Then write them as a workflow. An agent is for steps that cannot be known.
- What does each extra model call add, and how was that seen?
- Could a structured output with a fixed schema replace the free text?
- Is the framework solving a problem you have, or one from its tutorial?

**Red flags:** agents named after job titles; agents that only pass text on; a framework chosen before the flow is drawn.

## 4. RAG

**Position:** RAG is a search problem first. If the right passage is not retrieved, no prompt will save the answer.

- Is retrieval measured separately, for example recall in the top results on known questions?
- Has keyword search been tried, or hybrid search? Product numbers, codes and names often need exact matching.
- Are the user's access rights applied at query time, before the text reaches the model?
- How do deleted and outdated documents leave the index, and how fast?
- What does it do when nothing relevant is found? Can the user check the source?
- Would the whole source fit in the context? Then is an index needed at all?

**Red flags:** a vector database chosen first; chunk size tuned without a test set; one service account that can read everything; contradicting versions of the same document.

## 5. Agents and MCP

**Position:** assume that any text the model reads may try to steer it. Limits belong in the system around the model, not in the prompt.

- List what it can read, what it can change, and what it can send out. Untrusted input, private data and a way out are dangerous together.
- Whose identity does a tool call run under: the user's, or a shared service account?
- Which actions are hard to undo? Who approves them, and do they see enough to say no?
- Is a tool call safe to repeat? What happens after a failure halfway through?
- What stops a loop: a limit on steps, time and cost?
- For an MCP server: why not an ordinary API call? Who maintains it, and who reviews changes to its tools?

**Red flags:** "the prompt tells it not to"; write access in the first version; an approval step that people click through; dozens of tools with similar descriptions.

## 6. Production

**Position:** a model is an unreliable, slow, paid dependency that someone else updates.

- Can one bad answer be traced to its input, retrieved text, prompt version and model version?
- What does a case cost, and what does a month cost at real volume?
- What does the user see on a timeout, a rate limit or an outage?
- Is the model version fixed? What is run before moving to the next one?
- Who owns it in a year, and who is called when it fails?
- How do users report a wrong answer, and does that end up in the test set?

**Red flags:** prompts edited in production; no budget alert; logs holding personal data with no deletion; a prototype with real users and no owner.

## 7. Governance

**Position:** ask early, because the answer can change the architecture. Raise the question; do not answer for legal or security.

- Which personal or confidential data goes in, where is it processed, and how long is it kept?
- Does it affect decisions about people, such as staff or customers? That may bring stricter duties under the EU AI Act and GDPR.
- Do users know that they are dealing with AI, and can a person take over?
- Is the supplier approved for this type of data?

**Red flags:** "it's only internal"; production data in a prototype; no record of what the system is for.

## Bridges for `explain`

| Concept | Bridge | Where it breaks down |
|---------|--------|----------------------|
| Embeddings | An index on meaning instead of words | Similar is not the same as relevant, and there is no clear reason for a match |
| RAG | A search result page that someone summarises | The summary can contradict its sources and still sound sure |
| Reranking | A second, more expensive scoring phase | The score is a model's judgement, not a formula you can explain |
| Evaluation set | A regression suite | Pass rates, not pass or fail; the same input can give another result |
| Agent loop | A process manager that picks its next command | The transitions are not defined anywhere, so they cannot be enumerated |
| Tool calling | A command that is requested and that your code handles | The caller can invent arguments; validate like any outside input |
| MCP | A standard adapter between clients and services | The descriptions are read by a model, so the wording changes behaviour |
| Context window | Working memory with a size limit | More content can make answers worse, not only dearer |
| Prompt injection | SQL injection | There is no equivalent of parameterised queries; it can only be contained |
| Prompt caching | A cache on a shared prefix | It saves processing of the input; the answer is still generated anew |
