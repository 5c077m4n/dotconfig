---
name: style-review
description: Review code against personal style rules - explicit over implicit, one thing per line, self-documenting names instead of comments, logging at the edges, readability over cleverness, declare right before use, empty lines between logical sections, and TypeScript typing conventions (generic type arguments at init, flatMap over filter+map, `as const satisfies T` for global config, explicit parameter and return types on named functions, real type validation instead of `as` casts). Use when asked to review code style, review a diff/file/PR for readability, or "style review".
---

# Style Review

Review the target code (current diff by default, or the file/branch/PR the user
names) against **only** the rules below. Do not report bugs, performance, or any
rule not listed here.

## Rules

### 1. Names over comments

Flag comments that explain _what_ code does. The fix is an informative function
or variable name, then delete the comment. Comments explaining a non-obvious
_why_ (external constraint, workaround, link to issue) are fine.

```typescript
// bad
// check if user can edit
if (user.role === "admin" || user.id === doc.ownerId) { ... }

// good
const canEditDocument = user.role === "admin" || user.id === doc.ownerId;
if (canEditDocument) { ... }
```

### 2. Explicit is better than implicit

Flag code whose behavior depends on something the reader must infer: implicit
type coercion, truthy/falsy checks that hide the real condition, implicit
returns of complex expressions, relying on default parameters or argument order
the call site doesn't show.

Extract a literal into a named constant only when it is **both** used more than
once **and** meaningless on its own. Do not flag literals whose meaning is
common knowledge from context (e.g. `setTimeout(retry, 3000)` - the second
argument is obviously a delay in milliseconds). Extracted constants live at
module level, not inside the function using them.

No implicit error handling. Flag empty or silent `catch` blocks,
`.catch(() => {})`, swallowing errors into a default value without saying so,
unhandled promises (missing `await`/`.catch`), non-null assertions (`value!`)
that skip handling the `null`/`undefined` case, and errors left to propagate
when the function should state how failure is handled. Each failure path must be
visible at the call site: handle it, rethrow it with context, or return it
explicitly.

```typescript
// bad
function refreshSession(session: Session): void {
  if (session.tokens.length) { ... }
  const expiresAt = Date.now() + 86400000;
  const isStale = session.age > 86400000;
}

async function loadSettings(path: string): Promise<Settings> {
  try {
    return JSON.parse(await readFile(path, "utf8"));
  } catch {
    return {};
  }
}

function getOwnerEmail(doc: Doc, usersById: Map<string, User>): string {
  return usersById.get(doc.ownerId)!.email;
}

// good
const oneDayMilliseconds = 86400000;

function refreshSession(session: Session): void {
  if (session.tokens.length > 0) { ... }
  setTimeout(retry, 3000);

  const expiresAt = Date.now() + oneDayMilliseconds;
  const isStale = session.age > oneDayMilliseconds;
}

async function loadSettings(path: string): Promise<Settings> {
  const settingsFileExists = await fileExists(path);
  if (!settingsFileExists) {
    logger.info("settings file missing, using defaults", { path });
    return defaultSettings;
  }

  const rawSettings = await readFile(path, "utf8");
  try {
    return JSON.parse(rawSettings);
  } catch (parseError) {
    throw new Error(`Invalid settings JSON in ${path}`, { cause: parseError });
  }
}

function getOwnerEmail(doc: Doc, usersById: Map<string, User>): string {
  const owner = usersById.get(doc.ownerId);
  if (owner === undefined) {
    throw new Error(`Owner ${doc.ownerId} of document ${doc.id} not found`);
  }

  return owner.email;
}
```

### 3. Readability over cleverness

In programming, prioritizing readability usually means choosing clear,
maintainable code over premature optimization, clever one-liners, or excessive
brevity. Flag:

- **Premature optimization** - caching, bit tricks, manual loop unrolling,
  mutation for speed, or hand-rolled data structures without a measured need.
  Prefer the straightforward version until a profile says otherwise.
- **Clever one-liners** - nested ternaries, `reduce` used where a loop or
  `flatMap` reads better, comma operators, `&&`/`||` used for control flow,
  double negation (`!!`), bitwise coercion (`~~value`, `value | 0`).
- **Excessive brevity** - single-letter or abbreviated names (outside trivial
  index loops), dropped braces around multi-line bodies, packing several
  conditions into one expression instead of naming them.

The other rules in this skill (e.g. `flatMap` over `filter` + `map`) are not
cleverness and are not flagged under this rule.

```typescript
// bad
const label = n > 1 ? `${n} items` : n ? "1 item" : "empty";
isReady && start();
const total = orders.reduce((s, o) => s + (o.paid ? o.amount : 0), 0);

// good
function describeItemCount(itemCount: number): string {
	if (itemCount === 0) {
		return "empty";
	}
	if (itemCount === 1) {
		return "1 item";
	}
	return `${itemCount} items`;
}

if (isReady) {
	start();
}

let paidOrdersTotal = 0;
for (const order of orders) {
	if (order.paid) {
		paidOrdersTotal += order.amount;
	}
}
```

### 4. One line should do one thing

Flag lines that combine several operations (compute + assign + call, nested
calls, chained ternaries, side effects inside expressions). Split into named
steps.

```typescript
// bad
await save(normalize(parse(await readFile(path))));

// good
const rawContent = await readFile(path);
const parsedRecord = parse(rawContent);
const normalizedRecord = normalize(parsedRecord);

await save(normalizedRecord);
```

### 5. Log what happens at the edges

Flag handled failures, fallbacks, retries, and calls to external systems
(network, filesystem, database, child processes) that leave no log line. A
reader of the logs must be able to tell what happened without reading the code.

- Use the project's logger, not leftover `console.log` debugging.
- Log message is a fixed string; variable data goes in structured context (ids,
  paths, counts), not interpolated into the message.
- Log a failure once: either log and handle it, or rethrow it with context -
  never both.
- No logging inside hot loops; log a summary after the loop.
- Never log sensitive data or PII: passwords, secrets, API keys, tokens,
  cookies, auth headers, emails, names, phone numbers, addresses, IPs, payment
  details, or whole request/response bodies and user objects that may contain
  them. Log an opaque id (user id, request id) instead.

```typescript
// bad
logger.info("user logged in", { email: user.email, token });
logger.error("request failed", {
	headers: request.headers,
	body: request.body,
});

// good
logger.info("user logged in", { userId: user.id });
logger.error("request failed", { requestId, status: response.status });
```

```typescript
// bad
for (const user of users) {
	console.log(`syncing ${user.id}`);
	await syncUser(user);
}

// good
const syncedUserIds = await syncUsers(users);
logger.info("synced users", { syncedUserCount: syncedUserIds.length });
```

### 6. Declare right before use

Flag variables and functions declared far from where they are first used. A
variable is declared on the line just before its first use, not grouped at the
top of the function. A helper function is placed just above the first function
that calls it, not collected at the top or bottom of the module. Module-level
constants (rule 2) follow the same rule: put them just above the first function
that uses them.

```typescript
// bad
async function publishReport(reportId: string): Promise<void> {
	const recipients = await loadRecipients(reportId);
	const report = await loadReport(reportId);
	const renderedReport = renderReport(report);
	await storeReport(reportId, renderedReport);
	await notifyRecipients(recipients, reportId);
}

// good
async function publishReport(reportId: string): Promise<void> {
	const report = await loadReport(reportId);
	const renderedReport = renderReport(report);
	await storeReport(reportId, renderedReport);

	const recipients = await loadRecipients(reportId);
	await notifyRecipients(recipients, reportId);
}
```

### 7. Empty lines separate logical sections

Flag functions whose body is one unbroken block when it contains distinct steps
(load, validate, transform, persist, report). Separate each step with a single
empty line so the reader sees the structure at a glance. Keep lines that belong
to one step together. Do not add empty lines between every statement, and do not
use more than one consecutive empty line.

```typescript
// bad
async function importUsers(path: string): Promise<void> {
	const rawContent = await readFile(path, "utf8");
	const parsedUsers = parseUsers(rawContent);
	const validUsers = parsedUsers.flatMap<User>((user) =>
		isValidUser(user) ? [user] : []
	);
	await saveUsers(validUsers);
	logger.info("imported users", { importedUserCount: validUsers.length });
}

// good
async function importUsers(path: string): Promise<void> {
	const rawContent = await readFile(path, "utf8");
	const parsedUsers = parseUsers(rawContent);

	const validUsers = parsedUsers.flatMap<User>((user) =>
		isValidUser(user) ? [user] : []
	);

	await saveUsers(validUsers);
	logger.info("imported users", { importedUserCount: validUsers.length });
}
```

### 8. Type at the value, not the variable

When initializing a value, prefer
`<informative name> = <generic type><actual value>`: pass the type argument to
the generic producing the value instead of annotating the variable.

```typescript
// bad
const whatevers: number[] = [{ whatever: 1 }].map((value) => value.whatever);

// good
const whatevers = [{ whatever: 1 }].map<number>((value) => value.whatever);
```

Same for `new Map<K, V>()`, `new Set<T>()`, `useState<T>()`,
`Promise.resolve<T>()`, `reduce<T>()`, etc.

### 9. Join filter + map into flatMap

Flag `.filter(...).map(...)` (and `.map(...).filter(...)`) chains on arrays.
Replace with a single `flatMap` returning `[]` to drop and `[value]` to keep.

```typescript
// bad
const activeUserIds = users
	.filter((user) => user.isActive)
	.map((user) => user.id);

// good
const activeUserIds = users.flatMap<string>((user) =>
	user.isActive ? [user.id] : []
);
```

### 10. Global config objects and arrays: `as const satisfies T`

Module-level / global config objects and arrays must be declared as
`{ ... } as const satisfies T` / `[ ... ] as const satisfies T`, with `T` as
narrow as possible (literal unions, exact keys, `readonly` arrays - not
`Record<string, unknown>`, `string`, or `string[]`).

```typescript
// bad
const retryConfig: Record<string, number> = { attempts: 3, backoff: 500 };
const supportedRegions: string[] = ["us-east-1", "eu-west-1"];

// good
type RetryConfig = { attempts: 1 | 2 | 3 | 4 | 5; backoffMilliseconds: number };
const retryConfig = {
	attempts: 3,
	backoffMilliseconds: 500,
} as const satisfies RetryConfig;

type Region = "us-east-1" | "eu-west-1" | "ap-south-1";
const supportedRegions = [
	"us-east-1",
	"eu-west-1",
] as const satisfies readonly Region[];
```

### 11. Named functions declare input and output types

Every named function (`function` declarations, functions assigned to a `const`,
class methods) must annotate every parameter type **and** the return type. Do
not rely on inference for either. Inline anonymous callbacks (e.g. passed to
`map`) are exempt.

```typescript
// bad
function toUserIds(users) {
	return users.map((user) => user.id);
}
const isAdmin = (user: User) => user.role === "admin";

// good
function toUserIds(users: readonly User[]): string[] {
	return users.map<string>((user) => user.id);
}
const isAdmin = (user: User): boolean => user.role === "admin";
```

### 12. Validate types, don't cast them

Flag `as` casts (`value as T`, `value as unknown as T`, `<T>value`) that claim a
type the compiler cannot prove. A cast hides the case where the value is not
`T`. Validate instead.

Best is a type validation library like zod: define a schema once, derive the
type from it (`z.infer<typeof schema>`), and parse values with it. The schema
and the type cannot drift apart, and failures come with useful error messages.
Use it for any data crossing a boundary (JSON, API responses, env, files,
events, messages). If the project has no validation library, suggest adding zod.
Fall back to a hand-written type guard (`value is T`) or a narrowing check only
for trivial in-process checks where a schema is overkill, prefer a truthiness
check (`!!value`, `!value`) over a narrow comparison (`value === null`,
`value === undefined`) so `null`, `undefined` and other empty values are all
caught.

Handle the invalid case explicitly (rule 2). `as const` and
`as const satisfies T` (rule 10) are not casts and are not flagged.

```typescript
// bad
const settings = JSON.parse(rawSettings) as Settings;
const userId = (event.detail as { userId: string }).userId;

// good (best)
const settingsSchema = z.object({
	theme: z.enum(["light", "dark"]),
	fontSize: z.number().int().positive(),
});
type Settings = z.infer<typeof settingsSchema>;

const settings = settingsSchema.parse(JSON.parse(rawSettings));

// good (fallback for trivial checks without a schema or when a validation library isn't available)
function hasUserId(detail: unknown): detail is { userId: string } {
	return (
		typeof detail === "object" &&
		detail !== null &&
		"userId" in detail &&
		typeof detail.userId === "string"
	);
}

if (!hasUserId(event.detail)) {
	throw new Error("Event detail missing userId");
}
const userId = event.detail.userId;
```

### 13. Use the ORM over raw SQL

When the project has an ORM or query builder (Prisma, Drizzle, TypeORM,
SQLAlchemy, Django ORM, ActiveRecord, ...), flag raw SQL strings that the ORM
can express. ORM queries are typed, checked against the schema, and safe from
SQL injection by construction; raw SQL is an untyped string the reader must
parse and the compiler cannot verify.

Raw SQL is fine only when the ORM cannot express the query or a measured
performance need requires it (rule 3). Then use the ORM's parameterized raw
query API (e.g. Prisma's `$queryRaw` tagged template), and validate the result
(rule 12), and never build SQL by string concatenation or interpolation. If
the project has no ORM, do not flag raw SQL under this rule.

```typescript
// bad
const activeUsers = await db.query(
	'SELECT id, email FROM users WHERE status = 'active' AND org_id = ${orgId}',
);

// good
const activeUsers = await prisma.user.findMany({
	where: { status: "active", orgId },
	select: { id: true, email: true },
});
```

## TypeScript rules

## Output

One finding per line, most important first:

```
path:line — rule <number>: <problem>. <fix>.
```

Include a short corrected snippet when the fix isn't obvious from the line. If
nothing violates the rules, say so in one line.
