#!/usr/bin/env bun
// corpus:article/architecture#the-yo-cli
import { program } from "commander";
import pc from "picocolors";

import gen from "./commands/gen.ts";
import repos from "./commands/repos.ts";
import tree from "./commands/tree.ts";
import open from "./commands/open.ts";
import completions from "./commands/completions.ts";
import media from "./commands/media.ts";
import discord from "./commands/discord.ts";
import noir from "./commands/noir.ts";
import withService from "./commands/with.ts";

program
  .name("yo")
  .description(pc.bold("System management CLI"))
  .version("0.1.0")
  .enablePositionalOptions();

gen(program);
repos(program);
tree(program);
open(program);
completions(program);
media(program);
discord(program);
noir(program);
withService(program);

program.parse();
