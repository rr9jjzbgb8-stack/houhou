import asyncio,os,json
from playwright.async_api import async_playwright
START=[2.301234,48.874567]
async def run(mode):
  async with async_playwright() as p:
    b=await p.chromium.launch();ctx=await b.new_context(viewport={'width':390,'height':844},device_scale_factor=2,geolocation={'longitude':START[0],'latitude':START[1]},permissions=['geolocation'])
    pg=await ctx.new_page();errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
    await pg.add_init_script("window.__said=[];Object.defineProperty(window,'speechSynthesis',{configurable:true,value:{getVoices:()=>[],speak:u=>window.__said.push(u.text),cancel:()=>{}}});window.SpeechSynthesisUtterance=function(t){this.text=t};")
    stub=open('stub.js').read();posts=[]
    async def route(r):
      u=r.request.url
      if 'mapbox-gl.js' in u: await r.fulfill(body=stub,content_type='application/javascript')
      elif 'ia.php' in u:
        if mode=='simple': await r.fulfill(status=404,body='')
        elif r.request.method=='GET': await r.fulfill(json={'configure':True})
        else:
          posts.append(json.loads(r.request.post_data))
          await r.fulfill(json={'configure':True,'texte':'Voici 2 pharmacies tout près : la Pharmacie A à 130 m et la Pharmacie B à 400 m. Horaires à vérifier.','lieux':[{'nom':'Pharmacie A','lng':2.301,'lat':48.871,'distance_m':130,'minutes':2},{'nom':'Pharmacie B','lng':2.304,'lat':48.872,'distance_m':400}],'zone':{'type':'Polygon','coordinates':[[[2.29,48.86],[2.31,48.86],[2.31,48.88],[2.29,48.88],[2.29,48.86]]]},'trajet':None,'modele':'gpt-5.4-nano'})
      elif 'searchbox' in u:
        await r.fulfill(json={'features':[{'properties':{'name':'Boulangerie du Coin','address':'3 rue B'},'geometry':{'coordinates':[2.3012,48.8705]}},{'properties':{'name':'Boulangerie Loin','address':'8 rue C'},'geometry':{'coordinates':[2.36,48.89]}}]})
      elif 'directions' in u:
        await r.fulfill(json={'routes':[{'duration':600,'distance':900,'geometry':{'type':'LineString','coordinates':[START,[2.3012,48.8705]]},'legs':[{'steps':[]}]}]})
      elif u.startswith('https://houhou.test/'):
        f=u.split('houhou.test/')[1].split('?')[0] or 'carte.html'
        if os.path.exists(f): await r.fulfill(path=f)
        else: await r.fulfill(status=404,body='')
      else: await r.abort()
    await pg.route('**/*',route)
    await pg.goto('https://houhou.test/carte.html');await pg.wait_for_timeout(1500)
    for _ in range(3):
      try: await pg.click('#splash',timeout=500)
      except: pass
    try: await pg.click('#onbSkip',timeout=2000)
    except: pass
    await pg.wait_for_timeout(1000);await pg.evaluate("close()")
    R={}
    R['micro dans la barre de recherche']=await pg.evaluate("!!document.querySelector('#fSearch #qMic')")
    await pg.click('#qMic');await pg.wait_for_timeout(900)
    R['le micro ouvre Houhou IA']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')")
    await pg.evaluate("close();open('#shMenu')");await pg.wait_for_timeout(300);await pg.click('#mIA');await pg.wait_for_timeout(800)
    R['accès depuis le menu']=await pg.evaluate("document.getElementById('shIA').classList.contains('on')")
    await pg.wait_for_timeout(500)
    st=await pg.evaluate("document.getElementById('iaSt').textContent")
    R['état affiché honnêtement']=('IA connectée' in st) if mode=='ia' else ('pas encore branchée' in st)
    # urgence
    n=len(posts);await pg.fill('#iaQ','au secours on me suit');await pg.press('#iaQ','Enter');await pg.wait_for_timeout(800)
    R['urgence : 112 + SOS, sans passer par l\'IA']=len(posts)==n and await pg.evaluate("!!document.querySelector('#iaMsgs a[href=\"tel:112\"]')")
    if mode=='ia':
      await pg.fill('#iaQ','Une pharmacie à moins de 10 minutes à pied');await pg.press('#iaQ','Enter');await pg.wait_for_timeout(1500)
      P=posts[-1];print('pos envoyée',P['pos'])
      R['position arrondie avant envoi']=P['pos']==[2.301,48.875] and len(str(P['pos'][0]).split('.')[-1])<=3
      R['contexte alertes envoyé (marqué démo)']=len(P['contexte']['alertes'])>0 and all('demo' in a for a in P['contexte']['alertes'])
      R['réponse IA + résultats numérotés']=await pg.evaluate("document.querySelectorAll('#iaMsgs .ial').length===2")
      R['pictos sur la carte + zone accessible']=await pg.evaluate("document.querySelectorAll('.iaPin').length===2&&!!map.getLayer('hh-iso')")
      await pg.screenshot(path='ia-chat.png')
      await pg.click('#iaMsgs [data-a=carte]');await pg.wait_for_timeout(600);await pg.screenshot(path='ia-carte.png')
      R['temps de trajet réel affiché']=await pg.evaluate("document.querySelector('#iaMsgs .ial span').textContent.includes('2 min')")
      R['bouton « Y aller » sur chaque résultat']=await pg.evaluate("document.querySelectorAll('#iaMsgs .iago').length===2")
      await pg.evaluate("open('#shIA')");await pg.wait_for_timeout(400);await pg.click('#iaMsgs [data-go="1"]');await pg.wait_for_timeout(1500)
      R['« Y aller » lance l\'itinéraire']=await pg.evaluate("document.getElementById('go').classList.contains('on')&&document.querySelectorAll('#goR .rtc').length>=1")
      await pg.evaluate("document.getElementById('goX').click()")
      R['bouton effacer les résultats']=await pg.evaluate("document.getElementById('iaChip').classList.contains('on')")
      await pg.click('#iaChip');R['résultats effacés']=await pg.evaluate("document.querySelectorAll('.iaPin').length===0&&!map.getLayer('hh-iso')")
      R['le hibou central ouvre toujours Signaler']=await pg.evaluate("close();document.getElementById('bOwl').click();document.getElementById('shRep').classList.contains('on')")
    else:
      await pg.fill('#iaQ','Je cherche une boulangerie près de moi');await pg.press('#iaQ','Enter');await pg.wait_for_timeout(1500)
      R['sans IA : vraie recherche Mapbox, indiquée « sans IA »']=await pg.evaluate("document.querySelectorAll('#iaMsgs .ial').length>=1&&document.getElementById('iaMsgs').textContent.includes('sans IA')")
      await pg.screenshot(path='ia-simple.png')
      await pg.fill('#iaQ','Que se passe-t-il dans mon quartier ?');await pg.press('#iaQ','Enter');await pg.wait_for_timeout(1200)
      R['quartier : résumé des signalements réels de l\'appli, démo indiquée']=await pg.evaluate("[...document.querySelectorAll('#iaMsgs .iam.h')].pop().textContent.includes('démonstration')")
      await pg.fill('#iaQ','Emmène-moi à la boulangerie du coin à pied');await pg.press('#iaQ','Enter');await pg.wait_for_timeout(1200)
      await pg.click('#iaMsgs .iam.h:last-child [data-a=trajet]');await pg.wait_for_timeout(1800)
      R['« emmène-moi » : itinéraires affichés']=await pg.evaluate("document.getElementById('go').classList.contains('on')&&document.querySelectorAll('#goR .rtc').length>=1")
      await pg.screenshot(path='ia-trajet.png')
    for k,v in R.items():print('✅' if v else '❌',k)
    print(f'[{mode}] {sum(R.values())}/{len(R)} · erreurs JS : {errs}')
    await b.close()
async def main():
  await run('ia');await run('simple')
asyncio.run(main())
