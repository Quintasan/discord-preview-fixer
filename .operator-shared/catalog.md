# Shared Partition Catalog

## Tree

- `operator.md`
  - Description: Shared Operator Instructions — workflow, rules, and style doctrine for this repo.
  - Read If: Auto-injected.
- `catalog.md`
  - Description: This catalog.
  - Read If: Auto-injected.
- `README.md`
  - Description: Operator Memory install boilerplate; not project knowledge.
  - Read If: Installing or learning Operator Memory.
- `specs/link-fixing.md`
  - Description: Contract for link detection, spoiler/code handling, host rewriting, service disabling, reply content limits, and the fixed-reply reply/edit/delete lifecycle.
  - Read If: Changing link detection, adding a `Service` subclass, disabling services, touching spoiler/code handling, or changing message handling.
- `specs/runtime.md`
  - Description: Runtime contract for the health endpoint, storage retention and settings persistence, watchdog, shutdown, and container expectations.
  - Read If: Changing `main.rb` wiring, `HealthServer`, the database/settings tables, prune behavior, or deployment.
- `guides/discordrb.md`
  - Description: Discordrb 3.8 event, reply/mention, edit, slash command, and error notes for this bot.
  - Read If: Adding or changing Discord event handling, replies, edits, mentions, slash commands, or bot filtering.
