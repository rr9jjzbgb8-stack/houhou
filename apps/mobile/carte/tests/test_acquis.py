import sys,os;sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));from acquis import A
import asyncio,os
from playwright.async_api import async_playwright
async def main():
  async with async_playwright() as p:
    b=await p.chromium.launch()
    ctx=None
    pg=await b.new_page(viewport={'width':390,'height':844},device_scale_factor=2)
    errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    stub=open('stub.js').read()
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif u.startswith('file://'): await r.continue_()
      elif 'directions' in u:
        await r.fulfill(json={'routes':[{'duration':1080,'distance':1400,'geometry':{'type':'LineString','coordinates':[[2.35,48.86],[2.332,48.8738],[2.33,48.875]]},'legs':[{'steps':[{'maneuver':{'type':'depart','instruction':'Pars vers le nord','location':[2.35,48.86]},'name':'Rue de Rivoli'},{'maneuver':{'type':'turn','modifier':'left','instruction':'Tourne à gauche sur le boulevard Haussmann','location':[2.332,48.8738]},'name':'Boulevard Haussmann'},{'maneuver':{'type':'arrive','instruction':'Tu es arrivé','location':[2.33,48.875]},'name':''}]}]}]})
      elif 'geocode' in u:
        await r.fulfill(json={'features':[{'properties':{'name':'Opéra Garnier','place_formatted':'Paris','feature_type':'poi'},'geometry':{'coordinates':[2.3317,48.872]}}]})
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('file://'+os.path.abspath('carte.html'))
    await pg.wait_for_timeout(1500)
    avant={}
    for a in A:
      if len(a)>4: avant[a[1]]=await pg.evaluate('()=>{try{return !!('+a[3]+')}catch(e){return false}}')
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(1500)
    ko=0
    for a in A:
      d,f,v,js=a[:4]
      if f in avant: ok=avant[f]
      else:
       try: ok=await pg.evaluate('()=>{try{return !!('+js+')}catch(e){return false}}')
       except Exception as e: ok=False
      if not ok: ko+=1;print('MANQUE',d,'·',f)
    print(f'{len(A)-ko}/{len(A)} acquis présents · erreurs JS : {errs}')
    await b.close()
asyncio.run(main())
