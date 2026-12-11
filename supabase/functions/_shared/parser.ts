export type ParsedAmount = {
  value: number;
  start: number;
  end: number;
  raw: string;
};

type Candidate = ParsedAmount;

const slangValues: Record<string, number> = {
  goceng: 5000,
  ceban: 10000,
  gopek: 500,
  seceng: 1000,
  cepek: 100,
};

const digitWords: Record<string, number> = {
  nol: 0,
  satu: 1,
  dua: 2,
  tiga: 3,
  empat: 4,
  lima: 5,
  enam: 6,
  tujuh: 7,
  delapan: 8,
  sembilan: 9,
};

const numberWords = new Set<string>([
  ...Object.keys(digitWords),
  "sepuluh",
  "sebelas",
  "belas",
  "puluh",
  "ratus",
  "seratus",
  "seribu",
  "sejuta",
  "ribu",
  "juta",
]);

const rpPattern = /(?<![\w])rp\.?\s*([0-9][0-9.]*)/gi;
const unitPattern = /(?<![\d.])(\d+(?:[.,]\d+)?)\s*(rb|ribu|k|jt|juta)\b/gi;
const groupedPattern = /(?<![\d.])(\d{1,3}(?:\.\d{3})+)(?![\d.])/g;
const plainPattern = /(?<![\d.])(\d{4,})(?![\d.])/g;
const slangPattern = /(?<![\w])(goceng|ceban|gopek|seceng|cepek)(?![\w])/gi;
const wordPattern = /[a-zA-Z]+/g;

export function extractAmounts(text: string): ParsedAmount[] {
  const candidates: Candidate[] = [];

  for (const match of text.matchAll(rpPattern)) {
    const raw = match[1] ?? "";
    const value = Number.parseInt(raw.replace(/[.,]/g, ""), 10);
    if (Number.isFinite(value)) {
      candidates.push({
        value,
        start: match.index ?? 0,
        end: (match.index ?? 0) + match[0].length,
        raw: match[0],
      });
    }
  }

  for (const match of text.matchAll(unitPattern)) {
    const value = parseUnitNumber(match[1] ?? "", match[2] ?? "");
    if (value !== null) {
      candidates.push({
        value,
        start: match.index ?? 0,
        end: (match.index ?? 0) + match[0].length,
        raw: match[0],
      });
    }
  }

  for (const match of text.matchAll(groupedPattern)) {
    const value = Number.parseInt((match[1] ?? "").replaceAll(".", ""), 10);
    if (Number.isFinite(value)) {
      candidates.push({
        value,
        start: match.index ?? 0,
        end: (match.index ?? 0) + match[0].length,
        raw: match[0],
      });
    }
  }

  for (const match of text.matchAll(plainPattern)) {
    const value = Number.parseInt(match[1] ?? "", 10);
    if (Number.isFinite(value)) {
      candidates.push({
        value,
        start: match.index ?? 0,
        end: (match.index ?? 0) + match[0].length,
        raw: match[0],
      });
    }
  }

  for (const match of text.matchAll(slangPattern)) {
    const value = slangValues[(match[1] ?? "").toLowerCase()];
    if (value !== undefined) {
      candidates.push({
        value,
        start: match.index ?? 0,
        end: (match.index ?? 0) + match[0].length,
        raw: match[0],
      });
    }
  }

  candidates.push(...numberWordCandidates(text));
  candidates.sort((a, b) => a.start - b.start);

  const accepted: ParsedAmount[] = [];
  let lastEnd = -1;
  for (const candidate of candidates) {
    if (candidate.start < lastEnd) continue;
    if (candidate.value <= 0 || candidate.value >= 100_000_000_000) continue;
    if (isNegativeAt(text, candidate.start)) continue;
    accepted.push(candidate);
    lastEnd = candidate.end;
  }

  return accepted;
}

function isNegativeAt(text: string, start: number): boolean {
  let index = start - 1;
  while (index >= 0 && text[index] === " ") index--;
  return index >= 0 && text[index] === "-";
}

function parseUnitNumber(raw: string, unit: string): number | null {
  const normalizedUnit = unit.toLowerCase();
  const multiplier = normalizedUnit === "rb" ||
      normalizedUnit === "ribu" ||
      normalizedUnit === "k"
    ? 1000
    : normalizedUnit === "jt" || normalizedUnit === "juta"
    ? 1_000_000
    : null;
  if (multiplier === null) return null;

  let number: number;
  const separatorIndex = raw.search(/[.,]/);
  if (separatorIndex >= 0) {
    const fraction = raw.slice(separatorIndex + 1);
    if (fraction.length === 3 && !raw.slice(0, separatorIndex).match(/[.,]/)) {
      number = Number.parseFloat(raw.replace(/[.,]/g, ""));
    } else {
      number = Number.parseFloat(raw.replaceAll(",", "."));
    }
  } else {
    number = Number.parseFloat(raw);
  }

  return Math.round(number * multiplier);
}

function* numberWordCandidates(text: string): Generator<Candidate> {
  const tokens = [...text.matchAll(wordPattern)].map((match) => ({
    word: (match[0] ?? "").toLowerCase(),
    start: match.index ?? 0,
    end: (match.index ?? 0) + match[0].length,
  }));

  let index = 0;
  while (index < tokens.length) {
    if (!numberWords.has(tokens[index].word)) {
      index++;
      continue;
    }

    let endIndex = index;
    while (endIndex < tokens.length && numberWords.has(tokens[endIndex].word)) {
      endIndex++;
    }

    const words = tokens.slice(index, endIndex).map((token) => token.word);
    const value = parseNumberWords(words);
    if (value > 0) {
      const start = tokens[index].start;
      const end = tokens[endIndex - 1].end;
      yield { value, start, end, raw: text.slice(start, end) };
    }
    index = Math.max(endIndex, index + 1);
  }
}

function parseNumberWords(words: string[]): number {
  let total = 0;
  let current = 0;
  let last = 0;

  for (const word of words) {
    const digit = digitWords[word];
    if (digit !== undefined) {
      current += digit;
      last = digit;
      continue;
    }

    switch (word) {
      case "sepuluh":
        current += 10;
        last = 10;
        break;
      case "sebelas":
        current += 11;
        last = 11;
        break;
      case "belas":
        current += 10;
        last += 10;
        break;
      case "puluh": {
        const base = last === 0 ? 1 : last;
        current = current - last + base * 10;
        last = base * 10;
        break;
      }
      case "ratus": {
        const base = last === 0 ? 1 : last;
        current = current - last + base * 100;
        last = base * 100;
        break;
      }
      case "seratus":
        current += 100;
        last = 100;
        break;
      case "seribu":
        total += (current === 0 ? 1 : current) * 1000;
        current = 0;
        last = 0;
        break;
      case "sejuta":
        total += (current === 0 ? 1 : current) * 1_000_000;
        current = 0;
        last = 0;
        break;
      case "ribu":
        total += (current === 0 ? 1 : current) * 1000;
        current = 0;
        last = 0;
        break;
      case "juta":
        total += (current === 0 ? 1 : current) * 1_000_000;
        current = 0;
        last = 0;
        break;
    }
  }

  return total + current;
}

export function splitCaptureSegments(text: string): string[] {
  const trimmed = text.trim();
  if (trimmed.length === 0) return [];

  const amounts = extractAmounts(trimmed);
  if (amounts.length <= 1) return [trimmed];

  const byDelimiter = trimmed
    .split(/\s*(?:,|\+|&|\bdan\b|\bterus\b|\blalu\b)\s*/i)
    .map((part) => part.trim())
    .filter((part) => part.length > 0);

  if (byDelimiter.length === amounts.length) {
    return byDelimiter.slice(0, 10);
  }

  const segments: string[] = [];
  let start = 0;
  for (const amount of amounts) {
    const segment = trimmed.slice(start, amount.end).trim();
    if (segment.length > 0) segments.push(segment);
    start = amount.end;
  }
  if (start < trimmed.length) {
    const rest = trimmed.slice(start).trim();
    if (rest.length > 0) {
      if (segments.length === 0) {
        segments.push(rest);
      } else {
        segments[segments.length - 1] += ` ${rest}`;
      }
    }
  }

  return segments.slice(0, 10);
}

/** Membersihkan nominal dari catatan, mis. "kopi 30rb" menjadi "kopi". */
export function stripAmounts(text: string): string {
  const amounts = extractAmounts(text);
  let cleaned = text;
  if (amounts.length > 0) {
    let cursor = 0;
    let buffer = "";
    for (const amount of amounts) {
      buffer += text.slice(cursor, amount.start);
      cursor = amount.end;
    }
    buffer += text.slice(cursor);
    cleaned = buffer;
  }
  const tidied = cleaned
    .replace(/\s+/g, " ")
    .replace(/^[\s,.;:+&-]+|[\s,.;:+&-]+$/g, "")
    .trim();
  return trimTrailingFillers(tidied);
}

const TRAILING_FILLERS = [
  "untuk",
  "buat",
  "dengan",
  "pakai",
  "pake",
  "by",
  "via",
  "dari",
  "di",
  "ke",
  "sebesar",
  "senilai",
  "seharga",
];

function trimTrailingFillers(text: string): string {
  let result = text;
  let changed = true;
  while (changed) {
    changed = false;
    const lower = result.toLowerCase();
    for (const filler of TRAILING_FILLERS) {
      if (lower === filler || lower.endsWith(` ${filler}`)) {
        result = result.slice(0, result.length - filler.length).trim();
        changed = true;
        break;
      }
    }
  }
  return result;
}
