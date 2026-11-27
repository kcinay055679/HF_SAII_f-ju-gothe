import html
import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

LM2 = "http://192.168.120.60"
KIBANA = f"{LM2}:5601"
GRAFANA = f"{LM2}:3000"
OUT = Path(sys.argv[1])
EVENTS_TXT = Path(sys.argv[2])

FROM_UTC, TO_UTC = "2026-11-27T08:50:00.000Z", "2026-11-27T09:15:00.000Z"
FROM_MS, TO_MS = 1795769400000, 1795770900000
TIME = f"_g=(time:(from:'{FROM_UTC}',to:'{TO_UTC}'))"


def discover(query):
    q = query.replace("'", "!'")
    return f"{KIBANA}/app/discover#/?{TIME}&_a=(query:(language:kuery,query:'{q}'),sort:!(!('@timestamp',desc)))"


kibana_pages = [
    ("03_kibana_saved_search_fehler.png", f"{KIBANA}/app/discover#/view/zeiterfassung-fehler?{TIME}"),
    ("04_kibana_ursache_readonly.png", discover('service.name: "zeiterfassung" and (message: "readonly database" or message: "Permission denied")')),
    ("05_kibana_marker_system.png", discover('message: "tag11-fault"')),
]

grafana_panels = [
    ("01_grafana_fehlerquote.png", 12),
    ("02_grafana_anfragen.png", 11),
]


def pre_page(title, body):
    return (
        "<html><body style='display:inline-block;margin:0;background:#1e1e1e;color:#ddd;font:13px monospace;padding:16px'>"
        f"<h3 style='font-family:sans-serif;color:#fff'>{html.escape(title)}</h3>"
        f"<pre>{html.escape(body)}</pre></body></html>"
    )


with sync_playwright() as p:
    browser = p.chromium.launch()
    ctx = browser.new_context(viewport={"width": 1600, "height": 900}, timezone_id="Europe/Zurich", locale="de-CH")
    page = ctx.new_page()

    page.goto(f"{GRAFANA}/login")
    page.fill("input[name=user]", "admin")
    page.fill("input[name=password]", "saii-demo")
    page.click("button[type=submit]")
    page.wait_for_url(lambda url: "/login" not in url)

    for name, panel in grafana_panels:
        page.set_viewport_size({"width": 1200, "height": 450})
        page.goto(f"{GRAFANA}/d-solo/lm2-kundenmonitoring/x?orgId=1&panelId={panel}"
                  f"&from={FROM_MS}&to={TO_MS}&timezone=Europe%2FZurich")
        page.wait_for_load_state("networkidle", timeout=120_000)
        page.wait_for_timeout(4_000)
        page.screenshot(path=OUT / name)
        print("saved", name)

    page.set_viewport_size({"width": 1600, "height": 900})
    page.set_content(pre_page("Ereignisse auf LM2 (Schweizer Zeit)", EVENTS_TXT.read_text()))
    page.locator("body").screenshot(path=OUT / "06_ereignisse_lm2.png")

    for name, url in kibana_pages:
        page.goto(url)
        page.wait_for_load_state("networkidle", timeout=120_000)
        page.wait_for_timeout(8_000)
        page.keyboard.press("Escape")
        page.screenshot(path=OUT / name)
        print("saved", name)

    browser.close()
