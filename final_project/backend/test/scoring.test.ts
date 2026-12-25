import assert from "node:assert/strict";
import { test } from "node:test";
import { type Requirements, scoreJob } from "../src/scoring.ts";

const post = (extra: Partial<Requirements> = {}): Requirements => ({
  skills: ["Excel", "Financial reporting", "SAP"],
  minYears: null,
  level: null,
  ...extra,
});

test("an accountant with every skill gets 100", () => {
  const score = scoreJob(post(), { occupation: "same", matched: [0, 1, 2] }, 3);
  assert.equal(score.matchPercentage, 100);
  assert.deepEqual(score.missingSkills, []);
});

test("skills are worth 60 points and the title 40", () => {
  const two = scoreJob(post(), { occupation: "same", matched: [0, 1] }, 3);
  assert.equal(two.matchPercentage, 80);
  assert.deepEqual(two.missingSkills, ["SAP"]);
  assert.equal(scoreJob(post(), { occupation: "related", matched: [] }, 3).matchPercentage, 20);
  assert.equal(scoreJob(post(), { occupation: "different", matched: [] }, 3).matchPercentage, 0);
});

test("every missing year takes 10 points, up to 50", () => {
  const all = { occupation: "same" as const, matched: [0, 1, 2] };
  assert.equal(scoreJob(post({ minYears: 3 }), all, 1).matchPercentage, 80);
  assert.equal(scoreJob(post({ level: "senior" }), all, 1).matchPercentage, 60);
  assert.equal(scoreJob(post({ level: "lead" }), all, 0).matchPercentage, 50);
  assert.equal(scoreJob(post({ level: "senior", minYears: 2 }), all, 2).matchPercentage, 100);
});

test("there is no score without skills to compare", () => {
  const fit = { occupation: "same" as const, matched: [] };
  assert.equal(scoreJob(post({ skills: [] }), fit, 3).matchPercentage, null);
  assert.equal(scoreJob(post(), null, 3).matchPercentage, null);
  assert.equal(scoreJob(null, null, 3).matchPercentage, null);
});

test("positions that do not exist and repeats are ignored", () => {
  const score = scoreJob(post(), { occupation: "same", matched: [0, 0, 9, -1] }, 3);
  assert.equal(score.matchPercentage, 60);
});
