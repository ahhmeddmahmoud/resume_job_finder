export type Occupation = "same" | "related" | "different";
export type Level = "entry" | "mid" | "senior" | "lead";

export interface Requirements {
  skills: string[];
  minYears: number | null;
  level: Level | null;
}

export interface Fit {
  occupation: Occupation;
  /** Positions in Requirements.skills that the candidate has. */
  matched: number[];
}

const TITLE_POINTS = { same: 40, related: 20, different: 0 };
const SKILL_POINTS = 60;
const POINTS_PER_MISSING_YEAR = 10;
const MAX_EXPERIENCE_PENALTY = 50;
const LEVEL_YEARS = { entry: 0, mid: 2, senior: 5, lead: 7 };

/**
 * 40 points for the job title, 60 for the skills that the post asks for, and
 * 10 off for every missing year. The AI reads the post; it never picks the score.
 */
export function scoreJob(requirements: Requirements | null, fit: Fit | null, years: number) {
  // The years written in the post win over its level.
  const requiredYears =
    requirements?.minYears ?? (requirements?.level ? LEVEL_YEARS[requirements.level] : null);
  const missingYears = Math.max(0, (requiredYears ?? 0) - years);
  const skills = requirements?.skills ?? [];
  const experience = {
    requiredExperienceYears: requiredYears,
    missingExperienceYears: missingYears,
  };

  // Without skills to compare, a number would be a guess.
  if (!fit || skills.length === 0) {
    return { matchPercentage: null, matchedSkills: [], missingSkills: [], ...experience };
  }
  const has = new Set(fit.matched);
  const matchedSkills = skills.filter((_, index) => has.has(index));
  const penalty = Math.min(MAX_EXPERIENCE_PENALTY, missingYears * POINTS_PER_MISSING_YEAR);
  const points =
    TITLE_POINTS[fit.occupation] + (matchedSkills.length * SKILL_POINTS) / skills.length;
  return {
    matchPercentage: Math.max(0, Math.round(points) - penalty),
    matchedSkills,
    missingSkills: skills.filter((_, index) => !has.has(index)),
    ...experience,
  };
}
