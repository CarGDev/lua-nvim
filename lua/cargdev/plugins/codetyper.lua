-- ============================================================================
-- CODETYPER.NVIM: AI coding partner (local development version)
-- ============================================================================
-- Chat beside the code, inline /@ ... @/ tags and selection prompts. Every
-- change is shown as a diff and only written after it is accepted. Claude runs
-- through the local `claude auth login` session.
-- ============================================================================
local local_cfg = vim.g.cargdev_local or {}
local use_local = local_cfg.RUN_CODETYPER_LOCAL and (local_cfg.CODE_TYPER_DIR or "") ~= ""

return {
  "CarGDev/codetyper.nvim",
  dir = use_local and local_cfg.CODE_TYPER_DIR or nil,
  name = "codetyper.nvim",
  lazy = false,
  build = "make core",
  keys = {
    { "<leader>ctp", "<cmd>CoderProcess<cr>", desc = "Coder: Process /@ @/ tags in buffer" },
    { "<leader>cta", "<cmd>CoderAutotrigger<cr>", desc = "Coder: Toggle /@ @/ auto-trigger" },
    { "<leader>ctq", "<cmd>Coder queue<cr>", desc = "Coder: Toggle queue window" },
  },
  opts = {
    llm = {
      provider = "claude",
      claude = { auth_mode = "cli", model = "sonnet", ask_model = "haiku" },
      ollama = { host = "http://100.99.194.92:11434", model = "qwen3.8:27b-mtp-q4_K_M" },
    },
    chat = { provider = "claude", model = "sonnet" },
  },
}
