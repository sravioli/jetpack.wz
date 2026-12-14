---@module "jetpack.spec"
---@author sravioli
---@license GNU-GPLv2

---Normalize plugin specs. Pure Lua with no warp: setup runs this before warp
---is loaded, so warp itself can come from its pinned clone.

local wezterm = require "wezterm"

local semver = require "jetpack.semver"

---@class Jetpack.SpecInput
---@field [1]      string?  `owner/repo` (GitHub) or a full git URL.
---@field url?     string   Same as `[1]`.
---@field name?    string   Display name. Defaults to the repository name.
---@field version? string   Semver range over tags (see jetpack.semver).
---@field tag?     string
---@field commit?  string
---@field branch?  string
---@field dir?     string   Local checkout: loaded as-is, never touched by git.
---@field enabled? boolean|fun():boolean  False, or a function that says no, drops the entry.
---@field dependencies? (string|Jetpack.SpecInput)[]  Plugins this one needs: installed, pinned and set up before it.
---@field dev?     boolean  Load from `dev.path`; `false` opts out of `dev.patterns`.
---@field opts?    table|fun(plugin: any): table  For `setup(opts)`, else `apply_to_config`; a function runs late.
---@field init?    fun(plugin: any, opts: table|nil)  Runs in `jetpack.setup` instead of `setup(opts)`.
---@field config?  fun(plugin: any, config: table, opts: table|nil)  Runs in `jetpack.apply_to_config`.

---@class Jetpack.Spec
---@field id        string  Lockfile key: `owner/repo` on GitHub, else the URL without scheme.
---@field url       string  Normalized URL (no trailing `/` or `.git`).
---@field name      string
---@field path      string  Directory the plugin is loaded from.
---@field component string  Module name it is loaded under.
---@field local_dir boolean True for `dir` specs.
---@field version?  string
---@field range?    Jetpack.Range
---@field tag?      string
---@field commit?   string
---@field branch?   string
---@field opts?     table|function
---@field init?     function
---@field config?   function
---@field resolved? { opts: table|nil, apply: boolean|nil }  Set by setup: `opts`, and if `apply_to_config` takes them.

local M = {}

local GITHUB = "^[%w%-%._]+/[%w%-%._]+$"

---Strip a trailing slash and `.git`; compare URLs case-insensitively.
---@param url string
---@return string
function M.normalize_url(url)
  url = tostring(url):gsub("/+$", ""):gsub("%.git$", "")
  return url
end

---@param url string
---@return string
function M.url_key(url)
  return M.normalize_url(url):lower()
end

---@param p string
---@return string
local function expand(p)
  if p:sub(1, 1) == "~" then
    local home = wezterm.home_dir or os.getenv "HOME" or os.getenv "USERPROFILE" or ""
    p = home .. p:sub(2)
  end
  return (p:gsub("\\", "/"):gsub("/+$", ""))
end
M.expand = expand

---@param id string
---@return string
local function dir_name(id)
  return (id:gsub("/", "__"):gsub("[^%w%._%-]", "_"))
end

---@param entry string|Jetpack.SpecInput
---@param root string clone root
---@return Jetpack.Spec
function M.normalize(entry, root)
  if type(entry) == "string" then
    entry = { entry }
  end
  if type(entry) ~= "table" then
    error(("spec must be a string or a table, got %s"):format(type(entry)), 0)
  end
  local source = entry[1] or entry.url
  if type(source) ~= "string" or source == "" then
    error("spec needs `owner/repo` or `url`", 0)
  end
  if entry.opts ~= nil and type(entry.opts) ~= "table" and type(entry.opts) ~= "function" then
    error(("%s: `opts` must be a table or a function"):format(source), 0)
  end
  for _, k in ipairs { "init", "config" } do
    if entry[k] ~= nil and type(entry[k]) ~= "function" then
      error(("%s: `%s` must be a function"):format(source, k), 0)
    end
  end
  if entry.dependencies ~= nil and type(entry.dependencies) ~= "table" then
    error(("%s: `dependencies` must be a list"):format(source), 0)
  end
  if entry.dev ~= nil and type(entry.dev) ~= "boolean" then
    error(("%s: `dev` must be a boolean"):format(source), 0)
  end
  for _, k in ipairs { "name", "version", "tag", "commit", "branch", "dir" } do
    if entry[k] ~= nil and (type(entry[k]) ~= "string" or entry[k] == "") then
      error(("%s: `%s` must be a non-empty string"):format(source, k), 0)
    end
  end

  local url, id
  if source:match(GITHUB) then
    id = source:gsub("%.git$", "")
    url = "https://github.com/" .. id
  else
    url = M.normalize_url(source)
    id = url:match "^https?://github%.com/([^/]+/[^/]+)$" or url:gsub("^%a[%w+.-]*://", "")
  end

  local range
  if entry.version then
    range = semver.range(entry.version)
    if not range then
      error(("%s: invalid version range %q"):format(id, entry.version), 0)
    end
  end

  local local_dir = entry.dir ~= nil
  return {
    id = id,
    url = url,
    name = entry.name or (id:match "[^/]+$" or id),
    path = local_dir and expand(entry.dir) or (root .. "/" .. dir_name(id)),
    component = "jetpack." .. id,
    local_dir = local_dir,
    version = entry.version,
    range = range,
    tag = entry.tag,
    commit = entry.commit,
    branch = entry.branch,
    opts = entry.opts,
    init = entry.init,
    config = entry.config,
  }
end

---Point `s` at its checkout under `dev.path` when `dev` applies and the
---checkout exists; otherwise it keeps its clone.
---@param s Jetpack.Spec
---@param entry string|Jetpack.SpecInput
---@param dev? { path?: string, patterns?: string[] }
local function apply_dev(s, entry, dev)
  if s.local_dir or not (dev and dev.path) then
    return
  end
  local flag = nil
  if type(entry) == "table" then
    flag = entry.dev
  end
  local wanted = flag == true
  if flag == nil then
    for _, pattern in ipairs(dev.patterns or {}) do
      if s.id:find(pattern, 1, true) then
        wanted = true
        break
      end
    end
  end
  if not wanted then
    return
  end
  local path = expand(dev.path) .. "/" .. (s.id:match "[^/]+$" or s.id)
  local f = io.open(path .. "/plugin/init.lua", "r")
  if f then
    f:close()
    s.path, s.local_dir = path, true
  end
end

---Whether an entry takes part: `enabled` is not false, and a function it is
---gives a truthy answer.
---@param entry string|Jetpack.SpecInput
---@return boolean
local function enabled(entry)
  if type(entry) ~= "table" or entry.enabled == nil then
    return true
  end
  local e = entry.enabled
  if type(e) == "function" then
    return e() and true or false
  elseif type(e) ~= "boolean" then
    error(
      ("%s: `enabled` must be a boolean or a function"):format(tostring(entry[1] or entry.url)),
      0
    )
  end
  return e
end

---Normalize a list of specs, rejecting duplicates. Disabled entries are
---dropped first, so two entries for one plugin can pick by `enabled`. Each
---plugin's `dependencies` come before it; a dependency that is also listed
---uses the listed entry, moved up to the first plugin that needs it.
---@param entries (string|Jetpack.SpecInput)[]
---@param root string
---@param dev? { path?: string, patterns?: string[] }
---@return Jetpack.Spec[] list
---@return table<string, Jetpack.Spec> by_id
---@return table<string, Jetpack.Spec> by_url keyed by `url_key`
function M.list(entries, root, dev)
  if type(entries) ~= "table" then
    error("`spec` must be a list", 0)
  end
  local listed, order = {}, {}
  for _, entry in ipairs(entries) do
    if enabled(entry) then
      local s = M.normalize(entry, root)
      if listed[s.id] then
        error(("duplicate spec: %s"):format(s.id), 0)
      end
      apply_dev(s, entry, dev)
      listed[s.id] = { spec = s, entry = entry }
      order[#order + 1] = s.id
    end
  end

  local list, by_id, by_url, visiting, by_path = {}, {}, {}, {}, {}
  local function add(s, entry)
    if by_id[s.id] or visiting[s.id] then
      return
    end
    visiting[s.id] = true
    -- `a__b/c` and `a/b__c` share a clone directory (and `A/b` and `a/b` do on
    -- a case-insensitive disk): refuse, or they would overwrite each other.
    if not s.local_dir then
      local other = by_path[s.path:lower()]
      if other then
        error(("%s and %s would share the clone %s"):format(other, s.id, s.path), 0)
      end
      by_path[s.path:lower()] = s.id
    end
    for _, dep in ipairs(type(entry) == "table" and entry.dependencies or {}) do
      if enabled(dep) then
        local d = M.normalize(dep, root)
        local known = listed[d.id]
        if known then
          add(known.spec, known.entry)
        else
          apply_dev(d, dep, dev)
          add(d, dep)
        end
      end
    end
    list[#list + 1] = s
    by_id[s.id] = s
    by_url[M.url_key(s.url)] = s
  end
  for _, id in ipairs(order) do
    add(listed[id].spec, listed[id].entry)
  end
  return list, by_id, by_url
end

---What a spec resolves against, in priority order.
---@param s Jetpack.Spec
---@return "commit"|"tag"|"version"|"branch"|"default"
function M.kind(s)
  if s.commit then
    return "commit"
  elseif s.tag then
    return "tag"
  elseif s.range then
    return "version"
  elseif s.branch then
    return "branch"
  end
  return "default"
end

return M
