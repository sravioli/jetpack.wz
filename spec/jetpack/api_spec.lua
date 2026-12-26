-- The public surface: setup, require, apply_to_config, and the install that
-- setup runs for missing clones. warp and warden are `dir` specs, so nothing
-- clones from the network.
local wezterm = require "wezterm"

local function sh(cmd)
  local h = io.popen(cmd .. " 2>&1")
  local out = h:read "*a"
  local ok = h:close()
  assert(ok, cmd .. "\n" .. out)
  return (out:gsub("%s+$", ""))
end

local warp_dir = sh "cd ../warp.wz && pwd"
local warden_dir = sh "cd ../warden.wz && pwd"

describe("jetpack.api", function()
  local jetpack, state, tmp, lockfile

  local function logged(fn)
    local out = {}
    for _, c in ipairs(wezterm._calls) do
      if c.fn == fn then
        out[#out + 1] = c.args[1]
      end
    end
    return out
  end

  local function setup(spec, extra)
    local opts = { root = tmp .. "/root", lockfile = lockfile, spec = spec }
    for k, v in pairs(extra or {}) do
      opts[k] = v
    end
    return jetpack.setup(opts)
  end

  local own = {
    { "sravioli/warp.wz", dir = warp_dir },
    { "sravioli/warden.wz", dir = warden_dir },
  }

  local function with_own(...)
    local spec = { ... }
    for _, o in ipairs(own) do
      spec[#spec + 1] = o
    end
    return spec
  end

  before_each(function()
    wezterm._reset()
    wezterm._child = wezterm._real_child
    tmp = sh "mktemp -d"
    lockfile = tmp .. "/jetpack-lock.json"
    for name in pairs(package.loaded) do
      if name:match "^jetpack" then
        package.loaded[name] = nil
      end
    end
    jetpack, state = require "jetpack.api", require "jetpack.state"
  end)

  after_each(function()
    sh(("rm -rf '%s'"):format(tmp))
  end)

  describe("setup", function()
    it("adds warp and warden when the spec lacks them, warp at 1.0.1 or newer", function()
      -- Their clones are missing, so make the install a no-op: another process holds the lock.
      sh(("mkdir -p '%s/root/.jetpack.lock'"):format(tmp))
      sh(("echo %d > '%s/root/.jetpack.lock/since'"):format(os.time(), tmp))
      setup {}
      assert.equal(">=1.0.1", state.by_id["sravioli/warp.wz"].version)
      assert.is_not_nil(state.by_id["sravioli/warden.wz"])
      assert.is_nil(state.by_id["sravioli/warden.wz"].version)
    end)

    it("keeps the spec the user wrote for warp", function()
      setup(with_own())
      assert.equal(warp_dir, state.by_id["sravioli/warp.wz"].path)
      assert.is_nil(state.by_id["sravioli/warp.wz"].version)
    end)

    it("returns the module, and rejects a bad option", function()
      assert.equal(jetpack, setup(with_own()))
      assert.has_error(function()
        jetpack.setup { spec = "nope" }
      end)
    end)
  end)

  describe("install of missing clones", function()
    local function missing_spec()
      return with_own { "file://" .. tmp .. "/none", name = "ghost", version = "*" }
    end

    it("installs nothing and writes nothing while another WezTerm holds the lock", function()
      sh(("mkdir -p '%s/root/.jetpack.lock'"):format(tmp))
      sh(("echo %d > '%s/root/.jetpack.lock/since'"):format(os.time(), tmp))
      local f = io.open(lockfile, "w")
      f:write '{ "version": 1, "plugins": { "keep/me": { "commit": "abc" } } }'
      f:close()
      local before = io.open(lockfile):read "*a"

      setup(missing_spec())

      assert.matches("another WezTerm is already working", table.concat(logged "log_error"))
      assert.equal(before, io.open(lockfile):read "*a")
    end)

    it("waits for the other WezTerm, then uses the clones it installed", function()
      local root = tmp .. "/root"
      sh(("mkdir -p '%s/.jetpack.lock'"):format(root))
      sh(("echo %d > '%s/.jetpack.lock/since'"):format(os.time(), root))
      local naps, path = 0, nil
      wezterm.sleep_ms = function()
        naps = naps + 1
        if naps == 3 then
          path = state.by_id[state.list[1].id].path
          sh(("mkdir -p '%s/plugin' && echo 'return {}' > '%s/plugin/init.lua'"):format(path, path))
          sh(("rm -r '%s/.jetpack.lock'"):format(root))
        end
      end
      setup(missing_spec())
      assert.equal(3, naps)
      assert.same({}, logged "log_error")
      assert.is_truthy(package.path:find(path .. "/plugin/?.lua", 1, true))
      assert.is_nil(io.open(root .. "/.jetpack.lock/since"))
    end)

    it("does not wait when the lock cannot be created", function()
      sh(("touch '%s/root'"):format(tmp))
      local naps = 0
      wezterm.sleep_ms = function()
        naps = naps + 1
      end
      setup(missing_spec())
      assert.equal(0, naps)
      assert.matches("cannot install 1 plugin", table.concat(logged "log_error"))
    end)

    it("does not install, nor overwrite, a corrupt lockfile", function()
      local f = io.open(lockfile, "w")
      f:write "{ broken"
      f:close()
      setup(missing_spec())
      assert.matches("not installing anything", table.concat(logged "log_error"))
      assert.equal("{ broken", io.open(lockfile):read "*a")
      assert.is_nil(io.open(tmp .. "/root/.jetpack.lock"))
    end)

    it("releases the lock after installing, and logs a failed clone", function()
      setup(missing_spec())
      assert.matches("cannot install", table.concat(logged "log_error"))
      assert.is_nil(io.open(tmp .. "/root/.jetpack.lock/since"))
    end)
  end)

  describe("installing several missing clones", function()
    it("clones them together and locks each", function()
      local specs = {}
      for _, n in ipairs { "one", "two", "three" } do
        local src = tmp .. "/src_" .. n
        sh(
          ("git init -q -b main '%s' && mkdir '%s/plugin' && echo 'return { n = %q }' > '%s/plugin/init.lua'"):format(
            src,
            src,
            n,
            src
          )
        )
        sh(
          ("cd '%s' && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm x"):format(
            src
          )
        )
        specs[#specs + 1] = { "file://" .. src, name = n }
      end
      setup(with_own(table.unpack(specs)))
      assert.equal("", table.concat(logged "log_error"))
      for _, n in ipairs { "one", "two", "three" } do
        assert.equal(n, jetpack.require(n).n)
      end
      assert.matches('"version": 1', io.open(lockfile):read "*a")
    end)
  end)

  describe("opts and config", function()
    local function plugin(name, body)
      local dir = tmp .. "/" .. name
      sh(("mkdir -p '%s/plugin'"):format(dir))
      local f = io.open(dir .. "/plugin/init.lua", "w")
      f:write(body)
      f:close()
      return dir
    end

    it("calls apply_to_config with the opts, or the spec's config instead", function()
      local a = plugin("pa", "return { apply_to_config = function(c, o) c.a = o.v end }")
      local b = plugin("pb", "return { apply_to_config = function(c) c.b = 'wrong' end }")
      setup(with_own({ "acme/pa", dir = a, opts = { v = 1 } }, {
        "acme/pb",
        dir = b,
        opts = { v = 2 },
        config = function(p, c, o)
          c.b = (p.apply_to_config and "loaded" or "?") .. o.v
        end,
      }))
      local c = jetpack.apply_to_config {}
      assert.equal(1, c.a)
      assert.equal("loaded2", c.b)
    end)

    it("logs a plugin without apply_to_config and keeps going", function()
      local a = plugin("pc", "return {}")
      local b = plugin("pd", "return { apply_to_config = function(c) c.d = true end }")
      setup(with_own({ "acme/pc", dir = a, opts = {} }, { "acme/pd", dir = b, opts = {} }))
      local c = jetpack.apply_to_config {}
      assert.is_true(c.d)
      assert.matches(
        "acme/pc: has `opts` but neither `setup` nor `apply_to_config`",
        table.concat(logged "log_error")
      )
    end)
  end)

  describe("init and setup", function()
    local function plugin(name, body)
      local dir = tmp .. "/" .. name
      sh(("mkdir -p '%s/plugin'"):format(dir))
      local f = io.open(dir .. "/plugin/init.lua", "w")
      f:write(body)
      f:close()
      return dir
    end

    local SETUP = "local M = {} function M.setup(o) M.got = o end "
      .. "function M.apply_to_config(c, o) c.applied = o or 'none' end return M"

    it("passes opts to setup in jetpack.setup, not to apply_to_config", function()
      local dir = plugin("ps", SETUP)
      setup(with_own { "acme/ps", dir = dir, opts = { v = 1 } })
      local p = jetpack.require "acme/ps"
      assert.same({ v = 1 }, p.got)
      assert.is_nil(jetpack.apply_to_config({}).applied)
    end)

    it("calls an opts function with the plugin, after pinning", function()
      local dir = plugin("pf", SETUP)
      local seen
      setup(with_own {
        "acme/pf",
        dir = dir,
        opts = function(p)
          seen = p
          return { v = 2 }
        end,
      })
      local p = jetpack.require "acme/pf"
      assert.equal(p, seen)
      assert.same({ v = 2 }, p.got)
    end)

    it("runs init instead of setup, and hands config the resolved opts", function()
      local dir = plugin("pi", SETUP)
      local init_opts, config_opts
      setup(with_own {
        "acme/pi",
        dir = dir,
        opts = function()
          return { v = 3 }
        end,
        init = function(_, o)
          init_opts = o
        end,
        config = function(_, _, o)
          config_opts = o
        end,
      })
      assert.is_nil(jetpack.require("acme/pi").got)
      jetpack.apply_to_config {}
      assert.same({ v = 3 }, init_opts)
      assert.equal(init_opts, config_opts)
    end)

    it("logs an init that fails and sets up the rest", function()
      local a = plugin("pe", SETUP)
      local b = plugin("pg", SETUP)
      setup(with_own({
        "acme/pe",
        dir = a,
        init = function()
          error "boom"
        end,
      }, { "acme/pg", dir = b, opts = { ok = true } }))
      assert.same({ ok = true }, jetpack.require("acme/pg").got)
      assert.matches("acme/pe: .*boom", table.concat(logged "log_error"))
    end)

    it("sets up dependencies before the plugin that needs them", function()
      local order = {}
      _G.__jetpack_order = order
      local dep =
        plugin("pdep", "return { setup = function() table.insert(__jetpack_order, 'dep') end }")
      local main =
        plugin("pmain", "return { setup = function() table.insert(__jetpack_order, 'main') end }")
      setup(with_own {
        "acme/pmain",
        dir = main,
        opts = {},
        dependencies = { { "acme/pdep", dir = dep, opts = {} } },
      })
      _G.__jetpack_order = nil
      assert.same({ "dep", "main" }, order)
      assert.is_truthy(state.by_id["acme/pdep"])
    end)
  end)

  describe("timings", function()
    local function doctor_text()
      local lines = {}
      for _, c in ipairs(require("jetpack.ops").doctor()) do
        lines[#lines + 1] = c.text
      end
      return table.concat(lines, "\n")
    end

    local function with_plugin()
      local dir = tmp .. "/slow"
      sh(("mkdir -p '%s/plugin' && echo 'return {}' > '%s/plugin/init.lua'"):format(dir, dir))
      return with_own { "acme/slow", dir = dir }
    end

    it("reports setup and each plugin's load in doctor", function()
      setup(with_plugin())
      jetpack.require "acme/slow"
      local text = doctor_text()
      assert.matches("setup: ", text)
      assert.matches("slow: local[^\n]* loaded in ", text)
    end)

    it("measures nothing when `timings` is off", function()
      setup(with_plugin(), { timings = false })
      jetpack.require "acme/slow"
      assert.same({}, state.timings)
      local text = doctor_text()
      assert.is_nil(text:find("setup: ", 1, true))
      assert.is_nil(text:find("loaded in", 1, true))
    end)
  end)

  describe("require", function()
    it("loads a managed plugin by id, name or URL", function()
      local dir = tmp .. "/demo"
      sh(
        ("mkdir -p '%s/plugin' && echo 'return { ok = true }' > '%s/plugin/init.lua'"):format(
          dir,
          dir
        )
      )
      setup(with_own { "acme/demo", dir = dir })
      local a = jetpack.require "acme/demo"
      assert.is_true(a.ok)
      assert.equal(a, jetpack.require "demo")
      assert.equal(a, jetpack.require "https://github.com/acme/demo")
    end)

    it("errors for a name that is not in the spec", function()
      setup(with_own())
      local ok, err = pcall(jetpack.require, "nobody/nothing")
      assert.is_false(ok)
      assert.matches("not in the spec", err)
    end)
  end)

  describe("apply_to_config", function()
    it("registers the picker key table under the configured name", function()
      setup(with_own(), { picker = { key_table = "my_picker" } })
      local c = jetpack.apply_to_config {}
      assert.is_table(c.key_tables.my_picker)
      assert.is_true(#c.key_tables.my_picker > 0)
    end)

    it("keeps key tables that are already there", function()
      setup(with_own())
      local c = jetpack.apply_to_config { key_tables = { mine = { { key = "a", action = "x" } } } }
      assert.is_table(c.key_tables.mine)
      assert.is_table(c.key_tables.jetpack_picker)
    end)
  end)

  describe("action", function()
    it("builds a key assignment for each view", function()
      for _, name in ipairs { "open", "update", "sync", "check" } do
        assert.is_not_nil(jetpack.action[name]())
      end
    end)
  end)

  it("status and orphans work with nothing installed", function()
    setup(with_own())
    local status = jetpack.status()
    assert.equal(#state.list, #status)
    assert.same({}, jetpack.orphans())
  end)
end)
