# FarsiRouter for OpenCode

An [OpenCode](https://opencode.ai) plugin that adds [FarsiRouter](https://farsirouter.ir) as a model provider.
FarsiRouter is an AI API gateway for Persian-speaking users, paid in Toman. The plugin reads the model list from
`https://api.farsirouter.ir/v1/models`, so new FarsiRouter models show up in OpenCode without an update.

Needs OpenCode 2 or newer, the app or the CLI. FarsiRouter maintains this plugin; it is not affiliated with OpenCode.

## Install

macOS and Linux:

```sh
curl -fsSL https://farsirouter.ir/opencode.sh | sh
```

Windows (PowerShell):

```powershell
irm https://farsirouter.ir/opencode.ps1 | iex
```

farsirouter.ir serves the files in this repository. The installer puts `farsirouter.js` into OpenCode's global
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

## Remove

Delete `farsirouter.js` from the plugins folder.

## License

MIT
