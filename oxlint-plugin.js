// An oxlint JS plugin with shared rules for ts-standard.
// Every lint-disable directive
// must carry a reason after ` -- `, for example
// `// oxlint-disable-next-line <rule> -- <reason>`.
const directive =
  /^\s*(?:oxlint|eslint)-disable(?:-next-line|-line)?(?![\w-])(.*)$/s;
const reason = /\s--\s+\S/;

export default {
  meta: { name: "ts-standard" },
  rules: {
    "max-llm-tokens": {
      createOnce(context) {
        return {
          Program(node) {
            const max = context.options?.[0]?.max ?? 5000;
            const length = context.sourceCode.text
              .split(/\r\n|[\r\n\u2028\u2029]/)
              .reduce((sum, line) => sum + line.trim().length, 0);
            const estimate = Math.ceil(length / 4);
            if (estimate <= max) return;
            context.report({
              message: `File is estimated at ${estimate} LLM tokens, exceeding the budget of ${max}. Split along a concept (a module with a smaller interface), not by size.`,
              node,
            });
          },
        };
      },
      meta: {
        type: "problem",
        docs: {
          description:
            "Limit a file by estimated LLM tokens, ignoring formatting whitespace.",
        },
        schema: [
          {
            type: "object",
            properties: { max: { type: "integer", minimum: 0 } },
            additionalProperties: false,
          },
        ],
      },
    },
    "require-disable-reason": {
      createOnce(context) {
        return {
          Program() {
            for (const comment of context.sourceCode.getAllComments()) {
              const match = directive.exec(comment.value);
              if (match === null || reason.test(match[1] ?? "")) continue;
              context.report({ messageId: "missingReason", node: comment });
            }
          },
        };
      },
      meta: {
        type: "problem",
        docs: {
          description:
            "Require a reason (`-- <reason>`) on every lint-disable directive.",
        },
        messages: {
          missingReason:
            "Add a reason to this lint-disable directive: `-- <reason>`.",
        },
        schema: [],
      },
    },
  },
};
