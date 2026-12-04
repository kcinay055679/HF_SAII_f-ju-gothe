import os
import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

LM2 = "http://192.168.120.60"
MM, GRAFANA, KIBANA = f"{LM2}:8065", f"{LM2}:3000", f"{LM2}:5601"
OUT = Path(sys.argv[1])
SHOTS = sys.argv[2:]
TIME = os.environ.get("KIBANA_TIME", "_g=(time:(from:now-1h,to:now))")

# the webhook URL must never end up in a picture: replace it wherever it shows up
HIDE_HOOKS = """() => {
  const hidden = '«Webhook-URL verborgen (Secret)»';
  for (const el of document.querySelectorAll('input, textarea')) {
    if (el.value && el.value.includes('/hooks/')) { el.value = hidden; el.style.color = '#c00'; }
  }
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  let n; while ((n = walker.nextNode())) {
    if (n.nodeValue.includes('/hooks/')) n.nodeValue = n.nodeValue.replace(/\\S*\\/hooks\\/\\S*/g, hidden);
  }
  return document.body.innerText.includes('/hooks/') ? 'LEAK' : 'clean';
}"""


def discover(query, columns):
    q = query.replace("'", "!'")
    cols = ",".join(columns)
    return f"{KIBANA}/app/discover#/?{TIME}&_a=(columns:!({cols}),query:(language:kuery,query:'{q}'),sort:!(!('@timestamp',desc)))"


PAGES = {
    "grafana_contact_points": (GRAFANA, "/alerting/notifications"),
    "grafana_contact_point_edit": (GRAFANA, "/alerting/notifications/receivers/{cp}/edit"),
    "grafana_policies": (GRAFANA, "/alerting/routes"),
    "grafana_rules": (GRAFANA, "/alerting/list?view=list&search=namespace:SAII"),
    "grafana_panel": (GRAFANA, "/d-solo/lm2-kundenmonitoring/x?orgId=1&panelId={panel}&from={frm}&to={to}&timezone=Europe%2FZurich"),
    "grafana_rule_errors": (GRAFANA, "/alerting/grafana/zeiterfassung-errors/view"),
    "grafana_rule_down": (GRAFANA, "/alerting/grafana/zeiterfassung-down/view"),
    "grafana_rule_unhealthy": (GRAFANA, "/alerting/grafana/zeiterfassung-unhealthy/view"),
    "grafana_rule_cpu": (GRAFANA, "/alerting/grafana/lm2-high-cpu/view"),
    "kibana_rules": (KIBANA, "/app/rules"),
    "kibana_rule_ssh": (KIBANA, "/app/management/insightsAndAlerting/triggersActions/rule/saii-ssh-failed-logins"),
    "kibana_rule_5xx": (KIBANA, "/app/management/insightsAndAlerting/triggersActions/rule/saii-app-5xx"),
    "kibana_connectors": (KIBANA, "/app/management/insightsAndAlerting/triggersActionsConnectors/connectors"),
    "kibana_connector_edit": (KIBANA, "/app/management/insightsAndAlerting/triggersActionsConnectors/connectors"),
    "kibana_license": (KIBANA, "/app/management/stack/license_management/home"),
    "kibana_discover_ssh": (None, discover('event.action: "ssh-login" and event.outcome: "failure" and source.ip: *', ["host.name", "user.name", "source.ip", "message"])),
    "kibana_discover_5xx": (None, discover('service.name: "zeiterfassung" and http.response.status_code >= 500', ["http.request.method", "url.path", "http.response.status_code"])),
    "kibana_discover_p3_cause": (None, discover('(service.name: "zeiterfassung" and (message: "readonly database" or message: "Permission denied")) or message: "tag12-p3"', ["service.name", "message"])),
    "mm_channel": (MM, "/saii/channels/alerts"),
    "mm_login": (MM, "/login"),
    "mm_console_integrations": (MM, "/admin_console/integrations/integration_management"),
    "mm_incoming_hooks": (MM, "/saii/integrations/incoming_webhooks"),
}


def click_text(text, wait=4000):
    def act(page):
        page.get_by_text(text, exact=True).first.click()
        page.wait_for_timeout(wait)
    return act


def wait_text(text):
    def act(page):
        page.get_by_text(text).first.wait_for(timeout=120_000)
        page.wait_for_timeout(2000)
    return act


ACTIONS = {
    "grafana_rules": click_text("SAII"),
    "kibana_rules": wait_text("LM2 SSH-Fehlversuche"),
    "kibana_connector_edit": lambda page: (wait_text("Mattermost alerts")(page), page.get_by_text("Mattermost alerts").first.click(), page.wait_for_timeout(4000)),
    "history": click_text("History", 6000),
    "bottom": lambda page: (page.evaluate("""() => { for (const el of document.querySelectorAll('.post-list__dynamic, [data-testid="postView"], .post-list-holder-by-time'))
        el.scrollTop = el.scrollHeight; }"""), page.wait_for_timeout(2000)),
    "verlauf": click_text("Verlauf", 6000),
}


def browser_choice(page):
    for _ in range(60):
        if page.locator("#input_loginId").count():
            return
        if page.locator("text=View in Browser").count():
            page.locator("text=View in Browser").first.click()
        page.wait_for_timeout(1000)
    raise SystemExit("Mattermost login form did not show up")


def shoot(page, name, full=False):
    state = page.evaluate(HIDE_HOOKS)
    if state != "clean":
        raise SystemExit(f"webhook URL still visible on {name}, not saved")
    page.screenshot(path=OUT / f"{name}.png", full_page=full)
    print("saved", name)


with sync_playwright() as p:
    browser = p.chromium.launch()
    ctx = browser.new_context(viewport={"width": 1600, "height": 1000}, timezone_id="Europe/Zurich", locale="de-CH")
    page = ctx.new_page()
    logged = set()
    for shot in SHOTS:
        # file name: <nn>_<key>[@<variant>]
        key = shot.split("_", 1)[1].split("@")[0]
        base, path = PAGES[key]
        if base == GRAFANA and "grafana" not in logged:
            page.goto(f"{GRAFANA}/login")
            page.fill("input[name=user]", "admin")
            page.fill("input[name=password]", "saii-demo")
            page.click("button[type=submit]")
            page.wait_for_url(lambda url: "/login" not in url)
            logged.add("grafana")
        if base == MM and key != "mm_login" and "mm" not in logged:
            page.goto(f"{MM}/login")
            browser_choice(page)
            page.fill("#input_loginId", os.environ["MM_USER"])
            page.fill("#input_password-input", os.environ["MM_PASS"])
            page.keyboard.press("Enter")
            page.wait_for_url(lambda url: "/login" not in url, timeout=60_000)
            logged.add("mm")
        page.set_viewport_size({"width": 1600, "height": 1400 if key == "mm_channel" else 1000})
        url = path if base is None else base + path.format(cp="mattermost-alerts", panel=os.environ.get("PANEL", "12"),
                                                         frm=os.environ.get("FROM_MS", ""), to=os.environ.get("TO_MS", ""))
        page.goto(url)
        page.wait_for_load_state("networkidle", timeout=120_000)
        if key == "mm_login":
            browser_choice(page)
            page.fill("#input_loginId", os.environ["MM_USER"])
        page.wait_for_timeout(int(os.environ.get("WAIT_MS", "6000")))
        if key != "kibana_connector_edit":
            for _ in range(2):
                page.keyboard.press("Escape")
        if base == MM:
            for sel in (".announcement-bar__close", "text=No thanks", "text=Nein danke"):
                if page.locator(sel).count():
                    page.locator(sel).first.click()
        for act in [key] + shot.split("@")[1:]:
            if act in ACTIONS:
                ACTIONS[act](page)
        page.wait_for_timeout(500)
        shoot(page, shot.replace("@", "_"))
    browser.close()
