// FarsiRouter for OpenCode. Source: https://github.com/farsirouter-ai/opencode-farsirouter
//
// Adds FarsiRouter as a provider and keeps its model list current. The list is
// read from https://api.farsirouter.ir/v1/models, which needs no key: when
// OpenCode starts, every hour after that, and whenever /farsirouter-models is
// run. The last list is saved, so OpenCode still has the models offline.
//
// The API key is entered once in OpenCode with /connect -> FarsiRouter, or set
// in the FARSIROUTER_API_KEY environment variable. The installer can pass it
// too: see KEY_FILE.

import { Plugin } from "@opencode/plugin"
import { readFile, rm } from "node:fs/promises"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const VERSION = "1.0.0"
const PROVIDER = "farsirouter"
const BASE_URL = "https://api.farsirouter.ir/v1"
const REFRESH_EVERY = 60 * 60 * 1000
// The wallet hold is sized from max_tokens, so long answers are capped here.
const OUTPUT_CAP = 32_000
const DEFAULT_OUTPUT = 16_384
// The installer can leave the key here (plugins/farsirouter-key); the plugin
// hands it to OpenCode's own key store and deletes the file.
const KEY_FILE = join(dirname(fileURLToPath(import.meta.url)), "farsirouter-key")
const INPUTS = { text: "text", image: "image", audio: "audio", video: "video", file: "pdf", pdf: "pdf" }

function dollars(value) {
  const n = Number(value)
  return Number.isFinite(n) && n >= 0 ? n : 0
}

// One catalog row -> one OpenCode model, or undefined when it cannot drive a
// coding agent (not a text model, or no tool calling).
function toModel(m) {
  const features = Array.isArray(m.supported_features) ? m.supported_features : []
  const context = Math.trunc(Number(m.context_length) || 0)
  if (m.category !== "text" || !features.includes("tools") || context <= 0) return undefined
  if (Array.isArray(m.output_modalities) && !m.output_modalities.includes("text")) return undefined

  const input = [...new Set(["text", ...(m.input_modalities ?? []).map((i) => INPUTS[i]).filter(Boolean)])].sort()
  // Only the levels FarsiRouter lists for the model; it takes them as reasoning_effort.
  const efforts = Array.isArray(m.reasoning?.supported_efforts) ? m.reasoning.supported_efforts : []
  const variants = efforts
    .filter((e) => typeof e === "string" && e)
    .map((effort) => ({ id: effort, body: { reasoning_effort: effort } }))
  const price = m.pricing ?? {}

  return {
    id: m.id,
    modelID: m.id,
    providerID: PROVIDER,
    name: m.name || m.id,
    capabilities: { tools: true, input, output: ["text"] },
    variants,
    time: { released: 0 },
    cost: [
      {
        input: dollars(price.input),
        output: dollars(price.output),
        cache: { read: dollars(price.cache_read), write: dollars(price.cache_write) },
      },
    ],
    status: "active",
    enabled: true,
    limit: {
      context,
      output: Math.min(Math.trunc(Number(m.max_output_tokens) || DEFAULT_OUTPUT), OUTPUT_CAP, context),
    },
  }
}

async function fetchModels(timeout = 30_000) {
  const res = await fetch(`${BASE_URL}/models`, {
    headers: { "User-Agent": `opencode-farsirouter/${VERSION}` },
    signal: AbortSignal.timeout(timeout),
  })
  if (!res.ok) throw new Error(`HTTP ${res.status}`)
  const body = await res.json()
  const models = (body.data ?? []).map(toModel).filter(Boolean)
  if (models.length === 0) throw new Error("no usable models in the list")
  return models
}

function describe(result) {
  const lines = [`لیست مدل های فارسی روتر به روز شد: ${result.total} مدل.`]
  if (result.added.length) lines.push(`جدید: ${result.added.join("، ")}`)
  if (result.removed.length) lines.push(`حذف شده: ${result.removed.join("، ")}`)
  if (!result.added.length && !result.removed.length) lines.push("مدلی اضافه یا حذف نشده.")
  return lines.join("\n")
}

export default Plugin.define({
  id: "farsirouter",
  async setup(ctx) {
    // First run: fetch the list before the provider is added, so the models are
    // there when OpenCode opens. After that the saved list is used at startup
    // and the refresh runs in the background.
    let saved = (await ctx.storage.get("models")) ?? []
    const firstRun = !saved.length
    if (firstRun) {
      try {
        saved = await fetchModels(10_000)
        await ctx.storage.set("models", saved)
      } catch (err) {
        console.error(`[farsirouter] could not load the model list: ${err.message}`)
      }
    }
    const source = { models: saved }

    // /connect -> FarsiRouter asks for the key and OpenCode keeps it; the
    // FARSIROUTER_API_KEY environment variable works too.
    await ctx.integration.transform((editor) => {
      if (!editor.get(PROVIDER)) editor.method.update({ integrationID: PROVIDER, method: { type: "key", label: "FarsiRouter API key" } })
      editor.update(PROVIDER, (integration) => {
        integration.name = "FarsiRouter"
      })
      editor.method.update({ integrationID: PROVIDER, method: { type: "env", names: ["FARSIROUTER_API_KEY"] } })
    })

    try {
      const key = (await readFile(KEY_FILE, "utf8")).trim()
      if (key) await ctx.integration.connect.key({ integrationID: PROVIDER, key })
      await rm(KEY_FILE, { force: true })
    } catch (err) {
      if (err?.code !== "ENOENT") console.error(`[farsirouter] could not save the API key: ${err.message}`)
    }

    await ctx.provider.transform((editor) => {
      if (!source.models.length) return
      editor.add({
        info: {
          id: PROVIDER,
          name: "FarsiRouter",
          activation: "enabled",
          integrationID: PROVIDER,
          package: "@opencode/ai/providers/openai-compatible",
          settings: { baseURL: BASE_URL },
        },
        models: source.models,
      })
    })

    const refresh = async () => {
      const models = await fetchModels()
      const before = new Map(source.models.map((m) => [m.id, m.name]))
      const after = new Set(models.map((m) => m.id))
      const result = {
        total: models.length,
        added: models.filter((m) => !before.has(m.id)).map((m) => m.name),
        removed: source.models.filter((m) => !after.has(m.id)).map((m) => m.name),
      }
      if (JSON.stringify(models) !== JSON.stringify(source.models)) {
        source.models = models
        await ctx.storage.set("models", models)
        await ctx.provider.reload()
      }
      return result
    }

    const refreshInBackground = () =>
      void refresh().catch((err) => console.error(`[farsirouter] model list refresh failed: ${err.message}`))

    await ctx.command.transform((editor) => {
      editor.add({
        name: "farsirouter-models",
        description: "Refresh the FarsiRouter model list now",
        execute: async ({ sessionID }) => {
          let text
          try {
            text = describe(await refresh())
          } catch (err) {
            text = `به روزرسانی لیست فارسی روتر انجام نشد: ${err.message}`
          }
          await ctx.session.synthetic({ sessionID, text, description: text.split("\n")[0], resume: false })
        },
      })
    })

    if (!firstRun || !source.models.length) refreshInBackground()
    const timer = setInterval(refreshInBackground, REFRESH_EVERY)
    return () => clearInterval(timer)
  },
})
