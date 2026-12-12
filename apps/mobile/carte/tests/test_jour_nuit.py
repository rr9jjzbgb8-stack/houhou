import asyncio,os,sys
from playwright.async_api import async_playwright
async def main(heure):
  async with async_playwright() as p:
    b=await p.chromium.launch();ctx=await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2,timezone_id='Europe/Paris')
    pg=await ctx.new_page();errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    if heure==22: await pg.add_init_script("Date.prototype.getHours=function(){return 22}")
    elif heure==14: await pg.add_init_script("Date.prototype.getHours=function(){return 14}")
    stub=open('stub.js').read()
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif u.startswith('file://'): await r.continue_()
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('file://'+os.path.abspath('carte.html'));await pg.wait_for_timeout(1300)
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    await pg.wait_for_timeout(900);await pg.screenshot(path=f'j{heure}-onb.png')
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(2200);await pg.evaluate("close()");await pg.wait_for_timeout(400)
    for n,js in [('sig',"open('#shRep');document.querySelector('#cats [data-k=vol]').click()"),('ia',"iaOpen();setTimeout(()=>iaAsk('Que se passe-t-il dans mon quartier ?'),400)"),('rep',"repOpen('com')"),('menu',"open('#shMenu')")]:
      await pg.evaluate("close()");await pg.wait_for_timeout(400);await pg.evaluate(js);await pg.wait_for_timeout(1500);await pg.screenshot(path=f'j{heure}-{n}.png')
    print(heure,'jour' if await pg.evaluate("document.body.classList.contains('jour')") else 'nuit',errs);await b.close()
asyncio.run(main(int(sys.argv[1])))
