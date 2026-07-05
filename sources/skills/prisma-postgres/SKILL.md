---
name: prisma-postgres
description: Use this skill for Prisma, PostgreSQL, schema.prisma, migrations, indexes, constraints, relations, transactions, query performance, pagination, data compatibility, and destructive database changes.
---

# Prisma PostgreSQL Skill

## Trigger This Skill When

Use this skill when the task involves:

- schema.prisma
- Prisma Client query
- PostgreSQL table design
- migration
- relation
- transaction
- index
- unique constraint
- not-null constraint
- enum change
- query optimization
- pagination
- data migration
- destructive database change

## Do Not Use This Skill When

Do not use this skill for:

- Frontend-only changes.
- Static UI changes.
- Documentation-only updates.
- API changes that do not touch persistence.

## Required Safety Checks

Before changing schema or queries:

1. Identify whether the change is additive or destructive.
2. Check whether existing data may violate the new schema.
3. Check whether a migration, backfill, or compatibility phase is needed.
4. Check whether indexes are required.
5. Check transaction boundaries.
6. Avoid migrate reset.

## Destructive Change Rules

For field deletion, type change, unique constraint, required field, enum removal, or relation change:

1. Do not directly implement without explaining risk.
2. Propose a safe migration path.
3. Prefer expand-migrate-contract.
4. Include rollback or mitigation notes.

## Execution Flow

1. Inspect schema and related queries.
2. Identify affected API/service code.
3. Plan schema/query changes.
4. Implement minimal change.
5. Run prisma format, validate, generate if available.
6. Summarize migration risk and validation result.
