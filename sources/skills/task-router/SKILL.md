---
name: task-router
description: Use this skill before complex or ambiguous development tasks to decide which specialized skill should be used. It routes tasks across NestJS, Prisma, PostgreSQL, Next.js, React, Vue, TanStack, Taro, WeChat Mini Program, Flutter, Dart, debugging, and code review.
---

# Task Router Skill

Use this skill to classify the task and choose the correct execution skill.

## Goal

Before implementation, determine:

1. Whether a skill is needed.
2. Which skill is primary.
3. Which supporting skills are needed.
4. Whether the task should be planned first.
5. Which validation commands should be used.

## Skip Skill When

Do not use specialized skills for:

- Tiny copy changes.
- Simple CSS or className changes.
- Small README edits.
- Trivial import cleanup.
- Single-line bug fixes with obvious cause.
- Pure explanation questions.
- Tasks where the user explicitly requests no workflow.

If skipped, proceed directly and keep the response concise.

## Must Use Skill When

Use specialized skills when the task involves:

- Multiple technologies.
- Database schema or migration.
- Authentication, authorization, permissions, sessions.
- Server state, cache invalidation, pagination, sorting, filtering.
- Complex forms or tables.
- Taro or WeChat Mini Program runtime behavior.
- Flutter platform integration or state management.
- CI failures, test failures, build failures.
- Refactoring across multiple files.
- Performance optimization.
- Security-sensitive changes.

## Routing Table

### Backend / API

Use `nestjs-api` when the task involves:

- NestJS module, controller, service, provider.
- DTO, validation, pipe, guard, interceptor.
- REST API design.
- Auth, permission, role, resource access.
- Backend business logic.
- Error handling.

Supporting skills:

- `prisma-postgres` if database access or schema is involved.
- `code-review-debugging` if bug fixing or final review is needed.

### Database / Prisma / PostgreSQL

Use `prisma-postgres` when the task involves:

- schema.prisma
- migration
- PostgreSQL index
- transaction
- query performance
- relation design
- pagination query
- data compatibility
- destructive schema changes

Supporting skills:

- `nestjs-api` if API behavior is involved.
- `code-review-debugging` for final risk review.

### Next.js / React

Use `nextjs-react` when the task involves:

- Next.js routing, layout, page, middleware.
- React component architecture.
- Server Component / Client Component boundary.
- React hooks.
- UI state.
- form UI.
- data fetching location.

Supporting skills:

- `tanstack-stack` if TanStack Query, Router, Table, Form, or Start is involved.
- `code-review-debugging` for review.

### TanStack

Use `tanstack-stack` when the task involves:

- TanStack Query
- queryKey
- server state
- mutation
- invalidate
- optimistic update
- TanStack Router
- TanStack Table
- TanStack Form
- TanStack Start
- pagination
- sorting
- filtering
- cache synchronization

Supporting skills:

- `nestjs-api` if API shape is involved.
- `prisma-postgres` if backend pagination/query/index is involved.
- `nextjs-react` if UI/component boundary is involved.

### Vue

Use `vue-frontend` when the task involves:

- Vue component
- Composition API
- Pinia or existing Vue state management
- Vue Router
- Vue form
- Vue lifecycle or composable

Supporting skills:

- `tanstack-stack` only if the project uses TanStack in Vue.
- `code-review-debugging` for review.

### Taro / WeChat Mini Program

Use `taro-wechat` when the task involves:

- Taro page or component.
- WeChat Mini Program API.
- login, openid, session.
- authorization.
- payment.
- subscription message.
- package size.
- page stack.
- setData performance.
- Mini Program runtime compatibility.

Supporting skills:

- `nestjs-api` if backend API is involved.
- `prisma-postgres` if data model is involved.

### Flutter / Dart

Use `flutter-dart` when the task involves:

- Flutter widget.
- Dart model.
- state management.
- Riverpod, Bloc, Provider, GetX, or existing architecture.
- platform permissions.
- pubspec.yaml.
- Android/iOS native config.
- Flutter performance.
- Flutter tests.

Supporting skills:

- `code-review-debugging` for final review.

### Debugging / Review

Use `code-review-debugging` when the task involves:

- bug fixing.
- failing test.
- failing build.
- CI error.
- regression.
- refactor review.
- security review.
- final PR review.

Supporting skills:

- Add the technology-specific skill according to the changed files.

## Output Format

Before proceeding, output a short routing decision:

```txt
Skill routing:
- Primary: <skill-name or none>
- Supporting: <skill-name list or none>
- Reason: <one short sentence>
- Plan first: yes/no
```

Then proceed with the task.

## Planning Rule

Plan first when:

- More than 3 files may be changed.
- Database schema may change.
- API contract may change.
- Auth or permission may change.
- Cross-stack implementation is required.
- User asks for a plan.

Skip planning when:

- The task is obviously small.
- No code change is needed.
- User explicitly asks for direct execution.
