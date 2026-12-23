# How to Create a PR in a Turn-Based / Stateless Agent Sandbox

Interactive `gh auth login` blocks waiting for browser approval, so it gets killed at the bash timeout or loses state when a turn ends. Splitting GitHub's OAuth device flow into two stateless HTTP calls avoids running any background process and survives turn boundaries cleanly.

## Prerequisites & Environment Gotchas

- **Do not rely on `/home/user/.config`**: in some sandboxes `/home/user/.config` is a read-only file rather than a directory, causing `gh` and `git`'s credential helper to fail with `open /home/user/.config/gh/config.yml: not a directory`.
- Always pass:
  ```bash
  GH_CONFIG_DIR=/tmp/gh_cfg/gh HOME=/tmp PATH="/tmp/gh_bin:$PATH"
  ```
  (Adjust `PATH` if `gh` is already installed on the system path.)
- Check `gh auth status` first — if `hosts.yml` is already present and valid, skip straight to **Step 3**.

---

## Step 1 (Turn 1): Request a Device Code & Persist It

Request a device code directly from GitHub using `gh`'s public OAuth `client_id` (`178c6fc778ccc68e1d6a`). GitHub holds the pending authorization server-side for ~15 minutes (`expires_in: 899`), so ending the turn does **not** invalidate it.

```bash
mkdir -p /tmp/gh_cfg/gh
python3 - <<'EOF'
import json, urllib.request, urllib.parse

data = urllib.parse.urlencode({
    "client_id": "178c6fc778ccc68e1d6a",
    "scope": "repo read:org",
}).encode()
req = urllib.request.Request(
    "https://github.com/login/device/code",
    data=data,
    headers={"Accept": "application/json"},
)
with urllib.request.urlopen(req, timeout=15) as resp:
    res = json.loads(resp.read().decode())

with open("/tmp/gh_device_state.json", "w") as f:
    json.dump(res, f)

print("USER_CODE:", res["user_code"])
print("VERIFICATION_URI:", res["verification_uri"])
print("EXPIRES_IN:", res["expires_in"])
EOF
```

Show the user `VERIFICATION_URI` (`https://github.com/login/device`) and `USER_CODE`, then end the turn (or ask them to confirm once they have approved access).

---

## Step 2 (Turn 2): Exchange the Device Code & Log Into `gh`

Once the user confirms authorization, read `/tmp/gh_device_state.json`, poll GitHub's token endpoint until `access_token` is returned, and pipe the token to `gh auth login --with-token` via `stdin` so it is never printed or passed on the command line:

```bash
python3 - <<'EOF'
import json, urllib.request, urllib.parse, subprocess, time, sys, shutil

gh_bin = shutil.which("gh") or "/tmp/gh_bin/gh"
with open("/tmp/gh_device_state.json") as f:
    st = json.load(f)

data = urllib.parse.urlencode({
    "client_id": "178c6fc778ccc68e1d6a",
    "device_code": st["device_code"],
    "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
}).encode()

token = None
for _ in range(12):
    req = urllib.request.Request(
        "https://github.com/login/oauth/access_token",
        data=data,
        headers={"Accept": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        res = json.loads(resp.read().decode())
    if "access_token" in res:
        token = res["access_token"]
        break
    err = res.get("error", "")
    if err == "authorization_pending":
        time.sleep(max(2, st.get("interval", 5)))
        continue
    if err == "slow_down":
        time.sleep(10)
        continue
    print("OAUTH_ERROR:", err, res.get("error_description", ""))
    sys.exit(1)

if not token:
    print("TIMEOUT waiting for authorization")
    sys.exit(1)

env = {
    "PATH": "/tmp/gh_bin:/usr/bin:/bin",
    "GH_CONFIG_DIR": "/tmp/gh_cfg/gh",
    "HOME": "/tmp",
}
p = subprocess.run(
    [gh_bin, "auth", "login", "--hostname", "github.com", "--with-token"],
    input=(token + "\n").encode(),
    env=env,
    capture_output=True,
)
if p.returncode != 0:
    print("GH_LOGIN_ERR:", p.stderr.decode())
    sys.exit(1)

print("GH_LOGIN_OK")
EOF
```

---

## Step 3: Push the Branch & Open the PR

Run `git push` using `gh auth git-credential` (overriding any stale global helper that points at a wrong path), then create the PR:

```bash
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
GH_BIN="$(command -v gh || echo /tmp/gh_bin/gh)"

GH_CONFIG_DIR=/tmp/gh_cfg/gh HOME=/tmp PATH="/tmp/gh_bin:$PATH" \
git -c credential.helper= -c credential.helper="!$GH_BIN auth git-credential" \
push -u origin "$BRANCH"

GH_CONFIG_DIR=/tmp/gh_cfg/gh HOME=/tmp PATH="/tmp/gh_bin:$PATH" \
"$GH_BIN" pr create --base main --head "$BRANCH" \
  --title "Short descriptive title" \
  --body "Summary of changes and verification steps."
```

---

## Cleanup & Security Notes

- Delete `/tmp/gh_device_state.json` after login succeeds:
  ```bash
  rm -f /tmp/gh_device_state.json
  ```
- Never echo `token` or `device_code` into stdout, commit messages, or PR descriptions.
- Auth files stored under `/tmp/gh_cfg/gh` are ephemeral and will not persist across fresh sandboxes; if `gh auth status` reports not logged in on a later session, simply repeat Steps 1–2.
