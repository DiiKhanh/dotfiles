---
paths:
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.js"
  - "**/*.jsx"
---
# TypeScript/JavaScript Coding Style

## Immutability

Use spread operator for immutable updates:

```typescript
// WRONG: Mutation
function updateUser(user, name) {
  user.name = name  // MUTATION!
  return user
}

// CORRECT: Immutability
function updateUser(user, name) {
  return {
    ...user,
    name
  }
}
```

## Error Handling

Use async/await. Catch only where the error can be handled; otherwise let it
propagate. When adding context, keep the original error as `cause`:

```typescript
try {
  return await loadConfig(path)
} catch (error) {
  throw new Error(`Failed to load config: ${path}`, { cause: error })
}
```

## Input Validation

Use Zod for schema-based validation:

```typescript
import { z } from 'zod'

const schema = z.object({
  email: z.string().email(),
  age: z.number().int().min(0).max(150)
})

const validated = schema.parse(input)
```

## Console.log

- No `console.log` statements in production code
- Use proper logging libraries instead

## Formatting and Type Checks

- Run the project's formatter (e.g. Prettier) on edited files
- Run `tsc` (or the project's type-check script) after editing `.ts`/`.tsx` files
