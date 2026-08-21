--!nolint
--[[
    invictus -- remote loader

        loadstring(game:HttpGet("https://raw.githubusercontent.com/draco877/invictus.ccv1/main/loader.luau"))()

    Pulls the library and the script from GitHub, caches them in the executor's
    workspace, and runs the build. Point Config.Owner and Config.Repo below at your own repository.

    Why this is not a one-liner: invictus.luau does not fetch anything itself --
    it reads invictusUI out of the workspace folder with readfile. So the loader's real
    job is to put those files on disk first, then run the script. Fetching only the
    .luau would give you a script that errors on its first line.

    PRIVATE REPOSITORIES
    --------------------
    raw.githubusercontent.com refuses unauthenticated reads of a private repo, and
    game:HttpGet cannot send headers. So a private repo needs Token below filled in,
    which puts a GitHub credential in plaintext in this file. That is fine while the
    loader only ever lives on your own machine; it is not fine the moment you paste
    the loader anywhere. If you want a link you can hand out, use a secret gist
    instead -- unlisted, unguessable, and readable with no token at all.

    If you do use a token: make it a fine-grained PAT, Read-only, Contents scope,
    limited to this one repository, with an expiry date. That way a leak costs you
    exactly this repo's contents and nothing else on the account.
]]

local Config = {
    Owner  = "draco877",
    Repo   = "invictus.ccv1",
    Branch = "main",

    -- Leave empty for a public repo or a secret gist. See the note above before
    -- filling this in.
    Token  = "",

    Script = "invictus.luau",

    -- Downloaded once and reused. Set getgenv().InvictusUpdate = true before running the
    -- loader to force a fresh pull -- otherwise startup costs no network at all after
    -- the first run, and the script still works with GitHub unreachable.
    Assets = {
        "invictusUI/invictusUI.lua",
        "invictusUI/invictusRender.lua",
        "invictusUI/loader.lua",
        "invictusUI/invictusbackground.png",
        "invictusUI/invictushitmarker.png",
    },
}

local Force = getgenv().InvictusUpdate == true

-- Executors disagree on what the header-capable request function is called. HttpGet is
-- the fallback and cannot authenticate, so a private repo without one of these will
-- fail with a clear message rather than a 404 that looks like a missing file.
local Request = request or http_request
    or (syn and syn.request)
    or (fluxus and fluxus.request)
    or (http and http.request)

local function Fetch(Path)
    if Config.Token ~= "" then
        if not Request then
            return nil, "a token is set but this executor exposes no request function, so private repos cannot be read"
        end

        -- The Contents API rather than raw.githubusercontent: it is the endpoint that
        -- reliably accepts fine-grained tokens, and the raw Accept header makes it
        -- return the file bytes rather than a JSON wrapper.
        local Response = Request({
            Url = string.format("https://api.github.com/repos/%s/%s/contents/%s?ref=%s",
                Config.Owner, Config.Repo, Path, Config.Branch),
            Method = "GET",
            Headers = {
                ["Authorization"] = "Bearer " .. Config.Token,
                ["Accept"] = "application/vnd.github.raw",
                ["User-Agent"] = "invictus-loader",
            },
        })

        if not Response then
            return nil, "no response from the GitHub API"
        end

        local Code = Response.StatusCode or Response.status_code or 0

        if Code == 404 then
            return nil, "404 on " .. Path .. " -- wrong path, branch, or the token cannot see this repo"
        elseif Code == 401 or Code == 403 then
            return nil, "GitHub rejected the token (" .. Code .. ") -- expired, or missing Contents: read"
        elseif Code ~= 200 then
            return nil, "GitHub returned " .. Code .. " for " .. Path
        end

        return Response.Body or Response.body
    end

    local Ok, Body = pcall(game.HttpGet, game, string.format(
        "https://raw.githubusercontent.com/%s/%s/%s/%s",
        Config.Owner, Config.Repo, Config.Branch, Path))

    if not Ok then
        return nil, "could not reach GitHub for " .. Path .. " (" .. tostring(Body) .. ")"
    end

    -- A private repo with no token comes back as GitHub's own 404 page rather than as
    -- an HTTP error, so the body has to be sanity-checked or it gets written to disk
    -- as a Lua file and fails much later with something unhelpful.
    if Body == "404: Not Found" or Body == "" then
        return nil, "404 on " .. Path .. " -- if the repo is private, set Token in the loader"
    end

    return Body
end

-- The PNG is binary, so it is written exactly as received; nothing here parses or
-- re-encodes a body.
local function Ensure(Path)
    if not Force and isfile and isfile(Path) then
        return true
    end

    local Body, Err = Fetch(Path)
    if not Body then
        return false, Err
    end

    local Folder = Path:match("^(.*)/[^/]+$")
    if Folder and makefolder and isfolder and not isfolder(Folder) then
        makefolder(Folder)
    end

    local Ok, WriteErr = pcall(writefile, Path, Body)
    if not Ok then
        return false, "could not write " .. Path .. " (" .. tostring(WriteErr) .. ")"
    end

    return true
end

if Config.Owner == "" or Config.Repo == "" then
    error("invictus loader: set Config.Owner and Config.Repo at the top of this file", 0)
end

for _, Path in ipairs(Config.Assets) do
    local Ok, Err = Ensure(Path)
    if not Ok then
        error("invictus loader: " .. tostring(Err), 0)
    end
end

local Source, Err = Fetch(Config.Script)
if not Source then
    error("invictus loader: " .. tostring(Err), 0)
end

local Chunk, CompileErr = loadstring(Source, "=" .. Config.Script)
if not Chunk then
    error("invictus loader: " .. Config.Script .. " failed to compile -- " .. tostring(CompileErr), 0)
end

return Chunk()
