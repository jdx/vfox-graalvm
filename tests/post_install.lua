-- Runs PostInstall on a tree whose symlinks lead outside the install directory once the
-- hook moves things, and checks that nothing out there changed.
-- Usage, from the repository root: lua tests/post_install.lua
local tmp = assert(io.popen("mktemp -d"):read("*l"))

local function sh(command)
  local ok = os.execute("cd '" .. tmp .. "' && " .. command)
  assert(ok == true or ok == 0, "command failed: " .. command)
end

local function read(path)
  local file = assert(io.open(tmp .. "/" .. path))
  local content = file:read("*a")
  file:close()
  return content
end

local function write(path, content)
  local file = assert(io.open(tmp .. "/" .. path, "w"))
  file:write(content)
  file:close()
end

package.path = "./lib/?.lua;" .. package.path
package.preload["http"] = function()
  return {}
end
package.preload["json"] = function()
  return {}
end
OS_TYPE, ARCH_TYPE = "linux", "amd64"
RUNTIME = { osType = "linux", archType = "amd64" }
local util = require("util")

-- A normal nested layout is promoted to the install directory
sh("mkdir -p installs/21.0.2/a/Contents/Home/bin && touch installs/21.0.2/a/Contents/Home/bin/java && chmod +x installs/21.0.2/a/Contents/Home/bin/java")
sh("touch installs/21.0.2/README")
util.post_install(tmp .. "/installs/21.0.2")
sh("test -x installs/21.0.2/bin/java")

-- `up` stays inside the install directory where the archive puts it and leads above it
-- once promoted, and `profile` already sits where the archive's file of that name lands
sh("rm -rf installs/21.0.2 && mkdir -p installs/21.0.2/a/Contents/Home/bin && touch installs/21.0.2/a/Contents/Home/bin/java && chmod +x installs/21.0.2/a/Contents/Home/bin/java")
sh("ln -s .. installs/21.0.2/a/Contents/Home/up && ln -s up/sentinel installs/21.0.2/profile")
write("installs/sentinel", "original")
write("installs/21.0.2/a/Contents/Home/profile", "replaced")
util.post_install(tmp .. "/installs/21.0.2")
assert(read("installs/sentinel") == "original", "wrote outside the install directory")
assert(read("installs/21.0.2/profile") == "replaced")

-- A home reached through a link that leads out of the install directory stays where it is
sh("rm -rf installs && mkdir -p installs/21.0.2 installs/other/Home/bin")
sh("touch installs/other/Home/bin/java && chmod +x installs/other/Home/bin/java")
sh("ln -s ../other installs/21.0.2/Contents")
assert(not pcall(util.post_install, tmp .. "/installs/21.0.2"), "a home outside was promoted")
sh("test -x installs/other/Home/bin/java")

os.execute("rm -rf '" .. tmp .. "'")
print("ok")
