// Genera las capturas de pantalla usadas en README.md / README_es.md.
//
// Uso:
//   cd dev_tools && npm install && npm run screenshots
//
// El host de la demo (Render, plan gratuito) puede tardar 30-60s en arrancar
// desde frío, así que usamos timeouts generosos y una carga de "calentamiento"
// antes de empezar a capturar.

const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");

const BASE_URL = "https://rol.varacia.work.gd";
const OUT_DIR = path.join(__dirname, "..", "docs", "screenshots");
const VIEWPORT = { width: 1440, height: 900 };
const COLD_START_TIMEOUT_MS = 60_000;
const NAV_TIMEOUT_MS = 30_000;

const SHOTS = [
  {
    // La ficha completa de personaje (show) requiere sesión iniciada aunque el
    // personaje sea público: en el listado, sin sesión, los nombres no son
    // enlaces (ver app/views/personajes/_personaje.html.erb). Por eso
    // capturamos el listado público de personajes en su lugar.
    name: "personajes-publicos",
    path: "/personajes",
  },
  {
    name: "items-index",
    path: "/items",
  },
  {
    name: "items-search-espada",
    path: "/items",
    action: async (page) => {
      const search = page.locator("#buscador-input");
      await search.waitFor({ state: "visible", timeout: NAV_TIMEOUT_MS });
      await search.fill("espada");
      // Da tiempo al filtrado en cliente (liveSearch.js) a aplicarse.
      await page.waitForTimeout(500);
    },
  },
  {
    name: "clases-index",
    path: "/clases",
  },
  {
    name: "galeria",
    path: "/pictures",
  },
];

async function warmUp(page) {
  console.log(`Calentando ${BASE_URL} (el host puede tardar en arrancar en frío)...`);
  await page.goto(BASE_URL, {
    waitUntil: "domcontentloaded",
    timeout: COLD_START_TIMEOUT_MS,
  });
  await page.waitForLoadState("networkidle", { timeout: COLD_START_TIMEOUT_MS });
}

async function takeShot(page, shot) {
  const url = `${BASE_URL}${shot.path}`;
  console.log(`-> ${shot.name}: ${url}`);
  await page.goto(url, { waitUntil: "domcontentloaded", timeout: NAV_TIMEOUT_MS });
  await page.waitForLoadState("networkidle", { timeout: NAV_TIMEOUT_MS });

  if (shot.action) {
    await shot.action(page);
  }

  const filePath = path.join(OUT_DIR, `${shot.name}.png`);
  await page.screenshot({ path: filePath, fullPage: false });
  console.log(`   guardada en ${filePath}`);
}

async function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  const browser = await chromium.launch();
  // Contexto sin cookies/sesión previas: siempre navegamos sin haber iniciado sesión.
  const context = await browser.newContext({ viewport: VIEWPORT });
  const page = await context.newPage();

  try {
    await warmUp(page);
    for (const shot of SHOTS) {
      await takeShot(page, shot);
    }
  } finally {
    await browser.close();
  }

  console.log("Listo.");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
