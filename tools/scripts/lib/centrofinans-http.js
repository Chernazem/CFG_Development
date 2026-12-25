"use strict";

const { spawnSync } = require("child_process");
const fs = require("fs");
const https = require("https");
const os = require("os");
const path = require("path");

function clearProxyEnv() {
  for (const name of [
    "HTTP_PROXY",
    "HTTPS_PROXY",
    "ALL_PROXY",
    "http_proxy",
    "https_proxy",
    "all_proxy",
  ]) {
    delete process.env[name];
  }
  process.env.NO_PROXY =
    "localhost,127.0.0.1,.centrofinans.ru,centrofinans.ru,jenkins.centrofinans.ru,gitlab.centrofinans.ru";
  process.env.no_proxy = process.env.NO_PROXY;
}

function readDotEnv(filePath) {
  const map = {};
  if (!filePath || !fs.existsSync(filePath)) return map;
  const text = fs.readFileSync(filePath, "utf8");
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith("#")) continue;
    const eq = line.indexOf("=");
    if (eq < 1) continue;
    map[line.slice(0, eq).trim()] = line.slice(eq + 1).trim().replace(/^["']|["']$/g, "");
  }
  return map;
}

function credentialFiles() {
  const home = os.homedir();
  return [
    path.join(home, ".cursor", "tb-pc-credentials.env"),
    path.join(home, ".cursor", "tb-gitlab.env"),
    path.join(home, ".cursor", "tb-worker.env"),
  ];
}

function loadCredentialMap() {
  const map = {};
  for (const file of credentialFiles()) {
    Object.assign(map, readDotEnv(file));
  }
  return map;
}

function gitCredentialFill(host) {
  const fill = spawnSync("git", ["credential", "fill"], {
    input: `protocol=https\nhost=${host}\n\n`,
    encoding: "utf8",
    windowsHide: true,
    env: {
      ...process.env,
      GCM_INTERACTIVE: "never",
      GIT_TERMINAL_PROMPT: "0",
      GCM_MODAL_PROMPT: "false",
    },
  });
  if (fill.status !== 0) {
    return null;
  }
  const parsed = {};
  for (const line of (fill.stdout || "").split(/\r?\n/)) {
    const i = line.indexOf("=");
    if (i > 0) parsed[line.slice(0, i)] = line.slice(i + 1);
  }
  if (!parsed.password) return null;
  return parsed;
}

function gitlabAuth() {
  const map = loadCredentialMap();
  if (process.env.GITLAB_PAT || map.GITLAB_PAT) {
    return {
      mode: "token",
      token: process.env.GITLAB_PAT || map.GITLAB_PAT,
    };
  }
  const filled = gitCredentialFill("gitlab.centrofinans.ru");
  if (filled) {
    return { mode: "token", token: filled.password, username: filled.username };
  }
  throw new Error("GitLab credentials unavailable without interactive prompt");
}

function jenkinsAuth() {
  const map = loadCredentialMap();
  const username =
    process.env.JENKINS_USERNAME || map.JENKINS_USERNAME || "";
  const secret =
    process.env.JENKINS_API_TOKEN ||
    process.env.JENKINS_PASSWORD ||
    map.JENKINS_API_TOKEN ||
    map.JENKINS_PASSWORD ||
    "";
  if (username && secret) {
    return { username, password: secret };
  }
  const filled = gitCredentialFill("jenkins.centrofinans.ru");
  if (filled && filled.username && filled.password) {
    return { username: filled.username, password: filled.password };
  }
  return null;
}

function requestJson({ hostname, pathName, headers }) {
  return new Promise((resolve, reject) => {
    const req = https.request(
      {
        hostname,
        path: pathName,
        method: "GET",
        rejectUnauthorized: false,
        headers: Object.assign({ Accept: "application/json" }, headers || {}),
      },
      (res) => {
        let buf = "";
        res.on("data", (chunk) => {
          buf += chunk;
        });
        res.on("end", () => {
          resolve({ status: res.statusCode, body: buf, headers: res.headers });
        });
      }
    );
    req.on("error", reject);
    req.end();
  });
}

async function gitlabGet(apiPath) {
  const auth = gitlabAuth();
  const headers =
    auth.mode === "token"
      ? { "PRIVATE-TOKEN": auth.token }
      : {};
  const res = await requestJson({
    hostname: "gitlab.centrofinans.ru",
    pathName: apiPath,
    headers,
  });
  if (res.status >= 400) {
    throw new Error(`GitLab HTTP ${res.status} ${apiPath}`);
  }
  return res.body ? JSON.parse(res.body) : null;
}

async function jenkinsGet(apiPath) {
  const auth = jenkinsAuth();
  if (!auth) {
    return { unavailable: true, reason: "jenkins_credentials_unavailable" };
  }
  const res = await requestJson({
    hostname: "jenkins.centrofinans.ru",
    pathName: apiPath,
    headers: {
      Authorization:
        "Basic " + Buffer.from(auth.username + ":" + auth.password).toString("base64"),
    },
  });
  if (res.status === 404) {
    return { missing: true, status: 404 };
  }
  if (res.status >= 400) {
    return { unavailable: true, reason: `jenkins_http_${res.status}` };
  }
  return { status: res.status, json: res.body ? JSON.parse(res.body) : null };
}

function parseArgs(argv) {
  const out = { _: [] };
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (!token.startsWith("--")) {
      out._.push(token);
      continue;
    }
    const key = token.slice(2);
    const next = argv[i + 1];
    if (!next || next.startsWith("--")) {
      out[key] = true;
    } else {
      out[key] = next;
      i += 1;
    }
  }
  return out;
}

module.exports = {
  clearProxyEnv,
  gitlabGet,
  jenkinsGet,
  jenkinsAuth,
  parseArgs,
};
