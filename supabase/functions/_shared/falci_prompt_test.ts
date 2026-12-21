import { assert, assertEquals } from "jsr:@std/assert@1";
import { personaSystem } from "./falci_prompt.ts";

const PERSONA = "Fincanının kenarında bir yol var...";

Deno.test("kahve falında persona olduğu gibi gönderilir", () => {
  assertEquals(personaSystem("tr", PERSONA), `PERSONAN:\n${PERSONA}`);
  assertEquals(
    personaSystem("en", PERSONA, "coffee"),
    `YOUR PERSONA:\n${PERSONA}`,
  );
});

Deno.test("tarotta persona kahve imgesinden arındırılır (tr)", () => {
  const out = personaSystem("tr", PERSONA, "tarot");
  assert(out.startsWith(`PERSONAN:\n${PERSONA}`));
  assert(out.includes("BU BİR TAROT FALI"));
  assert(out.includes("kelimesi kelimesine tekrarlama"));
});

Deno.test("tarotta persona kahve imgesinden arındırılır (en)", () => {
  const out = personaSystem("en", PERSONA, "tarot");
  assert(out.startsWith(`YOUR PERSONA:\n${PERSONA}`));
  assert(out.includes("THIS IS A TAROT READING"));
  assert(out.includes("Never mention a cup"));
});
