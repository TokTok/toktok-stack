#!@minilute@
-- Runs on the build machine and assembles for ARM. filc.nix fills in the paths.
local sarcasm = require("../lib/sarcasm/sarcasm")
local process = require("@lute/process")
local args = { process.args[1], "--arm64", "--as", "@assembler@" }
for i = 2, #process.args do
  table.insert(args, process.args[i])
end
process.exit(sarcasm.main(args))
