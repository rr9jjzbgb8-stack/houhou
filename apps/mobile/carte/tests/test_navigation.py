import asyncio,os,json
from playwright.async_api import async_playwright
START=[2.2300,48.8700];DEST=[2.3317,48.8720]
def rt(coords,dur,cong=None):
    steps=[{'maneuver':{'type':'depart','instruction':'Pars vers l\'est sur la rue du Mont-Valérien','location':coords[0]},'name':'Rue du Mont-Valérien','distance':800,'duration':120},
           {'maneuver':{'type':'turn','modifier':'left','instruction':'Tourne à gauche sur le boulevard Haussmann','location':coords[1]},'name':'Boulevard Haussmann','distance':5000,'duration':dur-160},
           {'maneuver':{'type':'arrive','instruction':'Tu es arrivé','location':coords[-1]},'name':'','distance':0,'duration':0}]
    leg={'steps':steps}
    if cong: leg['annotation']={'congestion':cong}
    return {'duration':dur,'distance':7600,'geometry':{'type':'LineString','coordinates':coords},'legs':[leg]}
async def main():
  async with async_playwright() as p:
    b=await p.chromium.launch()
    ctx=await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2,geolocation={'longitude':START[0],'latitude':START[1]},permissions=['geolocation'])
    pg=await ctx.new_page()
    errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    await pg.add_init_script("window.__said=[];Object.defineProperty(window,'speechSynthesis',{configurable:true,value:{getVoices:()=>[{lang:'fr-FR',name:'Thomas'}],speak:u=>window.__said.push(u.text),cancel:()=>{}}});window.SpeechSynthesisUtterance=function(t){this.text=t};")
    stub=open('stub.js').read();calls=[]
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif u.startswith('file://'): await r.continue_()
      elif 'directions' in u:
        calls.append(u)
        # trajet 1 rapide qui passe près d'une alerte ; trajet 2 plus long sans alerte
        A=json.loads(await pg.evaluate("JSON.stringify(ALERTS.filter(a=>!CAT[a.cat].pos)[0])"))
        o=[float(x) for x in u.split('/')[-1].split(';')[0].split(',')]
        r1=rt([o,[A['lng'],A['lat']],DEST],1080,['low','heavy'])
        r2=rt([o,[2.29,48.885],DEST],1140,['low','low'])
        await r.fulfill(json={'routes':[r1,r2] if 'alternatives=true' in u else [r2]})
      elif 'geocode' in u:
        await r.fulfill(json={'features':[{'properties':{'name':'Opéra Garnier','place_formatted':'Paris','feature_type':'poi'},'geometry':{'coordinates':DEST}}]})
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('file://'+os.path.abspath('carte.html'))
    await pg.wait_for_timeout(1500)
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(1200);await pg.evaluate("close()")
    R={}
    await pg.fill('#q','Opéra');await pg.press('#q','Enter');await pg.wait_for_timeout(700)
    await pg.click('#results button');await pg.wait_for_timeout(500)
    await pg.click('#goM [data-p="driving-traffic"]');await pg.wait_for_timeout(1500)
    R['départ = vraie position GPS']=bool(calls) and calls[0].split('driving-traffic/')[1].startswith(f"{START[0]},{START[1]}")
    R['2 itinéraires proposés']=await pg.evaluate("document.querySelectorAll('#goR .rtc').length")==2
    R['conseil du hibou (alternative sans alerte)']=await pg.evaluate("!!document.querySelector('#goR .rtc[data-rt=\"1\"] .tg3.k')&&document.querySelector('#goR .adv').textContent.includes('alerte')")
    R['tracé + variantes affichés']=await pg.evaluate("!!map.getSource('hh-route')&&!!map.getLayer('hh-alt')")
    R['bouchons colorés sur le trajet']=await pg.evaluate("!!map.getLayer('hh-cong')")
    await pg.screenshot(path='n1-choix.png')
    await pg.click('#goR [data-rt="0"]');await pg.wait_for_timeout(300)
    R['choisir une autre route']=await pg.evaluate("hhNav.NR.sel===0")
    await pg.click('#goNav');await pg.wait_for_timeout(1500)
    R['tracé visible pendant le guidage']=await pg.evaluate("document.body.classList.contains('navOn')&&!!map.getSource('hh-route')&&!!map.getLayer('hh-route')")
    R['voix au départ']=await pg.evaluate("__said.some(t=>t.startsWith(\"C'est parti\"))")
    await pg.screenshot(path='n2-guidage.png')
    print(await pg.evaluate("JSON.stringify({al:hhNav.N&&hhNav.N.al.length,rec:hhNav.N&&hhNav.N.recalcs,sel:hhNav.NR&&hhNav.NR.sel,r0:hhNav.NR&&hhNav.NR.routes[0]._al.length})"))
    # alerte devant
    await pg.evaluate("(()=>{const a=hhNav.N.al[0];hhNav.onPos([a.lng-0.002,a.lat],null,5)})()");await pg.wait_for_timeout(400)
    R['alerte annoncée sur le trajet']=await pg.evaluate("document.getElementById('navAl').classList.contains('on')&&__said.some(t=>/Signalement|Zone signalée/.test(t))")
    await pg.screenshot(path='n3-alerte.png')
    # conduite
    await pg.evaluate("hhNav.onPos(hhNav.N.r.geometry.coordinates[0],90,12)");await pg.click('#bCam',force=True);await pg.wait_for_timeout(300)
    R['pas de photo en conduisant']=await pg.evaluate("document.body.classList.contains('drive')&&!document.getElementById('cam').classList.contains('on')")
    # hors trajet -> recalcul
    n=len(calls);await pg.evaluate("hhNav.N.lastR=0;hhNav.onPos([2.20,48.84],null,3);hhNav.onPos([2.2001,48.8401],null,3)");await pg.wait_for_timeout(900)
    R['recalcul automatique hors trajet']=len(calls)==n+1 and await pg.evaluate("hhNav.N&&hhNav.N.recalcs===1&&__said.includes('Nouvel itinéraire.')")
    await pg.evaluate("hhNav.N.lastR=Date.now();hhNav.onPos([2.21,48.84],null,3);hhNav.onPos([2.2101,48.8401],null,3)");await pg.wait_for_timeout(500)
    R['pas plus d\'un recalcul / 15 s']=len(calls)==n+1
    # infotrafic
    await pg.click('#navTraf');R['infotrafic activable']=await pg.evaluate("document.getElementById('bTraf').classList.contains('on')")
    await pg.click('#navStop');await pg.wait_for_timeout(500)
    R['arrêt : tracé effacé']=await pg.evaluate("!map.getSource('hh-route')&&!map.getLayer('hh-alt')&&!document.body.classList.contains('navOn')")
    # transports
    await pg.evaluate("showGo({properties:{name:'Opéra Garnier'},geometry:{coordinates:%s}},14)"%json.dumps(DEST));await pg.wait_for_timeout(300)
    await pg.click('#goM [data-p="transit"]');await pg.wait_for_timeout(800)
    R['transports : ouvrir dans Plans']=await pg.evaluate("!!document.querySelector('#goR a[href*=\"maps.apple.com\"][href*=\"dirflg=r\"]')")
    await pg.screenshot(path='n4-transports.png')
    ok=sum(R.values())
    for k,v in R.items():print('✅' if v else '❌',k)
    print(f'{ok}/{len(R)} tests de fonctionnement · erreurs JS : {errs}')
    await b.close()
asyncio.run(main())
