"""Optional local UI check: pip install playwright; supply a recent Chrome path."""
import json,os,pathlib
from playwright.sync_api import sync_playwright
ROOT=pathlib.Path(__file__).resolve().parent.parent
with sync_playwright() as p:
    options={"headless":True}
    if os.environ.get("CHROME_PATH"):options["executable_path"]=os.environ["CHROME_PATH"]
    browser=p.chromium.launch(**options)
    context=browser.new_context(viewport={"width":1280,"height":900},offline=True,accept_downloads=True)
    page=context.new_page(); errors=[];page.on("pageerror",lambda e:errors.append(str(e)))
    page.goto((ROOT/"dist/mooncell-verify.html").as_uri());page.wait_for_selector("#result",state="visible",timeout=15000)
    for name,expected in [("pass","通过"),("fail","不通过"),("insufficient","证据不足"),("bdf","通过")]:
        page.locator(f"[data-example={name}]").click();page.locator("#run").click()
        assert page.locator("#verdict").inner_text()==expected
        print(name,expected)
    with page.expect_download() as info:page.locator("#download").click()
    d=info.value;assert d.suggested_filename=="mooncell-report.json"
    assert json.load(open(d.path()))["verdict"]=="pass"
    print("download JSON verified")
    if os.environ.get("SCREENSHOT_DIR"):
        directory=pathlib.Path(os.environ["SCREENSHOT_DIR"]);directory.mkdir(exist_ok=True,parents=True)
        page.screenshot(path=str(directory/"desktop.png"),full_page=True)
    page.set_viewport_size({"width":390,"height":844});page.reload();page.wait_for_selector("#result",state="visible")
    assert page.locator("#verdict").inner_text()=="通过"
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    if os.environ.get("SCREENSHOT_DIR"):page.screenshot(path=str(directory/"mobile.png"),full_page=True)
    assert not errors,errors
    print("390px mobile viewport: pass; offline mode; no page errors")
    browser.close()
