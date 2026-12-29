// SPDX-FileCopyrightText: The metio-hugo-theme Authors
// SPDX-License-Identifier: CC0-1.0

// The Copy button of each code block in tests/copy/code-blocks.html copies the
// code as the reader sees it, without prompts or line numbers, whichever way
// Chroma lays the line numbers out.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";
import { JSDOM } from "jsdom";

const script = readFileSync(
  new URL("../assets/js/pages/copy.js", import.meta.url),
  "utf8",
);
const page = readFileSync(
  new URL("copy/code-blocks.html", import.meta.url),
  "utf8",
);

// Runs copy.js in a fresh copy of the page, with a clipboard that records what
// it is given, and returns the page and what was written to the clipboard.
const load = () => {
  const dom = new JSDOM(page, { runScripts: "outside-only" });
  const written = [];
  Object.defineProperty(dom.window.navigator, "clipboard", {
    value: {
      writeText: async (text) => {
        written.push(text);
      },
    },
  });
  dom.window.eval(script);
  return { dom, written };
};

const copied = (id) => {
  const { dom, written } = load();
  try {
    const buttons = dom.window.document.querySelectorAll(
      `#${id} .m-code__copy`,
    );
    assert.equal(buttons.length, 1, `#${id} has one Copy button`);
    buttons[0].click();
    return written;
  } finally {
    dom.window.close();
  }
};

const code = "echo hi\necho there";

describe("the Copy button", () => {
  const cases = {
    hero: "proj run --name x",
    plain: code,
    table: code,
    inline: code,
    "table-highlighted-from-9": code,
    "inline-anchored": code,
    "text-table": "plain one\nplain two",
    "table-no-classes": code,
    "inline-no-classes": code,
    "table-in-a-table-cell": code,
  };
  for (const [id, want] of Object.entries(cases)) {
    test(`copies the code of #${id}`, () => {
      assert.deepEqual(copied(id), [want]);
    });
  }

  test("is added once to every code block", () => {
    const { dom } = load();
    try {
      const document = dom.window.document;
      assert.equal(
        document.querySelectorAll(".m-code__copy").length,
        document.querySelectorAll("section").length,
      );
    } finally {
      dom.window.close();
    }
  });
});
