---
name: taro-wechat
description: Use this skill for TaroJS and WeChat Mini Program development, pages, components, runtime compatibility, login, openid, session, authorization, payment, subscription messages, package size, page stack, setData performance, and Mini Program APIs.
---

# Taro WeChat Skill

## Trigger This Skill When

Use this skill when the task involves:

- Taro page or component.
- WeChat Mini Program API.
- login, openid, session_key.
- authorization.
- phone number authorization.
- payment.
- subscription message.
- package size.
- page stack.
- setData performance.
- mini program runtime compatibility.

## Do Not Use This Skill When

Do not use this skill for:

- Web-only React/Vue work.
- Flutter work.
- Backend-only work without mini program behavior.
- Static documentation changes.

## Required Checks

1. Check Mini Program runtime limitations.
2. Avoid assuming full browser APIs.
3. Check page stack and navigation behavior.
4. Consider package size and subpackage strategy.
5. Check authorization and user experience.
6. Coordinate backend APIs with nestjs-api when needed.

## Execution Flow

1. Inspect Taro page/component structure.
2. Identify runtime APIs and platform constraints.
3. Implement minimal change.
4. Handle loading/error/empty states.
5. Check package/runtime risks.
6. Run available build/lint/typecheck commands.
7. Summarize mini program impact and validation result.
