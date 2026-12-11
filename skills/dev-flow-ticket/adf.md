# Markdown to ADF

`dev-flow-ticket` reads this file only when the profile gives `Body format: adf` (Atlassian Document Format, for Jira).

- The document: `{"type":"doc","version":1,"content":[...]}`.
- Heading: `paragraph` with one `text` node, mark `strong`.
- Paragraph: `paragraph` with `text` nodes.
- Bullet: `bulletList` > `listItem` > `paragraph`. Sub-bullet: a nested `bulletList` in the `listItem`.
- Ordered list: `orderedList` > `listItem` > `paragraph`.
- Fenced code block: `codeBlock` with `attrs.language` and one `text` node.
- Backticks: mark `code`. Bold: mark `strong`. Link: mark `link` with `attrs.href`.
