"use strict";

const fs = require("fs");
const path = require("path");
const {
  clearProxyEnv,
  gitlabGet,
  jenkinsGet,
  parseArgs,
} = require("./lib/centrofinans-http");

clearProxyEnv();

const PROJECTS = {
  "conf-main": { gitlab: "1c%2FTB", jenkins: "/job/TB/job/TB/job" },
  extensions: { gitlab: "1c%2FTB_ext", jenkins: "/job/TB/job/TB_ext/job" },
  "api-swagger": { gitlab: "1c%2Ftb_api", jenkins: "/job/TB/job/tb_api/job" },
};

function usage() {
  console.error(
    "Usage: node snapshot-project-mrs.js --keys DEV-1,DEV-2 [--repos conf-main,extensions] [--out file.md] [--json file.json]"
  );
}

function keysFrom(value) {
  return String(value || "")
    .split(/[,\s]+/)
    .map((x) => x.trim().toUpperCase())
    .filter((x) => /^DEV-\d+$/.test(x));
}

function isRed(row) {
  if (row.conflicts) return true;
  const jenkins = (row.jenkinsResult || "").toUpperCase();
  if (["FAILURE", "UNSTABLE", "ABORTED"].includes(jenkins)) return true;
  const pipe = (row.pipelineStatus || "").toLowerCase();
  if (["failed", "canceled"].includes(pipe)) return true;
  if ((row.qg || "").toUpperCase() === "ERROR") return true;
  return false;
}

function qgFromDescription(text) {
  if (!text) return "";
  if (/Quality Gate:\s*OK/i.test(text) || /QG OK/i.test(text)) return "OK";
  if (/Quality Gate:\s*ERROR/i.test(text) || /QG ERROR/i.test(text)) return "ERROR";
  return "";
}

async function findMrs(project, key) {
  const byTitle = await gitlabGet(
    `/api/v4/projects/${project.gitlab}/merge_requests?search=${encodeURIComponent(
      key
    )}&in=title&state=opened&per_page=20&order_by=updated_at`
  );
  const byBranch = await gitlabGet(
    `/api/v4/projects/${project.gitlab}/merge_requests?source_branch=${encodeURIComponent(
      key
    )}&state=opened&per_page=20`
  );
  const seen = new Set();
  const found = [];
  for (const mr of [...(byTitle || []), ...(byBranch || [])]) {
    if (seen.has(mr.iid)) continue;
    if (!(mr.title || "").includes(key) && !(mr.source_branch || "").includes(key)) {
      continue;
    }
    seen.add(mr.iid);
    const full = await gitlabGet(
      `/api/v4/projects/${project.gitlab}/merge_requests/${mr.iid}`
    );
    found.push(full || mr);
  }
  return found;
}

async function jenkinsLast(project, iid) {
  const res = await jenkinsGet(
    `${project.jenkins}/MR-${iid}/lastBuild/api/json?tree=number,result,building,url,timestamp,description`
  );
  if (res.unavailable) return { jenkins: "unavailable", qg: "" };
  if (res.missing) return { jenkins: "no-job", qg: "" };
  const build = res.json || {};
  const result = build.building ? "BUILDING" : build.result || "UNKNOWN";
  return {
    jenkins: `${result}${build.number ? " #" + build.number : ""}`,
    jenkinsResult: result,
    jenkinsUrl: build.url || "",
    qg: qgFromDescription(build.description || ""),
  };
}

function markdown(rows, takenAt) {
  const lines = [
    `# Срез MR`,
    ``,
    `Срез: ${takenAt}`,
    `Красных: ${rows.filter((r) => r.red).length} из ${rows.length}`,
    ``,
    `| Ключ | Репо | MR | SHA | Pipeline | Jenkins | QG | Конфликт | Красное |`,
    `|------|------|----|-----|----------|---------|----|----------|---------|`,
  ];
  for (const row of rows) {
    lines.push(
      `| ${row.key} | ${row.repo} | ${row.mr} | ${row.sha} | ${row.pipelineStatus} | ${row.jenkins} | ${row.qg || "—"} | ${
        row.conflicts ? "да" : "нет"
      } | ${row.red ? "да" : "нет"} |`
    );
  }
  lines.push("");
  return lines.join("\n");
}

(async () => {
  const args = parseArgs(process.argv.slice(2));
  const keys = keysFrom(args.keys);
  if (!keys.length) {
    usage();
    process.exit(1);
  }
  const repoIds = String(args.repos || "conf-main,extensions,api-swagger")
    .split(",")
    .map((x) => x.trim())
    .filter((x) => PROJECTS[x]);

  const rows = [];
  for (const key of keys) {
    let found = false;
    for (const repo of repoIds) {
      const project = PROJECTS[repo];
      const mrs = await findMrs(project, key);
      for (const mr of mrs) {
        found = true;
        const jenkins = await jenkinsLast(project, mr.iid);
        const row = {
          key,
          repo,
          iid: mr.iid,
          mr: `!${mr.iid}`,
          title: mr.title,
          sha: mr.sha || "",
          url: mr.web_url,
          conflicts: Boolean(mr.has_conflicts),
          mergeStatus: mr.detailed_merge_status || mr.merge_status || "",
          pipelineStatus: mr.head_pipeline ? mr.head_pipeline.status : "none",
          pipelineUrl: mr.head_pipeline ? mr.head_pipeline.web_url : "",
          jenkins: jenkins.jenkins,
          jenkinsResult: jenkins.jenkinsResult || "",
          jenkinsUrl: jenkins.jenkinsUrl || "",
          qg: jenkins.qg || "",
        };
        row.red = isRed(row);
        rows.push(row);
      }
    }
    if (!found) {
      let last = null;
      for (const repo of repoIds) {
        const project = PROJECTS[repo];
        const closed = await gitlabGet(
          `/api/v4/projects/${project.gitlab}/merge_requests?source_branch=${encodeURIComponent(
            key
          )}&state=all&per_page=5&order_by=updated_at`
        );
        if (closed && closed[0]) {
          last = { repo, mr: closed[0] };
          break;
        }
      }
      rows.push({
        key,
        repo: last ? last.repo : "—",
        mr: last ? `!${last.mr.iid} ${last.mr.state}` : "нет MR",
        sha: last ? last.mr.sha || "" : "",
        pipelineStatus: last ? last.mr.state : "—",
        jenkins: "—",
        qg: "",
        conflicts: false,
        red: false,
      });
    }
  }

  const takenAt = new Date().toISOString();
  const md = markdown(rows, takenAt);
  process.stdout.write(md);
  if (args.out) {
    fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
    fs.writeFileSync(args.out, md, "utf8");
  }
  if (args.json) {
    fs.mkdirSync(path.dirname(path.resolve(args.json)), { recursive: true });
    fs.writeFileSync(args.json, JSON.stringify({ takenAt, rows }, null, 2), "utf8");
  }
  process.exit(rows.some((r) => r.red) ? 2 : 0);
})().catch((err) => {
  console.error(err.message || String(err));
  process.exit(1);
});
