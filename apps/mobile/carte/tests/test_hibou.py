import asyncio,os
from playwright.async_api import async_playwright
async def main():
  async with async_playwright() as p:
    b=await p.chromium.launch();ctx=await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2,has_touch=False)
    pg=await ctx.new_page();errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    stub=open('stub.js').read()
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif u.startswith('file://'): await r.continue_()
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('file://'+os.path.abspath('carte.html'));await pg.wait_for_timeout(1500)
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    await pg.wait_for_timeout(900);await pg.screenshot(path='o1.png')
    await pg.click('#onbNext');await pg.wait_for_timeout(600);await pg.screenshot(path='o2.png')
    await pg.click('#onbSkip');await pg.wait_for_timeout(1500);await pg.evaluate("close()");await pg.wait_for_timeout(400)
    R={}
    R['mot « Signaler » retiré sous le hibou']=await pg.evaluate("getComputedStyle(document.getElementById('bOwl'),'::before').display==='none'")
    await pg.screenshot(path='o3.png')
    bb=await pg.locator('#bOwl').bounding_box();x=bb['x']+bb['width']/2;y=bb['y']+bb['height']/2
    await pg.mouse.move(x,y);await pg.mouse.down();await pg.wait_for_timeout(800)
    R['appui long : le hibou s\'anime']=await pg.evaluate("document.getElementById('bOwl').classList.contains('ecoute')")
    await pg.mouse.up();await pg.wait_for_timeout(700)
    R['appui long : Houhou IA s\'ouvre (pas Signaler)']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')&&!document.getElementById('shRep').classList.contains('on')")
    await pg.screenshot(path='o4.png')
    await pg.evaluate("close()");await pg.wait_for_timeout(400)
    await pg.mouse.click(x,y);await pg.wait_for_timeout(600)
    R['appui court : Signaler, comme avant']=await pg.evaluate("document.getElementById('shRep').classList.contains('on')&&!document.getElementById('shIA').classList.contains('on')")
    for k,v in R.items():print('✅' if v else '❌',k)
    print(f'{sum(R.values())}/{len(R)} · erreurs JS : {errs}')
    await b.close()
asyncio.run(main())
