import { defineConfig, type OxfmtConfig } from "oxfmt";
import shared from "ts-standard/oxfmt.json" with { type: "json" };

// The JSON import widens string literals, so assert the type.
export default defineConfig(shared as OxfmtConfig);
