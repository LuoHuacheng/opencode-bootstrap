---
name: nextjs-react
description: Use this skill for Next.js, React, Server Components, Client Components, routing, layouts, middleware, React hooks, UI state, forms, data fetching location, and component architecture.
---

# Next.js React Skill

## Trigger This Skill When

Use this skill when the task involves:

- Next.js app/page/layout/middleware.
- React components.
- Server Component / Client Component boundary.
- React hooks.
- UI state.
- Forms.
- Data fetching location.
- Routing and navigation.
- Hydration or rendering behavior.

## Do Not Use This Skill When

Do not use this skill for:

- API-only backend work.
- Prisma-only schema work.
- Flutter or Taro work.
- Vue-only work.

## Required Checks

1. Identify whether the file is server or client.
2. Avoid adding `"use client"` unless necessary.
3. Prefer server-side data fetching when suitable.
4. Keep interactive state in client components.
5. Preserve project styling and component conventions.
6. If TanStack is used, coordinate with tanstack-stack.

## Execution Flow

1. Inspect route/component structure.
2. Determine rendering boundary.
3. Implement minimal UI/state changes.
4. Add loading/error/empty states when needed.
5. Run lint/typecheck/build if available.
6. Summarize changed behavior and validation result.
