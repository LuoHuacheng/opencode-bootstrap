---
name: nestjs-api
description: Use this skill for NestJS API development, modules, controllers, services, DTOs, validation, guards, interceptors, authentication, authorization, permissions, REST API design, and backend business logic.
---

# NestJS API Skill

## Trigger This Skill When

Use this skill when the task involves:

- NestJS module, controller, service, provider.
- DTO, validation, pipe, guard, interceptor.
- REST API design.
- Auth, permission, role, resource access.
- Backend business logic.
- Error handling.
- API contract changes.

## Do Not Use This Skill When

Do not use this skill for:

- Frontend-only work.
- Prisma schema-only work without API impact.
- Flutter-only work.
- Taro-only UI work.
- Documentation-only changes.

## Required Checks

1. Inspect module/controller/service structure.
2. Identify DTO and validation conventions.
3. Identify auth and permission boundaries.
4. Check whether Prisma/database is involved.
5. Check API response and error conventions.
6. Avoid calling Prisma directly in Controller unless project already does so.

## Execution Flow

1. Understand API behavior and affected modules.
2. Design endpoint, DTO, service, and persistence boundary.
3. Implement minimal changes.
4. Add or update tests if project has tests.
5. Run lint/typecheck/test if available.
6. Summarize API behavior, changed files, validation result, and risks.
