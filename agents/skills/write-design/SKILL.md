---
name: write-design
description: Create or update a concise technical design in Mackenzie's Notion Designs database using its default template and Mermaid diagrams.
---

# Write a design

Default destination: [Designs](https://app.notion.com/p/416c69b234638074a016eb66fdfc0324), unless the user specifies another.

1. Use the connected Notion tools to fetch the page, its database schema, and
   the current default template. Follow that template and read
   `notion://docs/notion-flavored-markdown-spec` before writing.
2. Draft from the conversation and relevant code. Distinguish current behavior,
   decisions, proposals, and open questions. Keep scope proportional to the task.
3. Be concise and apply `unslop`. Explain models with compact tables and fenced
   `mermaid` diagrams. Keep diagrams consistent with the prose.
4. Create a database row with status Draft, or update the same design for
   follow-ups. Fetch before editing and preserve unrelated user changes.
5. Check the write result and return a clickable link to the saved design.

Writing a design does not authorize implementation or changes to sharing.
