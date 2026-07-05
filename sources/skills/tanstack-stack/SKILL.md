---
name: tanstack-stack
description: Use this skill for TanStack Query, Router, Table, Form, Start, server state, queryKey design, mutation cache updates, typed routing, complex tables, filters, sorting, pagination, forms, optimistic updates, and cache invalidation.
---

# TanStack Stack Skill

## Trigger This Skill When

Use this skill when the task mentions or implies:

- TanStack Query
- queryKey
- useQuery / useMutation
- invalidateQueries
- setQueryData
- optimistic update
- staleTime / gcTime
- server state
- TanStack Router
- route params
- search params
- loader
- TanStack Table
- columns
- pagination
- sorting
- filtering
- row selection
- TanStack Form
- form validation
- field error mapping
- TanStack Start

## Do Not Use This Skill When

Do not use this skill for:

- Pure CSS changes.
- Static layout changes.
- Local-only React state.
- Basic component extraction.
- API-only backend work.
- Vue-only work without TanStack.
- Flutter or Taro work.

## Required Checks

Before implementing:

1. Identify which TanStack package is involved.
2. Inspect existing queryKey/router/table/form conventions.
3. Determine whether pagination/filter/sort is frontend or backend driven.
4. Determine cache update strategy.

## Execution Flow

1. Understand the data lifecycle.
2. Design stable query keys.
3. Implement query or mutation.
4. Handle loading, error, empty, and success states.
5. Handle cache invalidation or direct cache update.
6. Run typecheck/lint/test if available.
7. Summarize behavior, validation, and risk.

## Review Checklist

- queryKey is stable.
- queryFn has no unstable hidden dependency.
- mutation updates cache intentionally.
- staleTime/gcTime/retry are appropriate.
- table state is controlled where needed.
- form errors are mapped correctly.
- no unnecessary refetch loop.
