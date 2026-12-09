import { assertEquals } from "jsr:@std/assert@1";
import { extractAmounts, splitCaptureSegments } from "./parser.ts";

const fixtureUrl = new URL(
  "../../../shared/parser_cases.json",
  import.meta.url,
);
const cases = JSON.parse(await Deno.readTextFile(fixtureUrl)) as Array<{
  input: string;
  amounts: number[];
  segments: number;
}>;

for (const item of cases) {
  Deno.test(`parse: ${item.input}`, () => {
    assertEquals(
      extractAmounts(item.input).map((amount) => amount.value),
      item.amounts,
    );
    assertEquals(splitCaptureSegments(item.input).length, item.segments);
  });
}
