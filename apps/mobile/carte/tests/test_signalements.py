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
    await pg.evaluate("map.getCenter=()=>({lng:2.3522,lat:48.8566})")
    # recherche
    await pg.fill('#q','Opéra');await pg.click('#qGo');await pg.wait_for_timeout(700)
    R['🔍 lance la recherche']=await pg.evaluate("document.querySelectorAll('#results button').length>0&&getComputedStyle(document.getElementById('results')).display!=='none'")
    await pg.click('#qX');await pg.wait_for_timeout(200)
    R['✕ efface la recherche']=await pg.evaluate("document.getElementById('q').value===''&&getComputedStyle(document.getElementById('results')).display==='none'")
    # signaler pickpocket avec précision
    n0=await pg.evaluate("ALERTS.length")
    await pg.evaluate("open('#shRep')");await pg.wait_for_timeout(400)
    await pg.click('#cats [data-k=vol]');await pg.wait_for_timeout(300)
    R['confirmation « à ta position »']=await pg.evaluate("document.getElementById('cfmTxt').textContent.includes('à ta position')")
    R['description proposée (pickpocket)']=await pg.evaluate("getComputedStyle(document.getElementById('cfmDesc')).display==='block'")
    R['bulle Oui / Non, champ caché au départ']=await pg.evaluate("document.getElementById('cfmDW').hidden")
    await pg.click('#cfmDesc [data-dq=oui]')
    bad=['un roumain','homme noir','une Noire avec capuche','chinois','femme voilée','des arabes','jeune de 15 ans','typé maghrébin','un musulman','gitane','il s\'appelle Kevin','un black en jogging','06 12 34 56 78']
    good=['veste kaki, sac banane','sweat noir et baskets blanches','doudoune rouge, part vers le métro','casquette grise à l\'envers']
    rb=await pg.evaluate("t=>t.map(x=>hhBad(x))",bad);rg=await pg.evaluate("t=>t.map(x=>hhBad(x))",good)
    print('refusés',dict(zip(bad,rb)));print('acceptés',dict(zip(good,[not x for x in rg])))
    R['origine, nationalité, peau, religion, âge, nom : refusés']=all(rb)
    R['descriptions de vêtements acceptées']=not any(rg)
    await pg.fill('#cfmNote','un roumain');await pg.click('#cfmYes');await pg.wait_for_timeout(400)
    R['envoi bloqué si mot interdit']=await pg.evaluate("ALERTS.length")==n0
    await pg.screenshot(path='s0-desc.png')
    await pg.fill('#cfmNote','Haut noir, doudoune, part vers le métro');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    a=await pg.evaluate("JSON.stringify(ALERTS[ALERTS.length-1])");import json as J;a=J.loads(a)
    R['signalement à MA position (pas au centre de la carte)']=abs(a['lng']-START[0])<1e-6 and abs(a['lat']-START[1])<1e-6
    R['précision enregistrée']='Haut noir' in (a.get('desc') or '') and 'métro' in a.get('desc','')
    R['durée pickpocket = 30 min']=round((a['exp']-a['t0'])/60000)==30
    R['« Mes signalements » visible sur la carte']=await pg.evaluate("document.getElementById('myChip').classList.contains('on')&&document.getElementById('myN').textContent==='1'")
    await pg.screenshot(path='s1-carte.png')
    await pg.click('#myChip');await pg.wait_for_timeout(500);await pg.screenshot(path='s2-mes.png')
    R['liste avec temps restant']=await pg.evaluate("document.querySelector('#mineL .left')&&document.querySelector('#mineL .left').textContent.includes('encore')")
    # fiche
    await pg.evaluate("close();showPin(ALERTS.length-1)");await pg.wait_for_timeout(400);await pg.screenshot(path='s3-fiche.png')
    R['fiche : tenue + disparaît dans + conseil sac']=await pg.evaluate("document.getElementById('pinBody').textContent.includes('Disparaît dans')&&document.getElementById('pinBody').textContent.includes('Haut noir')&&document.getElementById('pinBody').textContent.includes('terrasse')")
    # expiration
    await pg.evaluate("close();ALERTS[ALERTS.length-1].exp=Date.now()-1;hhTick()")
    R['expire seule et part aux archives']=await pg.evaluate("!ALERTS.some(a=>a.mine)&&JSON.parse(localStorage.getItem('hhArch')).length===1&&!document.getElementById('myChip').classList.contains('on')")
    # arrêter
    await pg.evaluate("open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=bouchon]');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    await pg.click('#myChip');await pg.wait_for_timeout(400);await pg.click('#mineL [data-stop]');await pg.wait_for_timeout(600)
    R['arrêter à tout moment']=await pg.evaluate("!ALERTS.some(a=>a.mine)&&JSON.parse(localStorage.getItem('hhArch')).length===2")
    await pg.screenshot(path='s4-archives.png')
    # doublon : signaler au même endroit qu'une alerte existante
    d=J.loads(await pg.evaluate("JSON.stringify(ALERTS.find(a=>a.cat==='foule'))"))
    await ctx.set_geolocation({'longitude':d['lng'],'latitude':d['lat']});await pg.wait_for_timeout(3500)
    n1=await pg.evaluate("ALERTS.length");await pg.evaluate("close();open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=foule]');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    R['déjà signalé : confirmation ajoutée, pas de doublon']=await pg.evaluate("ALERTS.length")==n1 and await pg.evaluate("ALERTS.find(a=>a.cat==='foule').n")==d['n']+1
    await ctx.set_geolocation({'longitude':START[0],'latitude':START[1]});await pg.wait_for_timeout(3500)
    # limite : même type 2 fois en 10 min
    await pg.evaluate("close();open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=marche]');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    await pg.evaluate("stopMine(ALERTS.findIndex(a=>a.mine&&a.cat==='marche'))");n2=await pg.evaluate("ALERTS.length")
    await pg.evaluate("close();open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=marche]');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    R['pas 2 fois le même signalement en 10 min']=await pg.evaluate("ALERTS.length")==n2
    # objet perdu : 3 h, prolongeable une fois
    await pg.evaluate("close();open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=objet]');await pg.click('#cfmYes');await pg.wait_for_timeout(1500)
    await pg.evaluate("close();paintMine();open('#shMine')");await pg.wait_for_timeout(300);await pg.click('#mineL [data-renew]');await pg.wait_for_timeout(300)
    R['objet perdu 3 h, prolongé une seule fois (6 h max)']=await pg.evaluate("(()=>{const a=ALERTS.find(a=>a.mine&&a.cat==='objet');return a&&a.renew===1&&Math.round((a.exp-a.t0)/60000)<=360&&!document.querySelector('#mineL [data-renew]')})()")
    await pg.screenshot(path='s6-objet.png')
    # stats
    await pg.evaluate("close();goPage('alr')");await pg.wait_for_timeout(700)
    R['statistiques du quartier']=await pg.evaluate("!!document.getElementById('stQ')")
    await pg.screenshot(path='s5-stats.png')
    # sans position
    n3=await pg.evaluate('ALERTS.length')
    await ctx.clear_permissions();await pg.evaluate("goPage('map');open('#shRep')");await pg.wait_for_timeout(300);await pg.click('#cats [data-k=accident]');await pg.click('#cfmYes');await pg.wait_for_timeout(2500)
    R['sans position : pas de signalement au hasard']=await pg.evaluate('ALERTS.length')==n3
    ok=sum(1 for v in R.values() if v)
    for k,v in R.items():print('✅' if v else '❌',k)
    print(f'{ok}/{len(R)} tests V46 · erreurs JS : {errs}')
    await b.close()
asyncio.run(main())
