import html
import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

LM2 = "http://192.168.120.60"
KIBANA = f"{LM2}:5601"
OUT = Path(sys.argv[1])
CONTROL_TXT = Path(sys.argv[2])

TIME = "_g=(time:(from:now-2h,to:now))"

kibana_pages = [
    ("03_kibana_data_views.png", f"{KIBANA}/app/management/kibana/dataViews"),
    ("04_kibana_saved_search_ssh_failed.png", f"{KIBANA}/app/discover#/view/lm2-ssh-failed-logins?{TIME}"),
    ("05_kibana_discover_logs_all.png", f"{KIBANA}/app/discover#/?{TIME}&_a=(query:(language:kuery,query:''),sort:!(!('@timestamp',desc)))"),
    ("06_kibana_discover_zeiterfassung.png",
     f"{KIBANA}/app/discover#/?{TIME}&_a=(query:(language:kuery,query:'container.name:\"zeiterfassung\"'),sort:!(!('@timestamp',desc)))"),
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

    page.goto(f"{LM2}:9200/")
    page.locator("pre").screenshot(path=OUT / "01_elasticsearch_9200.png")

    page.set_content(pre_page("ELK Kontrolle auf LM2", CONTROL_TXT.read_text()))
    page.locator("body").screenshot(path=OUT / "02_elk_kontrolle.png")

    for name, url in kibana_pages:
        page.goto(url)
        page.wait_for_load_state("networkidle", timeout=120_000)
        page.wait_for_timeout(8_000)
        page.keyboard.press("Escape")
        page.screenshot(path=OUT / name)
        print("saved", name)

    browser.close()
