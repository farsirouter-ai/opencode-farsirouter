# FarsiRouter for OpenCode: installer for Windows (MIT License)
# Source: https://github.com/farsirouter-ai/opencode-farsirouter
#
#   irm https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/install.ps1 | iex
#
# Puts one file, farsirouter.js, in OpenCode's global plugins folder
# (%USERPROFILE%\.config\opencode\plugins). The plugin adds FarsiRouter as a
# provider and reads the model list from the FarsiRouter API, so new models
# show up by themselves. Needs OpenCode 2 or newer (app or CLI). Nothing else
# is changed.
#
# The API key, if given, is checked and left next to the plugin; OpenCode moves
# it into its own key store the next time it starts and deletes the file.
# Without a key, connect it in OpenCode: /connect -> FarsiRouter.
#
# Options (environment variables):
#   FARSIROUTER_API_KEY   use this key instead of asking (sk-fr-...)
#   FARSIROUTER_PLUGIN_URL  where to download the plugin (default: this repository)
#   XDG_CONFIG_HOME       config folder     (default %USERPROFILE%\.config)
#
# Remove: delete %USERPROFILE%\.config\opencode\plugins\farsirouter.js

& {
  $ErrorActionPreference = "Stop"
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

  $site = "https://farsirouter.ir"
  $pluginUrl = if ($env:FARSIROUTER_PLUGIN_URL) { $env:FARSIROUTER_PLUGIN_URL } else { "https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/farsirouter.js" }
  $api = if ($env:FARSIROUTER_API_BASE) { $env:FARSIROUTER_API_BASE } else { "https://api.farsirouter.ir/v1" }
  $configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME ".config" }
  $dir = Join-Path (Join-Path $configHome "opencode") "plugins"

  Write-Host "Installing FarsiRouter for OpenCode..."
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  $tmp = Join-Path $dir ".farsirouter.js.download"
  try {
    Invoke-WebRequest -UseBasicParsing -Uri $pluginUrl -OutFile $tmp -TimeoutSec 60
  } catch {
    Remove-Item -Force -ErrorAction SilentlyContinue $tmp
    Write-Host "error: could not download $pluginUrl" -ForegroundColor Red
    return
  }
  if (-not (Select-String -Path $tmp -SimpleMatch 'id: "farsirouter"' -Quiet)) {
    Remove-Item -Force $tmp
    Write-Host "error: the downloaded file is not the FarsiRouter plugin" -ForegroundColor Red
    return
  }
  Move-Item -Force $tmp (Join-Path $dir "farsirouter.js")
  Write-Host "Plugin saved: $(Join-Path $dir 'farsirouter.js')"

  $key = "$env:FARSIROUTER_API_KEY".Trim()
  if (-not $key) {
    try {
      $secure = Read-Host "Paste your FarsiRouter API key (sk-fr-...), or press Enter to skip" -AsSecureString
      $key = ([Net.NetworkCredential]::new("", $secure).Password).Trim()
    } catch { $key = "" }
  }

  if ($key) {
    if (-not $key.StartsWith("sk-fr-")) {
      Write-Host "error: that does not look like a FarsiRouter key (sk-fr-...)" -ForegroundColor Red
      return
    }
    $status = 0
    try {
      $res = Invoke-WebRequest -UseBasicParsing -Uri "$api/cli/kilo" -Headers @{ Authorization = "Bearer $key" } -TimeoutSec 30
      $status = [int]$res.StatusCode
    } catch {
      if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
    }
    if ($status -eq 401 -or $status -eq 403) {
      Write-Host "error: the API key was rejected; create one at $site/keys" -ForegroundColor Red
      return
    }
    if ($status -ne 200) { Write-Host "Could not reach the API to check the key; saving it anyway." }
    [IO.File]::WriteAllText((Join-Path $dir "farsirouter-key"), $key)
    Write-Host "Key saved. OpenCode stores it the next time it starts."
  } else {
    Write-Host "No key yet. In OpenCode run /connect, choose FarsiRouter and paste your key."
    Write-Host "Create a key at $site/keys"
  }

  Write-Host ""
  Write-Host "Done. Open OpenCode (restart it if it is running), run /models and pick a FarsiRouter model." -ForegroundColor Green
}
