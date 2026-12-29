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
    page.goto((ROOT/"dist/cyclertrace-verify.html").as_uri());page.wait_for_selector("#result",state="visible",timeout=15000)
    def dirty(label):
        assert not page.locator("#result").is_visible(),label
        assert page.locator("#download").is_disabled(),label
        for id in ("summary","verdict","metrics","states","stepRows","findingRows","findingCount","stride"):
            assert page.locator("#"+id).inner_text()=="",(label,id)
        assert page.evaluate("""["voltage","current"].every(id=>{const c=document.getElementById(id);
          return !c.getContext("2d").getImageData(0,0,c.width,c.height).data.some(Boolean)})"""),label
        # Even a synthetic click cannot download the discarded report.
        assert page.evaluate("""()=>{let count=0;const old=URL.createObjectURL;
          URL.createObjectURL=(...a)=>{count++;return old(...a)};
          document.querySelector("#download").dispatchEvent(new MouseEvent("click"));
          URL.createObjectURL=old;return count===0}"""),label
        print("invalidated:",label)
    def pass_now():
        page.locator("[data-example=pass]").click();page.locator("#run").click()
        assert page.locator("#verdict").inner_text()=="通过"
    pass_now()
    page.locator("[data-example=fail]").click();dirty("sample switch")
    page.locator("#run").click();assert page.locator("#verdict").inner_text()=="不通过"
    for label,action in [
        ("protocol text",lambda:page.locator("#protocol").fill("invalid")),
        ("trace text",lambda:page.locator("#trace").fill("invalid")),
        ("format",lambda:page.locator("#format").select_option("bdf")),
        ("completeness",lambda:page.locator("#complete").check()),
        ("protocol file",lambda:page.locator("#pfile").set_input_files(ROOT/"examples/cc_cv_rest.mcv")),
        ("trace file",lambda:page.locator("#tfile").set_input_files(ROOT/"examples/synthetic_fail.csv")),
    ]:
        pass_now();action();dirty(label)
    page.wait_for_function("!document.querySelector('#run').disabled")
    page.locator("#run").click();assert page.locator("#verdict").inner_text()=="不通过"
    pass_now();page.locator("#protocol").fill("bad");page.locator("#run").click();dirty("failed verification")
    assert page.locator("#error").inner_text()
    pass_now()
    page.evaluate("""()=>{window.realText=File.prototype.text;window.releaseReads=[];
        File.prototype.text=function(){return new Promise(r=>releaseReads.push(()=>r("BAD OLD FILE")))} }""")
    page.locator("#tfile").set_input_files(ROOT/"examples/synthetic_fail.csv");dirty("pending read")
    assert page.locator("#run").is_disabled()
    page.locator("[data-example=pass]").click();dirty("switch while reading")
    page.evaluate("releaseReads.shift()()")
    page.wait_for_timeout(100)
    page.locator("#run").click();assert page.locator("#verdict").inner_text()=="通过"
    page.locator("#tfile").set_input_files(ROOT/"examples/synthetic_fail.csv")
    page.locator("#trace").fill("manual text");page.evaluate("releaseReads.shift()()")
    page.wait_for_timeout(100);assert page.locator("#trace").input_value()=="manual text";dirty("edit while reading")
    page.evaluate("()=>{File.prototype.text=()=>Promise.reject(new Error('synthetic read error'))}")
    pass_now();page.locator("#tfile").set_input_files(ROOT/"examples/synthetic_fail.csv")
    page.wait_for_function("document.querySelector('#error').textContent.includes('synthetic read error')")
    dirty("read error");assert page.locator("#trace").input_value()==""
    page.evaluate("()=>{File.prototype.text=realText}")
    pass_now();page.locator("#pfile").set_input_files({"name":"oversize.mcv","mimeType":"text/plain","buffer":b"x"*(256*1024+1)})
    page.wait_for_function("document.querySelector('#error').textContent.includes('文件超出')")
    dirty("oversize file")
    for name,expected in [("pass","通过"),("fail","不通过"),("insufficient","证据不足"),("bdf","通过")]:
        page.locator(f"[data-example={name}]").click();page.locator("#run").click()
        assert page.locator("#verdict").inner_text()==expected
        print(name,expected)
    page.locator("[data-example=delay]").click();page.locator("#run").click()
    assert "late_cutoff" in page.locator("#summary").inner_text()
    page.locator("#summary button").first.click()
    assert page.locator("#trace").evaluate("e=>e.value.slice(e.selectionStart,e.selectionEnd)")=="2,D,-500,2.98,sample"
    pass_now()
    with page.expect_download() as info:page.locator("#download").click()
    d=info.value;assert d.suggested_filename=="cyclertrace-report.json"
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
