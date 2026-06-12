import { test } from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const template = await readFile(
  new URL("../worker.js.tftpl", import.meta.url),
  "utf8",
);

// Render the Terraform template the same way templatefile() does for the
// placeholders this template uses.
function render({ links = {}, rootUrl = null, redirectStatus = 301 } = {}) {
  return template
    .replace("${links_json}", JSON.stringify(links))
    .replace("${root_url_json}", JSON.stringify(rootUrl))
    .replace("${redirect_status}", String(redirectStatus));
}

async function loadWorker(options) {
  const source = render(options);
  const module = await import(
    `data:text/javascript,${encodeURIComponent(source)}`
  );
  return module.default;
}

function fetchPath(worker, path) {
  return worker.fetch(new Request(`https://s.example.com${path}`));
}

const LINKS = {
  gh: "https://github.com/ngs",
  "id_rsa.pub": "https://example.com/id_rsa.pub",
  "hello world": "https://example.com/hello",
};

test("known slug redirects with the default 301 status", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/gh");
  assert.equal(response.status, 301);
  assert.equal(response.headers.get("location"), "https://github.com/ngs");
});

test("slug containing dots resolves", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/id_rsa.pub");
  assert.equal(response.status, 301);
  assert.equal(
    response.headers.get("location"),
    "https://example.com/id_rsa.pub",
  );
});

test("configured redirect status is used", async () => {
  const worker = await loadWorker({ links: LINKS, redirectStatus: 308 });
  const response = await fetchPath(worker, "/gh");
  assert.equal(response.status, 308);
});

test("root path redirects to root_url with 302", async () => {
  const worker = await loadWorker({
    links: LINKS,
    rootUrl: "https://example.com/",
  });
  const response = await fetchPath(worker, "/");
  assert.equal(response.status, 302);
  assert.equal(response.headers.get("location"), "https://example.com/");
});

test("root path responds 404 when root_url is null", async () => {
  const worker = await loadWorker({ links: LINKS, rootUrl: null });
  const response = await fetchPath(worker, "/");
  assert.equal(response.status, 404);
});

test("unknown slug responds 404", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/nope");
  assert.equal(response.status, 404);
});

test("prototype property names are not treated as links", async () => {
  const worker = await loadWorker({ links: LINKS });
  for (const path of ["/constructor", "/__proto__", "/hasOwnProperty"]) {
    const response = await fetchPath(worker, path);
    assert.equal(response.status, 404, `${path} must respond 404`);
  }
});

test("trailing slashes are stripped before lookup", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/gh/");
  assert.equal(response.status, 301);
  assert.equal(response.headers.get("location"), "https://github.com/ngs");
});

test("URL-encoded slug is decoded before lookup", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/hello%20world");
  assert.equal(response.status, 301);
  assert.equal(response.headers.get("location"), "https://example.com/hello");
});

test("URL-encoded dot resolves the same slug", async () => {
  const worker = await loadWorker({ links: LINKS });
  const response = await fetchPath(worker, "/id_rsa%2Epub");
  assert.equal(response.status, 301);
  assert.equal(
    response.headers.get("location"),
    "https://example.com/id_rsa.pub",
  );
});
