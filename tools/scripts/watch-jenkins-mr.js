"use strict";

const fs = require("fs");
const path = require("path");
const { clearProxyEnv, gitlabGet, jenkinsGet, parseArgs } = require("./lib/centrofinans-http");

clearProxyEnv();

const PROJECTS = {
  "conf-main": { jenkins: "/job/TB/job/TB/job", gitlab: "1c%2FTB" },
  extensions: { jenkins: "/job/TB/job/TB_ext/job", gitlab: "1c%2FTB_ext" },
  "api-swagger": { jenkins: "/job/TB/job/tb_api/job", gitlab: "1c%2Ftb_api" },
};

function usage() {
  console.error(
    "Usage: node watch-jenkins-mr.js --iid 7624 [--repo conf-main] [--once] [--interval-min 30] [--log-dir DEV-80567/ci]"
  );
}

function qgFromDescription(text) {
  if (!text) return "";
  if (/Quality Gate:\s*OK/i.test(text) || /QG OK/i.test(text)) return "OK";
  if (/Quality Gate:\s*ERROR/i.test(text) || /QG ERROR/i.test(text)) return "ERROR";
  return "";
}

function appendLog(logDir, line) {
  if (!logDir) return;
  fs.mkdirSync(logDir, { recursive: true });
  fs.appendFileSync(path.join(logDir, "jenkins-watch.log"), line + "\n", "utf8");
}

async function readGitlabFallback(repo, iid) {
  const mr = await gitlabGet(
    `/api/v4/projects/${PROJECTS[repo].gitlab}/merge_requests/${iid}`
  );
  const pipe = mr && mr.head_pipeline;
  if (!pipe) return { state: "missing", source: "gitlab" };
  if (["running", "pending", "created"].includes(pipe.status)) {
    return {
      state: "running",
      number: pipe.id,
      url: pipe.web_url,
      qg: "",
      source: "gitlab",
    };
  }
  const result =
    pipe.status === "success"
      ? "SUCCESS"
      : pipe.status === "canceled"
        ? "ABORTED"
        : "FAILURE";
  return {
    state: "done",
    number: pipe.id,
    result,
    url: pipe.web_url,
    qg: "",
    source: "gitlab",
  };
}

async function readBuild(repo, iid) {
  const prefix = PROJECTS[repo].jenkins;
  const res = await jenkinsGet(
    `${prefix}/MR-${iid}/lastBuild/api/json?tree=number,result,building,url,timestamp,description`
  );
  if (res.unavailable) {
    return readGitlabFallback(repo, iid);
  }
  if (res.missing) {
    return { state: "missing", source: "jenkins" };
  }
  const build = res.json || {};
  if (build.building || !build.result) {
    return {
      state: "running",
      number: build.number,
      url: build.url,
      qg: qgFromDescription(build.description || ""),
      source: "jenkins",
    };
  }
  return {
    state: "done",
    number: build.number,
    result: build.result,
    url: build.url,
    qg: qgFromDescription(build.description || ""),
    source: "jenkins",
  };
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

(async () => {
  const args = parseArgs(process.argv.slice(2));
  const iid = String(args.iid || "").replace(/^MR-/, "");
  const repo = String(args.repo || "conf-main");
  if (!/^\d+$/.test(iid) || !PROJECTS[repo]) {
    usage();
    process.exit(1);
  }
  const once = Boolean(args.once);
  const intervalMin = Number(args["interval-min"] || 30);
  const logDir = args["log-dir"] ? path.resolve(String(args["log-dir"])) : "";

  while (true) {
    const snap = await readBuild(repo, iid);
    const stamp = new Date().toISOString();
    if (snap.state === "unavailable") {
      const line = `JENKINS_WATCH_ERROR iid=${iid} reason=${snap.reason}`;
      appendLog(logDir, `${stamp} ${line}`);
      console.log(line);
      process.exit(1);
    }
    if (snap.state === "missing") {
      const line = `JENKINS_WATCH_WAIT iid=${iid} reason=no-build source=${snap.source || "jenkins"}`;
      appendLog(logDir, `${stamp} ${line}`);
      console.log(line);
      if (once) process.exit(3);
    } else if (snap.state === "running") {
      const line = `JENKINS_WATCH_TICK iid=${iid} build=${snap.number || "?"} state=running source=${snap.source || "jenkins"}`;
      appendLog(logDir, `${stamp} ${line}`);
      console.log(line);
      if (once) process.exit(3);
    } else {
      const line = `JENKINS_WATCH_DONE iid=${iid} build=${snap.number} result=${snap.result} qg=${
        snap.qg || "unknown"
      } source=${snap.source || "jenkins"} url=${snap.url || ""}`;
      appendLog(logDir, `${stamp} ${line}`);
      if (logDir) {
        fs.writeFileSync(
          path.join(logDir, "jenkins-last.json"),
          JSON.stringify(snap, null, 2),
          "utf8"
        );
      }
      console.log(line);
      process.exit(snap.result === "SUCCESS" && (!snap.qg || snap.qg === "OK") ? 0 : 2);
    }
    await sleep(Math.max(1, intervalMin) * 60 * 1000);
  }
})().catch((err) => {
  console.error(err.message || String(err));
  process.exit(1);
});
