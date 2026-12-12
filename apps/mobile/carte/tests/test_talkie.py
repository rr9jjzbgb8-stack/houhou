import asyncio,os
from playwright.async_api import async_playwright
FAKE={'ok':"""window.webkitSpeechRecognition=class{start(){window.__srStart=1;this._t=setTimeout(()=>{this.onresult&&this.onresult({results:[[{transcript:'je cherche une pharmacie'}]]})},300)}stop(){setTimeout(()=>this.onend&&this.onend(),50)}abort(){}};window.SpeechRecognition=undefined;""",
 'refus':"""window.webkitSpeechRecognition=class{start(){setTimeout(()=>{this.onerror&&this.onerror({error:'not-allowed'});this.onend&&this.onend()},100)}stop(){}abort(){}};window.SpeechRecognition=undefined;""",
 'absent':"""window.webkitSpeechRecognition=undefined;window.SpeechRecognition=undefined;"""}
async def run(cas):
  async with async_playwright() as p:
    b=await p.chromium.launch();pg=await (await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2)).new_page()
    errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    await pg.add_init_script(FAKE[cas]);stub=open('stub.js').read()
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif 'searchbox' in u: await r.fulfill(json={'features':[{'properties':{'name':'Pharmacie du Coin'},'geometry':{'coordinates':[2.3,48.87]}}]})
      elif u.startswith('file://'): await r.continue_()
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('file://'+os.path.abspath('carte.html'));await pg.wait_for_timeout(1300)
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(2200);await pg.evaluate("close()");await pg.wait_for_timeout(500)
    bb=await pg.locator('#bOwl').bounding_box();x=bb['x']+bb['width']/2;y=bb['y']+bb['height']/2
    await pg.mouse.move(x,y);await pg.mouse.down();await pg.wait_for_timeout(1300)
    bulle=await pg.evaluate("document.getElementById('ptt').textContent");await pg.screenshot(path=f'ptt-{cas}-1.png')
    await pg.mouse.up();await pg.wait_for_timeout(2200);await pg.screenshot(path=f'ptt-{cas}-2.png')
    R={}
    if cas=='ok':
      R['bulle « je t\'écoute » puis texte dicté en direct']='pharmacie' in bulle
      R['relâcher envoie la question à Houhou IA']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')&&[...document.querySelectorAll('#iaMsgs .iam.u')].some(m=>m.textContent.includes('pharmacie'))")
      R['pas de Signaler ouvert']=await pg.evaluate("!document.getElementById('shRep').classList.contains('on')")
    elif cas=='refus':
      R['micro refusé : explication claire + clavier']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')&&document.body.textContent.includes('Réglages › Safari › Micro')")
    else:
      R['pas de dictée : fenêtre IA + clavier']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')&&document.activeElement.id==='iaQ'")
    await pg.evaluate("close()");await pg.wait_for_timeout(400);await pg.mouse.click(x,y);await pg.wait_for_timeout(500)
    R['appui court : Signaler']=await pg.evaluate("document.getElementById('shRep').classList.contains('on')")
    for k,v in R.items():print('✅' if v else '❌',f'[{cas}]',k)
    print(f'[{cas}] {sum(R.values())}/{len(R)} · erreurs JS : {errs}');await b.close()
async def main():
  for c in ('ok','refus','absent'): await run(c)
asyncio.run(main())
