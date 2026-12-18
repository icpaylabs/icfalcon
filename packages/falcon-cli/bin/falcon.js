#!/usr/bin/env node

const { spawn } = require("child_process")
const fs = require("fs")
const path = require("path")

const args = process.argv.slice(2)

function findFalconYaml(startDir = process.cwd()) {
  let current = startDir
  while (true) {
    const candidate = path.join(current, "falcon.yaml")
    if (fs.existsSync(candidate)) {
      return { config: candidate, root: current }
    }
    const parent = path.dirname(current)
    if (parent === current) {
      break
    }
    current = parent
  }
  return null
}

function resolveProjectFalconBin(projectRoot) {
  const candidates = [
    path.join(projectRoot, "packages", "falcon-cli", "falcon"),
    path.join(projectRoot, "ops", "falcon"),
    path.join(__dirname, "..", "falcon"),
  ]
  return candidates.find((p) => fs.existsSync(p)) || null
}

const project = findFalconYaml()

const isCreateCommand =
  !project ||
  args[0] === "new" ||
  args[0] === "create"

if (isCreateCommand) {
  const scaffolderPath = path.join(__dirname, "..", "..", "create-icfalcon", "bin", "create-icfalcon.js")
  if (fs.existsSync(scaffolderPath)) {
    const scaffoldArgs = args[0] === "new" || args[0] === "create" ? args.slice(1) : args
    const child = spawn(process.execPath, [scaffolderPath, ...scaffoldArgs], { stdio: "inherit" })
    child.on("exit", (code) => process.exit(code || 0))
  } else {
    console.error("IcFalcon: Scaffolder script not found.")
    process.exit(1)
  }
} else {
  const falconBin = resolveProjectFalconBin(project.root)
  if (!falconBin) {
    console.error("IcFalcon: Could not locate falcon CLI executable.")
    process.exit(1)
  }
  const child = spawn(falconBin, args, { stdio: "inherit", cwd: project.root })
  child.on("exit", (code) => process.exit(code || 0))
}
