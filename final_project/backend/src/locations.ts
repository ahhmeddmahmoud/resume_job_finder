type Place = { city: string; country: "eg" | "sa" | "ae" };

export const COUNTRY_NAMES = {
  eg: "Egypt",
  sa: "Saudi Arabia",
  ae: "United Arab Emirates",
} as const;

const PLACES: [names: string[], city: string, country: Place["country"]][] = [
  [["مصر", "egypt"], "Egypt", "eg"],
  [["القاهرة", "cairo"], "Cairo", "eg"],
  [["الإسكندرية", "الاسكندرية", "alexandria"], "Alexandria", "eg"],
  [["الجيزة", "giza"], "Giza", "eg"],
  [["المنصورة", "mansoura"], "Mansoura", "eg"],
  [["السعودية", "saudi arabia"], "Saudi Arabia", "sa"],
  [["الرياض", "riyadh"], "Riyadh", "sa"],
  [["جدة", "jeddah"], "Jeddah", "sa"],
  [["مكة", "mecca"], "Mecca", "sa"],
  [["المدينة", "medina"], "Medina", "sa"],
  [["الدمام", "dammam"], "Dammam", "sa"],
  [["الإمارات", "الامارات", "uae", "united arab emirates"], "United Arab Emirates", "ae"],
  [["دبي", "dubai"], "Dubai", "ae"],
  [["أبوظبي", "ابوظبي", "abu dhabi"], "Abu Dhabi", "ae"],
  [["الشارقة", "sharjah"], "Sharjah", "ae"],
];

/** Egypt is the default, as in the app. */
export function resolvePlace(input: string): Place {
  const name = input.trim().toLowerCase();
  if (!name) return { city: "Egypt", country: "eg" };
  const match = PLACES.find(([names]) => names.includes(name));
  return match ? { city: match[1], country: match[2] } : { city: input.trim(), country: "eg" };
}
