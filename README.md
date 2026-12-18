# FarsiRouter for OpenCode

An [OpenCode](https://opencode.ai) plugin that adds [FarsiRouter](https://farsirouter.ir) as a model provider.
FarsiRouter is an AI API gateway for Persian-speaking users, paid in Toman. The plugin reads the model list from
`https://api.farsirouter.ir/v1/models`, so new FarsiRouter models show up in OpenCode without an update.

Needs OpenCode 2 or newer, the app or the CLI. FarsiRouter maintains this plugin; it is not affiliated with OpenCode.

- Website: [farsirouter.ir](https://farsirouter.ir)
- Guide in Persian: [farsirouter.ir/docs/integrations/opencode](https://farsirouter.ir/docs/integrations/opencode)
- API keys: [farsirouter.ir/keys](https://farsirouter.ir/keys)

## Install

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/install.sh | sh
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/install.ps1 | iex
```

The installer downloads `farsirouter.js` into OpenCode's global
plugins folder, `~/.config/opencode/plugins` (`%USERPROFILE%\.config\opencode\plugins` on Windows), and asks for
your API key. Create a key at [farsirouter.ir/keys](https://farsirouter.ir/keys). Then open OpenCode (restart it if
it is running), run `/models` and pick a FarsiRouter model.

To install by hand, copy `farsirouter.js` into that folder.

## API key

- Given to the installer: the key is checked, and OpenCode saves it in its own key store the next time it starts.
- Skipped: the models still appear in `/models`, but requests fail until there is a key. In OpenCode run `/connect`,
  choose FarsiRouter and paste the key.
- To change the key, run `/connect` again. A key saved with `/connect` is used before `FARSIROUTER_API_KEY` or an
  `apiKey` in `opencode.json`.

## Models

Text models with tool calling, with their context and output limits, prices and cache prices in US dollars per
million tokens. Reasoning levels are variants, for example `farsirouter/openai-gpt-oss-120b#high`, and only the
levels the model accepts are listed. The list refreshes every hour and with `/farsirouter-models`; the last list is
kept, so OpenCode has the models offline.

## Without the plugin (OpenCode 2.6+)

OpenCode 2.6 and newer can read the model list itself. Add this provider to `~/.config/opencode/opencode.json`, then
run `/connect`, choose FarsiRouter and paste your key. The list refreshes every 10 minutes.

```json
{
  "$schema": "https://opencode.ai/config.json",
  "providers": {
    "farsirouter": {
      "name": "FarsiRouter",
      "package": "@opencode/ai/providers/openai-compatible",
      "env": ["FARSIROUTER_API_KEY"],
      "settings": { "baseURL": "https://api.farsirouter.ir/v1" },
      "discovery": { "format": "openrouter", "path": "/v1/cli/opencode" }
    }
  }
}
```

## Remove

Delete `farsirouter.js` from the plugins folder.

## License

MIT
