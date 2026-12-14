local spec = require "jetpack.spec"

describe("jetpack.spec", function()
  it("expands owner/repo shorthand", function()
    local s = spec.normalize("sravioli/beacon.wz", "/r")
    assert.equal("sravioli/beacon.wz", s.id)
    assert.equal("https://github.com/sravioli/beacon.wz", s.url)
    assert.equal("beacon.wz", s.name)
    assert.equal("/r/sravioli__beacon.wz", s.path)
    assert.equal("default", spec.kind(s))
  end)

  it("normalizes GitHub URLs to the same id", function()
    local s = spec.normalize({ url = "https://github.com/sravioli/beacon.wz.git/" }, "/r")
    assert.equal("sravioli/beacon.wz", s.id)
    assert.equal("https://github.com/sravioli/beacon.wz", s.url)
  end)

  it("keys other URLs by the URL without scheme", function()
    local s = spec.normalize({ "file:///src/demo" }, "/r")
    assert.equal("/src/demo", s.id)
    assert.equal("/r/__src__demo", s.path)
  end)

  it("uses dir as the path for local checkouts", function()
    local s = spec.normalize({ "a/b", dir = "~/src/b/" }, "/r")
    assert.is_true(s.local_dir)
    assert.equal("/home/mock/src/b", s.path)
  end)

  it("resolves by commit, tag, version, branch, default", function()
    assert.equal("commit", spec.kind(spec.normalize({ "a/b", commit = "c", tag = "t" }, "/r")))
    assert.equal("tag", spec.kind(spec.normalize({ "a/b", tag = "t", version = "*" }, "/r")))
    assert.equal(
      "version",
      spec.kind(spec.normalize({ "a/b", version = "^1", branch = "x" }, "/r"))
    )
    assert.equal("branch", spec.kind(spec.normalize({ "a/b", branch = "x" }, "/r")))
  end)

  it("rejects bad input", function()
    assert.has_error(function()
      spec.normalize({ "a/b", version = "nope" }, "/r")
    end, 'a/b: invalid version range "nope"')
    assert.has_error(function()
      spec.normalize({ tag = "x" }, "/r")
    end)
    assert.has_error(function()
      spec.normalize({ "a/b", tag = 1 }, "/r")
    end)
    assert.has_error(function()
      spec.list({ "a/b", { url = "https://github.com/a/b" } }, "/r")
    end, "duplicate spec: a/b")
    assert.has_error(function()
      spec.list({ "https://h.test/a__b/c", "https://h.test/a/b__c" }, "/r")
    end, "h.test/a__b/c and h.test/a/b__c would share the clone /r/h.test__a__b__c")
  end)

  it("indexes by id and case-insensitive URL", function()
    local _, by_id, by_url = spec.list({ "Owner/Repo" }, "/r")
    assert.truthy(by_id["Owner/Repo"])
    assert.truthy(by_url[spec.url_key "https://github.com/owner/repo.git"])
  end)

  describe("enabled", function()
    it("drops entries that are false or whose function says no", function()
      local list = spec.list({
        { "a/one", enabled = false },
        {
          "a/two",
          enabled = function()
            return false
          end,
        },
        {
          "a/three",
          enabled = function()
            return true
          end,
        },
        { "a/four", enabled = true },
        "a/five",
      }, "/r")
      local ids = {}
      for _, s in ipairs(list) do
        ids[#ids + 1] = s.id
      end
      assert.same({ "a/three", "a/four", "a/five" }, ids)
    end)

    it("lets two entries for one plugin pick by condition", function()
      local list = spec.list({
        { "a/b", enabled = false, version = "^1" },
        { "a/b", enabled = true, version = "^2" },
      }, "/r")
      assert.equal(1, #list)
      assert.equal("^2", list[1].version)
    end)

    it("rejects other types", function()
      assert.has_error(function()
        spec.list({ { "a/b", enabled = "yes" } }, "/r")
      end)
    end)
  end)

  describe("opts and config", function()
    it("are kept on the spec, and must be a table and a function", function()
      local f = function() end
      local s = spec.normalize({ "a/b", opts = { x = 1 }, config = f }, "/r")
      assert.same({ x = 1 }, s.opts)
      assert.equal(f, s.config)
      assert.has_error(function()
        spec.normalize({ "a/b", opts = "x" }, "/r")
      end)
      assert.has_error(function()
        spec.normalize({ "a/b", config = {} }, "/r")
      end)
    end)

    it("take opts as a function, and reject a bad init, dependencies or dev", function()
      local f = function() end
      assert.equal(f, spec.normalize({ "a/b", opts = f, init = f }, "/r").opts)
      for _, bad in ipairs {
        { "a/b", init = {} },
        { "a/b", dependencies = "x/y" },
        { "a/b", dev = "yes" },
      } do
        assert.has_error(function()
          spec.normalize(bad, "/r")
        end)
      end
    end)
  end)

  describe("dependencies", function()
    local function ids(list)
      local out = {}
      for _, s in ipairs(list) do
        out[#out + 1] = s.id
      end
      return out
    end

    it("come before the plugin that needs them, once", function()
      local list = spec.list({
        { "a/one", dependencies = { "d/shared", { "d/own", dependencies = { "d/deep" } } } },
        { "a/two", dependencies = { "d/shared" } },
      }, "/r")
      assert.same({ "d/shared", "d/deep", "d/own", "a/one", "a/two" }, ids(list))
    end)

    it("use a listed entry, moved up to the first plugin that needs it", function()
      local list, by_id = spec.list({
        { "a/one", dependencies = { { "d/x", tag = "0.1.0" } } },
        { "d/x", tag = "2.0.0" },
      }, "/r")
      assert.same({ "d/x", "a/one" }, ids(list))
      assert.equal("2.0.0", by_id["d/x"].tag)
    end)

    it("survive a cycle, and leave with a disabled plugin", function()
      assert.same(
        { "a/b", "a/a" },
        ids(spec.list({ { "a/a", dependencies = { { "a/b", dependencies = { "a/a" } } } } }, "/r"))
      )
      assert.same(
        {},
        ids(spec.list({ { "a/a", enabled = false, dependencies = { "d/x" } } }, "/r"))
      )
    end)

    it("still reject a plugin listed twice", function()
      assert.has_error(function()
        spec.list({ "a/b", "a/b" }, "/r")
      end)
    end)
  end)

  describe("dev", function()
    local tmp

    before_each(function()
      tmp = os.tmpname()
      os.remove(tmp)
      os.execute(("mkdir -p '%s/chord.wz/plugin'"):format(tmp))
      local f = io.open(tmp .. "/chord.wz/plugin/init.lua", "w")
      f:write "return {}"
      f:close()
    end)

    after_each(function()
      os.execute(("rm -rf '%s'"):format(tmp))
    end)

    it("loads matching plugins from their checkout under dev.path", function()
      local _, by_id = spec.list({ "me/chord.wz", "me/lantern.wz", "other/x" }, "/r", {
        path = tmp,
        patterns = { "me/" },
      })
      assert.equal(tmp .. "/chord.wz", by_id["me/chord.wz"].path)
      assert.is_true(by_id["me/chord.wz"].local_dir)
      -- No checkout: keeps its clone.
      assert.equal("/r/me__lantern.wz", by_id["me/lantern.wz"].path)
      assert.equal("/r/other__x", by_id["other/x"].path)
    end)

    it("follows a spec's dev flag over the patterns", function()
      local dev = { path = tmp, patterns = { "me/" } }
      local _, by_id = spec.list({ { "me/chord.wz", dev = false } }, "/r", dev)
      assert.is_false(by_id["me/chord.wz"].local_dir)
      _, by_id = spec.list({ { "you/chord.wz", dev = true } }, "/r", { path = tmp })
      assert.is_true(by_id["you/chord.wz"].local_dir)
    end)
  end)
end)
