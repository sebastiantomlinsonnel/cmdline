// The styles and script inside the HTML docs page (see `docs_html.dart`).
//
// They are plain strings so the page is one file that needs nothing else.

/// The page's styles: Swagger UI-like cards, light and dark themes.
const String docsCss = r'''
:root {
  --bg: #f6f7f9; --surface: #ffffff; --text: #1f2328; --muted: #5b6470;
  --border: #d9dde3; --soft: #eef0f3; --accent: #2563eb;
  --run: #18a06b; --run-bg: rgba(73, 204, 144, .10);
  --group: #2f7fdc; --group-bg: rgba(97, 175, 254, .10);
  --req: #d93025; --req-bg: rgba(217, 48, 37, .06);
  --block: #1e2330; --block-text: #e6e8eb;
  --shadow: 0 1px 2px rgba(16, 24, 40, .06);
  color-scheme: light;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg: #0f1115; --surface: #171a21; --text: #e6e8eb; --muted: #9aa3ae;
    --border: #2a303b; --soft: #1d212a; --accent: #6ea8ff;
    --run-bg: rgba(73, 204, 144, .12); --group-bg: rgba(97, 175, 254, .12);
    --req: #ff6b5e; --req-bg: rgba(255, 107, 94, .10);
    --block: #0b0d12; --shadow: none; color-scheme: dark;
  }
}
:root[data-theme="dark"] {
  --bg: #0f1115; --surface: #171a21; --text: #e6e8eb; --muted: #9aa3ae;
  --border: #2a303b; --soft: #1d212a; --accent: #6ea8ff;
  --run-bg: rgba(73, 204, 144, .12); --group-bg: rgba(97, 175, 254, .12);
  --req: #ff6b5e; --req-bg: rgba(255, 107, 94, .10);
  --block: #0b0d12; --shadow: none; color-scheme: dark;
}
* { box-sizing: border-box; }
[hidden] { display: none !important; }
html { scroll-padding-top: 72px; }
body {
  margin: 0; background: var(--bg); color: var(--text);
  font: 15px/1.55 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
}
code, kbd, pre, select, input { font-family: ui-monospace, SFMono-Regular, Consolas, "Liberation Mono", monospace; }
code { font-size: .9em; background: var(--soft); padding: .1em .35em; border-radius: 4px; }
a { color: var(--accent); text-decoration: none; }
a:hover { text-decoration: underline; }
h3 { font-size: 13px; text-transform: uppercase; letter-spacing: .06em; color: var(--muted); margin: 22px 0 8px; }
.muted { color: var(--muted); }
.sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }

.topbar {
  position: sticky; top: 0; z-index: 10; height: 56px; display: flex; align-items: center; gap: 16px;
  padding: 0 20px; background: #1b1b1b; color: #fff; border-bottom: 3px solid var(--run);
}
.brand { display: flex; align-items: center; gap: 10px; color: #fff; font-weight: 700; font-size: 18px; }
.brand:hover { text-decoration: none; }
.logo { font-family: ui-monospace, Consolas, monospace; color: #49cc90; }
.pill { font-size: 12px; font-weight: 600; background: #49cc90; color: #10301f; border-radius: 999px; padding: 2px 8px; }
.search { margin-left: auto; position: relative; width: min(420px, 50vw); }
.search input {
  width: 100%; padding: 7px 34px 7px 12px; border-radius: 6px; border: 1px solid #3a3f47;
  background: #2a2d33; color: #fff; font: inherit; font-size: 14px;
}
.search input:focus { outline: 2px solid #49cc90; outline-offset: 1px; }
.search kbd {
  position: absolute; right: 8px; top: 50%; transform: translateY(-50%); font-size: 11px;
  color: #aaa; border: 1px solid #555; border-radius: 4px; padding: 0 5px;
}
.icon-btn { background: none; border: 1px solid #3a3f47; color: #fff; border-radius: 6px; width: 34px; height: 34px; cursor: pointer; display: grid; place-items: center; }
.icon-btn:hover { background: #2a2d33; }

.layout { display: grid; grid-template-columns: 250px minmax(0, 1fr); }
.sidebar {
  position: sticky; top: 56px; height: calc(100vh - 56px); overflow: auto; padding: 16px 8px 32px;
  border-right: 1px solid var(--border); background: var(--surface);
}
.sidebar ul { list-style: none; margin: 0; padding: 0; }
.side-title { font-size: 12px; text-transform: uppercase; letter-spacing: .06em; color: var(--muted); margin: 16px 10px 6px; }
.side-link {
  display: flex; align-items: center; gap: 8px; padding: 5px 10px 5px calc(10px + var(--depth, 0) * 14px);
  border-radius: 6px; color: var(--text); font-size: 14px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
}
.side-link:hover { background: var(--soft); text-decoration: none; }
.side-link.active { background: var(--soft); font-weight: 600; }
.dot { width: 8px; height: 8px; border-radius: 50%; flex: none; display: inline-block; margin-right: 6px; }
.side-link .dot { margin-right: 0; }
.dot.run { background: var(--run); }
.dot.group { background: var(--group); }

main { padding: 28px clamp(16px, 4vw, 48px) 64px; max-width: 1120px; width: 100%; }
.intro h1 { margin: 0 0 6px; font-size: 28px; }
.intro h1 code { background: none; padding: 0; font-size: 1em; }
.lead { margin: 0 0 14px; color: var(--muted); font-size: 17px; }
.intro-actions { display: flex; gap: 8px; margin-bottom: 20px; }

.btn {
  display: inline-block; font: inherit; font-size: 14px; font-weight: 600; cursor: pointer;
  border: 1px solid var(--border); background: var(--surface); color: var(--text);
  border-radius: 6px; padding: 6px 14px; box-shadow: var(--shadow);
}
.btn:hover { border-color: var(--muted); }
.btn.ghost { box-shadow: none; }
.btn.small { font-size: 13px; padding: 3px 10px; }

details > summary { list-style: none; cursor: pointer; }
details > summary::-webkit-details-marker { display: none; }
.chev { margin-left: auto; width: 10px; height: 10px; border-right: 2px solid var(--muted); border-bottom: 2px solid var(--muted); transform: rotate(-45deg); transition: transform .15s; flex: none; }
details[open] > summary .chev { transform: rotate(45deg); }

.panel, .op { border: 1px solid var(--border); border-radius: 8px; margin: 0 0 12px; background: var(--surface); box-shadow: var(--shadow); }
.panel > summary { display: flex; align-items: center; padding: 12px 16px; font-weight: 600; }
.panel-body { padding: 0 16px 16px; border-top: 1px solid var(--border); }

.op.run { --c: var(--run); --c-bg: var(--run-bg); }
.op.group { --c: var(--group); --c-bg: var(--group-bg); }
.op { border-color: var(--c); background: var(--c-bg); }
.op > summary { display: flex; align-items: center; gap: 12px; padding: 8px 12px; flex-wrap: wrap; }
.badge {
  min-width: 68px; text-align: center; background: var(--c); color: #fff; font-weight: 700; font-size: 13px;
  border-radius: 4px; padding: 5px 8px; letter-spacing: .03em;
}
.op-path { background: none; padding: 0; font-size: 15px; font-weight: 700; color: var(--text); }
.op-summary { color: var(--muted); font-size: 14px; }
.op-body { padding: 4px 16px 18px; border-top: 1px solid var(--c); background: var(--surface); border-radius: 0 0 8px 8px; }

.chip { display: inline-block; font-family: ui-monospace, Consolas, monospace; font-size: 12px; border: 1px solid var(--border); background: var(--surface); border-radius: 999px; padding: 1px 8px; }
.chip.default { border-color: var(--run); }
.chips { display: flex; flex-wrap: wrap; gap: 6px; margin: 6px 0; }

table.grid { width: 100%; border-collapse: collapse; font-size: 14px; margin: 4px 0 8px; }
.grid th, .grid td { text-align: left; vertical-align: top; padding: 9px 10px; border-bottom: 1px solid var(--border); }
.grid thead th { font-size: 12px; text-transform: uppercase; letter-spacing: .05em; color: var(--muted); }
.grid tr.group th { background: var(--soft); font-size: 13px; text-transform: none; letter-spacing: 0; color: var(--text); }
.params .p-name { width: 32%; }
.p-name code { font-weight: 600; }
.p-kind, .p-from { font-size: 12px; color: var(--muted); margin-top: 3px; }
.req { color: var(--req); font-size: 12px; font-weight: 600; margin-left: 6px; }
.p-desc p { margin: 0 0 4px; }
.notes { margin: 4px 0 6px; padding-left: 18px; color: var(--muted); }

.code { position: relative; margin: 6px 0 10px; }
.code pre {
  margin: 0; padding: 12px 70px 12px 14px; background: var(--block); color: var(--block-text);
  border-radius: 6px; overflow-x: auto; font-size: 13.5px; line-height: 1.6;
}
.code.small pre { padding: 8px 64px 8px 12px; font-size: 12.5px; }
.code pre code { background: none; padding: 0; color: inherit; font-size: inherit; }
.copy {
  position: absolute; top: 6px; right: 6px; font: 600 12px system-ui, sans-serif; cursor: pointer;
  background: rgba(255, 255, 255, .08); color: #e6e8eb; border: 1px solid rgba(255, 255, 255, .18);
  border-radius: 4px; padding: 3px 8px;
}
.copy:hover { background: rgba(255, 255, 255, .16); }
.copy.done { background: #18a06b; border-color: #18a06b; }

.examples { display: grid; gap: 4px; }
.ex-help { margin: 8px 0 0; font-size: 14px; }

.try { margin-top: 20px; border: 1px dashed var(--border); border-radius: 8px; }
.try > summary { display: flex; align-items: center; gap: 12px; padding: 10px 12px; font-size: 14px; }
.try[open] > summary .btn { border-color: var(--req); color: var(--req); }
.try[open] > summary .btn::after { content: " · close"; font-weight: 400; }
.try-body { padding: 4px 14px 14px; }
fieldset { border: 0; margin: 0 0 8px; padding: 0; display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 12px 18px; }
legend { font-size: 12px; text-transform: uppercase; letter-spacing: .06em; color: var(--muted); padding: 10px 0 6px; }
.field { display: flex; flex-direction: column; gap: 4px; }
.field label { font-size: 14px; display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.field small { color: var(--muted); font-size: 12.5px; }
.field input[type="text"], .field select {
  width: 100%; padding: 7px 9px; border: 1px solid var(--border); border-radius: 6px;
  background: var(--surface); color: var(--text); font-size: 14px;
}
.field input[type="text"]:focus, .field select:focus { outline: 2px solid var(--accent); outline-offset: -1px; }
.field.invalid input[type="text"], .field.invalid select { border-color: var(--req); background: var(--req-bg); }
.field.check { justify-content: flex-start; padding-top: 18px; }
.values { display: grid; gap: 6px; }
.value-row { display: flex; gap: 6px; }
.remove-value { flex: none; }
.add-value { align-self: flex-start; }
.try-tools { display: flex; align-items: center; justify-content: space-between; margin: 10px 0 4px; }
.toggle { font-size: 14px; display: flex; gap: 6px; align-items: center; }
.label { margin: 8px 0 0; font-size: 12px; text-transform: uppercase; letter-spacing: .06em; color: var(--muted); }
.code.live pre { border-left: 4px solid var(--run); }
.problems { margin: 6px 0 0; padding: 8px 12px 8px 28px; color: var(--req); background: var(--req-bg); border-radius: 6px; font-size: 14px; }

.empty { color: var(--muted); text-align: center; padding: 40px 0; }
footer { margin-top: 40px; color: var(--muted); font-size: 13px; }

@media (max-width: 860px) {
  .layout { grid-template-columns: 1fr; }
  .sidebar { display: none; }
  .search kbd { display: none; }
  .params .p-name { width: 40%; }
}
''';

/// The page's script: filtering, theme, copying, deep links and the
/// "Try it out" command builder.
const String docsJs = r'''
(() => {
  'use strict';
  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector));
  const html = document.documentElement;

  // Light and dark. Follows the system until the button is used.
  const themeKey = 'cmdline-docs-theme';
  try {
    const saved = localStorage.getItem(themeKey);
    if (saved) html.dataset.theme = saved;
  } catch (_) {}
  $('#theme').addEventListener('click', () => {
    const dark = html.dataset.theme
      ? html.dataset.theme === 'dark'
      : matchMedia('(prefers-color-scheme: dark)').matches;
    html.dataset.theme = dark ? 'light' : 'dark';
    try { localStorage.setItem(themeKey, html.dataset.theme); } catch (_) {}
  });

  // Copy buttons.
  async function copy(text, button) {
    try {
      await navigator.clipboard.writeText(text);
    } catch (_) {
      const area = document.createElement('textarea');
      area.value = text;
      area.style.position = 'fixed';
      area.style.opacity = '0';
      document.body.appendChild(area);
      area.select();
      try { document.execCommand('copy'); } catch (_) {}
      area.remove();
    }
    button.textContent = 'Copied';
    button.classList.add('done');
    setTimeout(() => { button.textContent = 'Copy'; button.classList.remove('done'); }, 1200);
  }

  // Sidebar highlight and deep links like page.html#todo-add.
  function markActive(id) {
    $$('.side-link').forEach((link) => link.classList.toggle('active', link.dataset.for === id));
  }
  function openFromHash() {
    const id = decodeURIComponent(location.hash.slice(1));
    const target = id && document.getElementById(id);
    if (!target) return;
    if (target.tagName === 'DETAILS') target.open = true;
    target.scrollIntoView({ block: 'start' });
    markActive(id);
  }
  $$('details.op, details.panel').forEach((card) => {
    card.addEventListener('toggle', () => {
      if (!card.open) return;
      history.replaceState(null, '', '#' + card.id);
      markActive(card.id);
    });
  });
  window.addEventListener('hashchange', openFromHash);

  // Expand all and collapse all.
  $$('[data-all]').forEach((button) => {
    button.addEventListener('click', () => {
      const open = button.dataset.all === 'open';
      $$('details.op').forEach((card) => { if (!card.hidden) card.open = open; });
    });
  });

  // The filter box. "/" jumps to it, Escape clears it.
  const filter = $('#filter');
  function applyFilter() {
    const query = filter.value.trim().toLowerCase();
    let shown = 0;
    $$('details.op').forEach((card) => {
      const hit = !query || card.dataset.search.includes(query);
      card.hidden = !hit;
      if (hit) shown++;
      const link = $('.side-link[data-for="' + card.id + '"]');
      if (link) link.parentElement.hidden = !hit;
    });
    $('.empty').hidden = shown > 0;
  }
  filter.addEventListener('input', applyFilter);
  document.addEventListener('keydown', (event) => {
    const typing = /^(INPUT|SELECT|TEXTAREA)$/.test(document.activeElement.tagName);
    if (event.key === '/' && !typing) {
      event.preventDefault();
      filter.focus();
    } else if (event.key === 'Escape' && document.activeElement === filter) {
      filter.value = '';
      applyFilter();
    }
  });

  // "Try it out": builds the command line from the form.
  const plain = /^[A-Za-z0-9_\-.,:\/@%+=]+$/;
  const quote = (value) => plain.test(value)
    ? value
    : '"' + value.replace(/(["\\$`])/g, '\\$1') + '"';

  function build(panel) {
    const useShort = $('.use-short', panel).checked;
    const words = [panel.dataset.path];
    const tail = [];
    const problems = [];
    let gap = null;

    $$('.field', panel).forEach((field) => {
      const data = field.dataset;
      const name = data.name;
      let missing = false;

      if (data.kind === 'argument') {
        const value = $('input', field).value;
        missing = data.required === 'true' && value === '';
        if (value === '') {
          if (missing) {
            words.push('<' + name + '>');
            problems.push('Missing the argument <' + name + '>.');
          } else if (!gap) {
            gap = name;
          }
        } else {
          if (gap) {
            problems.push('[' + gap + '] is empty, so "' + value + '" would be read as [' + gap + '].');
          }
          words.push(quote(value));
        }
      } else if (data.kind === 'flag') {
        const select = $('select', field);
        const state = select ? select.value : ($('input', field).checked ? 'on' : '');
        if (state === 'on') tail.push(useShort && data.short ? '-' + data.short : '--' + name);
        if (state === 'off') tail.push('--no-' + name);
      } else {
        const typed = useShort && data.short ? '-' + data.short : '-' + name;
        const required = data.required === 'true';
        // Typing the default changes nothing, so it is left out, unless the
        // option is required: then it has to be typed anyway.
        const values = $$('.value-row input, .value-row select', field)
          .map((control) => control.value)
          .filter((value) => value !== '' && (required || value !== data.default));
        missing = required && values.length === 0;
        if (missing) {
          tail.push(typed + ' <' + data.value + '>');
          problems.push('Missing the required option -' + name + '.');
        }
        values.forEach((value) => tail.push(typed + ' ' + quote(value)));
      }
      field.classList.toggle('invalid', missing);
    });

    $('.built', panel).textContent = words.concat(tail).join(' ');
    const list = $('.problems', panel);
    list.replaceChildren(...problems.map((text) => {
      const item = document.createElement('li');
      item.textContent = text;
      return item;
    }));
    list.hidden = problems.length === 0;
  }

  function reset(panel) {
    const form = $('.try-form', panel);
    form.reset();
    $$('.value-row + .value-row', form).forEach((row) => row.remove());
    build(panel);
  }

  function addValue(field) {
    const rows = $('.values', field);
    const row = rows.firstElementChild.cloneNode(true);
    const control = $('input, select', row);
    control.removeAttribute('id');
    if (control.tagName === 'SELECT') {
      const blank = Array.from(control.options).findIndex((option) => option.value === '');
      control.selectedIndex = Math.max(blank, 0);
    } else {
      control.value = '';
    }
    const remove = document.createElement('button');
    remove.type = 'button';
    remove.className = 'btn ghost small remove-value';
    remove.setAttribute('aria-label', 'Remove this value');
    remove.textContent = '\u00d7';
    row.appendChild(remove);
    rows.appendChild(row);
    control.focus();
  }

  document.addEventListener('input', (event) => {
    const panel = event.target.closest('.try');
    if (panel) build(panel);
  });
  document.addEventListener('change', (event) => {
    const panel = event.target.closest('.try');
    if (panel) build(panel);
  });
  document.addEventListener('submit', (event) => event.preventDefault());
  document.addEventListener('click', (event) => {
    const target = event.target;
    const copyButton = target.closest('.copy');
    if (copyButton) {
      copy($('code', copyButton.parentElement).textContent, copyButton);
      return;
    }
    const panel = target.closest('.try');
    if (!panel) return;
    if (target.closest('.reset')) {
      reset(panel);
    } else if (target.closest('.add-value')) {
      addValue(target.closest('.field'));
      build(panel);
    } else if (target.closest('.remove-value')) {
      target.closest('.value-row').remove();
      build(panel);
    }
  });

  $$('.try').forEach(build);
  if ($$('details.op').length === 1) $('details.op').open = true;
  openFromHash();
})();
''';
