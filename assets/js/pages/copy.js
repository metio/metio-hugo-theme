// SPDX-FileCopyrightText: The metio-hugo-theme Authors
// SPDX-License-Identifier: CC0-1.0

// Adds a Copy button to every code block of the pages design. The button is
// created here rather than in the markup, so a reader without scripts never
// meets a control that does nothing. It copies the block's data-copy attribute
// when there is one (the home hero's command), otherwise the code without its
// prompts and line numbers, and says "Copied" for two seconds where the reader
// is looking.
(() => {
  const blocks = document.querySelectorAll(".m-code, .m-prose .highlight");
  if (!navigator.clipboard || blocks.length === 0) {
    return;
  }

  const textOf = (block) => {
    if (block.dataset.copy) {
      return block.dataset.copy;
    }
    // Chroma marks the code with data-lang. With line numbers in a table, the
    // numbers sit in a pre code of their own before it; inline, they are .ln
    // spans inside it, or spans styled user-select: none without classes.
    const code =
      block.querySelector("pre code[data-lang]") ||
      block.querySelector("pre code") ||
      block.querySelector("pre");
    if (!code) {
      return "";
    }
    const clone = code.cloneNode(true);
    const skipped = clone.querySelectorAll(
      '.m-prompt, .gp, .ln, .lnt, [style*="user-select:none"]',
    );
    for (const node of skipped) {
      node.remove();
    }
    return clone.textContent.trimEnd();
  };

  const barOf = (block) => {
    const existing = block.querySelector(":scope > .m-code__bar");
    if (existing) {
      return existing;
    }
    const bar = document.createElement("div");
    bar.className = "m-code__bar";
    if (block.title) {
      const label = document.createElement("span");
      label.textContent = block.title;
      bar.append(label);
    }
    block.prepend(bar);
    return bar;
  };

  for (const block of blocks) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "m-code__copy";
    button.textContent = "Copy";
    let timer;
    button.addEventListener("click", () => {
      navigator.clipboard.writeText(textOf(block)).then(
        () => {
          button.textContent = "Copied";
        },
        () => {
          button.textContent = "Copy failed";
        },
      );
      clearTimeout(timer);
      timer = setTimeout(() => {
        button.textContent = "Copy";
      }, 2000);
    });
    barOf(block).append(button);
    block.dataset.copyReady = "";
  }
})();
