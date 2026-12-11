import { assertEquals } from "jsr:@std/assert@1";
import {
  extractAmounts,
  splitCaptureSegments,
  stripAmounts,
} from "./parser.ts";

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

Deno.test("stripAmounts: kopi 30rb", () => {
  assertEquals(stripAmounts("kopi 30rb"), "kopi");
});

Deno.test("stripAmounts: nominal di tengah kalimat", () => {
  assertEquals(
    stripAmounts("tisu rp30.900 pakai blue by BCA"),
    "tisu pakai blue by BCA",
  );
});

Deno.test("stripAmounts: angka kata", () => {
  assertEquals(stripAmounts("ojol delapan belas ribu"), "ojol");
});

Deno.test("stripAmounts: kata sambung menggantung", () => {
  assertEquals(stripAmounts("jual saham untuk 10000000"), "jual saham");
  assertEquals(stripAmounts("makan siang untuk 25rb"), "makan siang");
});
