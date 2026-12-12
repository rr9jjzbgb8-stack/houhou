import asyncio,os
from playwright.async_api import async_playwright
async def main():
  async with async_playwright() as p:
    b=await p.chromium.launch();ctx=await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2,has_touch=True)
    pg=await ctx.new_page();errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    await pg.add_init_script("Date.prototype.getHours=function(){return 15}")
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
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(2300);await pg.evaluate("close()");await pg.wait_for_timeout(400)
    R={};on="!!document.querySelector('.sheet.on')"
    R['chaque fenêtre a une croix']=await pg.evaluate("[...document.querySelectorAll('.sheet')].every(s=>s.querySelector('.xX,.xAuto'))")
    await pg.evaluate("open('#shPlus')");await pg.wait_for_timeout(600);await pg.screenshot(path='s-plus.png')
    R['prix lisibles le jour (fond blanc)']=await pg.evaluate("getComputedStyle(document.querySelector('#shPlus .plan')).backgroundColor==='rgb(255, 255, 255)'")
    await pg.click('#shPlus .xAuto');await pg.wait_for_timeout(500);R['croix ferme']=not await pg.evaluate(on)
    await pg.evaluate("open('#shMenu')");await pg.wait_for_timeout(600)
    await pg.evaluate("""(()=>{const sh=document.getElementById('shMenu');const r=sh.getBoundingClientRect();const mk=(t,y)=>new TouchEvent(t,{touches:t==='touchend'?[]:[new Touch({identifier:1,target:sh,clientX:200,clientY:y})],changedTouches:[new Touch({identifier:1,target:sh,clientX:200,clientY:y})],bubbles:true});
      sh.dispatchEvent(mk('touchstart',r.top+20));sh.dispatchEvent(mk('touchmove',r.top+200));sh.dispatchEvent(mk('touchend',r.top+200));})()""");await pg.wait_for_timeout(500)
    R['glisser vers le bas ferme']=not await pg.evaluate(on)
    await pg.evaluate("open('#shAnn')");await pg.wait_for_timeout(700);await pg.go_back();await pg.wait_for_timeout(600)
    R['geste « retour » ferme la fenêtre']=not await pg.evaluate(on)
    R['on reste sur la page Houhou']=await pg.evaluate("!!document.getElementById('map')")
    await pg.evaluate("goPage('com')");await pg.wait_for_timeout(700);await pg.screenshot(path='s-page.png')
    R['bouton « Carte » visible sur la page']=await pg.evaluate("getComputedStyle(document.getElementById('pgBack')).display==='flex'")
    await pg.click('#pgBack');await pg.wait_for_timeout(600);R['« Carte » ramène à la carte']=not await pg.evaluate("document.body.classList.contains('pg')")
    await pg.evaluate("goPage('act')");await pg.wait_for_timeout(700);await pg.click('#pgX');await pg.wait_for_timeout(600);R['✕ ramène à la carte']=not await pg.evaluate("document.body.classList.contains('pg')")
    await pg.evaluate("goPage('alr')");await pg.wait_for_timeout(900);await pg.go_back();await pg.wait_for_timeout(700)
    R['geste « retour » quitte la page']=not await pg.evaluate("document.body.classList.contains('pg')")
    await pg.evaluate("goPage('com')");await pg.wait_for_timeout(700)
    await pg.evaluate("""(()=>{const pg=document.getElementById('pgCom');const mk=(t,y)=>new TouchEvent(t,{touches:t==='touchend'?[]:[new Touch({identifier:2,target:pg,clientX:200,clientY:y})],changedTouches:[new Touch({identifier:2,target:pg,clientX:200,clientY:y})],bubbles:true});
      pg.dispatchEvent(mk('touchstart',150));pg.dispatchEvent(mk('touchend',330));})()""");await pg.wait_for_timeout(600)
    R['glisser vers le bas en haut d\'une page = carte']=not await pg.evaluate("document.body.classList.contains('pg')")
    await pg.evaluate("open('#shRep')");await pg.wait_for_timeout(500);await pg.keyboard.press('Escape');await pg.wait_for_timeout(400);R['Échap ferme']=not await pg.evaluate(on)
    for k,v in R.items():print('✅' if v else '❌',k)
    print(f'{sum(R.values())}/{len(R)} · erreurs JS : {errs}');await b.close()
asyncio.run(main())
